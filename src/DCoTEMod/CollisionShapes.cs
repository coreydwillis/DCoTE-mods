// DCoTE-mods - collision shapes you add to a level: boxes, cylinders, ramps and flat panels, kept in the mods folder
// as a list (.dcotemod-collision\<LEVEL>.shapes) and added to the level's collision whenever its copy is written,
// on top of the game's collision, your imported OBJ or a mod pack's change. Each is a place, a size and a turn, so
// the Studio can move and resize it and the triangles are made again.
//   dcotemod level collision <LEVEL> --shapes                      the list, one per line
//   dcotemod level collision <LEVEL> --shape-add KIND,X,Y,Z,SX,SY,SZ[,YAW[,SURFACE]]
//                                                                  a new shape (centimetres, Z up; YAW in degrees about Z)
//   dcotemod level collision <LEVEL> --shape-set N,KIND,X,Y,Z,SX,SY,SZ[,YAW[,SURFACE]]
//   dcotemod level collision <LEVEL> --shape-remove N|all
// KIND: box, cylinder (upright, 16 sides), ramp (rising along its +X side), panel (a flat square, both sides), or
// cut: a box that takes the game's collision out where it is (a doorway in a wall), keeping the parts around it.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal sealed class CollisionShape
    {
        public static readonly string[] Kinds = { "box", "cylinder", "ramp", "panel", "cut" };
        public string Kind = "box";
        public Vector3 Pos;                      // the middle of its bottom, centimetres, Z up
        public Vector3 Size = new Vector3(100);  // centimetres
        public float Yaw;                        // degrees about Z
        public int Surface = -1;                 // -1: the level's most common surface

        public static CollisionShape Parse(string text)
        {
            var ic = CultureInfo.InvariantCulture;
            var p = text.Split(',').Select(s => s.Trim()).ToArray();
            if (p.Length < 7) throw new ToolException("a shape is KIND,X,Y,Z,SX,SY,SZ[,YAW[,SURFACE]]");
            if (!Kinds.Contains(p[0].ToLowerInvariant())) throw new ToolException("a shape is one of: " + string.Join(", ", Kinds));
            float F(int i) => float.TryParse(p[i], NumberStyles.Float, ic, out float f) && float.IsFinite(f) ? f : throw new ToolException("not a number: " + p[i]);
            var s = new CollisionShape
            {
                Kind = p[0].ToLowerInvariant(),
                Pos = new Vector3(F(1), F(2), F(3)),
                Size = new Vector3(Math.Max(F(4), 1), Math.Max(F(5), 1), Math.Max(F(6), 1)),
                Yaw = p.Length > 7 ? F(7) : 0,
                Surface = p.Length > 8 ? (int)F(8) : -1,
            };
            return s;
        }

        public override string ToString() => string.Format(CultureInfo.InvariantCulture, "{0},{1:0.##},{2:0.##},{3:0.##},{4:0.##},{5:0.##},{6:0.##},{7:0.##},{8}",
            Kind, Pos.X, Pos.Y, Pos.Z, Size.X, Size.Y, Size.Z, Yaw, Surface);

        /// <summary>Its triangles: three corners each (centimetres), wound so they face outward.</summary>
        public List<Vector3[]> Triangles()
        {
            var r = new List<Vector3[]>();
            float hx = Size.X / 2, hy = Size.Y / 2, h = Size.Z;
            var turn = Matrix4x4.CreateRotationZ(Yaw * MathF.PI / 180);
            Vector3 P(float x, float y, float z) => Vector3.Transform(new Vector3(x, y, z), turn) + Pos;
            void Quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d) { r.Add(new[] { a, b, c }); r.Add(new[] { a, c, d }); }
            switch (Kind)
            {
                case "cut":
                    break;   // no triangles of its own: Collision.Cut opens the game's
                case "box":
                {
                    Vector3 b0 = P(-hx, -hy, 0), b1 = P(hx, -hy, 0), b2 = P(hx, hy, 0), b3 = P(-hx, hy, 0);
                    Vector3 t0 = P(-hx, -hy, h), t1 = P(hx, -hy, h), t2 = P(hx, hy, h), t3 = P(-hx, hy, h);
                    Quad(t0, t1, t2, t3);   // top, up
                    Quad(b0, b3, b2, b1);   // bottom, down
                    Quad(b0, b1, t1, t0); Quad(b1, b2, t2, t1); Quad(b2, b3, t3, t2); Quad(b3, b0, t0, t3);
                    break;
                }
                case "ramp":   // low at -X, high at +X
                {
                    Vector3 b0 = P(-hx, -hy, 0), b1 = P(hx, -hy, 0), b2 = P(hx, hy, 0), b3 = P(-hx, hy, 0);
                    Vector3 t1 = P(hx, -hy, h), t2 = P(hx, hy, h);
                    Quad(b0, t1, t2, b3);   // the slope
                    Quad(b0, b3, b2, b1);   // bottom
                    Quad(b1, b2, t2, t1);   // the high end
                    r.Add(new[] { b0, b1, t1 }); r.Add(new[] { b2, b3, t2 });   // the sides
                    break;
                }
                case "cylinder":
                {
                    const int n = 16;
                    var top = P(0, 0, h);
                    var bottom = P(0, 0, 0);
                    for (int i = 0; i < n; i++)
                    {
                        float a0 = 2 * MathF.PI * i / n, a1 = 2 * MathF.PI * (i + 1) / n;
                        Vector3 p0 = P(hx * MathF.Cos(a0), hy * MathF.Sin(a0), 0), p1 = P(hx * MathF.Cos(a1), hy * MathF.Sin(a1), 0);
                        Vector3 q0 = P(hx * MathF.Cos(a0), hy * MathF.Sin(a0), h), q1 = P(hx * MathF.Cos(a1), hy * MathF.Sin(a1), h);
                        Quad(p0, p1, q1, q0);
                        r.Add(new[] { top, q0, q1 });
                        r.Add(new[] { bottom, p1, p0 });
                    }
                    break;
                }
                default:   // panel: a flat square at its height, both sides
                {
                    Vector3 a = P(-hx, -hy, h), b = P(hx, -hy, h), c = P(hx, hy, h), d = P(-hx, hy, h);
                    Quad(a, b, c, d);
                    Quad(a, d, c, b);
                    break;
                }
            }
            return r;
        }
    }

    internal static class CollisionShapes
    {
        public static string File_(string game, string level) => Path.Combine(Game.ModsDir(game), ".dcotemod-collision", level.ToUpperInvariant() + ".shapes");

        public static List<CollisionShape> Load(string game, string level)
        {
            string f = File_(game, level);
            var r = new List<CollisionShape>();
            if (!File.Exists(f)) return r;
            foreach (string line in File.ReadAllLines(f))
                if (line.Trim() != "" && !line.StartsWith("#"))
                    try { r.Add(CollisionShape.Parse(line)); } catch (ToolException) { }
            return r;
        }

        public static void Save(string game, string level, List<CollisionShape> shapes)
        {
            string f = File_(game, level);
            if (shapes.Count == 0)
            {
                if (File.Exists(f)) File.Delete(f);
                return;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllLines(f, new[] { "# DCoTE-mods: collision shapes of " + level.ToUpperInvariant() + " (KIND,X,Y,Z,SX,SY,SZ,YAW,SURFACE; centimetres, Z up)" }
                .Concat(shapes.Select(s => s.ToString())));
        }

        /// <summary>The shapes' triangles as a collision change adds them (surface -1: the most common one).</summary>
        public static CollisionEdit Edit(List<CollisionShape> shapes, int commonSurface)
        {
            var e = new CollisionEdit();
            foreach (var s in shapes)
                foreach (var t in s.Triangles())
                    e.Added.Add(new double[] { t[0].X, t[0].Y, t[0].Z, t[1].X, t[1].Y, t[1].Z, t[2].X, t[2].Y, t[2].Z, s.Surface >= 0 ? s.Surface : commonSurface });
            return e;
        }

        /// <summary>The level's collision CLI options for shapes; true when one was given.</summary>
        public static bool Run(Options opts, string game, string level, string file)
        {
            var shapes = Load(game, level);
            if (opts.Flag("shapes"))
            {
                for (int i = 0; i < shapes.Count; i++) Console.WriteLine($"{i}\t{shapes[i]}");
                if (shapes.Count == 0) Console.WriteLine($"{level}: no collision shapes added");
                return true;
            }
            string done;
            if (opts.Get("shape-add") is string add)
            {
                shapes.Add(CollisionShape.Parse(add));
                done = $"shape {shapes.Count - 1} added";
            }
            else if (opts.Get("shape-set") is string set)
            {
                int comma = set.IndexOf(',');
                if (comma < 0 || !int.TryParse(set.Substring(0, comma), out int n) || n < 0 || n >= shapes.Count)
                    throw new ToolException($"--shape-set N,...: N is a shape number (0 to {shapes.Count - 1})");
                shapes[n] = CollisionShape.Parse(set.Substring(comma + 1));
                done = $"shape {n} changed";
            }
            else if (opts.Get("shape-remove") is string rem)
            {
                if (rem == "all") { done = $"{shapes.Count} shape(s) removed"; shapes.Clear(); }
                else if (int.TryParse(rem, out int n) && n >= 0 && n < shapes.Count) { shapes.RemoveAt(n); done = $"shape {n} removed"; }
                else throw new ToolException($"--shape-remove N|all: N is a shape number (0 to {shapes.Count - 1})");
            }
            else return false;
            Save(game, level, shapes);
            PropMoves.Write(game, file);
            Console.WriteLine($"{level}: {done}; {shapes.Count} shape(s). Written into the level's copy in the mods folder.");
            return true;
        }
    }
}
