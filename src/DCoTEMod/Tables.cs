// DCoTE-mods - tuning tables (IO tables): the curves the game reads a number through, such as how much damage a fall
// does at a speed, how far the gun kicks, how stamina slows aiming, how fast bleeding drains health.
//   dcotemod table list [--all] [--json]          the tables in common.xbd: number, name, size, input and output range
//   dcotemod table get <table> [--csv|--json]      its values (input, output), with your change
//   dcotemod table set <table> [--scale K] [--add A] [--points X:Y,X:Y,...] [--work W]
//                                                  change it: multiply and shift its outputs, or replace it with your own
//                                                  curve through the points (straight lines between them)
//   dcotemod table reset <table> | --all           put the game's table back
// <table> is its number in `table list` or its name (Player/PlayerImpactDamage).
// Format (docs/formats/io-tables.md): u32 count n, float input low, float input high, then n floats: output i is the
// value at input low + (high - low) * i / (n - 1). common.xbd's RESC chunk holds 148 of them back to back after a u32
// count; the loose files in <game>\IoTables are byte for byte copies of some, which gives them their names.
// Changes are kept as what you asked for (scale, add, points) in <game>\mods\.dcotemod-tables.json, never the game's
// numbers, and written into the copy of common.xbd in the mods folder with the text edits (GameText), at the same size.
// A named table also gets a loose copy in mods\IoTables, in case the game reads the loose file.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace DCoTEMods
{
    internal static class Tables
    {
        public const string ListFile = ".dcotemod-tables.json";
        private const string WorkFile = "tables.json";
        private const string Archive = "common.xbd";

        public sealed class Table
        {
            public int Index, At, Count;   // At: where its header starts in the archive
            public float Low, High;
            public float[] Values;
            public List<string> Names = new List<string>();
            public string Name => Names.Count > 0 ? Names[0] : "";
            public float Input(int i) => Count < 2 ? Low : Low + (High - Low) * i / (Count - 1);
        }

        public sealed class Change
        {
            public double Scale = 1, Add;
            public List<(double X, double Y)> Points;   // null: the game's curve
            public string Name = "";
            public int Count;
            public bool Empty => Points == null && Scale == 1 && Add == 0;
        }

        // ---- reading ---------------------------------------------------------------------------------------------

        /// <summary>Where the run of tables starts in the archive (its u32 count), or -1: the longest run in RESC of a
        /// count followed by that many well formed tables.</summary>
        public static int Find(byte[] d)
        {
            int at = PropMoves.ChunkAt(d, "RESC");
            if (at < 0) return -1;
            int end = at + BitConverter.ToInt32(d, at - 4);
            int best = -1, bestLen = 0;
            for (int x = at; x + 16 <= end; x++)
            {
                int c = BitConverter.ToInt32(d, x);
                if (c < 8 || c > 10000) continue;
                int n = BitConverter.ToInt32(d, x + 4);
                if (n < 1 || n > 4096 || !(BitConverter.ToSingle(d, x + 8) < BitConverter.ToSingle(d, x + 12))) continue;
                int e = Walk(d, x + 4, c, end);
                if (e > 0 && e - x > bestLen) { best = x; bestLen = e - x; x = e - 1; }
            }
            return best;
        }

        private static int Walk(byte[] d, int p, int c, int end)
        {
            for (int i = 0; i < c; i++)
            {
                if (p + 12 > end) return -1;
                int n = BitConverter.ToInt32(d, p);
                float lo = BitConverter.ToSingle(d, p + 4), hi = BitConverter.ToSingle(d, p + 8);
                if (n < 1 || n > 4096 || !(lo < hi) || Math.Abs(hi) > 1e7f || p + 12 + 4L * n > end) return -1;
                p += 12 + 4 * n;
            }
            return p;
        }

        public static List<Table> Read(byte[] d)
        {
            var r = new List<Table>();
            int x = Find(d);
            if (x < 0) return r;
            int c = BitConverter.ToInt32(d, x), p = x + 4;
            for (int i = 0; i < c; i++)
            {
                var t = new Table { Index = i, At = p, Count = BitConverter.ToInt32(d, p), Low = BitConverter.ToSingle(d, p + 4), High = BitConverter.ToSingle(d, p + 8) };
                t.Values = new float[t.Count];
                for (int k = 0; k < t.Count; k++) t.Values[k] = BitConverter.ToSingle(d, p + 12 + 4 * k);
                r.Add(t);
                p += 12 + 4 * t.Count;
            }
            return r;
        }

        /// <summary>Names of common.xbd's tables (number, size, input range): the loose file in the game's IoTables
        /// with the same bytes. Two tables with the same bytes get both names. Found on the GOG release.</summary>
        private static readonly (int Index, int Count, float Low, float High, string[] Names)[] Known =
        {
            (4, 1024, 0f, 1f, new[] { "Camera/CannonShake" }),
            (5, 1024, 0f, 10f, new[] { "Turrets/depression", "Turrets/elevation" }),
            (6, 1024, 0f, 10f, new[] { "Turrets/depression", "Turrets/elevation" }),
            (8, 1024, 0f, 10f, new[] { "Turrets/rotation" }),
            (9, 1024, 0f, 30f, new[] { "Environment/ShiverMagnitude" }),
            (10, 1024, 0f, 1f, new[] { "Environment/ShiverPitch", "Player/WaverPitch", "Player/WaverYaw" }),
            (11, 1024, 0f, 3f, new[] { "GammaChange" }),
            (12, 1024, 0f, 255f, new[] { "GammaRampDark" }),
            (13, 1024, 0f, 255f, new[] { "GammaRampLight" }),
            (14, 1024, 0f, 255f, new[] { "GammaRampNormal" }),
            (26, 1024, 0f, 32768f, new[] { "Interface/InterfaceLeftStick" }),
            (38, 1024, 0f, 12f, new[] { "Player/ArmWaverPitchAim" }),
            (39, 256, 0f, 8f, new[] { "Player/ArmWaverPitchFiring" }),
            (40, 1024, 0f, 12.357f, new[] { "Player/ArmWaverYawAim" }),
            (41, 256, 0f, 9f, new[] { "Player/ArmWaverYawFiring" }),
            (44, 24, 700f, 1000f, new[] { "Player/PlayerImpactDamage" }),
            (45, 64, 0f, 32768f, new[] { "Player/StickLeftRight" }),
            (46, 24, 0f, 32768f, new[] { "Player/StickStrafe" }),
            (47, 64, 0f, 32768f, new[] { "Player/StickUpDown" }),
            (58, 24, 0f, 255f, new[] { "Weapons/AimingSensitivity" }),
            (59, 1024, 0f, 1f, new[] { "Weapons/Recoil" }),
        };

        /// <summary>The game's tables, named from the list above and the loose copies in IoTables (the shortest path
        /// first; a copy under IoTables\IoTables or iofiles adds no name a table already has by its last part).</summary>
        public static List<Table> Load(string game)
        {
            string file = Path.Combine(game, "Resources", "Xbox", Archive);
            if (!File.Exists(file)) throw new ToolException("no " + Archive + " in " + Path.Combine(game, "Resources", "Xbox"));
            byte[] d = File.ReadAllBytes(file);
            var tables = Read(d);
            if (tables.Count == 0) throw new ToolException(Archive + " has no tuning tables where they were expected");
            foreach (var k in Known)
                if (k.Index < tables.Count && tables[k.Index].Count == k.Count && Math.Abs(tables[k.Index].Low - k.Low) < 1e-3f && Math.Abs(tables[k.Index].High - k.High) < 1e-3f)
                    tables[k.Index].Names.AddRange(k.Names);
            string loose = Path.Combine(game, "IoTables");
            if (Directory.Exists(loose))
            {
                var byBytes = new Dictionary<string, List<Table>>();
                foreach (var t in tables)
                {
                    string k = Convert.ToBase64String(d, t.At, 12 + 4 * t.Count);
                    if (!byBytes.TryGetValue(k, out var l)) byBytes[k] = l = new List<Table>();
                    l.Add(t);
                }
                foreach (string f in Directory.GetFiles(loose, "*.iot", SearchOption.AllDirectories)
                             .OrderBy(f => f.Count(ch => ch == '\\' || ch == '/')).ThenBy(f => f, StringComparer.OrdinalIgnoreCase))
                {
                    string k = Convert.ToBase64String(File.ReadAllBytes(f));
                    if (!byBytes.TryGetValue(k, out var l)) continue;
                    string name = Path.ChangeExtension(Path.GetRelativePath(loose, f), null).Replace('\\', '/');
                    string leaf = name.Split('/').Last();
                    foreach (var t in l)
                        if (!t.Names.Any(x => x.Equals(name, StringComparison.OrdinalIgnoreCase) || x.Split('/').Last().Equals(leaf, StringComparison.OrdinalIgnoreCase)))
                            t.Names.Add(name);
                }
            }
            return tables;
        }

        private static Table Pick(List<Table> tables, string id)
        {
            if (int.TryParse(id, out int i))
                return tables.FirstOrDefault(t => t.Index == i) ?? throw new ToolException($"no table {i} (there are {tables.Count}, from 0)");
            string n = id.Replace('\\', '/');
            if (n.EndsWith(".iot", StringComparison.OrdinalIgnoreCase)) n = n.Substring(0, n.Length - 4);
            var m = tables.Where(t => t.Names.Any(x => x.Equals(n, StringComparison.OrdinalIgnoreCase))).ToList();
            if (m.Count == 0) m = tables.Where(t => t.Names.Any(x => x.Split('/').Last().Equals(n, StringComparison.OrdinalIgnoreCase))).ToList();
            if (m.Count == 1) return m[0];
            if (m.Count > 1) throw new ToolException($"{id} names tables {string.Join(", ", m.Select(t => t.Index))}: give the number");
            throw new ToolException($"no table named {id} (dcotemod table list)");
        }

        // ---- changes ---------------------------------------------------------------------------------------------

        public static Dictionary<int, Change> Changes(string game)
        {
            var r = new Dictionary<int, Change>();
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var kv in o)
                    {
                        if (!int.TryParse(kv.Key, out int i) || kv.Value is not JsonObject c) continue;
                        var ch = new Change
                        {
                            Scale = (double?)c["scale"] ?? 1,
                            Add = (double?)c["add"] ?? 0,
                            Name = (string)c["name"] ?? "",
                            Count = (int?)c["count"] ?? 0,
                        };
                        if (c["points"] is JsonArray pa)
                            ch.Points = pa.OfType<JsonArray>().Where(a => a.Count == 2).Select(a => ((double)a[0], (double)a[1])).ToList();
                        if (!ch.Empty) r[i] = ch;
                    }
            }
            catch (Exception e) when (e is JsonException || e is InvalidOperationException || e is FormatException)
            {
                throw new ToolException(f + " is not valid: " + e.Message);
            }
            return r;
        }

        private static void Save(string game, Dictionary<int, Change> all, string work)
        {
            var o = new JsonObject();
            foreach (var kv in all.Where(k => !k.Value.Empty).OrderBy(k => k.Key))
            {
                var c = new JsonObject { ["name"] = kv.Value.Name, ["count"] = kv.Value.Count };
                if (kv.Value.Scale != 1) c["scale"] = kv.Value.Scale;
                if (kv.Value.Add != 0) c["add"] = kv.Value.Add;
                if (kv.Value.Points != null) c["points"] = new JsonArray(kv.Value.Points.Select(p => (JsonNode)new JsonArray(p.X, p.Y)).ToArray());
                o[kv.Key.ToString()] = c;
            }
            string json = o.ToJsonString(new JsonSerializerOptions { WriteIndented = true });
            foreach (string f in new[] { Path.Combine(Game.ModsDir(game), ListFile), work == null ? null : Path.Combine(work, WorkFile) })
            {
                if (f == null) continue;
                if (o.Count == 0) { if (File.Exists(f)) File.Delete(f); }
                else { Directory.CreateDirectory(Path.GetDirectoryName(f)); File.WriteAllText(f, json); }
            }
        }

        /// <summary>A pack's change as this list keeps it, and back.</summary>
        public static Change FromPack(DCoTEMods.Packs.TableChange t) => new Change
        {
            Name = t.Name ?? "", Count = t.Count, Scale = t.Scale, Add = t.Add,
            Points = t.Points?.Select(a => (a[0], a[1])).OrderBy(a => a.Item1).ToList(),
        };

        public static List<DCoTEMods.Packs.TableChange> Plain(string game) =>
            Changes(game).OrderBy(kv => kv.Key).Select(kv => new DCoTEMods.Packs.TableChange
            {
                Index = kv.Key, Count = kv.Value.Count, Name = kv.Value.Name, Scale = kv.Value.Scale, Add = kv.Value.Add,
                Points = kv.Value.Points?.Select(q => new[] { q.X, q.Y }).ToList(),
            }).ToList();

        /// <summary>Writes the list from mod packs' changes (ScriptBuilder.BuildLevels).</summary>
        public static void SaveList(string game, IDictionary<int, Change> changes) => Save(game, new Dictionary<int, Change>(changes), null);

        /// <summary>A table's values with a change: your curve through the points (or the game's), then scale and add.</summary>
        public static float[] Changed(Table t, Change c)
        {
            var v = new float[t.Count];
            for (int i = 0; i < t.Count; i++)
            {
                double y = c.Points != null ? Curve(c.Points, t.Input(i)) : t.Values[i];
                v[i] = (float)(y * c.Scale + c.Add);
            }
            return v;
        }

        private static double Curve(List<(double X, double Y)> pts, double x)
        {
            if (x <= pts[0].X) return pts[0].Y;
            for (int k = 1; k < pts.Count; k++)
                if (x <= pts[k].X)
                {
                    var (x0, y0) = pts[k - 1];
                    var (x1, y1) = pts[k];
                    return x1 == x0 ? y1 : y0 + (y1 - y0) * (x - x0) / (x1 - x0);
                }
            return pts[^1].Y;
        }

        /// <summary>common.xbd with the changed tables written in place, or null when it has none (or isn't common.xbd).</summary>
        public static byte[] Apply(string game, string file, byte[] data)
        {
            if (!Path.GetFileName(file).Equals(Archive, StringComparison.OrdinalIgnoreCase)) return null;
            var changes = Changes(game);
            if (changes.Count == 0) return null;
            byte[] orig = File.ReadAllBytes(file);   // the game's own: the tables are read from it, so applying twice is the same
            var tables = Read(orig);
            byte[] d = null;
            foreach (var kv in changes)
            {
                var t = tables.FirstOrDefault(x => x.Index == kv.Key);
                if (t == null || (kv.Value.Count != 0 && kv.Value.Count != t.Count)) continue;   // not this game's table
                d ??= (byte[])data.Clone();
                var v = Changed(t, kv.Value);
                for (int i = 0; i < v.Length; i++) BitConverter.GetBytes(v[i]).CopyTo(d, t.At + 12 + 4 * i);
            }
            return d;
        }

        /// <summary>Writes common.xbd's copy (through the text edits' writer, which applies the tables too) and the loose
        /// copies of named changed tables; removes loose copies of tables no longer changed.</summary>
        public static void Write(string game)
        {
            GameText.WriteAll(game);
            var tables = Load(game);
            var changes = Changes(game);
            string looseDir = Path.Combine(Game.ModsDir(game), "IoTables");
            foreach (var t in tables)
                foreach (string name in t.Names)
                {
                    string f = Path.Combine(looseDir, name.Replace('/', '\\') + ".iot");
                    if (changes.TryGetValue(t.Index, out var c) && (c.Count == 0 || c.Count == t.Count))
                    {
                        var v = Changed(t, c);
                        var b = new byte[12 + 4 * v.Length];
                        BitConverter.GetBytes(t.Count).CopyTo(b, 0);
                        BitConverter.GetBytes(t.Low).CopyTo(b, 4);
                        BitConverter.GetBytes(t.High).CopyTo(b, 8);
                        for (int i = 0; i < v.Length; i++) BitConverter.GetBytes(v[i]).CopyTo(b, 12 + 4 * i);
                        Directory.CreateDirectory(Path.GetDirectoryName(f));
                        File.WriteAllBytes(f, b);
                    }
                    else if (File.Exists(f)) File.Delete(f);
                }
            if (Directory.Exists(looseDir))
                foreach (string dir in Directory.GetDirectories(looseDir, "*", SearchOption.AllDirectories).OrderByDescending(x => x.Length).Append(looseDir))
                    if (!Directory.EnumerateFileSystemEntries(dir).Any()) Directory.Delete(dir);
        }

        /// <summary>The loose copies Write makes (relative to the mods folder), for GameState.</summary>
        public static IEnumerable<string> LooseFiles(string game)
        {
            string looseDir = Path.Combine(Game.ModsDir(game), "IoTables");
            if (!Directory.Exists(looseDir) || !File.Exists(Path.Combine(Game.ModsDir(game), ListFile))) yield break;
            foreach (string f in Directory.GetFiles(looseDir, "*.iot", SearchOption.AllDirectories))
                yield return Path.GetRelativePath(Game.ModsDir(game), f);
        }

        // ---- commands ---------------------------------------------------------------------------------------------

        private static string F(double v) => v.ToString("0.######", CultureInfo.InvariantCulture);

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "list";
            var tables = Load(game);
            var changes = Changes(game);
            switch (sub)
            {
                case "list":
                {
                    var rows = tables.Where(t => opts.Flag("all") || t.Names.Count > 0 || changes.ContainsKey(t.Index)).ToList();
                    if (opts.Flag("json"))
                    {
                        var a = new JsonArray();
                        foreach (var t in rows)
                            a.Add(new JsonObject
                            {
                                ["index"] = t.Index, ["name"] = t.Name, ["names"] = new JsonArray(t.Names.Select(n => (JsonNode)n).ToArray()),
                                ["count"] = t.Count, ["low"] = t.Low, ["high"] = t.High,
                                ["min"] = t.Values.Min(), ["max"] = t.Values.Max(), ["changed"] = changes.ContainsKey(t.Index),
                            });
                        Console.WriteLine(a.ToJsonString());
                        return 0;
                    }
                    foreach (var t in rows)
                    {
                        var v = changes.TryGetValue(t.Index, out var c) ? Changed(t, c) : t.Values;
                        Console.WriteLine($"{t.Index}\t{(c != null ? "*" : "")}{(t.Name == "" ? "(no name)" : string.Join(" or ", t.Names))}\t{t.Count} values\tin {F(t.Low)}..{F(t.High)}\tout {F(v.Min())}..{F(v.Max())}");
                    }
                    if (!opts.Flag("all")) Console.WriteLine($"({rows.Count} of {tables.Count} have a name; --all lists every one)");
                    return 0;
                }
                case "get":
                {
                    var t = Pick(tables, opts.Arg(1, "table"));
                    var v = changes.TryGetValue(t.Index, out var c) ? Changed(t, c) : t.Values;
                    if (opts.Flag("json"))
                    {
                        var o = new JsonObject
                        {
                            ["index"] = t.Index, ["name"] = t.Name, ["names"] = new JsonArray(t.Names.Select(n => (JsonNode)n).ToArray()),
                            ["count"] = t.Count, ["low"] = t.Low, ["high"] = t.High,
                            ["values"] = new JsonArray(v.Select(x => (JsonNode)x).ToArray()),
                            ["game"] = new JsonArray(t.Values.Select(x => (JsonNode)x).ToArray()),
                            ["changed"] = c != null, ["scale"] = c?.Scale ?? 1, ["add"] = c?.Add ?? 0,
                            ["points"] = c?.Points == null ? null : new JsonArray(c.Points.Select(q => (JsonNode)new JsonArray(q.X, q.Y)).ToArray()),
                        };
                        Console.WriteLine(o.ToJsonString());
                        return 0;
                    }
                    if (!opts.Flag("csv")) Console.WriteLine($"# {t.Index} {t.Name}: {t.Count} values, input {F(t.Low)} to {F(t.High)}{(c != null ? " (changed)" : "")}");
                    for (int i = 0; i < t.Count; i++)
                        Console.WriteLine(opts.Flag("csv") ? $"{F(t.Input(i))},{F(v[i])}" : $"{F(t.Input(i))}\t{F(v[i])}{(c != null ? "\t(game " + F(t.Values[i]) + ")" : "")}");
                    return 0;
                }
                case "set":
                {
                    var t = Pick(tables, opts.Arg(1, "table"));
                    var c = changes.TryGetValue(t.Index, out var old) ? old : new Change();
                    c.Name = t.Name;
                    c.Count = t.Count;
                    bool any = false;
                    if (opts.Get("scale") is string s) { c.Scale = Num(s, "--scale"); any = true; }
                    if (opts.Get("add") is string a) { c.Add = Num(a, "--add"); any = true; }
                    if (opts.Get("points") is string p)
                    {
                        if (p.Equals("game", StringComparison.OrdinalIgnoreCase)) c.Points = null;
                        else
                        {
                            c.Points = p.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).Select(xy =>
                            {
                                var q = xy.Split(':');
                                if (q.Length != 2) throw new ToolException("--points takes X:Y pairs, such as 700:0,1000:0.5");
                                return (Num(q[0], "--points"), Num(q[1], "--points"));
                            }).OrderBy(q => q.Item1).ToList();
                            if (c.Points.Count == 0) throw new ToolException("--points needs at least one X:Y");
                        }
                        any = true;
                    }
                    if (!any) throw new ToolException("table set needs --scale K, --add A or --points X:Y,... (or --points game for the game's curve)");
                    changes[t.Index] = c;
                    Save(game, changes, opts.Get("work"));
                    Write(game);
                    var v = Changed(t, c);
                    Console.WriteLine($"Changed table {t.Index} {t.Name}: out {F(v.Min())}..{F(v.Max())} (the game's {F(t.Values.Min())}..{F(t.Values.Max())}).");
                    return 0;
                }
                case "reset":
                {
                    if (opts.Flag("all")) changes.Clear();
                    else
                    {
                        var t = Pick(tables, opts.Arg(1, "table"));
                        if (!changes.Remove(t.Index)) throw new ToolException($"table {t.Index} is not changed");
                    }
                    Save(game, changes, opts.Get("work"));
                    Write(game);
                    Console.WriteLine($"{changes.Count} table(s) changed.");
                    return 0;
                }
                default:
                    throw new ToolException("table takes list, get, set or reset");
            }
        }

        private static double Num(string s, string what) =>
            double.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out double v) && double.IsFinite(v)
                ? v : throw new ToolException(what + " takes a number, such as 0.5");
    }
}
