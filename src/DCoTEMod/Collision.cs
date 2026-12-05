// DCoTE-mods - a level's collision (the PHYS chunk of Resources\Xbox\<LEVEL>.xbd):
//   dcotemod level collision <LEVEL>                       what the chunk holds
//   dcotemod level collision <LEVEL> --points              every collision vertex, one per line, X,Y,Z in metres (Z up)
//   dcotemod level collision <LEVEL> --obj F.obj [--game-only]
//                                                          the triangles as a Wavefront OBJ, in metres, Z up, one
//                                                          material per surface ("surface_19"); --game-only: the game's
//                                                          own, not your edited collision
//   dcotemod level collision <LEVEL> --import F.obj        your collision for the level: written into the level's
//                                                          copy in the mods folder (with its moved props and text)
//   dcotemod level collision <LEVEL> --reset               the game's own collision again (no added shapes, no moved pieces)
//   dcotemod level collision <LEVEL> --shapes | --shape-add | --shape-set | --shape-remove
//                                                          boxes, cylinders, ramps and panels you add (CollisionShapes.cs)
//   dcotemod level collision <LEVEL> --pieces | --piece-set | --piece-remove | --piece-reset
//                                                          the loose pieces of the game's collision (CollisionPieces.cs)
//   dcotemod level collision <LEVEL> --check               reads and writes the chunk back, which must give the same bytes
// Layout (docs/formats/levels-and-objects.md, "Collision"): a header, the vertices in blocks of up to 65535 (a
// triangle's corners are u16 indices into one block), the level's box, then a binary tree of boxes whose leaves hold
// up to 20 triangles, then shapes for physics objects (kept as they are). The game's tree and its tags are always
// kept: moved corners refit its boxes, removed triangles leave their leaves, and added ones (an OBJ with more, the
// shapes you add) hang on a new branch beside it under a new top node. A tree built anew without the tags blocked
// the player far from any change, so none is built.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal sealed class Collision
    {
        public int Version;
        public float Unknown;
        public int B;
        public readonly List<(int, int)> Pairs = new List<(int, int)>();
        public readonly List<List<Vector3>> Blocks = new List<List<Vector3>>();
        public Node Root;
        /// <summary>The physics objects' shapes after the tree: not understood, kept as they are.</summary>
        public byte[] Tail = Array.Empty<byte>();

        public sealed class Tri
        {
            public int Block, A, B, C;
            public byte Surface;
            /// <summary>The two bytes before the corners: per axis (2 bits each), which corner is lowest (Lo) and
            /// highest (Hi); the top bits of Lo hold the block.</summary>
            public byte Lo, Hi;
        }

        public sealed class Node
        {
            public Vector3 Min, Max;
            /// <summary>0xFFFFFFFF, or a number from the level (also in Pairs and B; perhaps its room or zone).</summary>
            public uint Tag = 0xFFFFFFFF;
            public List<Node> Kids;   // an inner node: two
            public List<Tri> Tris;    // a leaf: up to 20
            public uint LeafEnd;      // a u32 after a leaf's triangles: 0 in every level
        }

        public IEnumerable<Vector3> Vertices => Blocks.SelectMany(b => b);
        public Vector3 Min => Root.Min;
        public Vector3 Max => Root.Max;
        public int TriangleCount => Leaves().Sum(l => l.Tris.Count);
        public int NodeCount => Count(Root);
        private static int Count(Node n) => 1 + (n.Kids?.Sum(Count) ?? 0);

        public IEnumerable<Node> Leaves() => LeavesOf(Root);

        private static IEnumerable<Node> LeavesOf(Node top)
        {
            var stack = new Stack<Node>();
            stack.Push(top);
            while (stack.Count > 0)
            {
                var n = stack.Pop();
                if (n.Kids == null) { yield return n; continue; }
                for (int i = n.Kids.Count - 1; i >= 0; i--) stack.Push(n.Kids[i]);
            }
        }

        private static ToolException Unknown_() => new ToolException("this PHYS chunk is not the kind dcotemod knows");

        // ---- reading and writing -----------------------------------------------------------------------------

        public static Collision Read(byte[] phys)
        {
            var c = new Collision();
            int p = 0;
            int I() { int v = BitConverter.ToInt32(phys, p); p += 4; return v; }
            float F() { float v = BitConverter.ToSingle(phys, p); p += 4; return v; }
            Vector3 V() => new Vector3(F(), F(), F());
            try
            {
                c.Version = I();
                c.Unknown = F();
                I();   // the node count
                I();   // the triangle count
                int pairs = I();
                c.B = I();
                if (c.Version != 1 || pairs < 0 || pairs > 100000) throw Unknown_();
                for (int i = 0; i < pairs; i++) c.Pairs.Add((I(), I()));
                while (BitConverter.ToInt32(phys, p + 4) == 12)
                {
                    int nv = I();
                    I();
                    if (nv < 0 || p + nv * 12 > phys.Length) throw Unknown_();
                    var block = new List<Vector3>(nv);
                    for (int i = 0; i < nv; i++) block.Add(V());
                    c.Blocks.Add(block);
                }
                if (c.Blocks.Count == 0) throw Unknown_();
                c.Root = new Node { Max = V(), Min = V(), Tag = (uint)I() };
                ReadNode(c, c.Root, phys, ref p, 0);
                c.Tail = phys.AsSpan(p).ToArray();
                return c;
            }
            catch (ArgumentException) { throw Unknown_(); }
        }

        private static void ReadNode(Collision c, Node n, byte[] d, ref int p, int depth)
        {
            if (depth > 200) throw Unknown_();
            byte kind = d[p];
            int count = BitConverter.ToInt32(d, p + 1);
            p += 5;
            if (kind == 0)
            {
                if (count < 0 || count > 16) throw Unknown_();
                n.Kids = new List<Node>(count);
                for (int i = 0; i < count; i++)
                {
                    var k = new Node
                    {
                        Max = new Vector3(BitConverter.ToSingle(d, p), BitConverter.ToSingle(d, p + 4), BitConverter.ToSingle(d, p + 8)),
                        Min = new Vector3(BitConverter.ToSingle(d, p + 12), BitConverter.ToSingle(d, p + 16), BitConverter.ToSingle(d, p + 20)),
                        Tag = BitConverter.ToUInt32(d, p + 24),
                    };
                    p += 28;
                    ReadNode(c, k, d, ref p, depth + 1);
                    n.Kids.Add(k);
                }
            }
            else if (kind == 1)
            {
                if (count < 0 || p + count * 9 > d.Length) throw Unknown_();
                n.Tris = new List<Tri>(count);
                for (int i = 0; i < count; i++)
                {
                    var t = new Tri
                    {
                        Lo = d[p], Hi = d[p + 1], Block = d[p] >> 6,
                        A = BitConverter.ToUInt16(d, p + 2), B = BitConverter.ToUInt16(d, p + 4), C = BitConverter.ToUInt16(d, p + 6),
                        Surface = d[p + 8],
                    };
                    if (t.Block >= c.Blocks.Count || Math.Max(t.A, Math.Max(t.B, t.C)) >= c.Blocks[t.Block].Count) throw Unknown_();
                    n.Tris.Add(t);
                    p += 9;
                }
                n.LeafEnd = BitConverter.ToUInt32(d, p);
                p += 4;
            }
            else throw Unknown_();
        }

        public byte[] Write()
        {
            var o = new MemoryStream();
            var w = new BinaryWriter(o);
            void V(Vector3 v) { w.Write(v.X); w.Write(v.Y); w.Write(v.Z); }
            w.Write(Version);
            w.Write(Unknown);
            w.Write(NodeCount);
            w.Write(TriangleCount);
            w.Write(Pairs.Count);
            w.Write(B);
            foreach (var (a, b) in Pairs) { w.Write(a); w.Write(b); }
            foreach (var block in Blocks)
            {
                w.Write(block.Count);
                w.Write(12);
                foreach (var v in block) V(v);
            }
            V(Root.Max); V(Root.Min); w.Write(Root.Tag);
            WriteNode(w, Root);
            w.Write(Tail);
            w.Flush();
            return o.ToArray();
        }

        private static void WriteNode(BinaryWriter w, Node n)
        {
            if (n.Kids != null)
            {
                w.Write((byte)0);
                w.Write(n.Kids.Count);
                foreach (var k in n.Kids)
                {
                    w.Write(k.Max.X); w.Write(k.Max.Y); w.Write(k.Max.Z);
                    w.Write(k.Min.X); w.Write(k.Min.Y); w.Write(k.Min.Z);
                    w.Write(k.Tag);
                    WriteNode(w, k);
                }
                return;
            }
            w.Write((byte)1);
            w.Write(n.Tris.Count);
            foreach (var t in n.Tris)
            {
                w.Write(t.Lo); w.Write(t.Hi);
                w.Write((ushort)t.A); w.Write((ushort)t.B); w.Write((ushort)t.C);
                w.Write(t.Surface);
            }
            w.Write(n.LeafEnd);
        }

        // ---- editing -----------------------------------------------------------------------------------------

        private Vector3[] Corners(Tri t) { var b = Blocks[t.Block]; return new[] { b[t.A], b[t.B], b[t.C] }; }

        /// <summary>Which corner is lowest and highest on each axis (the first of equal ones), and the block.</summary>
        private void SetCorners(Tri t)
        {
            var v = Corners(t);
            int lo = 0, hi = 0;
            for (int a = 0; a < 3; a++)
            {
                float A(int k) => a == 0 ? v[k].X : a == 1 ? v[k].Y : v[k].Z;
                int mn = 0, mx = 0;
                for (int k = 1; k < 3; k++)
                {
                    if (A(k) < A(mn)) mn = k;
                    if (A(k) > A(mx)) mx = k;
                }
                lo |= mn << (2 * a);
                hi |= mx << (2 * a);
            }
            t.Lo = (byte)(lo | (t.Block << 6));
            t.Hi = (byte)hi;
        }

        /// <summary>Fits every box to what is under it again (after corners moved), keeping the tree.</summary>
        private void Refit(Node n)
        {
            if (n.Kids != null)
            {
                foreach (var k in n.Kids) Refit(k);
                n.Min = n.Kids.Select(k => k.Min).Aggregate(Vector3.Min);
                n.Max = n.Kids.Select(k => k.Max).Aggregate(Vector3.Max);
                return;
            }
            var pts = n.Tris.SelectMany(Corners).ToList();
            if (pts.Count == 0) return;
            n.Min = pts.Aggregate(Vector3.Min);
            n.Max = pts.Aggregate(Vector3.Max);
        }

        public const int LeafSize = 20, BlockSize = 65532;

        /// <summary>Builds a new tree over these triangles (corners into one list of points), with the blocks it
        /// needs. The game's tags are lost: the new nodes have none, and the top keeps the old one.</summary>
        private void Rebuild(List<Vector3> points, List<(int A, int B, int C, byte Surface)> tris)
        {
            if (tris.Count == 0) throw new ToolException("the collision has no triangles: keep at least one (a level with none lets the player fall)");
            uint rootTag = Root?.Tag ?? 0xFFFFFFFF;
            var mid = tris.Select(t => (points[t.A] + points[t.B] + points[t.C]) / 3).ToArray();
            int[] order = Enumerable.Range(0, tris.Count).ToArray();
            Node Build(int from, int count)
            {
                var n = new Node();
                if (count <= LeafSize)
                {
                    n.Tris = order.Skip(from).Take(count).Select(i => new Tri { A = i }).ToList();   // A: the triangle, until the blocks are made
                    return n;
                }
                var seg = new ArraySegment<int>(order, from, count);
                var lo = seg.Select(i => mid[i]).Aggregate(Vector3.Min);
                var hi = seg.Select(i => mid[i]).Aggregate(Vector3.Max);
                var size = hi - lo;
                int axis = size.X >= size.Y && size.X >= size.Z ? 0 : size.Y >= size.Z ? 1 : 2;
                float Key(int i) => axis == 0 ? mid[i].X : axis == 1 ? mid[i].Y : mid[i].Z;
                Array.Sort(order, from, count, Comparer<int>.Create((x, y) => Key(x) != Key(y) ? Key(x).CompareTo(Key(y)) : x.CompareTo(y)));
                int half = Math.Min(count - 1, (count / 2 + LeafSize - 1) / LeafSize * LeafSize);   // full leaves, as the game's
                n.Kids = new List<Node> { Build(from, half), Build(from + half, count - half) };
                return n;
            }
            var root = Build(0, tris.Count);
            root.Tag = rootTag;
            // blocks: the leaves in order, a new block when the next leaf's corners would not fit
            Blocks.Clear();
            var map = new Dictionary<int, int>();
            List<Vector3> block = null;
            foreach (var leaf in LeavesOf(root))
            {
                var need = leaf.Tris.SelectMany(t => new[] { tris[t.A].A, tris[t.A].B, tris[t.A].C }).Distinct().ToList();
                if (block == null || block.Count + need.Count(i => !map.ContainsKey(i)) > BlockSize)
                {
                    if (Blocks.Count == 4) throw new ToolException("the collision has too many corners (a level holds at most 4 x 65532)");
                    block = new List<Vector3>();
                    Blocks.Add(block);
                    map.Clear();
                }
                foreach (int i in need)
                    if (!map.ContainsKey(i)) { map[i] = block.Count; block.Add(points[i]); }
                foreach (var t in leaf.Tris)
                {
                    var src = tris[t.A];
                    t.Block = Blocks.Count - 1;
                    t.A = map[src.A]; t.B = map[src.B]; t.C = map[src.C];
                    t.Surface = src.Surface;
                    SetCorners(t);
                }
            }
            Root = root;
            Refit(Root);
        }

        // ---- OBJ ---------------------------------------------------------------------------------------------

        public string ToObj(string level)
        {
            var ic = CultureInfo.InvariantCulture;
            var sb = new StringBuilder();
            sb.Append("# DCoTE-mods: the collision of ").Append(level).Append(", in metres, Z up (in Blender's OBJ import: Up Axis Z, Forward Axis Y).\n");
            sb.Append("# Each material is a surface type (the sound of footsteps on it). Bring it back with: dcotemod level collision ")
              .Append(level).Append(" --import <file>\n");
            sb.Append("o collision\n");
            var start = new List<int>();
            int total = 0;
            foreach (var b in Blocks)
            {
                start.Add(total);
                total += b.Count;
                foreach (var v in b)
                    sb.Append(string.Format(ic, "v {0:G17} {1:G17} {2:G17}\n", (double)v.X / 100, (double)v.Y / 100, (double)v.Z / 100));
            }
            int surface = -1;
            foreach (var leaf in Leaves())
                foreach (var t in leaf.Tris)
                {
                    if (t.Surface != surface) { surface = t.Surface; sb.Append("usemtl surface_").Append(surface).Append('\n'); }
                    int s = start[t.Block] + 1;
                    sb.Append("f ").Append(s + t.A).Append(' ').Append(s + t.B).Append(' ').Append(s + t.C).Append('\n');
                }
            return sb.ToString();
        }

        /// <summary>The level's collision with an OBJ's triangles: the game's tree with its boxes refitted when the
        /// OBJ has the same triangles in the same order (only corners moved), else a new tree. Returns what it did,
        /// or "unchanged".</summary>
        public string Import(string objText)
        {
            var ic = CultureInfo.InvariantCulture;
            var pts = new List<Vector3>();
            var tris = new List<(int A, int B, int C, byte Surface)>();
            var mine = Leaves().SelectMany(l => l.Tris).ToList();
            byte mostUsed = mine.GroupBy(t => t.Surface).OrderByDescending(g => g.Count()).Select(g => g.Key).FirstOrDefault();
            byte surface = mostUsed;
            int line = 0;
            foreach (string raw in objText.Split('\n'))
            {
                line++;
                string l = raw.Trim();
                if (l.Length == 0 || l[0] == '#') continue;
                var a = l.Split((char[])null, StringSplitOptions.RemoveEmptyEntries);
                if (a[0] == "v")
                {
                    if (a.Length < 4 || !double.TryParse(a[1], NumberStyles.Float, ic, out double x) || !double.TryParse(a[2], NumberStyles.Float, ic, out double y)
                        || !double.TryParse(a[3], NumberStyles.Float, ic, out double z))
                        throw new ToolException($"line {line}: a vertex needs three numbers");
                    pts.Add(new Vector3((float)(x * 100), (float)(y * 100), (float)(z * 100)));
                }
                else if (a[0] == "usemtl" && a.Length > 1)
                {
                    int at = a[1].LastIndexOf('_');
                    surface = at >= 0 && byte.TryParse(a[1].Substring(at + 1), out byte s) ? s : mostUsed;
                }
                else if (a[0] == "f")
                {
                    var idx = new List<int>();
                    for (int k = 1; k < a.Length; k++)
                    {
                        string f = a[k].Split('/')[0];
                        if (!int.TryParse(f, out int i) || i == 0) throw new ToolException($"line {line}: a face corner '{a[k]}' is not a vertex number");
                        idx.Add(i > 0 ? i - 1 : pts.Count + i);
                    }
                    if (idx.Any(i => i < 0 || i >= pts.Count)) throw new ToolException($"line {line}: a face uses a vertex that isn't there");
                    for (int k = 1; k + 1 < idx.Count; k++)   // a polygon: a fan of triangles
                        tris.Add((idx[0], idx[k], idx[k + 1], surface));
                }
            }
            // the same triangles in the same order: keep the tree, move the corners
            var start = new List<int>();
            int total = 0;
            foreach (var b in Blocks) { start.Add(total); total += b.Count; }
            bool same = pts.Count == total && tris.Count == mine.Count;
            for (int i = 0; same && i < mine.Count; i++)
            {
                var t = mine[i];
                int s = start[t.Block];
                same = tris[i].A == s + t.A && tris[i].B == s + t.B && tris[i].C == s + t.C && tris[i].Surface == t.Surface;
            }
            if (same)
            {
                int moved = 0, k = 0;
                foreach (var b in Blocks)
                    for (int i = 0; i < b.Count; i++, k++)
                        if (b[i] != pts[k]) { b[i] = pts[k]; moved++; }
                if (moved == 0) return "unchanged";
                foreach (var t in mine) SetCorners(t);
                Refit(Root);
                return $"{moved} corner(s) moved; the game's tree kept, its boxes fitted again";
            }
            // triangles added or taken out: as a change to the game's tree (kept, with its tags), not a new tree
            var left = new Dictionary<string, Queue<int>>();
            var cur = Triangles();
            for (int i = 0; i < cur.Count; i++)
            {
                string k = Key(cur[i].A, cur[i].B, cur[i].C, cur[i].Surface);
                if (!left.TryGetValue(k, out var q)) left[k] = q = new Queue<int>();
                q.Enqueue(i);
            }
            var edit = new CollisionEdit();
            foreach (var (a, b, c, s) in tris)
            {
                if (left.TryGetValue(Key(pts[a], pts[b], pts[c], s), out var q) && q.Count > 0) { q.Dequeue(); continue; }
                edit.Added.Add(new double[] { pts[a].X, pts[a].Y, pts[a].Z, pts[b].X, pts[b].Y, pts[b].Z, pts[c].X, pts[c].Y, pts[c].Z, s });
            }
            edit.Removed.AddRange(left.Values.SelectMany(q => q).OrderBy(i => i));
            if (edit.Empty) return "unchanged";
            return Apply(edit);
        }

        // ---- as a mod pack carries it: the game's triangles that go, and new ones --------------------------------

        // a triangle by where its corners are (to a tenth of a millimetre, in its own turning order) and its surface
        internal static string Key(Vector3 a, Vector3 b, Vector3 c, byte surface)
        {
            static string Q(Vector3 v) => $"{Math.Round(v.X * 100)},{Math.Round(v.Y * 100)},{Math.Round(v.Z * 100)}";
            var q = new[] { Q(a), Q(b), Q(c) };
            int first = Enumerable.Range(0, 3).OrderBy(i => q[i], StringComparer.Ordinal).First();
            return $"{q[first]};{q[(first + 1) % 3]};{q[(first + 2) % 3]};{surface}";
        }

        internal List<(Vector3 A, Vector3 B, Vector3 C, byte Surface)> Triangles() =>
            Leaves().SelectMany(l => l.Tris).Select(t => { var v = Corners(t); return (v[0], v[1], v[2], t.Surface); }).ToList();

        /// <summary>What changed from the game's collision (game) to this one, by where triangles are: the game's
        /// triangles not here (by number) and the triangles here that the game doesn't have.</summary>
        public CollisionEdit EditFrom(Collision game)
        {
            var left = new Dictionary<string, Queue<int>>();
            var theirs = game.Triangles();
            for (int i = 0; i < theirs.Count; i++)
            {
                string k = Key(theirs[i].A, theirs[i].B, theirs[i].C, theirs[i].Surface);
                if (!left.TryGetValue(k, out var q)) left[k] = q = new Queue<int>();
                q.Enqueue(i);
            }
            var e = new CollisionEdit();
            foreach (var t in Triangles())
            {
                if (left.TryGetValue(Key(t.A, t.B, t.C, t.Surface), out var q) && q.Count > 0) { q.Dequeue(); continue; }
                e.Added.Add(new double[] { t.A.X, t.A.Y, t.A.Z, t.B.X, t.B.Y, t.B.Z, t.C.X, t.C.Y, t.C.Z, t.Surface });
            }
            e.Removed.AddRange(left.Values.SelectMany(q => q).OrderBy(i => i));
            return e;
        }

        /// <summary>Applies a pack's change to the game's collision: a new tree without the removed triangles and
        /// with the added ones. Returns what it did, or "unchanged".</summary>
        public string Apply(CollisionEdit e)
        {
            if (e.Empty) return "unchanged";
            // The game's tree is kept with its tags (they look like rooms or zones, and a tree built anew without them
            // blocked the player far from any change): removed triangles leave their leaves, and added ones hang on a
            // new branch beside the game's tree, under a new top node
            var leaves = Leaves().ToList();
            var mine = leaves.SelectMany(l => l.Tris).ToList();
            var gone = new HashSet<int>(e.Removed);
            if (gone.Any(i => i >= mine.Count)) throw new ToolException($"the collision change removes triangle {gone.Max()}, but the level has {mine.Count}: it was made for another version of the level");
            if (gone.Count >= mine.Count && e.Added.Count == 0) throw new ToolException("the collision has no triangles: keep at least one (a level with none lets the player fall)");
            if (gone.Count > 0)
            {
                var goneTris = new HashSet<Tri>(gone.Select(i => mine[i]));
                foreach (var leaf in leaves)
                {
                    leaf.Tris.RemoveAll(goneTris.Contains);
                    if (leaf.Tris.Count == 0) leaf.Max = leaf.Min;   // an empty leaf: a box of no size
                }
            }
            if (e.Added.Count > 0) Graft(e.Added);
            Refit(Root);
            return $"{gone.Count} triangle(s) taken out, {e.Added.Count} added beside the game's own (its tree and tags kept)";
        }

        /// <summary>New triangles (9 coordinates and a surface each) on a branch of their own beside the game's tree:
        /// their corners in the last block (or a new one), their leaves built over them, and a new top node over the
        /// game's top and the branch.</summary>
        private void Graft(List<double[]> added)
        {
            int bi = Blocks.Count - 1;
            if (Blocks[bi].Count + 3 * added.Count > BlockSize)
            {
                if (Blocks.Count == 4) throw new ToolException("the collision has too many corners (a level holds at most 4 x 65532)");
                Blocks.Add(new List<Vector3>());
                bi++;
            }
            var blk = Blocks[bi];
            var tris = new List<Tri>();
            foreach (var a in added)
            {
                int s = blk.Count;
                for (int k = 0; k < 3; k++) blk.Add(new Vector3((float)a[3 * k], (float)a[3 * k + 1], (float)a[3 * k + 2]));
                var t = new Tri { Block = bi, A = s, B = s + 1, C = s + 2, Surface = (byte)Math.Clamp(a[9], 0, 255) };
                SetCorners(t);
                tris.Add(t);
            }
            Vector3 Mid(Tri t) { var v = Corners(t); return (v[0] + v[1] + v[2]) / 3; }
            Node Build(List<Tri> list)
            {
                if (list.Count <= LeafSize) return new Node { Tris = list };
                var lo = list.Select(Mid).Aggregate(Vector3.Min);
                var hi = list.Select(Mid).Aggregate(Vector3.Max);
                var size = hi - lo;
                int axis = size.X >= size.Y && size.X >= size.Z ? 0 : size.Y >= size.Z ? 1 : 2;
                var sorted = list.OrderBy(t => axis == 0 ? Mid(t).X : axis == 1 ? Mid(t).Y : Mid(t).Z).ToList();
                int half = Math.Min(sorted.Count - 1, (sorted.Count / 2 + LeafSize - 1) / LeafSize * LeafSize);
                return new Node { Kids = new List<Node> { Build(sorted.Take(half).ToList()), Build(sorted.Skip(half).ToList()) } };
            }
            var branch = Build(tris);
            Root = new Node { Kids = new List<Node> { Root, branch }, Tag = Root.Tag };
        }

        /// <summary>The game's triangles a cut shape passes through: each is taken out, and the parts of it outside
        /// the shape's box are added back (so a wall keeps its sides and gets a doorway). The box is the shape's own,
        /// turned by its yaw.</summary>
        public void Cut(CollisionShape cut, CollisionEdit e)
        {
            var turn = Matrix4x4.CreateRotationZ(cut.Yaw * MathF.PI / 180);
            Matrix4x4.Invert(turn, out var back);
            Vector3 ToLocal(Vector3 p) => Vector3.Transform(p - cut.Pos, back);
            Vector3 ToWorld(Vector3 p) => Vector3.Transform(p, turn) + cut.Pos;
            float hx = cut.Size.X / 2, hy = cut.Size.Y / 2, h = cut.Size.Z;
            // the box's six sides: outward normal and how far along it the side is
            var sides = new (Vector3 N, float D)[] { (Vector3.UnitX, hx), (-Vector3.UnitX, hx), (Vector3.UnitY, hy), (-Vector3.UnitY, hy), (Vector3.UnitZ, h), (-Vector3.UnitZ, 0) };
            var mine = Leaves().SelectMany(l => l.Tris).ToList();
            for (int i = 0; i < mine.Count; i++)
            {
                var v = Corners(mine[i]).Select(ToLocal).ToList();
                var lo = v.Aggregate(Vector3.Min);
                var hi = v.Aggregate(Vector3.Max);
                if (hi.X <= -hx || lo.X >= hx || hi.Y <= -hy || lo.Y >= hy || hi.Z <= 0 || lo.Z >= h) continue;   // nowhere near
                var rest = v;
                var outside = new List<List<Vector3>>();
                foreach (var (n, d) in sides)
                {
                    var o = ClipPoly(rest, n, d, true);
                    if (o.Count >= 3) outside.Add(o);
                    rest = ClipPoly(rest, n, d, false);
                    if (rest.Count < 3) break;
                }
                if (rest.Count < 3) continue;   // it only touches the box
                if (!e.Removed.Contains(i)) e.Removed.Add(i);
                foreach (var poly in outside)
                    for (int k = 1; k + 1 < poly.Count; k++)
                    {
                        Vector3 a = ToWorld(poly[0]), b = ToWorld(poly[k]), c = ToWorld(poly[k + 1]);
                        if (Vector3.Cross(b - a, c - a).Length() < 0.01f) continue;   // a sliver of no size
                        e.Added.Add(new double[] { a.X, a.Y, a.Z, b.X, b.Y, b.Z, c.X, c.Y, c.Z, mine[i].Surface });
                    }
            }
        }

        /// <summary>The part of a convex polygon outside (n·p &gt; d) or inside (n·p &lt;= d) a plane.</summary>
        private static List<Vector3> ClipPoly(List<Vector3> poly, Vector3 n, float d, bool keepOutside)
        {
            var r = new List<Vector3>();
            for (int i = 0; i < poly.Count; i++)
            {
                Vector3 a = poly[i], b = poly[(i + 1) % poly.Count];
                float da = Vector3.Dot(n, a) - d, db = Vector3.Dot(n, b) - d;
                if (!keepOutside) { da = -da; db = -db; }
                if (da >= 0) r.Add(a);
                if ((da >= 0) != (db >= 0)) r.Add(a + (b - a) * (da / (da - db)));
            }
            return r;
        }

        /// <summary>Adds collision shapes (CollisionShapes.cs) as new triangles; the tree is built again.</summary>
        public string AddShapes(List<CollisionShape> shapes)
        {
            if (shapes.Count == 0) return "unchanged";
            int common = Leaves().SelectMany(l => l.Tris).GroupBy(t => t.Surface).OrderByDescending(g => g.Count()).Select(g => (int)g.Key).FirstOrDefault();
            string done = "unchanged";
            // openings first, one at a time, so a second cut also cuts the pieces the first one left
            foreach (var cut in shapes.Where(s => s.Kind == "cut"))
            {
                var ce = new CollisionEdit();
                Cut(cut, ce);
                if (!ce.Empty) done = Apply(ce);
            }
            var e = CollisionShapes.Edit(shapes.Where(s => s.Kind != "cut").ToList(), common);
            if (!e.Empty) done = Apply(e);
            return done;
        }

        // ---- following moved props and room parts (CollisionFollow.cs) ----------------------------------------

        /// <summary>Moves the triangles that lie on moved things with them. The tree is kept and its boxes fitted
        /// again; a corner shared with a triangle that stays (or goes with another thing) is copied. Returns what it
        /// did, or "unchanged".</summary>
        public string Follow(List<CollisionBody> bodies)
        {
            if (bodies.Count == 0) return "unchanged";
            var order = bodies.OrderBy(b => b.Volume).ToList();
            var mine = Leaves().SelectMany(l => l.Tris).ToList();
            var owner = new CollisionBody[mine.Count];
            int moved = 0;
            for (int i = 0; i < mine.Count; i++)
            {
                var v = Corners(mine[i]);
                foreach (var b in order)
                    if (b.Holds(v[0]) && b.Holds(v[1]) && b.Holds(v[2])) { owner[i] = b; moved++; break; }
            }
            if (moved == 0) return "unchanged";
            // who uses each corner: one body (it moves in place), or several or none (Shared: copied for a body)
            var shared = new CollisionBody();
            var user = new Dictionary<(int, int), CollisionBody>();
            for (int i = 0; i < mine.Count; i++)
            {
                var t = mine[i];
                var o = owner[i] ?? shared;
                foreach (int k in new[] { t.A, t.B, t.C })
                    user[(t.Block, k)] = user.TryGetValue((t.Block, k), out var u) && u != o ? shared : o;
            }
            var copies = new Dictionary<(int, int, CollisionBody), int>();
            var grow = new int[Blocks.Count];
            for (int i = 0; i < mine.Count; i++)
            {
                if (owner[i] == null) continue;
                var t = mine[i];
                foreach (int k in new[] { t.A, t.B, t.C })
                    if (user[(t.Block, k)] != owner[i] && copies.TryAdd((t.Block, k, owner[i]), -1)) grow[t.Block]++;
            }
            string things = string.Join(", ", owner.Where(o => o != null).GroupBy(o => o.Id).OrderBy(g => g.Key, StringComparer.Ordinal).Select(g => $"{g.Key}: {g.Count()}"));
            if (Enumerable.Range(0, Blocks.Count).Any(b => Blocks[b].Count + grow[b] > 65535))
            {
                // no room for the copies in a block: a new tree over everything
                var pts = Vertices.ToList();
                var start = new List<int>();
                int total = 0;
                foreach (var b in Blocks) { start.Add(total); total += b.Count; }
                var tris = new List<(int, int, int, byte)>();
                for (int i = 0; i < mine.Count; i++)
                {
                    var t = mine[i];
                    int s = start[t.Block];
                    if (owner[i] == null) { tris.Add((s + t.A, s + t.B, s + t.C, t.Surface)); continue; }
                    foreach (var c in Corners(t)) pts.Add(Vector3.Transform(c, owner[i].Move));
                    tris.Add((pts.Count - 3, pts.Count - 2, pts.Count - 1, t.Surface));
                }
                Rebuild(pts, tris);
                return $"{moved} triangle(s) moved ({things}); a new tree built";
            }
            foreach (var key in copies.Keys.ToList())
            {
                var block = Blocks[key.Item1];
                copies[key] = block.Count;
                block.Add(Vector3.Transform(block[key.Item2], key.Item3.Move));   // a shared corner is never moved in place
            }
            foreach (var ((blk, k), u) in user)
                if (u != shared) Blocks[blk][k] = Vector3.Transform(Blocks[blk][k], u.Move);
            for (int i = 0; i < mine.Count; i++)
            {
                if (owner[i] == null) continue;
                var t = mine[i];
                int Map(int k) => copies.TryGetValue((t.Block, k, owner[i]), out int at) ? at : k;
                t.A = Map(t.A); t.B = Map(t.B); t.C = Map(t.C);
                SetCorners(t);
            }
            Refit(Root);
            return $"{moved} triangle(s) moved ({things})";
        }

        /// <summary>The level's moved things, when it has moves and no collision of your own (which turns following
        /// off: it already says where everything collides).</summary>
        private static List<CollisionBody> Moved(string game, string level)
        {
            if (File.Exists(EditFile(game, level)) || File.Exists(PackEditFile(game, level))) return null;
            if (!PropMoves.Load(game).TryGetValue(level, out var moves) || moves.Count == 0) return null;
            var b = CollisionFollow.Bodies(game, level, moves);
            return b.Count > 0 ? b : null;
        }

        // ---- the level archive -------------------------------------------------------------------------------

        private const string Folder = ".dcotemod-collision";

        /// <summary>Your collision for a level, kept in the mods folder as the OBJ you imported.</summary>
        public static string EditFile(string game, string level) => Path.Combine(Game.ModsDir(game), Folder, level.ToUpperInvariant() + ".obj");

        /// <summary>A mod pack's change to a level's collision, kept in the mods folder while the packs are built.</summary>
        private static string PackEditFile(string game, string level) => Path.Combine(Game.ModsDir(game), Folder, level.ToUpperInvariant() + ".json");

        /// <summary>The levels with your collision.</summary>
        public static IEnumerable<string> Edited(string game)
        {
            string d = Path.Combine(Game.ModsDir(game), Folder);
            return Directory.Exists(d)
                ? Directory.GetFiles(d).Where(f => f.EndsWith(".obj", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".json", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".shapes", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".pieces", StringComparison.OrdinalIgnoreCase))
                    .Select(f => Path.GetFileNameWithoutExtension(f).ToUpperInvariant()).Distinct().OrderBy(l => l, StringComparer.Ordinal)
                : Enumerable.Empty<string>();
        }

        /// <summary>Your change to a level's collision, as a mod pack carries it.</summary>
        public static CollisionEdit EditOf(string game, string level)
        {
            string json = PackEditFile(game, level);
            if (File.Exists(json)) return LoadEdit(json);
            return Of(game, level, false).EditFrom(Of(game, level));
        }

        public static void SaveEdit(string game, string level, CollisionEdit e)
        {
            string f = PackEditFile(game, level);
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, MiniJson.Write(new Dictionary<string, object>
            {
                { "removed", e.Removed.Select(i => (object)(double)i).ToList() },
                { "added", e.Added.Select(a => (object)a.Select(v => (object)v).ToList()).ToList() },
            }));
        }

        private static CollisionEdit LoadEdit(string f)
        {
            var e = new CollisionEdit();
            if (MiniJson.Parse(File.ReadAllText(f)) is Dictionary<string, object> o)
            {
                foreach (object x in MiniJson.List(o, "removed")) if (x is double d) e.Removed.Add((int)d);
                foreach (object x in MiniJson.List(o, "added"))
                    if (x is List<object> a && a.Count == 10 && a.All(v => v is double)) e.Added.Add(a.Select(v => (double)v).ToArray());
            }
            return e;
        }

        /// <summary>Removes the kept collision changes (after the packs' levels are built).</summary>
        public static void ClearEdits(string game)
        {
            string d = Path.Combine(Game.ModsDir(game), Folder);
            if (Directory.Exists(d)) Directory.Delete(d, true);
        }

        /// <summary>The archive with your collision for its level in place of the game's, or null when there is none.
        /// The other chunks are kept, so it goes after text edits and moved props.</summary>
        public static byte[] Apply(string game, string file, byte[] data)
        {
            string level = Path.GetFileNameWithoutExtension(file).ToUpperInvariant();
            string edit = EditFile(game, level), packEdit = PackEditFile(game, level);
            var bodies = File.Exists(edit) || File.Exists(packEdit) ? null : Moved(game, level);
            var shapes = CollisionShapes.Load(game, level);
            var pieces = CollisionPieces.Load(game, level);
            if (!File.Exists(edit) && !File.Exists(packEdit) && bodies == null && shapes.Count == 0 && pieces.Count == 0) return null;
            int at = ChunkAt(data, "PHYS");
            if (at < 0) return null;
            int size = BitConverter.ToInt32(data, at - 4);
            var c = Read(data.AsSpan(at, size).ToArray());
            string what = File.Exists(edit) ? c.Import(File.ReadAllText(edit)) : File.Exists(packEdit) ? c.Apply(LoadEdit(packEdit)) : bodies != null ? c.Follow(bodies) : "unchanged";
            if (pieces.Count > 0 && CollisionPieces.Apply(c, Read(GamePhys(game, level)), pieces) != "unchanged") what = "pieces moved";
            if (shapes.Count > 0 && c.AddShapes(shapes) != "unchanged") what = "shapes added";
            if (what == "unchanged") return null;
            byte[] phys = c.Write();
            var r = new byte[data.Length - size + phys.Length];
            Array.Copy(data, 0, r, 0, at);
            phys.CopyTo(r, at);
            Array.Copy(data, at + size, r, at + phys.Length, data.Length - at - size);
            BitConverter.GetBytes(phys.Length).CopyTo(r, at - 4);
            return r;
        }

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

        public static string LevelFile(string game, string level)
        {
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            return file;
        }

        private static byte[] GamePhys(string game, string level)
        {
            byte[] d = File.ReadAllBytes(LevelFile(game, level));
            int at = ChunkAt(d, "PHYS");
            if (at < 0) throw new ToolException(d.Length >= 4 && Encoding.ASCII.GetString(d, 0, 4) == "KNHC" ? $"{level} has no collision (PHYS) chunk" : $"{level} is not a chunk archive");
            return d.AsSpan(at, BitConverter.ToInt32(d, at - 4)).ToArray();
        }

        /// <summary>A level's collision: the game's own, or with your collision unless gameOnly.</summary>
        public static Collision Of(string game, string level, bool gameOnly = true)
        {
            var c = Read(GamePhys(game, level));
            string edit = EditFile(game, level);
            if (!gameOnly && File.Exists(edit)) c.Import(File.ReadAllText(edit));
            else if (!gameOnly && File.Exists(PackEditFile(game, level))) c.Apply(LoadEdit(PackEditFile(game, level)));
            else if (!gameOnly && Moved(game, level) is List<CollisionBody> b) c.Follow(b);   // following moved things
            if (!gameOnly) CollisionPieces.Apply(c, Read(GamePhys(game, level)), CollisionPieces.Load(game, level));   // loose pieces moved or taken out
            if (!gameOnly) c.AddShapes(CollisionShapes.Load(game, level));   // the shapes you added
            return c;
        }

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            var ic = CultureInfo.InvariantCulture;
            string file = LevelFile(game, level);
            if (opts.Flag("check"))
            {
                byte[] orig = GamePhys(game, level);
                bool same = Read(orig).Write().AsSpan().SequenceEqual(orig);
                var t = Read(orig);
                string what = t.Import(t.ToObj(level));
                bool same2 = t.Write().AsSpan().SequenceEqual(orig);
                Console.WriteLine($"{level}: {(same ? "same bytes" : "DIFFERENT")} written back; through OBJ: {(same2 ? "same bytes" : "DIFFERENT")} ({what})");
                return same && same2 ? 0 : 1;
            }
            if (opts.Flag("reset"))
            {
                string edit = EditFile(game, level);
                if (File.Exists(edit)) File.Delete(edit);
                if (File.Exists(PackEditFile(game, level))) File.Delete(PackEditFile(game, level));
                if (File.Exists(CollisionShapes.File_(game, level))) File.Delete(CollisionShapes.File_(game, level));
                if (File.Exists(CollisionPieces.File_(game, level))) File.Delete(CollisionPieces.File_(game, level));
                if (!Edited(game).Any()) ClearEdits(game);
                PropMoves.Write(game, file);
                Console.WriteLine($"{level}: the game's own collision again");
                return 0;
            }
            if (CollisionShapes.Run(opts, game, level, file)) return 0;
            if (CollisionPieces.Run(opts, game, level, file, () => Read(GamePhys(game, level)))) return 0;
            if (opts.Get("import") is string import)
            {
                if (!File.Exists(import)) throw new ToolException("no file " + import);
                string what = Of(game, level).Import(File.ReadAllText(import));   // checks it before it is kept
                string edit = EditFile(game, level);
                if (what == "unchanged")
                {
                    if (File.Exists(edit)) File.Delete(edit);
                }
                else if (!string.Equals(Path.GetFullPath(import), Path.GetFullPath(edit), StringComparison.OrdinalIgnoreCase))
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(edit));
                    File.Copy(import, edit, true);
                }
                PropMoves.Write(game, file);
                Console.WriteLine($"{level} collision: {what}.");
                if (what != "unchanged")
                    Console.WriteLine("Written into the level's copy in the mods folder. Undo with: dcotemod level collision " + level + " --reset");
                return 0;
            }
            var col = Of(game, level, opts.Flag("game-only"));
            if (opts.Flag("points"))
            {
                var sb = new StringBuilder();
                foreach (var v in col.Vertices)
                    sb.Append(string.Format(ic, "{0:0.###},{1:0.###},{2:0.###}\n", v.X / 100, v.Y / 100, v.Z / 100));
                Console.Write(sb.ToString());
                return 0;
            }
            if (opts.Get("obj") is string objFile)
            {
                string text = col.ToObj(level);
                if (objFile == "-") Console.Write(text);
                else
                {
                    string dir = Path.GetDirectoryName(Path.GetFullPath(objFile));
                    if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
                    File.WriteAllText(objFile, text);
                    Console.WriteLine($"Wrote {objFile}: {col.Vertices.Count()} corners, {col.TriangleCount} triangles");
                }
                return 0;
            }
            Console.WriteLine($"{level} collision: {col.Vertices.Count()} corners in {col.Blocks.Count} block(s), {col.TriangleCount} triangles, {col.Leaves().Count()} leaves of up to {LeafSize}, {col.Pairs.Count} pairs, B {col.B}");
            Console.WriteLine(string.Format(ic, "  box {0:0.##},{1:0.##},{2:0.##} to {3:0.##},{4:0.##},{5:0.##} m", col.Min.X / 100, col.Min.Y / 100, col.Min.Z / 100, col.Max.X / 100, col.Max.Y / 100, col.Max.Z / 100));
            var surfaces = col.Leaves().SelectMany(l => l.Tris).GroupBy(t => t.Surface).OrderByDescending(g => g.Count());
            Console.WriteLine("  surfaces: " + string.Join(", ", surfaces.Select(g => $"{g.Key} ({g.Count()})")));
            Console.WriteLine($"  physics object shapes after the tree: {col.Tail.Length} bytes (kept as they are)");
            if (Edited(game).Contains(level))
                Console.WriteLine("  you have edited this level's collision (dcotemod level collision " + level + " --reset to undo); --game-only shows the game's");
            else if (!opts.Flag("game-only") && Moved(game, level) is List<CollisionBody> bodies)
                Console.WriteLine($"  following your moved props and room parts: {Of(game, level).Follow(bodies)}; --game-only shows the game's");
            return 0;
        }
    }
}
