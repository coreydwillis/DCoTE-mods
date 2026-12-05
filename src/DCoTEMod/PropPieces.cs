// DCoTE-mods - the pieces of a prop item, and moving them.
// Some items draw several separate things with one mesh: Item 4.62 of 01_HOUSE is one shape with a row of road
// barriers. A piece is a connected part of an item's shapes (triangles that share vertices, or vertices at the same
// place), with small pieces whose boxes touch joined into one, the same rule as RoomParts. An item with two or more
// pieces lists them as <object>.<node>/<piece>, such as 4.62/1 (dcotemod model places --pieces), numbered in drawing
// order from the game's own vertices. dcotemod model move takes these ids too; a piece's move is kept in the same
// list as the others and is applied to the vertices: they are re-encoded in a copy of the level's .pc.xbd in the
// mods folder (keeping replaced textures), and each changed shape's middle and radius (the scale its int16
// vertices are stored at) is written into the level's .xbd copy, with the moves of its item and object on top.
// A shape whose vertices another shape also draws is left alone (moving one would move both).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal sealed class PropPiece
    {
        public int Object, Node, Index;
        public string Id => $"{Object}.{Node}/{Index}";
        public readonly Dictionary<XbdShape, List<(int, int, int)>> Triangles = new Dictionary<XbdShape, List<(int, int, int)>>();
        public readonly HashSet<(XbdShape, int)> Vertices = new HashSet<(XbdShape, int)>();
        public Vector3 Min = new Vector3(float.MaxValue), Max = new Vector3(float.MinValue);   // in the level, unmoved
        public Vector3 Middle => (Min + Max) / 2;
        public int TriangleCount => Triangles.Values.Sum(t => t.Count);
    }

    internal static class PropPieces
    {
        private const float Touch = 2f, Large = 4 * 100f;   // as RoomParts

        public static Vector3 Local(XbdLevel x, XbdShape s, int i, byte[] data = null)
        {
            var b = x.Buffers[s.Buffer];
            int o = b.Offset + (s.FirstVertex + i) * s.Stride;
            data ??= x.Resources;
            return new Vector3(s.Center[0], s.Center[1], s.Center[2])
                   + new Vector3(BitConverter.ToInt16(data, o), BitConverter.ToInt16(data, o + 2), BitConverter.ToInt16(data, o + 4)) / 32767f * s.Center[3];
        }

        /// <summary>The pieces of one item (a node and the nodes below it), or none when it is one piece. x must be
        /// loaded unmoved.</summary>
        public static List<PropPiece> Find(XbdLevel x, XbdObject o, XbdNode item)
        {
            var nodes = PropMoves.Subtree(o, item).ToHashSet();
            var shapes = o.Shapes.Where(s => s.Kind != "skinned" && s.Buffer >= 0 && o.NodeFor(s) is XbdNode n && nodes.Contains(n)).ToList();
            var ids = new Dictionary<(XbdShape, int), int>();
            var keys = new List<(XbdShape S, int I, Vector3 P)>();
            var parent = new List<int>();
            int Root(int v) { while (parent[v] != v) v = parent[v] = parent[parent[v]]; return v; }
            void Join(int a, int b) { a = Root(a); b = Root(b); if (a != b) parent[Math.Max(a, b)] = Math.Min(a, b); }
            var place = new Dictionary<(int, int, int), int>();
            int Id(XbdShape s, int i)
            {
                if (ids.TryGetValue((s, i), out int v)) return v;
                v = ids[(s, i)] = keys.Count;
                var p = Vector3.Transform(Local(x, s, i), o.NodeFor(s).World);
                keys.Add((s, i, p));
                parent.Add(v);
                var at = ((int)MathF.Round(p.X * 10), (int)MathF.Round(p.Y * 10), (int)MathF.Round(p.Z * 10));
                if (place.TryGetValue(at, out int same)) Join(v, same); else place[at] = v;
                return v;
            }
            var tris = new List<(XbdShape S, (int, int, int) T, int A)>();
            foreach (var s in shapes)
                foreach (var (a, b, c) in s.Triangles())
                {
                    if (a >= s.VertexCount || b >= s.VertexCount || c >= s.VertexCount) continue;
                    int va = Id(s, a), vb = Id(s, b), vc = Id(s, c);
                    Join(va, vb);
                    Join(vb, vc);
                    tris.Add((s, (a, b, c), va));
                }
            var box = new Dictionary<int, (Vector3 Min, Vector3 Max)>();
            for (int v = 0; v < keys.Count; v++)
            {
                int r = Root(v);
                var p = keys[v].P;
                box[r] = box.TryGetValue(r, out var bx) ? (Vector3.Min(bx.Min, p), Vector3.Max(bx.Max, p)) : (p, p);
            }
            var small = box.Where(kv => Vector3.Distance(kv.Value.Min, kv.Value.Max) < Large).OrderBy(kv => kv.Value.Min.X).ToList();
            for (int i = 0; i < small.Count; i++)
                for (int j = i + 1; j < small.Count && small[j].Value.Min.X <= small[i].Value.Max.X + Touch; j++)
                {
                    var (a, b) = (small[i].Value, small[j].Value);
                    if (a.Min.Y <= b.Max.Y + Touch && b.Min.Y <= a.Max.Y + Touch && a.Min.Z <= b.Max.Z + Touch && b.Min.Z <= a.Max.Z + Touch)
                        Join(small[i].Key, small[j].Key);
                }
            var pieces = new List<PropPiece>();
            var pieceOf = new Dictionary<int, PropPiece>();
            foreach (var (s, t, a) in tris)
            {
                int r = Root(a);
                if (!pieceOf.TryGetValue(r, out var pc))
                {
                    pc = pieceOf[r] = new PropPiece { Object = o.Index, Node = item.Index, Index = pieces.Count };
                    pieces.Add(pc);
                }
                if (!pc.Triangles.TryGetValue(s, out var list)) pc.Triangles[s] = list = new List<(int, int, int)>();
                list.Add(t);
                foreach (int lv in new[] { t.Item1, t.Item2, t.Item3 })
                    if (pc.Vertices.Add((s, lv)))
                    {
                        var p = keys[ids[(s, lv)]].P;
                        pc.Min = Vector3.Min(pc.Min, p);
                        pc.Max = Vector3.Max(pc.Max, p);
                    }
            }
            return pieces.Count > 1 ? pieces : new List<PropPiece>();
        }

        /// <summary>Every item's pieces, by item ("4.62").</summary>
        public static Dictionary<string, List<PropPiece>> All(XbdLevel x)
        {
            var r = new Dictionary<string, List<PropPiece>>();
            foreach (var o in x.Objects)
                foreach (var item in PropMoves.Items(o))
                {
                    var p = Find(x, o, item);
                    if (p.Count > 0) r[$"{o.Index}.{item.Index}"] = p;
                }
            return r;
        }

        /// <summary>A piece id: 4.62/1.</summary>
        public static bool IsPiece(string id) => id.Contains('/');

        public static bool Exists(string game, string level, string id)
        {
            var x = XbdLevel.Load(game, level, true);
            return All(x).Values.SelectMany(p => p).Any(p => p.Id == id);
        }

        /// <summary>Where each moved piece's shapes end up: shape to its new vertices (in the shape's node), middle
        /// and radius. Notes for the user go in notes.</summary>
        private static Dictionary<XbdShape, (Vector3[] Points, Vector3 Middle, float Radius, Matrix4x4[] Turn)> Plan(
            XbdLevel x, Dictionary<string, PropMoves.Move> moves, List<string> notes)
        {
            var plan = new Dictionary<XbdShape, (Vector3[], Vector3, float, Matrix4x4[])>();
            var mine = moves?.Where(kv => IsPiece(kv.Key)).ToDictionary(kv => kv.Key, kv => kv.Value);
            if (mine == null || mine.Count == 0) return plan;
            var all = x.Objects.Concat(x.Characters).SelectMany(o => o.Shapes).Where(s => s.Buffer >= 0).ToList();
            foreach (var item in All(x))
                foreach (var pc in item.Value)
                {
                    if (!mine.TryGetValue(pc.Id, out var m)) continue;
                    var o = x.Objects.First(q => q.Index == pc.Object);
                    var t = PropMoves.Turn(pc.Middle, m);
                    foreach (var s in pc.Triangles.Keys)
                    {
                        if (!plan.ContainsKey(s))
                        {
                            if (all.Any(q => q != s && q.Buffer == s.Buffer && q.FirstVertex < s.FirstVertex + s.VertexCount && s.FirstVertex < q.FirstVertex + q.VertexCount))
                            {
                                notes.Add($"piece {pc.Id} was not moved: another shape draws the same vertices");
                                continue;
                            }
                            plan[s] = (Enumerable.Range(0, s.VertexCount).Select(i => Local(x, s, i)).ToArray(), Vector3.Zero, 0, new Matrix4x4[s.VertexCount]);
                        }
                        var w = o.NodeFor(s).World;
                        if (!Matrix4x4.Invert(w, out var inv)) continue;
                        var local = w * t * inv;   // row vectors: into the level, moved, back into the node
                        var e = plan[s];
                        foreach (var (vs, i) in pc.Vertices)
                            if (vs == s)
                            {
                                e.Item1[i] = Vector3.Transform(Local(x, s, i), local);
                                e.Item4[i] = local;
                            }
                    }
                }
            foreach (var s in plan.Keys.ToList())
            {
                var (pts, _, _, turn) = plan[s];
                var mid = (pts.Aggregate(Vector3.Min) + pts.Aggregate(Vector3.Max)) / 2;
                float radius = Math.Max(pts.Max(p => Vector3.Distance(p, mid)), 0.01f);
                plan[s] = (pts, mid, radius, turn);
            }
            return plan;
        }

        /// <summary>Writes the level's .pc.xbd copy with its moved pieces (keeping replaced textures), or takes it
        /// away when nothing is moved or replaced. Returns notes for the user.</summary>
        public static List<string> Write(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            var notes = new List<string>();
            string own = Path.Combine(XbdLevel.Dir(game), level + ".pc.xbd");
            if (!File.Exists(own)) return notes;
            string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, own));
            var x = XbdLevel.Load(game, level, true);
            byte[] orig = File.ReadAllBytes(own);
            byte[] data = File.Exists(mod) && new FileInfo(mod).Length == orig.Length ? File.ReadAllBytes(mod) : (byte[])orig.Clone();
            foreach (var b in x.Buffers)
                Array.Copy(orig, b.Offset, data, b.Offset, b.Count * b.Stride);   // the vertices start from the game's
            foreach (var (s, (pts, mid, radius, turn)) in Plan(x, moves, notes))
            {
                var b = x.Buffers[s.Buffer];
                bool normals = (s.VertexFormat & 0x10) != 0;
                for (int i = 0; i < pts.Length; i++)
                {
                    int o = b.Offset + (s.FirstVertex + i) * s.Stride;
                    var raw = (pts[i] - mid) / radius * 32767f;
                    Put(data, o, raw);
                    if (normals && turn[i] != default)
                    {
                        var n = new Vector3(BitConverter.ToInt16(orig, o + 6), BitConverter.ToInt16(orig, o + 8), BitConverter.ToInt16(orig, o + 10));
                        var tn = Vector3.TransformNormal(n, turn[i]);
                        if (tn.LengthSquared() > 0) Put(data, o + 6, Vector3.Normalize(tn) * n.Length());
                    }
                }
            }
            if (data.AsSpan().SequenceEqual(orig)) { if (File.Exists(mod)) File.Delete(mod); }
            else
            {
                Directory.CreateDirectory(Path.GetDirectoryName(mod));
                File.WriteAllBytes(mod, data);
            }
            return notes.Distinct().ToList();
        }

        /// <summary>Writes the moved pieces' shape middles and radii into a level archive's DYNL chunk (at). x must be
        /// the same level, loaded unmoved.</summary>
        public static void Centers(XbdLevel x, Dictionary<string, PropMoves.Move> moves, byte[] d, int at)
        {
            foreach (var (s, (_, mid, radius, _)) in Plan(x, moves, new List<string>()))
            {
                float[] v = { mid.X, mid.Y, mid.Z, radius };
                for (int k = 0; k < 4; k++) BitConverter.GetBytes(v[k]).CopyTo(d, at + s.CenterAt + 4 * k);
            }
        }

        private static void Put(byte[] d, int o, Vector3 v)
        {
            float[] c = { v.X, v.Y, v.Z };
            for (int k = 0; k < 3; k++)
                BitConverter.GetBytes((short)Math.Clamp(MathF.Round(c[k]), -32768, 32767)).CopyTo(d, o + 2 * k);
        }
    }
}
