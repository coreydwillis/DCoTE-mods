// dcotemod character: what a level's archive holds for one character body, laid out for working out how to bring a
// body from one level into another (issue #38). It reads only, and prints no art: numbers, names and byte counts.
//
//   dcotemod character bodies [--json]                      every body (class and variant) and the levels that hold it
//   dcotemod character study <archive> <class>:<variant> [--json]
//   dcotemod character compare <archive> <class>:<variant> <archive> <class>:<variant> [--json]
//   dcotemod character donors <archive> <class>:<variant> [<level>...] [--json]
//                                                          the bodies in other levels that can lend it their animations
//
// See docs/cross-level-characters.md.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using DCoTEMods.Formats;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class CharacterStudy
    {
        public static int Run(Options opts)
        {
            string action = opts.Positional.Count > 0 ? opts.Positional[0] : "";
            switch (action)
            {
                case "bodies": return Bodies(opts);
                case "study": return Study(opts);
                case "compare": return Compare(opts);
                case "donors": return Donors(opts);
                case "copy": return CharacterCopies.RunCopy(opts);
                case "copies": return CharacterCopies.RunList(opts);
                case "uncopy": return CharacterCopies.RunRemove(opts);
                default:
                    throw new ToolException("use 'dcotemod character bodies', 'character study <archive> <class>:<variant>', "
                        + "'character compare <archive> <class>:<variant> <archive> <class>:<variant>' or "
                        + "'character donors <archive> <class>:<variant> [<level>...]', "
                        + "'character copy <from level> <class>:<variant> <to level>|all --donor <class>:<variant>|auto', 'character copies' or "
                        + "'character uncopy <to level> <class>:<variant>|all'");
            }
        }

        // ---- every body and where it is ----

        private static int Bodies(Options opts)
        {
            string game = Game.Locate(opts);
            var where = new SortedDictionary<(int Class, int Variant), (string Name, List<string> Levels)>();
            var notes = new List<string>();
            foreach (string level in XbdLevel.List(game))
            {
                XbdLevel x;
                try { x = XbdLevel.Load(game, level, true); }
                catch (ToolException e) { notes.Add($"{level}: {e.Message}"); continue; }
                foreach (var w in x.Warnings) notes.Add($"{level}: {w}");
                foreach (var c in x.Characters)
                {
                    var key = (c.Class, c.Variant);
                    if (!where.TryGetValue(key, out var v))
                        where[key] = v = (c.Name, new List<string>());
                    if (!v.Levels.Contains(level)) v.Levels.Add(level);
                }
            }
            if (opts.Flag("json"))
            {
                var list = where.Select(kv => (object)new Dictionary<string, object>
                {
                    ["class"] = kv.Key.Class, ["variant"] = kv.Key.Variant, ["name"] = kv.Value.Name,
                    ["levels"] = kv.Value.Levels.Cast<object>().ToList(),
                }).ToList();
                Console.WriteLine(MiniJson.Write(new Dictionary<string, object> { ["bodies"] = list, ["notes"] = notes.Cast<object>().ToList() }));
                return 0;
            }
            Console.WriteLine($"{where.Count} bodies (class:variant, the name in the archive, the levels that hold it)");
            foreach (var kv in where)
                Console.WriteLine($"{kv.Key.Class,3}:{kv.Key.Variant,-3} {kv.Value.Name,-32} {string.Join(" ", kv.Value.Levels)}");
            foreach (var n in notes) Console.WriteLine("Note: " + n);
            return 0;
        }

        // ---- who can lend a body its animations ----
        //
        // The pairs at the end of a CHAR body are (action, animation): the action is a number the whole game shares
        // (0 to about 330: the same move has the same number in every level), the animation an index into the
        // level's own pool of animations, which RESL's fourth u32 counts (897 in 01_HOUSE). Every human body has the
        // same 70 bones in the same order. So a body brought into another level can take the animation index for
        // each of its actions from a body of that level that has the action: a donor.

        private static int Donors(Options opts)
        {
            if (opts.Positional.Count < 3)
                throw new ToolException("use 'dcotemod character donors <archive> <class>:<variant> [<level>...]'");
            string game = Game.Locate(opts);
            var from = Find(game, opts.Positional[1], opts.Positional[2]);
            var actions = from.Body.Pairs.Select(p => p.A).Distinct().OrderBy(a => a).ToList();
            var bones = from.Body.BoneNames.Where(b => b.Length > 0).ToList();
            var wanted = opts.Positional.Skip(3).ToList();
            var levels = XbdLevel.List(game)
                .Where(l => !string.Equals(l, from.Level.Name, StringComparison.OrdinalIgnoreCase))
                .Where(l => wanted.Count == 0 || wanted.Any(w => string.Equals(w, l, StringComparison.OrdinalIgnoreCase)))
                .ToList();
            foreach (var w in wanted)
                if (!XbdLevel.List(game).Any(l => string.Equals(l, w, StringComparison.OrdinalIgnoreCase)))
                    throw new ToolException($"no level archive '{w}'. Run 'dcotemod model list'.");
            var result = new List<object>();
            var notes = new List<string>();
            var kinds = CharacterKinds.Load(game);
            foreach (string level in levels)
            {
                XbdLevel x;
                try { x = XbdLevel.Load(game, level, true); }
                catch (ToolException e) { notes.Add($"{level}: {e.Message}"); continue; }
                if (x.Characters.Count == 0) continue;
                x.Chunks.TryGetValue("RESL", out var resl);
                int pool = resl != null && resl.Length >= 16 ? BitConverter.ToInt32(resl, 12) : -1;
                var rows = new List<object>();
                foreach (var c in x.Characters)
                {
                    var has = new HashSet<uint>(c.Pairs.Select(p => p.A));
                    var missing = actions.Where(a => !has.Contains(a)).ToList();
                    bool sameBones = c.BoneNames.Where(b => b.Length > 0).SequenceEqual(bones);
                    bool sameKind = CharacterKinds.MoveAlike(kinds, from.Body.Class, c.Class);
                    rows.Add(new Dictionary<string, object>
                    {
                        ["class"] = c.Class, ["variant"] = c.Variant, ["name"] = c.Name.Trim(),
                        ["same_bones"] = sameBones,
                        ["same_kind"] = sameKind,
                        ["kind"] = CharacterKinds.Name(CharacterKinds.Type(kinds, c.Class)),
                        ["covers"] = actions.Count - missing.Count,
                        ["missing"] = missing.Select(a => (object)(long)a).ToList(),
                        ["extra"] = has.Count(a => !actions.Contains(a)),
                        ["animations_inside_pool"] = pool < 0 || c.Pairs.All(p => p.B < (uint)pool),
                    });
                }
                rows = rows.Cast<Dictionary<string, object>>()
                    .OrderByDescending(r => (bool)r["same_bones"] && (bool)r["same_kind"]).ThenByDescending(r => (int)r["covers"]).ThenBy(r => (int)r["class"])
                    .Cast<object>().ToList();
                result.Add(new Dictionary<string, object> { ["level"] = level, ["animation_pool"] = pool, ["bodies"] = rows });
            }
            if (opts.Flag("json"))
            {
                Console.WriteLine(MiniJson.Write(new Dictionary<string, object>
                {
                    ["level"] = from.Level.Name, ["class"] = from.Body.Class, ["variant"] = from.Body.Variant, ["name"] = from.Body.Name.Trim(),
                    ["kind"] = CharacterKinds.Name(CharacterKinds.Type(kinds, from.Body.Class)),
                    ["actions"] = actions.Select(a => (object)(long)a).ToList(), ["levels"] = result, ["notes"] = notes.Cast<object>().ToList(),
                }));
                return 0;
            }
            Console.WriteLine($"{from.Level.Name} {from.Body.Class}:{from.Body.Variant} {from.Body.Name.Trim()} ({CharacterKinds.Name(CharacterKinds.Type(kinds, from.Body.Class))}): {actions.Count} actions, {bones.Count} bones");
            Console.WriteLine("A donor lends its animation for each action; 'fits' means the same bones and the same kind (humans and hybrids lend to each other, Deep Ones only to Deep Ones), so the animations fit.");
            foreach (Dictionary<string, object> l in result)
            {
                Console.WriteLine($"{l["level"]} (animation pool {l["animation_pool"]})");
                foreach (Dictionary<string, object> r in (List<object>)l["bodies"])
                {
                    var missing = (List<object>)r["missing"];
                    string gap = missing.Count == 0 ? "all" : $"{r["covers"]}, not {string.Join(" ", missing)}";
                    string bonesText = !(bool)r["same_bones"] ? "other bones" : (bool)r["same_kind"] ? "fits" : $"a {r["kind"]}, doesn't fit";
                    Console.WriteLine($"  {r["class"],3}:{r["variant"],-3} {r["name"],-32} {bonesText}, actions: {gap}, {r["extra"]} more");
                }
            }
            foreach (var n in notes) Console.WriteLine("Note: " + n);
            return 0;
        }

        // ---- one body ----

        internal sealed class Found
        {
            public XbdLevel Level;
            public XbdObject Body;
            public byte[] Resl;
        }

        private static (int Class, int Variant) Key(string text)
        {
            var parts = text.Split(':');
            if (parts.Length == 2 && int.TryParse(parts[0], NumberStyles.Integer, CultureInfo.InvariantCulture, out int c)
                && int.TryParse(parts[1], NumberStyles.Integer, CultureInfo.InvariantCulture, out int v))
                return (c, v);
            throw new ToolException($"'{text}' is not a body: write its class and variant, such as 50:1 (see 'dcotemod character bodies')");
        }

        internal static Found Find(string game, string archive, string body)
        {
            var (cls, variant) = Key(body);
            string name = XbdLevel.List(game).FirstOrDefault(n => string.Equals(n, archive, StringComparison.OrdinalIgnoreCase))
                ?? throw new ToolException($"no level archive '{archive}'. Run 'dcotemod model list'.");
            var x = XbdLevel.Load(game, name, true);
            if (!x.Chunks.ContainsKey("CHAR"))
                throw new ToolException($"{name}.xbd has no characters");
            if (x.Characters.Count == 0)
                throw new ToolException($"{name}.xbd: the characters could not be read ({string.Join("; ", x.Warnings)})");
            var o = x.Characters.FirstOrDefault(c => c.Class == cls && c.Variant == variant)
                ?? throw new ToolException($"{name} holds no body {cls}:{variant}. It holds "
                    + string.Join(", ", x.Characters.Select(c => $"{c.Class}:{c.Variant}")));
            x.Chunks.TryGetValue("RESL", out var resl);
            return new Found { Level = x, Body = o, Resl = resl ?? new byte[0] };
        }

        private static int Study(Options opts)
        {
            string game = Game.Locate(opts);
            var f = Find(game, opts.Arg(1, "level archive"), opts.Arg(2, "body (class:variant)"));
            var facts = Facts(f);
            if (opts.Flag("json")) { Console.WriteLine(MiniJson.Write(facts)); return 0; }
            foreach (var line in Lines(facts)) Console.WriteLine(line);
            return 0;
        }

        internal static Dictionary<string, object> Facts(Found f)
        {
            var o = f.Body;
            var meshes = o.Shapes.Select(s => (object)new Dictionary<string, object>
            {
                ["part"] = s.Part, ["kind"] = s.Kind, ["node"] = s.Mesh, ["vertices"] = s.VertexCount,
                ["texture"] = s.Kind == "skinned" && s.TextureSet >= 0 && s.TextureSet < o.TextureSets.Count ? o.TextureSets[s.TextureSet].Diffuse : -1,
                ["normal_map"] = s.NormalMap, ["buffer"] = s.VirtualBuffer, ["bones"] = s.Bones,
            }).ToList();
            int len = f.Resl.Length;
            var pairs = o.Pairs;
            return new Dictionary<string, object>
            {
                ["level"] = f.Level.Name,
                ["index"] = o.Index,
                ["name"] = o.Name,
                ["class"] = o.Class,
                ["variant"] = o.Variant,
                ["record_start"] = o.StartAt,
                ["record_bytes"] = o.EndAt - o.StartAt,
                ["unknown"] = o.Unknown.Cast<object>().ToList(),
                ["nodes"] = o.Nodes.Count,
                ["bone_names"] = o.BoneNames.Where(b => b.Length > 0).Cast<object>().ToList(),
                ["physics_records"] = o.PhysicsCount,
                ["physics_head"] = o.PhysicsHead.Cast<object>().ToList(),
                ["meshes"] = meshes,
                ["tail"] = Convert.ToHexString(o.Tail),
                ["pairs"] = pairs.Select(p => (object)new List<object> { (long)p.A, (long)p.B }).ToList(),
                // how the pairs could reach into RESL: as offsets, as offset and size, or as small numbers (indexes)
                ["resl_bytes"] = len,
                ["resl_head"] = Head(f.Resl),
                ["pairs_a_inside_resl"] = pairs.Count(p => p.A < len),
                ["pairs_b_inside_resl"] = pairs.Count(p => p.B < len),
                ["pairs_a_plus_b_inside_resl"] = pairs.Count(p => (long)p.A + p.B <= len),
                ["pairs_a_below_4096"] = pairs.Count(p => p.A < 4096),
                ["pairs_b_below_4096"] = pairs.Count(p => p.B < 4096),
                ["pairs_shared_with"] = SharedWith(f),
            };
        }

        // RESL starts with a few counts (5, 64, 50, 897 in 01_HOUSE): the first eight u32, for comparing levels
        private static List<object> Head(byte[] resl)
        {
            var head = new List<object>();
            for (int p = 0; p + 4 <= resl.Length && head.Count < 8; p += 4)
                head.Add((long)BitConverter.ToUInt32(resl, p));
            return head;
        }

        // the other bodies of the same level that name any of the same pairs: if bodies of one skeleton share them, the
        // pairs are per skeleton (and so the animations, if that is what they are), not per body
        private static List<object> SharedWith(Found f)
        {
            var mine = new HashSet<(uint, uint)>(f.Body.Pairs);
            var list = new List<object>();
            foreach (var c in f.Level.Characters)
            {
                if (c == f.Body) continue;
                int same = c.Pairs.Count(p => mine.Contains(p));
                if (same > 0) list.Add($"{c.Class}:{c.Variant} {c.Name} ({same} of {c.Pairs.Count})");
            }
            return list;
        }

        private static IEnumerable<string> Lines(Dictionary<string, object> f)
        {
            yield return $"{f["level"]} c{f["index"]} {f["name"]}: class {f["class"]} variant {f["variant"]}";
            yield return $"  record: {f["record_bytes"]} bytes at {f["record_start"]} in CHAR";
            yield return $"  the five unknown u32: {Join(f["unknown"])}";
            yield return $"  nodes: {f["nodes"]}, bone names: {((List<object>)f["bone_names"]).Count}";
            yield return $"  24-byte records: {f["physics_records"]}, the two u32 before them: {Join(f["physics_head"])}";
            foreach (Dictionary<string, object> m in (List<object>)f["meshes"])
                yield return $"  mesh {m["part"]}: {m["kind"]}, node {m["node"]}, {m["vertices"]} vertices, texture {m["texture"]}, normal map {m["normal_map"]}, buffer {m["buffer"]}, {m["bones"]} bones";
            yield return $"  the 11 bytes after the meshes: {f["tail"]}";
            var pairs = (List<object>)f["pairs"];
            yield return $"  pairs: {pairs.Count}" + (pairs.Count > 0 ? ": " + string.Join(" ", pairs.Take(12).Select(p => "(" + Join(p) + ")")) + (pairs.Count > 12 ? " ..." : "") : "");
            yield return $"  RESL: {f["resl_bytes"]} bytes, starting {Join(f["resl_head"])}";
            yield return $"  pairs inside RESL as offsets: first {f["pairs_a_inside_resl"]}, second {f["pairs_b_inside_resl"]}, first + second {f["pairs_a_plus_b_inside_resl"]}; below 4096: first {f["pairs_a_below_4096"]}, second {f["pairs_b_below_4096"]}";
            var shared = (List<object>)f["pairs_shared_with"];
            yield return "  bodies here with the same pairs: " + (shared.Count == 0 ? "none" : string.Join("; ", shared));
        }

        private static string Join(object list) => string.Join(", ", ((List<object>)list).Select(v => Convert.ToString(v, CultureInfo.InvariantCulture)));

        // ---- two bodies ----

        private static int Compare(Options opts)
        {
            string game = Game.Locate(opts);
            var a = Find(game, opts.Arg(1, "first level archive"), opts.Arg(2, "first body (class:variant)"));
            var b = Find(game, opts.Arg(3, "second level archive"), opts.Arg(4, "second body (class:variant)"));
            var result = CompareBodies(a, b);
            if (opts.Flag("json")) { Console.WriteLine(MiniJson.Write(result)); return 0; }
            Console.WriteLine($"{a.Level.Name} {a.Body.Class}:{a.Body.Variant} {a.Body.Name}  and  {b.Level.Name} {b.Body.Class}:{b.Body.Variant} {b.Body.Name}");
            foreach (var kv in result)
                Console.WriteLine($"  {kv.Key.Replace('_', ' ')}: {(kv.Value is List<object> l ? Join(l) : Convert.ToString(kv.Value, CultureInfo.InvariantCulture))}");
            return 0;
        }

        internal static Dictionary<string, object> CompareBodies(Found a, Found b)
        {
            var x = a.Body; var y = b.Body;
            var namesX = x.BoneNames.Where(n => n.Length > 0).ToList();
            var namesY = y.BoneNames.Where(n => n.Length > 0).ToList();
            // the skeletons' rest poses, node by node: the most any node's place differs, in game units (cm)
            float worst = 0f;
            int n = Math.Min(x.Nodes.Count, y.Nodes.Count);
            for (int k = 0; k < n; k++)
            {
                var p = x.Nodes[k].Local; var q = y.Nodes[k].Local;
                float d = MathF.Sqrt((p.M41 - q.M41) * (p.M41 - q.M41) + (p.M42 - q.M42) * (p.M42 - q.M42) + (p.M43 - q.M43) * (p.M43 - q.M43));
                worst = Math.Max(worst, d);
            }
            bool sameTree = x.Nodes.Count == y.Nodes.Count && Enumerable.Range(0, n).All(k => x.Nodes[k].Parent == y.Nodes[k].Parent);
            var pa = new HashSet<(uint, uint)>(x.Pairs); var pb = new HashSet<(uint, uint)>(y.Pairs);
            var firstA = new HashSet<uint>(x.Pairs.Select(p => p.A)); var firstB = new HashSet<uint>(y.Pairs.Select(p => p.A));
            var secondA = new HashSet<uint>(x.Pairs.Select(p => p.B)); var secondB = new HashSet<uint>(y.Pairs.Select(p => p.B));
            return new Dictionary<string, object>
            {
                ["same_level"] = string.Equals(a.Level.Name, b.Level.Name, StringComparison.OrdinalIgnoreCase),
                ["nodes"] = new List<object> { x.Nodes.Count, y.Nodes.Count },
                ["same_node_tree"] = sameTree,
                ["same_bone_names_in_order"] = namesX.SequenceEqual(namesY),
                ["bone_names_only_first"] = namesX.Except(namesY).Cast<object>().ToList(),
                ["bone_names_only_second"] = namesY.Except(namesX).Cast<object>().ToList(),
                ["most_a_node_rest_place_differs_cm"] = Math.Round(worst, 1),
                ["unknown_u32"] = new List<object> { string.Join(" ", x.Unknown), string.Join(" ", y.Unknown) },
                ["tails"] = new List<object> { Convert.ToHexString(x.Tail), Convert.ToHexString(y.Tail) },
                ["pairs"] = new List<object> { x.Pairs.Count, y.Pairs.Count },
                ["same_pairs"] = pa.Intersect(pb).Count(),
                ["same_first_values"] = firstA.Intersect(firstB).Count(),
                ["same_second_values"] = secondA.Intersect(secondB).Count(),
                ["physics_records"] = new List<object> { x.PhysicsCount, y.PhysicsCount },
            };
        }
    }
}
