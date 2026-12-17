// DCoTE-mods - a character body from one level in another level (issue #38).
//
//   dcotemod character copy <from level> <class>:<variant> <to level> --donor <class>:<variant> [--as <class>:<variant>]
//   dcotemod character copies [--json]
//   dcotemod character uncopy <to level> <class>:<variant> | all
//
// The copies are listed in <game>\mods\.dcotemod-characters.json (to level -> [{from, body, donor, as}]). The level's
// .xbd copy in the mods folder gets them with the moves and text edits (PropMoves.Write); its .pc.xbd copy is written
// here, from the game's own file. Both are made from the game's own files every time, so they always agree.
//
// What a copy is, in the level it goes to:
//  - the body's CHAR record, added after the level's own, with its class and variant (or the ones given with --as);
//  - its skinned meshes' textures and vertex buffers added to the .pc.xbd: the textures after the level's last
//    texture, the buffers after its last buffer;
//  - new ids for them at the end of the id table that ends RESL, written into the copied meshes;
//  - its rigid parts (the eyes) swapped for the donor's, which are already in the level's shared vertex pools;
//  - the donor's (action, animation) pairs in place of its own: the animations are the level's (every human body has
//    the same bones, see docs/cross-level-characters.md). The donor must move like the body: humans and hybrids lend
//    to each other, a Deep One only takes a Deep One's animations (CharacterKinds).
//
// RESL starts with u32 5, the .pc.xbd's texture count, its buffer count and the animation count, and ends with the id
// table: u16 20000, u32 count, and count i32, one for each id from 20000 up: the texture's place among the .pc.xbd's
// textures, or the buffer's among its buffers.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using DCoTEMods.Formats;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class CharacterCopies
    {
        public const string ListFile = ".dcotemod-characters.json";
        private const int IdBase = 20000;

        public sealed class Copy
        {
            public string From = "", Body = "", Donor = "", As = "";
        }

        // ---- the commands ----

        public static int RunCopy(Options opts)
        {
            if (opts.Positional.Count < 4 || opts.Get("donor") == null)
                throw new ToolException("use 'dcotemod character copy <from level> <class>:<variant> <to level>|all --donor <class>:<variant>|auto [--as <class>:<variant>]'");
            string game = Game.Locate(opts);
            string from = Level(game, opts.Positional[1]);
            string body = Text(Key(opts.Positional[2]));
            string donorArg = opts.Get("donor");
            bool auto = donorArg.Equals("auto", StringComparison.OrdinalIgnoreCase);
            string asKey = Text(Key(opts.Get("as") ?? opts.Positional[2]));
            bool every = opts.Positional[3].Equals("all", StringComparison.OrdinalIgnoreCase);
            var source = XbdLevel.Load(game, from, true);
            var sbody = source.Characters.FirstOrDefault(c => Text((c.Class, c.Variant)) == body)
                ?? throw new ToolException($"{from} holds no body {body} (see 'dcotemod character bodies')");
            var targets = every
                ? XbdLevel.List(game).Where(l => !string.Equals(l, from, StringComparison.OrdinalIgnoreCase)).ToList()
                : new List<string> { Level(game, opts.Positional[3]) };
            if (!every && string.Equals(targets[0], from, StringComparison.OrdinalIgnoreCase))
                throw new ToolException($"{from} already holds its own bodies");
            var all = Load(game);
            var kinds = CharacterKinds.Load(game);
            int done = 0;
            foreach (string to in targets)
            {
                try
                {
                    if (!all.TryGetValue(to, out var list)) all[to] = list = new List<Copy>();
                    if (list.Any(x => x.As == asKey))
                    {
                        if (every) { Console.WriteLine($"{to}: already has the copy {asKey}"); continue; }
                        throw new ToolException($"{to} already has a copied body {asKey}. Remove it first: dcotemod character uncopy {to} {asKey}");
                    }
                    var level = XbdLevel.Load(game, to, true);
                    if (level.Characters.Count == 0)
                    {
                        if (every) { Console.WriteLine($"{to}: skipped, it has no characters (no donor for animations)"); if (list.Count == 0) all.Remove(to); continue; }
                        throw new ToolException($"{to} has no characters, so no body to lend animations");
                    }
                    if (every && level.Characters.Any(c => Text((c.Class, c.Variant)) == asKey))
                    {
                        Console.WriteLine($"{to}: skipped, it already holds a body {asKey}");
                        if (list.Count == 0) all.Remove(to);
                        continue;
                    }
                    string donor = auto ? BestDonor(sbody, level, kinds) : Text(Key(donorArg));
                    if (donor == null)
                    {
                        string why = level.Characters.Any(x => x.BoneNames.Where(b => b.Length > 0).SequenceEqual(sbody.BoneNames.Where(b => b.Length > 0)))
                            ? $"no body there moves like {body} (a {CharacterKinds.Name(CharacterKinds.Type(kinds, sbody.Class))}), so none can lend it animations the game can draw it with"
                            : $"no body there has {body}'s bones, so none can lend it animations";
                        if (every) { Console.WriteLine($"{to}: skipped, {why}"); if (list.Count == 0) all.Remove(to); continue; }
                        throw new ToolException($"{to}: {why}");
                    }
                    var donorBody = level.Characters.FirstOrDefault(x => Text((x.Class, x.Variant)) == donor);
                    if (donorBody != null)
                    {
                        string bad = CharacterKinds.Mismatch(kinds, body, sbody.Class, donor, donorBody.Class, to);
                        if (bad != null) throw new ToolException(bad);
                    }
                    var (asCls, _) = Key(asKey);
                    if (!CharacterKinds.MoveAlike(kinds, sbody.Class, asCls))
                        throw new ToolException($"class {asCls} is a {CharacterKinds.Name(CharacterKinds.Type(kinds, asCls))} to the game's AI, but {body} is a {CharacterKinds.Name(CharacterKinds.Type(kinds, sbody.Class))}: give --as a class of the same kind");
                    var c = new Copy { From = from, Body = body, Donor = donor, As = asKey };
                    list.Add(c);
                    Plan plan;
                    try
                    {
                        plan = MakePlan(game, to, list);   // checks everything before anything is written
                        CheckResources(game, to);
                    }
                    catch (ToolException) { list.Remove(c); if (list.Count == 0) all.Remove(to); throw; }
                    Save(game, all);
                    Write(game, to, plan);
                    done++;
                    Console.WriteLine($"Copied {from} {body} into {to} as {asKey}, with the animations of {to}'s {donor}.");
                    foreach (var n in plan.Notes) Console.WriteLine("  Note: " + n);
                }
                catch (ToolException e) when (every)
                {
                    Console.WriteLine($"{to}: skipped, {e.Message}");
                }
            }
            if (done > 0)
            {
                var (ac, av) = Key(asKey);
                Console.WriteLine($"Spawn it with CreateModel(name, {ac}, {Math.Max(av - 1, 0)}) in the level's scripts (CreateModel counts variants from 0). It is in the mods folder's copies of the level's .xbd and .pc.xbd.");
            }
            else if (every)
                Console.WriteLine("No level was changed.");
            return 0;
        }

        /// <summary>The body of a level that can best lend animations to another: the same bones and the same kind
        /// (CharacterKinds), then the most of its actions, then the fewest it lacks; null when no body there fits.</summary>
        internal static string BestDonor(XbdObject body, XbdLevel level, Dictionary<int, int> kinds)
        {
            var bones = body.BoneNames.Where(b => b.Length > 0).ToList();
            var actions = new HashSet<uint>(body.Pairs.Select(p => p.A));
            return level.Characters
                .Where(c => c.BoneNames.Where(b => b.Length > 0).SequenceEqual(bones))
                .Where(c => CharacterKinds.MoveAlike(kinds, body.Class, c.Class))
                .Select(c => (c, covers: c.Pairs.Select(p => p.A).Distinct().Count(actions.Contains)))
                .OrderByDescending(x => x.covers)
                .ThenBy(x => x.c.Pairs.Count)
                .ThenBy(x => x.c.Class).ThenBy(x => x.c.Variant)
                .Select(x => Text((x.c.Class, x.c.Variant)))
                .FirstOrDefault();
        }

        public static int RunList(Options opts)
        {
            string game = Game.Locate(opts);
            var all = Load(game);
            var kinds = CharacterKinds.Load(game);
            // copies made before the kinds were checked (0.7.8 and 0.7.9) can have a donor of another kind
            bool Fits(Copy c) => CharacterKinds.MoveAlike(kinds, Key(c.Body).Item1, Key(c.Donor).Item1);
            if (opts.Flag("json"))
            {
                var o = new Dictionary<string, object>();
                foreach (var kv in all)
                    o[kv.Key] = kv.Value.Select(c => (object)new Dictionary<string, object> { ["from"] = c.From, ["body"] = c.Body, ["donor"] = c.Donor, ["as"] = c.As, ["fits"] = Fits(c) }).ToList();
                Console.WriteLine(MiniJson.Write(new Dictionary<string, object> { ["copies"] = o }));
                return 0;
            }
            if (all.Count == 0) { Console.WriteLine("No bodies are copied into other levels."); return 0; }
            foreach (var kv in all)
                foreach (var c in kv.Value)
                {
                    Console.WriteLine($"{kv.Key} {c.As}: {c.From} {c.Body}, animations of {c.Donor}");
                    if (!Fits(c))
                        Console.WriteLine($"  Note: {c.Donor}'s animations don't fit it, so the game doesn't draw it. Remove its spawns, then 'dcotemod character uncopy {kv.Key} {c.As}'");
                }
            return 0;
        }

        public static int RunRemove(Options opts)
        {
            if (opts.Positional.Count < 2 || (opts.Positional.Count < 3 && !opts.Positional[1].Equals("all", StringComparison.OrdinalIgnoreCase)))
                throw new ToolException("use 'dcotemod character uncopy <to level> <class>:<variant>', 'dcotemod character uncopy <to level> all' or 'dcotemod character uncopy all'");
            string game = Game.Locate(opts);
            var all = Load(game);
            if (opts.Positional[1].Equals("all", StringComparison.OrdinalIgnoreCase))
            {
                // every level, or the given body (uncopy all 50:1) in every level
                string only = opts.Positional.Count > 2 ? Text(Key(opts.Positional[2])) : null;
                int n = 0;
                foreach (string lv in all.Keys.ToList())
                {
                    var l = all[lv];
                    int k = l.RemoveAll(c => only == null || c.As == only);
                    if (k == 0) continue;
                    n += k;
                    if (l.Count == 0) all.Remove(lv);
                    Save(game, all);
                    Write(game, Level(game, lv), l.Count > 0 ? MakePlan(game, lv, l) : null);
                }
                Console.WriteLine(n == 0 ? "No bodies were copied." : $"Removed {n} copied {(n == 1 ? "body" : "bodies")}.");
                return 0;
            }
            string to = Level(game, opts.Positional[1]);
            if (!all.TryGetValue(to, out var list) || list.Count == 0)
                throw new ToolException($"no bodies are copied into {to}");
            string which = opts.Positional[2];
            int removed = which.Equals("all", StringComparison.OrdinalIgnoreCase) ? list.RemoveAll(_ => true) : list.RemoveAll(c => c.As == Text(Key(which)));
            if (removed == 0)
                throw new ToolException($"{to} has no copied body {which}. It has {string.Join(", ", list.Select(c => c.As))}");
            if (list.Count == 0) all.Remove(to);
            Save(game, all);
            Write(game, to, list.Count > 0 ? MakePlan(game, to, list) : null);
            Console.WriteLine($"Removed {removed} copied {(removed == 1 ? "body" : "bodies")} from {to}.");
            return 0;
        }

        // ---- the list ----

        public static Dictionary<string, List<Copy>> Load(string game)
        {
            var r = new Dictionary<string, List<Copy>>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var lv in o)
                    {
                        if (lv.Key == "resources" || lv.Value is not JsonArray a) continue;
                        var l = new List<Copy>();
                        foreach (var n in a.OfType<JsonObject>())
                        {
                            var c = new Copy { From = (string)n["from"] ?? "", Body = (string)n["body"] ?? "", Donor = (string)n["donor"] ?? "", As = (string)n["as"] ?? "" };
                            if (c.From.Length == 0 || !IsKey(c.Body) || !IsKey(c.Donor) || !IsKey(c.As)) continue;
                            l.Add(c);
                        }
                        if (l.Count > 0) r[lv.Key.ToUpperInvariant()] = l;
                    }
            }
            catch (JsonException) { throw new ToolException(f + " is not valid JSON"); }
            return r;
        }

        private static void Save(string game, Dictionary<string, List<Copy>> all)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            var resources = Written(game);
            if (all.Values.All(l => l.Count == 0) && resources.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            var o = new JsonObject();
            foreach (var lv in all.Where(kv => kv.Value.Count > 0).OrderBy(kv => kv.Key))
            {
                var a = new JsonArray();
                foreach (var c in lv.Value)
                    a.Add(new JsonObject { ["from"] = c.From, ["body"] = c.Body, ["donor"] = c.Donor, ["as"] = c.As });
                o[lv.Key.ToUpperInvariant()] = a;
            }
            // the .pc.xbd copies this wrote (level -> SHA-256), so it never overwrites one another tool wrote
            var res = new JsonObject();
            foreach (var kv in resources.OrderBy(kv => kv.Key)) res[kv.Key] = kv.Value;
            if (res.Count > 0) o["resources"] = res;
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
        }

        private static Dictionary<string, string> Written(string game)
        {
            var r = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o && o["resources"] is JsonObject res)
                    foreach (var kv in res)
                        if (kv.Value is JsonValue v && v.TryGetValue<string>(out var s)) r[kv.Key.ToUpperInvariant()] = s;
            }
            catch (JsonException) { }
            return r;
        }

        private static void SetWritten(string game, string level, string sha)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            JsonObject o = File.Exists(f) && JsonNode.Parse(File.ReadAllText(f)) is JsonObject j ? j : new JsonObject();
            if (o["resources"] is not JsonObject res) o["resources"] = res = new JsonObject();
            if (sha == null) res.Remove(level.ToUpperInvariant()); else res[level.ToUpperInvariant()] = sha;
            if (res.Count == 0) o.Remove("resources");
            if (o.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
        }

        // ---- writing ----

        // The .pc.xbd copy, then the .xbd copy (through PropMoves.Write, which applies every edit of the level).
        private static void Write(string game, string level, Plan plan)
        {
            string dir = XbdLevel.Dir(game);
            string res = Path.Combine(dir, level + ".pc.xbd");
            string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, res));
            CheckResources(game, level);
            if (plan == null)
            {
                if (File.Exists(mod)) File.Delete(mod);
                SetWritten(game, level, null);
            }
            else
            {
                byte[] d = plan.Resources(File.ReadAllBytes(res));
                Directory.CreateDirectory(Path.GetDirectoryName(mod));
                File.WriteAllBytes(mod, d);
                SetWritten(game, level, Sha(d));
            }
            PropMoves.Write(game, Path.Combine(dir, level + ".xbd"));
        }

        // a .pc.xbd copy that this didn't write (edited textures) is never overwritten
        private static void CheckResources(string game, string level)
        {
            string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, Path.Combine(XbdLevel.Dir(game), level + ".pc.xbd")));
            var written = Written(game);
            if (File.Exists(mod) && (!written.TryGetValue(level, out var sha) || Sha(File.ReadAllBytes(mod)) != sha))
                throw new ToolException($"the mods folder has its own copy of {level}.pc.xbd (edited textures?). Copying bodies into a level whose textures are edited isn't supported yet");
        }

        /// <summary>The level's archive with its copied bodies in it, or null when it has none (PropMoves.Write).</summary>
        public static byte[] Apply(string game, string level, byte[] data)
        {
            if (!Load(game).TryGetValue(level, out var list) || list.Count == 0) return null;
            return MakePlan(game, level, list).Archive(data);
        }

        private static string Sha(byte[] d) => Convert.ToHexString(SHA256.HashData(d)).ToLowerInvariant();

        // ---- the plan: what goes where, worked out from the game's own files ----

        private sealed class Plan
        {
            public readonly List<byte[]> Records = new List<byte[]>();
            public readonly List<byte[]> Textures = new List<byte[]>();   // .pc.xbd entries, their u16 set to their place
            public readonly List<byte[]> Buffers = new List<byte[]>();
            public readonly List<int> Ids = new List<int>();               // id table entries to add
            public readonly List<string> Notes = new List<string>();

            /// <summary>The level's .pc.xbd with the new textures after its last texture and the buffers at the end.</summary>
            public byte[] Resources(byte[] own)
            {
                var e = Entries(own, "the level's .pc.xbd");
                int split = e.Where(x => x.Texture).Select(x => x.Offset + x.Length).DefaultIfEmpty(0).Max();
                var o = new MemoryStream();
                o.Write(own, 0, split);
                foreach (var t in Textures) o.Write(t);
                o.Write(own, split, own.Length - split);
                foreach (var b in Buffers) o.Write(b);
                return o.ToArray();
            }

            /// <summary>The archive with the new records at the end of CHAR, and RESL's counts and id table grown.</summary>
            public byte[] Archive(byte[] d)
            {
                var chunks = Chunks(d);
                int resl = chunks.FindIndex(c => c.Sig == "RESL"), chr = chunks.FindIndex(c => c.Sig == "CHAR");
                if (resl < 0 || chr < 0) throw new ToolException("the level's archive has no RESL or CHAR chunk");
                byte[] r = chunks[resl].Data;
                var (at, count) = IdTable(r);
                var nr = new MemoryStream();
                nr.Write(r, 0, at);
                nr.Write(BitConverter.GetBytes((ushort)IdBase));
                nr.Write(BitConverter.GetBytes(count + Ids.Count));
                nr.Write(r, at + 6, count * 4);
                foreach (int id in Ids) nr.Write(BitConverter.GetBytes(id));
                byte[] newResl = nr.ToArray();
                BitConverter.GetBytes(BitConverter.ToInt32(r, 4) + Textures.Count).CopyTo(newResl, 4);
                BitConverter.GetBytes(BitConverter.ToInt32(r, 8) + Buffers.Count).CopyTo(newResl, 8);
                byte[] c = chunks[chr].Data;
                var nc = new MemoryStream();
                nc.Write(c, 0, c.Length);
                foreach (var rec in Records) nc.Write(rec);
                byte[] newChar = nc.ToArray();
                BitConverter.GetBytes(BitConverter.ToInt32(c, 4) + Records.Count).CopyTo(newChar, 4);
                chunks[resl] = (chunks[resl].Sig, newResl);
                chunks[chr] = (chunks[chr].Sig, newChar);
                var o = new MemoryStream();
                o.Write(d, 0, 12);
                foreach (var (sig, data) in chunks)
                {
                    o.Write(Encoding.ASCII.GetBytes(new string(sig.Reverse().ToArray())));
                    o.Write(BitConverter.GetBytes(data.Length));
                    o.Write(data);
                }
                return o.ToArray();
            }
        }

        private static Plan MakePlan(string game, string level, List<Copy> copies)
        {
            string dir = XbdLevel.Dir(game);
            byte[] own = File.ReadAllBytes(Path.Combine(dir, level + ".xbd"));
            byte[] ownRes = File.ReadAllBytes(Path.Combine(dir, level + ".pc.xbd"));
            var ownChunks = Chunks(own);
            byte[] resl = ownChunks.FirstOrDefault(c => c.Sig == "RESL").Data ?? throw new ToolException($"{level}.xbd has no RESL chunk");
            byte[] chr = ownChunks.FirstOrDefault(c => c.Sig == "CHAR").Data ?? throw new ToolException($"{level}.xbd has no characters, so no donor");
            var (_, count) = IdTable(resl);
            var entries = Entries(ownRes, level + ".pc.xbd");
            int texCount = entries.Count(e => e.Texture), bufCount = entries.Count - texCount;
            if (BitConverter.ToInt32(resl, 4) != texCount || BitConverter.ToInt32(resl, 8) != bufCount)
                throw new ToolException($"{level}: RESL counts {BitConverter.ToInt32(resl, 4)} textures and {BitConverter.ToInt32(resl, 8)} buffers, but {level}.pc.xbd holds {texCount} and {bufCount}");
            if (entries.SkipWhile(e => e.Texture).Any(e => e.Texture))
                throw new ToolException($"{level}.pc.xbd has textures after its buffers, which this doesn't handle yet");
            var target = XbdLevel.Load(game, level, true);
            var plan = new Plan();
            int nextId = IdBase + count, nextTex = texCount, nextBuf = bufCount;
            var sources = new Dictionary<string, (XbdLevel Level, byte[] Char, byte[] Res, List<Entry> Entries, int[] Table)>(StringComparer.OrdinalIgnoreCase);
            var taken = new HashSet<string>(target.Characters.Select(c => Text((c.Class, c.Variant))));
            foreach (var copy in copies)
            {
                if (!sources.TryGetValue(copy.From, out var src))
                {
                    string from = Level(game, copy.From);
                    var x = XbdLevel.Load(game, from, true);
                    byte[] sr = File.ReadAllBytes(Path.Combine(dir, from + ".pc.xbd"));
                    var sresl = x.Chunks.TryGetValue("RESL", out var rr) ? rr : throw new ToolException($"{from}.xbd has no RESL chunk");
                    var (sat, scount) = IdTable(sresl);
                    var table = new int[scount];
                    for (int k = 0; k < scount; k++) table[k] = BitConverter.ToInt32(sresl, sat + 6 + 4 * k);
                    src = (x, x.Chunks["CHAR"], sr, Entries(sr, from + ".pc.xbd"), table);
                    sources[copy.From] = src;
                }
                var body = src.Level.Characters.FirstOrDefault(c => Text((c.Class, c.Variant)) == copy.Body)
                    ?? throw new ToolException($"{src.Level.Name} holds no body {copy.Body} (see 'dcotemod character bodies')");
                var donor = target.Characters.FirstOrDefault(c => Text((c.Class, c.Variant)) == copy.Donor)
                    ?? throw new ToolException($"{level} holds no body {copy.Donor} to lend animations. It holds {string.Join(", ", target.Characters.Select(c => Text((c.Class, c.Variant))))}");
                if (taken.Contains(copy.As))
                    throw new ToolException($"{level} already holds a body {copy.As}: give the copy another class and variant with --as");
                taken.Add(copy.As);
                if (!body.BoneNames.Where(b => b.Length > 0).SequenceEqual(donor.BoneNames.Where(b => b.Length > 0)))
                    throw new ToolException($"{copy.Donor} in {level} has other bones than {copy.Body}, so its animations don't fit");

                var rec = new MemoryStream();
                // name, class, variant, the five unknown u32, nodes, bone names and the 24-byte records
                byte[] head = src.Char.AsSpan(body.StartAt, body.MeshesAt - body.StartAt).ToArray();
                int nameLen = BitConverter.ToInt32(head, 0);
                var (cls, variant) = Key(copy.As);
                BitConverter.GetBytes(cls).CopyTo(head, 4 + nameLen);
                BitConverter.GetBytes(variant).CopyTo(head, 8 + nameLen);
                rec.Write(head);

                var texIds = new Dictionary<int, int>();
                var bodyRigid = body.Shapes.Where(s => s.Kind != "skinned").OrderBy(s => s.MeshStart).ToList();
                var donorRigid = donor.Shapes.Where(s => s.Kind != "skinned").OrderBy(s => s.MeshStart).ToList();
                int rigid = 0;
                foreach (var s in body.Shapes.OrderBy(s => s.MeshStart))
                {
                    if (s.Kind != "skinned")
                    {
                        // an eye: the donor's, hung from this body's node
                        if (rigid >= donorRigid.Count) { plan.Notes.Add($"{copy.Body}'s part {s.Part} is left out: {copy.Donor} has no rigid part to stand in for it"); continue; }
                        var dr = donorRigid[rigid++];
                        byte[] m = chr.AsSpan(dr.MeshStart, dr.MeshEnd - dr.MeshStart).ToArray();
                        BitConverter.GetBytes(s.Mesh).CopyTo(m, 0);
                        rec.Write(m);
                        continue;
                    }
                    byte[] mesh = src.Char.AsSpan(s.MeshStart, s.MeshEnd - s.MeshStart).ToArray();
                    foreach (int at in new[] { s.NormalAt, s.TextureAt })
                    {
                        int id = BitConverter.ToUInt16(src.Char, at);
                        BitConverter.GetBytes((ushort)TextureId(id)).CopyTo(mesh, at - s.MeshStart);
                    }
                    int vb = BitConverter.ToInt32(src.Char, s.BufferAt);
                    int bi = Lookup(src.Table, vb, src.Level.Name);
                    var be = src.Entries.Where(e => !e.Texture).ElementAtOrDefault(bi) ?? throw new ToolException($"{src.Level.Name}: buffer {bi} for id {vb} is not in its .pc.xbd");
                    byte[] buf = src.Res.AsSpan(be.Offset, be.Length).ToArray();
                    BitConverter.GetBytes((ushort)nextBuf).CopyTo(buf, 0);
                    plan.Buffers.Add(buf);
                    plan.Ids.Add(nextBuf++);
                    BitConverter.GetBytes(nextId++).CopyTo(mesh, s.BufferAt - s.MeshStart);
                    rec.Write(mesh);
                }
                if (rigid < donorRigid.Count && rigid == bodyRigid.Count && bodyRigid.Count > 0)
                    plan.Notes.Add($"{copy.Donor} has {donorRigid.Count} rigid parts and {copy.Body} {bodyRigid.Count}: the first {rigid} were used");
                rec.Write(src.Char.AsSpan(body.TailAt, 11));
                // the donor's actions and the level's animations for them
                rec.Write(BitConverter.GetBytes(donor.Pairs.Count));
                foreach (var (a, b) in donor.Pairs) { rec.Write(BitConverter.GetBytes(a)); rec.Write(BitConverter.GetBytes(b)); }
                var lacks = body.Pairs.Select(p => p.A).Distinct().Where(a => !donor.Pairs.Any(p => p.A == a)).OrderBy(a => a).ToList();
                if (lacks.Count > 0)
                    plan.Notes.Add($"{copy.Donor} lacks {lacks.Count} of {copy.Body}'s actions ({string.Join(" ", lacks)}), so the copy doesn't have them. 'dcotemod character donors {src.Level.Name} {copy.Body} {level}' lists better donors");
                plan.Records.Add(rec.ToArray());

                // a texture of this level's .pc.xbd is copied once per body; one shared by all levels (below 20000)
                // is used as it is
                int TextureId(int id)
                {
                    if (id == 0xFFFF || id < IdBase) return id;
                    if ((id & 0x8000) != 0)
                        throw new ToolException($"{copy.Body} uses a texture of {src.Level.Name}'s level geometry, which can't be copied yet");
                    if (texIds.TryGetValue(id, out int n)) return n;
                    int slot = Lookup(src.Table, id, src.Level.Name);
                    var te = src.Entries.Where(e => e.Texture).ElementAtOrDefault(slot) ?? throw new ToolException($"{src.Level.Name}: texture {slot} for id {id} is not in its .pc.xbd");
                    byte[] t = src.Res.AsSpan(te.Offset, te.Length).ToArray();
                    BitConverter.GetBytes((ushort)nextTex).CopyTo(t, 0);
                    plan.Textures.Add(t);
                    plan.Ids.Add(nextTex++);
                    texIds[id] = nextId;
                    if (nextId > 0xFFFF) throw new ToolException($"{level} has no more texture ids");
                    return nextId++;
                }
            }
            return plan;
        }

        private static int Lookup(int[] table, int id, string level)
        {
            int k = id - IdBase;
            if (k < 0 || k >= table.Length || table[k] < 0)
                throw new ToolException($"{level}: id {id} is not in its RESL id table");
            return table[k];
        }

        // ---- the files ----

        internal sealed class Entry
        {
            public bool Texture;
            public int Offset, Length;
        }

        // .pc.xbd: a texture is u16, "DXTn", u16 width, u16 height, u32 size and the data; a buffer is u16, u32 stride,
        // u32 size and the data
        internal static List<Entry> Entries(byte[] d, string what)
        {
            var r = new List<Entry>();
            int p = 0;
            while (p + 10 <= d.Length)
            {
                if (d[p + 2] == 'D' && d[p + 3] == 'X')
                {
                    int size = BitConverter.ToInt32(d, p + 10);
                    if (size < 0 || p + 14 + size > d.Length) throw new ToolException(what + ": a texture is cut short");
                    r.Add(new Entry { Texture = true, Offset = p, Length = 14 + size });
                    p += 14 + size;
                }
                else
                {
                    int stride = BitConverter.ToInt32(d, p + 2), size = BitConverter.ToInt32(d, p + 6);
                    if (stride <= 0 || stride > 256 || size < 0 || p + 10 + size > d.Length) throw new ToolException(what + ": not in the expected format at byte " + p);
                    r.Add(new Entry { Texture = false, Offset = p, Length = 10 + size });
                    p += 10 + size;
                }
            }
            if (p != d.Length) throw new ToolException(what + $": {d.Length - p} bytes left over");
            return r;
        }

        /// <summary>Where RESL's id table starts (its u16 20000) and how many ids it has.</summary>
        internal static (int At, int Count) IdTable(byte[] resl)
        {
            for (int count = 0; 6 + 4L * count <= resl.Length; count++)
            {
                int at = resl.Length - 6 - 4 * count;
                if (BitConverter.ToUInt16(resl, at) == IdBase && BitConverter.ToInt32(resl, at + 2) == count)
                    return (at, count);
            }
            throw new ToolException("RESL doesn't end with an id table");
        }

        private static List<(string Sig, byte[] Data)> Chunks(byte[] d)
        {
            if (d.Length < 12 || Encoding.ASCII.GetString(d, 0, 4) != "KNHC") throw new ToolException("not a chunk archive");
            var r = new List<(string, byte[])>();
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n; i++)
            {
                if (p + 8 > d.Length) throw new ToolException("the archive is cut short");
                string sig = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (size < 0 || p + 8 + size > d.Length) throw new ToolException("the archive is cut short");
                r.Add((sig, d.AsSpan(p + 8, size).ToArray()));
                p += 8 + size;
            }
            if (p != d.Length) throw new ToolException("the archive has bytes after its last chunk");
            return r;
        }

        private static string Level(string game, string name) =>
            XbdLevel.Find(game, name) ?? throw new ToolException($"no level archive '{name}'. Run 'dcotemod model list'.");

        private static (int, int) Key(string text)
        {
            var parts = (text ?? "").Split(':');
            if (parts.Length == 2 && int.TryParse(parts[0], NumberStyles.Integer, CultureInfo.InvariantCulture, out int c)
                && int.TryParse(parts[1], NumberStyles.Integer, CultureInfo.InvariantCulture, out int v) && c >= 0 && v >= 0)
                return (c, v);
            throw new ToolException($"'{text}' is not a body: write its class and variant, such as 50:1 (see 'dcotemod character bodies')");
        }

        private static bool IsKey(string s) { try { Key(s); return true; } catch (ToolException) { return false; } }

        private static string Text((int Class, int Variant) k) => $"{k.Class}:{k.Variant}";
    }
}
