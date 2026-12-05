// DCoTE-mods - a level's collision (the PHYS chunk of Resources\Xbox\<LEVEL>.xbd), as far as it is understood:
//   dcotemod level collision <LEVEL> [--points]   what the chunk holds; --points: every collision vertex, one per
//                                                 line, X,Y,Z in metres (the game's axes, Z up)
// Layout (docs/formats/levels-and-objects.md, "Collision"): a u32 version (1), a float (2.9 in every level), three
// u32 counts (A, the triangle count, the pair count P) and a u32 (B); P pairs of u32; the vertex count V and a u32
// (12, the size of a vertex); V vertices, three floats each, in centimetres; the bounding box, max then min (six
// floats); 0xFFFFFFFF; then the triangles and a tree over them, packed in a way not yet worked out (about 13 bytes
// a triangle, not aligned, no plain index lists). So the Studio can show where collision is (its vertices) but not
// yet change it: moving a vertex would leave the tree's boxes where they were.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Numerics;
using System.Text;

namespace DCoTEMods
{
    internal sealed class Collision
    {
        public int Version;
        public float Unknown;
        public int A, Triangles, B;
        public readonly List<(int, int)> Pairs = new List<(int, int)>();
        public readonly List<Vector3> Vertices = new List<Vector3>();
        public Vector3 Min, Max;
        public int PackedAt, PackedSize;   // the triangles and tree, not yet understood

        public static Collision Read(byte[] phys)
        {
            var c = new Collision();
            int p = 0;
            int I() { int v = BitConverter.ToInt32(phys, p); p += 4; return v; }
            float F() { float v = BitConverter.ToSingle(phys, p); p += 4; return v; }
            c.Version = I();
            c.Unknown = F();
            c.A = I();
            c.Triangles = I();
            int pairs = I();
            c.B = I();
            if (c.Version != 1 || pairs < 0 || pairs > 100000) throw new ToolException("this PHYS chunk is not the kind dcotemod knows");
            for (int i = 0; i < pairs; i++) c.Pairs.Add((I(), I()));
            int nv = I();
            int stride = I();
            if (stride != 12 || nv < 0 || p + nv * 12 + 28 > phys.Length) throw new ToolException("this PHYS chunk is not the kind dcotemod knows");
            for (int i = 0; i < nv; i++) c.Vertices.Add(new Vector3(F(), F(), F()));
            c.Max = new Vector3(F(), F(), F());
            c.Min = new Vector3(F(), F(), F());
            I();   // 0xFFFFFFFF
            c.PackedAt = p;
            c.PackedSize = phys.Length - p;
            return c;
        }

        /// <summary>The PHYS chunk of a level archive (the game's own file: moves don't change it).</summary>
        public static Collision Of(string game, string level)
        {
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            byte[] d = File.ReadAllBytes(file);
            if (d.Length < 12 || Encoding.ASCII.GetString(d, 0, 4) != "KNHC") throw new ToolException(file + " is not a chunk archive");
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n && p + 8 <= d.Length; i++)
            {
                string s = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (s == "PHYS") return Read(d.AsSpan(p + 8, size).ToArray());
                p += 8 + size;
            }
            throw new ToolException($"{level} has no collision (PHYS) chunk");
        }

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            var c = Of(game, level);
            var ic = CultureInfo.InvariantCulture;
            if (opts.Flag("points"))
            {
                var sb = new StringBuilder();
                foreach (var v in c.Vertices)
                    sb.Append(string.Format(ic, "{0:0.###},{1:0.###},{2:0.###}\n", v.X / 100, v.Y / 100, v.Z / 100));
                Console.Write(sb.ToString());
                return 0;
            }
            Console.WriteLine($"{level} collision: {c.Vertices.Count} vertices, {c.Triangles} triangles, {c.Pairs.Count} pairs, A {c.A}, B {c.B}");
            Console.WriteLine(string.Format(ic, "  box {0:0.##},{1:0.##},{2:0.##} to {3:0.##},{4:0.##},{5:0.##} m", c.Min.X / 100, c.Min.Y / 100, c.Min.Z / 100, c.Max.X / 100, c.Max.Y / 100, c.Max.Z / 100));
            Console.WriteLine($"  packed triangles and tree: {c.PackedSize} bytes (not yet understood, so collision can be shown but not changed)");
            return 0;
        }
    }
}
