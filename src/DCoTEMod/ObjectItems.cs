// DCoTE-mods - the separate things an object keeps in one place: the weapons and items of common.xbd.
//
//   dcotemod model items <archive> [<n>]   the items of object n (or of every object), one per line:
//                                           <n>.<node><tab><triangles><tab><size x,y,z m><tab><nodes id>
//                                           and <n>.rest for what is left (an arm, a body), when anything is
//
// Some objects are a store of things the game shows one at a time: the weapons the player can hold (all at the
// hand), the pickups, the ammunition of each kind. Their nodes sit on top of each other, so drawn together they are
// a pile. A pile is a node whose drawn children mostly overlap (most pairs share half the smaller one's box, and
// are within four times each other's size); each child is an item. Objects without a pile (a body, a set of furniture) are not split.
// dcotemod model export <archive> <n>.<node> exports one item, at the middle; --spread exports the object with its
// items side by side.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class ObjectItems
    {
        private const float Metre = 100f;

        /// <summary>The items of every pile in the object (empty when it has none), in the file's order.</summary>
        public static List<XbdNode> Split(XbdObject o)
        {
            var r = new List<XbdNode>();
            var root = o.Nodes.FirstOrDefault(n => n.Parent < 0);
            if (root == null) return r;
            var kids = o.Nodes.Where(n => n.Parent >= 0).ToLookup(n => n.Parent);
            var drawnNodes = o.Shapes.Select(o.NodeFor).Where(n => n != null).Select(n => n.Index).ToHashSet();
            var draws = new Dictionary<int, bool>();
            bool Draws(XbdNode n)
            {
                if (draws.TryGetValue(n.Index, out bool d)) return d;
                d = drawnNodes.Contains(n.Index) || kids[n.Index].Any(Draws);
                draws[n.Index] = d;
                return d;
            }
            void Find(XbdNode n)
            {
                var parts = kids[n.Index].Where(Draws).ToList();
                if (parts.Count >= 2 && IsPile(o, parts))
                {
                    r.AddRange(parts);
                    return;
                }
                foreach (var p in parts) Find(p);
            }
            Find(root);
            return r;
        }

        private static (Vector3 Lo, Vector3 Hi) Box(XbdObject o, XbdNode n)
        {
            var c = PropMoves.ShapeCorners(o, PropMoves.Subtree(o, n));
            return c.Count == 0 ? (Vector3.Zero, Vector3.Zero) : (c.Aggregate(Vector3.Min), c.Aggregate(Vector3.Max));
        }

        private static float Volume((Vector3 Lo, Vector3 Hi) b)
        {
            var d = b.Hi - b.Lo;
            return d.X * d.Y * d.Z;
        }

        private static bool IsPile(XbdObject o, List<XbdNode> parts)
        {
            var boxes = parts.Select(p => Box(o, p)).ToList();
            int pairs = 0, close = 0;
            for (int i = 0; i < boxes.Count; i++)
                for (int j = i + 1; j < boxes.Count; j++)
                {
                    pairs++;
                    var a = boxes[i];
                    var b = boxes[j];
                    // on top of each other: most of the smaller box inside the larger, and of a like size (a
                    // skeleton's box holds a small part beside it without the two being a pile)
                    var lo = Vector3.Max(a.Lo, b.Lo);
                    var hi = Vector3.Min(a.Hi, b.Hi);
                    var both = Vector3.Max(hi - lo, Vector3.Zero);
                    float shared = both.X * both.Y * both.Z;
                    float va = Volume(a), vb = Volume(b);
                    float da = (a.Hi - a.Lo).Length(), db = (b.Hi - b.Lo).Length();
                    if (Math.Min(va, vb) > 0 && shared >= 0.5f * Math.Min(va, vb) && Math.Max(da, db) <= 4 * Math.Min(da, db)) close++;
                }
            return pairs > 0 && close * 2 > pairs;
        }

        /// <summary>The shapes each item draws, and the rest ("rest"): what model export --spread lays out.</summary>
        public static List<(string Id, HashSet<XbdShape> Shapes)> Groups(XbdObject o)
        {
            var r = new List<(string, HashSet<XbdShape>)>();
            var taken = new HashSet<XbdShape>();
            foreach (var item in Split(o))
            {
                var nodes = PropMoves.Subtree(o, item).ToHashSet();
                var mine = o.Shapes.Where(s => o.NodeFor(s) is XbdNode n && nodes.Contains(n)).ToHashSet();
                if (mine.Count == 0) continue;
                taken.UnionWith(mine);
                r.Add(($"{o.Index}.{item.Index}", mine));
            }
            var rest = o.Shapes.Where(s => !taken.Contains(s)).ToHashSet();
            if (r.Count == 0 || rest.Count == 0) return r;
            // what is left is often more things laid side by side (common's two-handed weapons beside the pile):
            // each branch that holds no item is a thing of its own, named by the branch's top node
            var itemNodes = Split(o).SelectMany(i => PropMoves.Subtree(o, i)).Select(n => n.Index).ToHashSet();
            var byIndex = o.Nodes.ToDictionary(n => n.Index);
            var hasItem = new Dictionary<int, bool>();
            bool HoldsItem(XbdNode n)
            {
                if (hasItem.TryGetValue(n.Index, out bool h)) return h;
                h = PropMoves.Subtree(o, n).Any(c => itemNodes.Contains(c.Index));
                hasItem[n.Index] = h;
                return h;
            }
            var branches = new Dictionary<int, HashSet<XbdShape>>();
            var left = new HashSet<XbdShape>();
            foreach (var sh in o.Shapes.Where(rest.Contains))
            {
                var n = o.NodeFor(sh);
                if (n == null || HoldsItem(n))
                {
                    left.Add(sh);   // on a node above the items
                    continue;
                }
                while (n.Parent >= 0 && byIndex.TryGetValue(n.Parent, out var up) && !HoldsItem(up)) n = up;
                if (!branches.TryGetValue(n.Index, out var set)) branches[n.Index] = set = new HashSet<XbdShape>();
                set.Add(sh);
            }
            var extra = branches.OrderBy(b => b.Key).Select(b => ($"{o.Index}.{b.Key}", b.Value)).ToList();
            if (left.Count > 0) extra.Insert(0, ($"{o.Index}.rest", left));
            r.InsertRange(0, extra);
            return r;
        }

        /// <summary>The box the shapes take, in the object (game units).</summary>
        public static (Vector3 Lo, Vector3 Hi) Box(XbdObject o, IEnumerable<XbdShape> shapes)
        {
            var lo = new Vector3(float.MaxValue);
            var hi = new Vector3(float.MinValue);
            foreach (var sh in shapes)
            {
                var w = o.NodeFor(sh)?.World ?? Matrix4x4.Identity;
                float s = sh.Center[3];
                for (int k = 0; k < 8; k++)
                {
                    var p = Vector3.Transform(new Vector3(sh.Center[0] + ((k & 1) != 0 ? s : -s), sh.Center[1] + ((k & 2) != 0 ? s : -s),
                        sh.Center[2] + ((k & 4) != 0 ? s : -s)), w);
                    lo = Vector3.Min(lo, p);
                    hi = Vector3.Max(hi, p);
                }
            }
            return lo.X > hi.X ? (Vector3.Zero, Vector3.Zero) : (lo, hi);
        }

        /// <summary>Where each group goes for --spread: in rows on the ground (the game's X and Y, Z is up), the rows
        /// about as wide as they are deep all together, each item centred in its place and at the same height.</summary>
        public static Dictionary<XbdShape, Vector3> Spread(XbdObject o, List<(string Id, HashSet<XbdShape> Shapes)> groups)
        {
            var boxes = groups.Select(g => Box(o, g.Shapes)).ToList();
            float Gap(float w) => Math.Max(0.15f * Metre, w * 0.15f);
            float area = boxes.Sum(b => (b.Hi.X - b.Lo.X + Gap(b.Hi.X - b.Lo.X)) * (b.Hi.Y - b.Lo.Y + Gap(b.Hi.Y - b.Lo.Y)));
            float widest = boxes.Count == 0 ? 0 : boxes.Max(b => b.Hi.X - b.Lo.X + Gap(b.Hi.X - b.Lo.X));
            float rowWidth = Math.Max(widest, (float)Math.Sqrt(area) * 1.2f);
            // rows: items left to right until the row is full
            var at = new Vector3[boxes.Count];
            float x = 0, y = 0, deepest = 0, wide = 0;
            var row = new List<int>();
            void EndRow()
            {
                foreach (int k in row) at[k].Y = y - deepest / 2;
                y -= deepest;
                row.Clear();
                deepest = 0;
                x = 0;
            }
            for (int k = 0; k < boxes.Count; k++)
            {
                var (lo, hi) = boxes[k];
                float w = hi.X - lo.X + Gap(hi.X - lo.X), d = hi.Y - lo.Y + Gap(hi.Y - lo.Y);
                if (row.Count > 0 && x + w > rowWidth) EndRow();
                at[k].X = x + w / 2;
                x += w;
                wide = Math.Max(wide, x);
                deepest = Math.Max(deepest, d);
                row.Add(k);
            }
            if (row.Count > 0) EndRow();
            // the whole set's middle at the origin
            var shift = new Vector3(-wide / 2, -y / 2, 0);
            var r = new Dictionary<XbdShape, Vector3>();
            for (int k = 0; k < groups.Count; k++)
            {
                var (lo, hi) = boxes[k];
                var by = at[k] + shift - (lo + hi) / 2;
                foreach (var sh in groups[k].Shapes) r[sh] = by;
            }
            return r;
        }

        /// <summary>The items of object index, or of every object when index is null.</summary>
        public static int List(XbdLevel x, int? index)
        {
            var objects = index is int n
                ? new List<XbdObject> { x.Objects.FirstOrDefault(v => v.Index == n) ?? throw new ToolException($"{x.Name} has no object {n}") }
                : x.Objects;
            foreach (var o in objects)
            foreach (var (id, shapes) in Groups(o))
            {
                var (lo, hi) = Box(o, shapes);
                var size = (hi - lo) / Metre;
                int tris = shapes.Sum(s => s.Triangles().Count());
                string node = id.EndsWith(".rest") ? "" : o.Nodes.First(n => n.Index == int.Parse(id.Substring(id.IndexOf('.') + 1))).Id.ToString(CultureInfo.InvariantCulture);
                Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}\t{1}\t{2:0.##},{3:0.##},{4:0.##}\t{5}", id, tris, size.X, size.Y, size.Z, node));
            }
            return 0;
        }
    }
}
