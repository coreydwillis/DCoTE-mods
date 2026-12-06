// DCoTE-mods - new use points: spots the player can use that the level doesn't have, each running a script.
//   dcotemod level uses <LEVEL> --add X,Y,Z --script PATH [--name NAME]   add one at X,Y,Z (centimetres, Z up) that
//                                                                       runs PATH (as the game's own use points name
//                                                                       their scripts: gamescripts\01_house\...\x.hfs)
//   dcotemod level uses <LEVEL> --set NAME [--at X,Y,Z] [--script PATH]  change an added one
//   dcotemod level uses <LEVEL> --drop NAME | --drop all                 take added ones away again
// They are listed in <game>\mods\.dcotemod-uses.json (level -> [{name, at: [x, y, z], script}]) and written into the
// level's copy in the mods folder with the moves and text edits (PropMoves.Write): each is a name added to DOBS's
// table and a copy of one of the level's own use point records (kind 22) with the new id, place and script. DOBS
// grows; nothing else in the archive points into it. level uses lists them after the game's own, with their name as
// their id.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class UseAdds
    {
        public const string ListFile = ".dcotemod-uses.json";

        public sealed class Added
        {
            public string Name = "", Script = "";
            public Vector3 At;
        }

        private static readonly Regex NameRx = new Regex(@"^[A-Z0-9_]{1,64}$", RegexOptions.Compiled);
        private static readonly Regex ScriptRx = new Regex(@"^(?:game)?scripts\\[A-Za-z0-9_\\ .-]+\.hfs$", RegexOptions.IgnoreCase | RegexOptions.Compiled);

        public static Dictionary<string, List<Added>> Load(string game)
        {
            var r = new Dictionary<string, List<Added>>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var lv in o)
                    {
                        var l = new List<Added>();
                        if (lv.Value is JsonArray a)
                            foreach (var n in a.OfType<JsonObject>())
                            {
                                string name = (string)n["name"] ?? "", script = (string)n["script"] ?? "";
                                if (!NameRx.IsMatch(name) || !ScriptRx.IsMatch(script) || n["at"] is not JsonArray at || at.Count != 3) continue;
                                l.Add(new Added { Name = name, Script = script, At = new Vector3(at[0].GetValue<float>(), at[1].GetValue<float>(), at[2].GetValue<float>()) });
                            }
                        if (l.Count > 0) r[lv.Key] = l;
                    }
            }
            catch (JsonException) { throw new ToolException(f + " is not valid JSON"); }
            return r;
        }

        private static void Save(string game, Dictionary<string, List<Added>> all)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (all.Values.All(l => l.Count == 0)) { if (File.Exists(f)) File.Delete(f); return; }
            var o = new JsonObject();
            foreach (var lv in all.Where(kv => kv.Value.Count > 0).OrderBy(kv => kv.Key))
            {
                var a = new JsonArray();
                foreach (var u in lv.Value)
                    a.Add(new JsonObject { ["name"] = u.Name, ["at"] = new JsonArray(u.At.X, u.At.Y, u.At.Z), ["script"] = u.Script });
                o[lv.Key.ToUpperInvariant()] = a;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
        }

        private static Vector3 Place(string s, string what)
        {
            var p = s.Split(',');
            if (p.Length != 3 || !p.All(v => float.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out _)))
                throw new ToolException(what + " takes X,Y,Z in centimetres, such as 120,340,150");
            return new Vector3(float.Parse(p[0], CultureInfo.InvariantCulture), float.Parse(p[1], CultureInfo.InvariantCulture), float.Parse(p[2], CultureInfo.InvariantCulture));
        }

        private static string Script(string s)
        {
            s = s.Replace('/', '\\').TrimStart('\\');
            if (s.StartsWith("src\\", StringComparison.OrdinalIgnoreCase)) s = s.Substring(4);   // a work-folder path
            if (!ScriptRx.IsMatch(s) || s.Split('\\').Any(p => p == ".." || p == "."))
                throw new ToolException("--script takes a script path as the game names them, such as gamescripts\\01_house\\somewhere\\look.hfs");
            return s;
        }

        /// <summary>level uses LEVEL --add / --set / --drop. Returns true when it was one of those.</summary>
        public static bool Run(Options opts, string game, string level, string file)
        {
            string add = opts.Get("add"), set = opts.Get("set"), drop = opts.Get("drop");
            if (add == null && set == null && drop == null) return false;
            var all = Load(game);
            if (!all.TryGetValue(level, out var mine)) all[level] = mine = new List<Added>();
            if (drop != null)
            {
                int n = drop.Equals("all", StringComparison.OrdinalIgnoreCase) ? mine.RemoveAll(_ => true) : mine.RemoveAll(u => u.Name.Equals(drop, StringComparison.OrdinalIgnoreCase));
                if (n == 0) throw new ToolException($"{level} has no added use point {drop}");
            }
            else if (add != null)
            {
                if (opts.Get("script") is not string sc) throw new ToolException("--add needs --script PATH: the script the use point runs");
                byte[] dobs = PropMoves.Chunk(File.ReadAllBytes(file), "DOBS").ToArray();
                if (Template(dobs) < 0) throw new ToolException($"{level} has no use point of its own to copy, so none can be added to it");
                var names = TableNames(dobs);
                string name = (opts.Get("name") ?? "").ToUpperInvariant();
                if (name == "")
                    for (int k = 1; name == "" || names.Contains(name) || mine.Any(u => u.Name == name); k++) name = "MOD_USE_" + k;
                if (!NameRx.IsMatch(name)) throw new ToolException("--name takes letters, digits and _ (up to 64)");
                if (names.Contains(name) || mine.Any(u => u.Name == name)) throw new ToolException($"{level} already has an object named {name}");
                mine.Add(new Added { Name = name, At = Place(add, "--add"), Script = Script(sc) });
                Console.WriteLine($"Added use point {name}.");
            }
            else
            {
                var u = mine.FirstOrDefault(x => x.Name.Equals(set, StringComparison.OrdinalIgnoreCase))
                        ?? throw new ToolException($"{level} has no added use point {set}");
                if (opts.Get("at") is string at) u.At = Place(at, "--at");
                if (opts.Get("script") is string sc) u.Script = Script(sc);
            }
            Save(game, all);
            PropMoves.Write(game, file);
            Console.WriteLine($"{level}: {mine.Count} use point(s) added.");
            return true;
        }

        private static HashSet<string> TableNames(byte[] dobs)
        {
            var r = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            int n = BitConverter.ToInt32(dobs, 4);
            for (int k = 0; k < n; k++)
            {
                int o = 8 + k * 260, z = Array.IndexOf(dobs, (byte)0, o, 256);
                r.Add(Encoding.Latin1.GetString(dobs, o, z >= 0 ? z - o : 256));
            }
            return r;
        }

        /// <summary>Where the first use point record (kind 22, with a place and an event 1 script at the top level)
        /// starts in DOBS, or -1.</summary>
        private static int Template(byte[] dobs)
        {
            foreach (var (at, kind, end) in Records(dobs))
                if (kind == 22 && Props(dobs, at, end).Any(p => p.Key == 1 && p.Type == 0) && Props(dobs, at, end).Any(p => p.Key == 0 && p.Type == 5 && p.Size == 20))
                    return at;
            return -1;
        }

        private static IEnumerable<(int At, int Kind, int End)> Records(byte[] dobs)
        {
            int names = BitConverter.ToInt32(dobs, 4), q = 8 + names * 260 + 4;
            int count = BitConverter.ToUInt16(dobs, q);
            q += 2;
            for (int i = 0; i < count && q + 14 <= dobs.Length; i++)
            {
                int end = q + 12 + BitConverter.ToInt32(dobs, q + 8);
                if (end > dobs.Length) yield break;
                yield return (q, BitConverter.ToInt32(dobs, q), end);
                q = end;
            }
        }

        private static List<(int At, int Size, int Key, int Type)> Props(byte[] dobs, int rec, int end)
        {
            var r = new List<(int, int, int, int)>();
            int n = BitConverter.ToUInt16(dobs, rec + 12), p = rec + 14;
            for (int i = 0; i < n && p + 12 <= end; i++)
            {
                int ps = BitConverter.ToInt32(dobs, p);
                if (ps < 8 || p + 4 + ps > end) break;
                r.Add((p, ps, BitConverter.ToInt32(dobs, p + 4), BitConverter.ToInt32(dobs, p + 8)));
                p += 4 + ps;
            }
            return r;
        }

        /// <summary>The level's archive d with its added use points in DOBS, or null when it has none (or can't take
        /// them). Run after every same-size edit: DOBS changes size here.</summary>
        public static byte[] Apply(string game, string level, byte[] d)
        {
            if (!Load(game).TryGetValue(level, out var mine) || mine.Count == 0) return null;
            int at = PropMoves.ChunkAt(d, "DOBS");
            if (at < 0) return null;
            int size = BitConverter.ToInt32(d, at - 4);
            byte[] dobs = d.AsSpan(at, size).ToArray();
            int tpl = Template(dobs);
            if (tpl < 0) return null;
            int tplEnd = tpl + 12 + BitConverter.ToInt32(dobs, tpl + 8);
            int names = BitConverter.ToInt32(dobs, 4), table = 8 + names * 260;
            int nextId = 0;
            for (int k = 0; k < names; k++) nextId = Math.Max(nextId, BitConverter.ToInt32(dobs, 8 + k * 260 + 256) + 1);
            var newNames = new List<byte>();
            var newRecs = new List<byte>();
            foreach (var u in mine)
            {
                int id = nextId++;
                var entry = new byte[260];
                Encoding.ASCII.GetBytes(u.Name).CopyTo(entry, 0);
                BitConverter.GetBytes(id).CopyTo(entry, 256);
                newNames.AddRange(entry);
                // the template's properties, with the new place and script
                var body = new List<byte>();
                var props = Props(dobs, tpl, tplEnd);
                bool placed = false;
                foreach (var (p, ps, key, type) in props)
                {
                    if (key == 0 && type == 5 && ps == 20 && !placed)
                    {
                        body.AddRange(dobs.AsSpan(p, 12).ToArray());
                        body.AddRange(BitConverter.GetBytes(u.At.X));
                        body.AddRange(BitConverter.GetBytes(u.At.Y));
                        body.AddRange(BitConverter.GetBytes(u.At.Z));
                        placed = true;
                    }
                    else if (key == 1 && type == 0)
                    {
                        byte[] path = Encoding.ASCII.GetBytes(u.Script);
                        body.AddRange(BitConverter.GetBytes(10 + path.Length));
                        body.AddRange(BitConverter.GetBytes(1));
                        body.AddRange(BitConverter.GetBytes(0));
                        body.AddRange(BitConverter.GetBytes((ushort)path.Length));
                        body.AddRange(path);
                    }
                    else body.AddRange(dobs.AsSpan(p, 4 + ps).ToArray());
                }
                newRecs.AddRange(BitConverter.GetBytes(22));
                newRecs.AddRange(BitConverter.GetBytes(id));
                newRecs.AddRange(BitConverter.GetBytes(2 + body.Count));
                newRecs.AddRange(BitConverter.GetBytes((ushort)props.Count));
                newRecs.AddRange(body);
            }
            // version, count, table + new names, record size, record count, records + new records
            var o = new List<byte>(dobs.Length + newNames.Count + newRecs.Count);
            o.AddRange(dobs.AsSpan(0, 4).ToArray());
            o.AddRange(BitConverter.GetBytes(names + mine.Count));
            o.AddRange(dobs.AsSpan(8, table - 8).ToArray());
            o.AddRange(newNames);
            o.AddRange(BitConverter.GetBytes(BitConverter.ToInt32(dobs, table) + newRecs.Count));
            o.AddRange(BitConverter.GetBytes((ushort)(BitConverter.ToUInt16(dobs, table + 4) + mine.Count)));
            o.AddRange(dobs.AsSpan(table + 6).ToArray());
            o.AddRange(newRecs);
            byte[] grown = o.ToArray();
            var r = new byte[d.Length - size + grown.Length];
            Array.Copy(d, 0, r, 0, at);
            BitConverter.GetBytes(grown.Length).CopyTo(r, at - 4);
            grown.CopyTo(r, at);
            Array.Copy(d, at + size, r, at + grown.Length, d.Length - at - size);
            return r;
        }
    }
}
