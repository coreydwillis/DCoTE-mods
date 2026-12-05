// DCoTE-mods - moving props (the objects of a level's DYNL chunk):
//   dcotemod model move <LEVEL> <n> --by X,Y,Z [--turn DEG]   move prop n by X,Y,Z metres (Z is up) and turn it about
//                                                               its own place, adding to any earlier move
//   dcotemod model move <LEVEL> <n> --reset | --all             put it (or every prop) back
//   dcotemod model moves [--json]                               the props moved so far
//   dcotemod model places <LEVEL>                               where each prop is: n, middle X,Y,Z and size W,D,H in
//                                                               metres (the game's own place, before any move)
// A prop is placed by the matrices of its nodes in DYNL (see docs/formats/levels-and-objects.md): the moved copy of
// the level's .xbd goes to <game>\mods\Resources\Xbox, the same file text edits write, so both are applied together
// (GameText.Apply calls Apply here). The game's own files are not changed. Moves are listed in
// <game>\mods\.dcotemod-moves.json in game units (centimetres) and degrees.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class PropMoves
    {
        private const string ListFile = ".dcotemod-moves.json";
        private const float Metre = 100f;   // game units per metre

        public struct Move { public Vector3 By; public float Turn; }

        public static int Run(Options opts, bool list)
        {
            string game = Game.Locate(opts);
            var moves = Load(game);
            if (list)
            {
                if (opts.Flag("json"))
                {
                    var o = new JsonObject();
                    foreach (var lv in moves)
                    {
                        var m = new JsonObject();
                        foreach (var kv in lv.Value)
                            m[kv.Key.ToString()] = new JsonArray(kv.Value.By.X / Metre, kv.Value.By.Y / Metre, kv.Value.By.Z / Metre, kv.Value.Turn);
                        o[lv.Key] = m;
                    }
                    Console.WriteLine(o.ToJsonString());
                    return 0;
                }
                foreach (var lv in moves)
                    foreach (var kv in lv.Value)
                        Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}\t{1}\t{2:0.###},{3:0.###},{4:0.###}\t{5:0.#}",
                            lv.Key, kv.Key, kv.Value.By.X / Metre, kv.Value.By.Y / Metre, kv.Value.By.Z / Metre, kv.Value.Turn));
                return 0;
            }
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            if (!moves.TryGetValue(level, out var mine)) moves[level] = mine = new Dictionary<int, Move>();
            if (opts.Flag("all")) mine.Clear();
            else
            {
                int id = int.TryParse(opts.Arg(2, "prop number"), out int n) ? n : throw new ToolException("the prop is a number (dcotemod model list " + level + ")");
                var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
                if (!props.Any(o => o.Index == id)) throw new ToolException($"{level} has no prop {id}");
                if (opts.Flag("reset")) mine.Remove(id);
                else
                {
                    mine.TryGetValue(id, out var m);
                    if (opts.Get("by") is string by)
                    {
                        var p = by.Split(',');
                        if (p.Length != 3 || !p.All(v => float.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out _)))
                            throw new ToolException("--by takes X,Y,Z in metres, such as 0,0,1.5");
                        m.By += new Vector3(F(p[0]), F(p[1]), F(p[2])) * Metre;
                    }
                    if (opts.Get("turn") is string t)
                        m.Turn = ((m.Turn + F(t)) % 360 + 360) % 360;
                    if (m.By == Vector3.Zero && m.Turn == 0) mine.Remove(id); else mine[id] = m;
                }
            }
            if (mine.Count == 0) moves.Remove(level);
            Save(game, moves);
            Write(game, file);
            Console.WriteLine(moves.ContainsKey(level) ? $"{level}: {moves[level].Count} prop(s) moved." : $"{level}: no props moved.");
            if (!Game.HasModsHook(game))
                Console.WriteLine("Note: neither the HD Patch nor DCoTEHook is installed, so the game won't read the mods folder yet.");
            return 0;
        }

        /// <summary>dcotemod model places LEVEL: each prop's number, middle and size in metres, as the game places it.</summary>
        public static int Places(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
            foreach (var o in props)
            {
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                var pts = o.Shapes.Select(sh => Vector3.Transform(new Vector3(sh.Center[0], sh.Center[1], sh.Center[2]), o.NodeFor(sh)?.World ?? root.World)).ToList();
                var mid = Pivot(o, root);
                var size = pts.Count > 1 ? pts.Aggregate(Vector3.Max) - pts.Aggregate(Vector3.Min) : Vector3.Zero;
                Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}	{1:0.###},{2:0.###},{3:0.###}	{4:0.##},{5:0.##},{6:0.##}	{7}",
                    o.Index, mid.X / Metre, mid.Y / Metre, mid.Z / Metre, size.X / Metre, size.Y / Metre, size.Z / Metre, o.Shapes.Count));
            }
            return 0;
        }

        private static float F(string s) => float.Parse(s, NumberStyles.Float, CultureInfo.InvariantCulture);

        /// <summary>Writes the level's copy in the mods folder from the game's own: text edits, then moves; or removes
        /// it when it has neither.</summary>
        public static void Write(string game, string file)
        {
            byte[] data = File.ReadAllBytes(file);
            byte[] changed = GameText.Rewritten(game, file, data);
            changed = Apply(game, file, changed ?? data) ?? changed;
            string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, file));
            if (changed == null) { if (File.Exists(mod)) File.Delete(mod); return; }
            Directory.CreateDirectory(Path.GetDirectoryName(mod));
            File.WriteAllBytes(mod, changed);
        }

        /// <summary>The archive with its moved props placed, or null when none of its props is moved. The matrices
        /// come from the game's own file, so applying twice gives the same result.</summary>
        public static byte[] Apply(string game, string file, byte[] data)
        {
            string level = Path.GetFileNameWithoutExtension(file).ToUpperInvariant();
            if (!Load(game).TryGetValue(level, out var mine) || mine.Count == 0) return null;
            var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
            byte[] d = (byte[])data.Clone();
            int at = ChunkAt(d, "DYNL");
            if (at < 0) return null;
            foreach (var o in props)
            {
                if (!mine.TryGetValue(o.Index, out var m)) continue;
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                var pivot = Pivot(o, root);
                // row vectors: about the pivot (Z up), then along By
                var t = Matrix4x4.CreateTranslation(-pivot) * Matrix4x4.CreateRotationZ(m.Turn * MathF.PI / 180f)
                        * Matrix4x4.CreateTranslation(pivot + m.By);
                foreach (var n in o.Nodes)
                {
                    if (n.LocalAt < 0) continue;
                    if (n.Parent < 0) Put(d, at + n.LocalAt, n.Local * t);
                    Put(d, at + n.LocalAt + 64, n.World * t);
                }
            }
            return d;
        }

        /// <summary>Where a prop turns about: the middle of its parts (each shape's centre, placed by its node), as
        /// a prop's root node is often at the level's origin.</summary>
        private static Vector3 Pivot(XbdObject o, XbdNode root)
        {
            var pts = o.Shapes.Select(s => Vector3.Transform(new Vector3(s.Center[0], s.Center[1], s.Center[2]), o.NodeFor(s)?.World ?? root.World)).ToList();
            if (pts.Count == 0) return root.World.Translation;
            var min = pts.Aggregate(Vector3.Min);
            var max = pts.Aggregate(Vector3.Max);
            return (min + max) / 2;
        }

        private static void Put(byte[] d, int o, Matrix4x4 m)
        {
            float[] v = { m.M11, m.M12, m.M13, m.M14, m.M21, m.M22, m.M23, m.M24, m.M31, m.M32, m.M33, m.M34, m.M41, m.M42, m.M43, m.M44 };
            for (int k = 0; k < 16; k++) BitConverter.GetBytes(v[k]).CopyTo(d, o + 4 * k);
        }

        // The chunk archive: "KNHC", u32, u32 count, then per chunk its signature (stored reversed), u32 size, data.
        private static int ChunkAt(byte[] d, string sig)
        {
            if (d.Length < 12 || Encoding.ASCII.GetString(d, 0, 4) != "KNHC") return -1;
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n && p + 8 <= d.Length; i++)
            {
                string s = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (s == sig) return p + 8;
                p += 8 + size;
            }
            return -1;
        }

        private static ReadOnlySpan<byte> Chunk(byte[] d, string sig)
        {
            int at = ChunkAt(d, sig);
            if (at < 0) throw new ToolException("the level has no " + sig + " chunk");
            return d.AsSpan(at, BitConverter.ToInt32(d, at - 4));
        }

        // ---- the list -------------------------------------------------------------------------------------------

        public static Dictionary<string, Dictionary<int, Move>> Load(string game)
        {
            var r = new Dictionary<string, Dictionary<int, Move>>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var lv in o)
                    {
                        var m = new Dictionary<int, Move>();
                        if (lv.Value is JsonObject props)
                            foreach (var kv in props)
                                if (int.TryParse(kv.Key, out int id) && kv.Value is JsonArray a && a.Count >= 4)
                                    m[id] = new Move { By = new Vector3(a[0].GetValue<float>(), a[1].GetValue<float>(), a[2].GetValue<float>()), Turn = a[3].GetValue<float>() };
                        r[lv.Key] = m;
                    }
            }
            catch (JsonException) { throw new ToolException(f + " is not valid JSON"); }
            return r;
        }

        private static void Save(string game, Dictionary<string, Dictionary<int, Move>> moves)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (moves.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            var o = new JsonObject();
            foreach (var lv in moves.OrderBy(k => k.Key))
            {
                var m = new JsonObject();
                foreach (var kv in lv.Value.OrderBy(k => k.Key))
                    m[kv.Key.ToString()] = new JsonArray(kv.Value.By.X, kv.Value.By.Y, kv.Value.By.Z, kv.Value.Turn);
                o[lv.Key] = m;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
        }
    }
}
