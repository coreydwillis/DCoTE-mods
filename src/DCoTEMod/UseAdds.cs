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
using DCoTEMods.Packs;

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

        /// <summary>The added use points as mod packs keep them (ModCommands export).</summary>
        public static Dictionary<string, List<UseAdd>> Plain(string game) =>
            Load(game).ToDictionary(kv => kv.Key.ToUpperInvariant(), kv => kv.Value.Select(u => new UseAdd { Name = u.Name, At = new double[] { u.At.X, u.At.Y, u.At.Z }, Script = u.Script }).ToList());

        /// <summary>Writes the list from mod packs' use points (ScriptBuilder.BuildLevels).</summary>
        public static void SaveList(string game, IDictionary<string, IList<UseAdd>> uses) =>
            Save(game, uses.ToDictionary(kv => kv.Key, kv => kv.Value.Select(u => new Added { Name = u.Name, Script = u.Script, At = new Vector3((float)u.At[0], (float)u.At[1], (float)u.At[2]) }).ToList(), StringComparer.OrdinalIgnoreCase));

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

        private static HashSet<string> TableNames(byte[] dobs) => DobsAppend.Names(dobs);

        /// <summary>Where the first use point record (kind 22, with a place and an event 1 script at the top level)
        /// starts in DOBS, or -1.</summary>
        private static int Template(byte[] dobs)
        {
            foreach (var r in DobsAppend.Records(dobs))
            {
                if (r.Kind != 22) continue;
                var props = DobsAppend.Props(dobs, r.At, r.End);
                if (props.Any(p => p.Key == 1 && p.Type == 0) && props.Any(p => p.Key == 0 && p.Type == 5 && p.Size == 20)) return r.At;
            }
            return -1;
        }

        /// <summary>The level's archive d with its added use points in DOBS, or null when it has none (or can't take
        /// them): each a copy of the level's first use point record with the new place and script.</summary>
        public static byte[] Apply(string game, string level, byte[] d)
        {
            if (!Load(game).TryGetValue(level, out var mine) || mine.Count == 0) return null;
            int at = PropMoves.ChunkAt(d, "DOBS");
            if (at < 0) return null;
            byte[] dobs = d.AsSpan(at, BitConverter.ToInt32(d, at - 4)).ToArray();
            int tpl = Template(dobs);
            if (tpl < 0) return null;
            int tplEnd = tpl + 12 + BitConverter.ToInt32(dobs, tpl + 8);
            var objects = new List<DobsAppend.NewObject>();
            foreach (var u in mine)
            {
                var o = new DobsAppend.NewObject { Name = u.Name, Kind = 22 };
                bool placed = false;
                foreach (var (p, ps, key, type) in DobsAppend.Props(dobs, tpl, tplEnd))
                {
                    if (key == 0 && type == 5 && ps == 20 && !placed)
                    {
                        var v = dobs.AsSpan(p, 24).ToArray();
                        BitConverter.GetBytes(u.At.X).CopyTo(v, 12);
                        BitConverter.GetBytes(u.At.Y).CopyTo(v, 16);
                        BitConverter.GetBytes(u.At.Z).CopyTo(v, 20);
                        o.Props.Add(v);
                        placed = true;
                    }
                    else if (key == 1 && type == 0) o.Props.Add(DobsAppend.Text(1, u.Script));
                    else o.Props.Add(dobs.AsSpan(p, 4 + ps).ToArray());
                }
                objects.Add(o);
            }
            return DobsAppend.Append(d, objects);
        }
    }
}
