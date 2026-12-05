// DCoTE-mods - the loose pieces of a level's collision: triangles that join into one piece (sharing corners) and lie
// on no prop, item or room part the level draws: an invisible wall, a blocker across a street, a step or a ramp of
// the collision's own. Such a piece can be moved, turned or taken out; collision on drawn things already goes with
// them when they move (CollisionFollow.cs). Kept in the mods folder as a list (.dcotemod-collision\<LEVEL>.pieces)
// and applied whenever the level's copy is written, after your imported OBJ (or a pack's change) and moved things,
// before the shapes you added.
//   dcotemod level collision <LEVEL> --pieces [--tris]   the loose pieces, one per line:
//                                                        ID<TAB>triangles<TAB>box (cm: min x,y,z,max x,y,z)<TAB>state
//                                                        <TAB>surface; state is "game", "removed" or DX,DY,DZ,YAW
//                                                        (cm, degrees about Z around the middle of its bottom).
//                                                        --tris: after each, a line of its corners (cm, where the
//                                                        game has them: x,y,z for every corner of every triangle)
//   dcotemod level collision <LEVEL> --piece-set ID,DX,DY,DZ[,YAW]   moves and turns one
//   dcotemod level collision <LEVEL> --piece-remove ID                takes one out
//   dcotemod level collision <LEVEL> --piece-reset ID|all             back where the game has it
// ID is the number of the piece's first triangle in the game's collision (the same in every copy of the game).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Text;
using DCoTEMods.Formats;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal sealed class CollisionPiece
    {
        public int Id;
        public readonly List<int> Tris = new List<int>();   // triangle numbers in the game's collision
        public Vector3 Min = new Vector3(float.MaxValue), Max = new Vector3(float.MinValue);
        public int Surface;
        /// <summary>The middle of its bottom: what it turns about.</summary>
        public Vector3 Pivot => new Vector3((Min.X + Max.X) / 2, (Min.Y + Max.Y) / 2, Min.Z);
    }

    /// <summary>A change to a loose piece: taken out, or moved (centimetres) and turned (degrees about Z).</summary>
    internal sealed class PieceEdit
    {
        public bool Removed;
        public Vector3 Move;
        public float Yaw;

        public Matrix4x4 Matrix(Vector3 pivot) =>
            Matrix4x4.CreateTranslation(-pivot) * Matrix4x4.CreateRotationZ(Yaw * MathF.PI / 180) * Matrix4x4.CreateTranslation(pivot + Move);

        public override string ToString() => Removed ? "removed"
            : string.Format(CultureInfo.InvariantCulture, "{0:0.##},{1:0.##},{2:0.##},{3:0.##}", Move.X, Move.Y, Move.Z, Yaw);
    }

    internal static class CollisionPieces
    {
        /// <summary>A piece with more triangles than this is the level's own ground or walls, never a loose piece.</summary>
        public const int MaxTriangles = 2000;

        public static string File_(string game, string level) => Path.Combine(Game.ModsDir(game), ".dcotemod-collision", level.ToUpperInvariant() + ".pieces");

        /// <summary>The game's collision in pieces: triangles that share a corner (by place, to the millimetre) are one.</summary>
        public static List<CollisionPiece> Split(Collision game)
        {
            var tris = game.Triangles();
            var parent = Enumerable.Range(0, tris.Count).ToArray();
            int Find(int i) { while (parent[i] != i) { parent[i] = parent[parent[i]]; i = parent[i]; } return i; }
            var first = new Dictionary<(long, long, long), int>();
            for (int i = 0; i < tris.Count; i++)
                foreach (var v in new[] { tris[i].A, tris[i].B, tris[i].C })
                {
                    var k = ((long)MathF.Round(v.X * 10), (long)MathF.Round(v.Y * 10), (long)MathF.Round(v.Z * 10));
                    if (first.TryGetValue(k, out int j)) { int a = Find(i), b = Find(j); if (a != b) parent[Math.Max(a, b)] = Math.Min(a, b); }
                    else first[k] = i;
                }
            var byRoot = new Dictionary<int, CollisionPiece>();
            var r = new List<CollisionPiece>();
            for (int i = 0; i < tris.Count; i++)
            {
                int root = Find(i);
                if (!byRoot.TryGetValue(root, out var p)) { byRoot[root] = p = new CollisionPiece { Id = i }; r.Add(p); }
                p.Tris.Add(i);
                foreach (var v in new[] { tris[i].A, tris[i].B, tris[i].C }) { p.Min = Vector3.Min(p.Min, v); p.Max = Vector3.Max(p.Max, v); }
            }
            foreach (var p in r)
                p.Surface = p.Tris.GroupBy(i => tris[i].Surface).OrderByDescending(g => g.Count()).First().Key;
            return r;
        }

        /// <summary>The pieces that lie on nothing the level draws: none of their triangles has its corners on a prop,
        /// item or room part (as CollisionFollow decides when they move).</summary>
        public static List<CollisionPiece> Loose(string game, string level, Collision gameCol)
        {
            var tris = gameCol.Triangles();
            var bodies = CollisionFollow.AllBodies(game, level);
            var r = new List<CollisionPiece>();
            foreach (var p in Split(gameCol))
            {
                if (p.Tris.Count > MaxTriangles) continue;
                var near = bodies.Where(b => b.Max.X >= p.Min.X - CollisionBody.Near && b.Min.X <= p.Max.X + CollisionBody.Near
                    && b.Max.Y >= p.Min.Y - CollisionBody.Near && b.Min.Y <= p.Max.Y + CollisionBody.Near
                    && b.Max.Z >= p.Min.Z - CollisionBody.Near && b.Min.Z <= p.Max.Z + CollisionBody.Near).ToList();
                bool tied = p.Tris.Any(i => near.Any(b => b.Holds(tris[i].A) && b.Holds(tris[i].B) && b.Holds(tris[i].C)));
                if (!tied) r.Add(p);
            }
            return r;
        }

        public static Dictionary<int, PieceEdit> Load(string game, string level)
        {
            var r = new Dictionary<int, PieceEdit>();
            string f = File_(game, level);
            if (!File.Exists(f)) return r;
            var ic = CultureInfo.InvariantCulture;
            foreach (string line in File.ReadAllLines(f))
            {
                var t = line.Split('\t');
                if (t.Length != 2 || line.StartsWith("#") || !int.TryParse(t[0], NumberStyles.Integer, ic, out int id)) continue;
                if (t[1].Trim() == "removed") { r[id] = new PieceEdit { Removed = true }; continue; }
                var v = t[1].Split(',');
                if (v.Length < 3) continue;
                float F(int i) => i < v.Length && float.TryParse(v[i], NumberStyles.Float, ic, out float x) && float.IsFinite(x) ? x : 0;
                r[id] = new PieceEdit { Move = new Vector3(F(0), F(1), F(2)), Yaw = F(3) };
            }
            return r;
        }

        public static void Save(string game, string level, Dictionary<int, PieceEdit> edits)
        {
            string f = File_(game, level);
            var keep = edits.Where(kv => kv.Value.Removed || kv.Value.Move != Vector3.Zero || kv.Value.Yaw != 0).OrderBy(kv => kv.Key).ToList();
            if (keep.Count == 0)
            {
                if (File.Exists(f)) File.Delete(f);
                return;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllLines(f, new[] { "# DCoTE-mods: loose collision pieces of " + level.ToUpperInvariant() + " moved or taken out (ID<TAB>removed or DX,DY,DZ,YAW; centimetres, Z up)" }
                .Concat(keep.Select(kv => kv.Key.ToString(CultureInfo.InvariantCulture) + "\t" + kv.Value)));
        }

        /// <summary>Moves and takes out the edited pieces in a collision (the game's, or one already changed), found by
        /// where the game has their triangles. Returns what it did, or "unchanged".</summary>
        public static string Apply(Collision c, Collision gameCol, Dictionary<int, PieceEdit> edits)
        {
            if (edits.Count == 0) return "unchanged";
            var theirs = gameCol.Triangles();
            var pieces = Split(gameCol).ToDictionary(p => p.Id);
            var wanted = new Dictionary<string, Queue<Matrix4x4?>>();
            foreach (var (id, ed) in edits)
            {
                if (!pieces.TryGetValue(id, out var p)) continue;
                Matrix4x4? m = ed.Removed ? (Matrix4x4?)null : ed.Matrix(p.Pivot);
                foreach (int i in p.Tris)
                {
                    string k = Collision.Key(theirs[i].A, theirs[i].B, theirs[i].C, theirs[i].Surface);
                    if (!wanted.TryGetValue(k, out var q)) wanted[k] = q = new Queue<Matrix4x4?>();
                    q.Enqueue(m);
                }
            }
            var mine = c.Triangles();
            var e = new CollisionEdit();
            for (int i = 0; i < mine.Count; i++)
            {
                var t = mine[i];
                if (!wanted.TryGetValue(Collision.Key(t.A, t.B, t.C, t.Surface), out var q) || q.Count == 0) continue;
                var m = q.Dequeue();
                e.Removed.Add(i);
                if (m is Matrix4x4 mm)
                {
                    Vector3 a = Vector3.Transform(t.A, mm), b = Vector3.Transform(t.B, mm), d = Vector3.Transform(t.C, mm);
                    e.Added.Add(new double[] { a.X, a.Y, a.Z, b.X, b.Y, b.Z, d.X, d.Y, d.Z, t.Surface });
                }
            }
            if (e.Empty) return "unchanged";
            c.Apply(e);
            return $"{edits.Count} loose piece(s) moved or taken out";
        }

        /// <summary>The level's collision CLI options for pieces; true when one was given.</summary>
        public static bool Run(Options opts, string game, string level, string file, Func<Collision> gameCol)
        {
            var ic = CultureInfo.InvariantCulture;
            if (opts.Flag("pieces"))
            {
                var g = gameCol();
                var tris = g.Triangles();
                var edits = Load(game, level);
                var sb = new StringBuilder();
                foreach (var p in Loose(game, level, g))
                {
                    string state = edits.TryGetValue(p.Id, out var ed) ? ed.ToString() : "game";
                    sb.Append(string.Format(ic, "{0}\t{1}\t{2:0.#},{3:0.#},{4:0.#},{5:0.#},{6:0.#},{7:0.#}\t{8}\t{9}\n", p.Id, p.Tris.Count,
                        p.Min.X, p.Min.Y, p.Min.Z, p.Max.X, p.Max.Y, p.Max.Z, state, p.Surface));
                    if (opts.Flag("tris"))
                        sb.Append('\t').Append(string.Join(",", p.Tris.SelectMany(i => new[] { tris[i].A, tris[i].B, tris[i].C })
                            .Select(v => string.Format(ic, "{0:0.#},{1:0.#},{2:0.#}", v.X, v.Y, v.Z)))).Append('\n');
                }
                Console.Write(sb.ToString());
                return true;
            }
            string set = opts.Get("piece-set"), remove = opts.Get("piece-remove"), reset = opts.Get("piece-reset");
            if (set == null && remove == null && reset == null) return false;
            var all = Load(game, level);
            string done;
            if (reset != null)
            {
                if (reset == "all") { done = $"{all.Count} piece(s) back where the game has them"; all.Clear(); }
                else { int id = PieceId(reset); all.Remove(id); done = $"piece {id} back where the game has it"; }
            }
            else
            {
                var v = (set ?? remove).Split(',');
                int id = PieceId(v[0]);
                if (!Split(gameCol()).Any(p => p.Id == id)) throw new ToolException($"{level} has no collision piece {id} (dcotemod level collision {level} --pieces)");
                if (remove != null) { all[id] = new PieceEdit { Removed = true }; done = $"piece {id} taken out"; }
                else
                {
                    if (v.Length < 4) throw new ToolException("a piece's move is ID,DX,DY,DZ[,YAW] (centimetres, degrees)");
                    float F(int i) => i < v.Length ? (float.TryParse(v[i], NumberStyles.Float, ic, out float x) && float.IsFinite(x) ? x : throw new ToolException("not a number: " + v[i])) : 0;
                    all[id] = new PieceEdit { Move = new Vector3(F(1), F(2), F(3)), Yaw = F(4) };
                    done = $"piece {id} moved {all[id]}";
                }
            }
            Save(game, level, all);
            PropMoves.Write(game, file);
            Console.WriteLine($"{level}: {done}");
            return true;
        }

        private static int PieceId(string s) =>
            int.TryParse(s.Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out int id) && id >= 0 ? id : throw new ToolException("not a piece number: " + s);
    }
}
