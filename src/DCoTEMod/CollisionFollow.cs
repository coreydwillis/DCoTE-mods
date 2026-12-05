// DCoTE-mods - collision that follows moved props, items, pieces and room parts.
// The level's collision (PHYS, see Collision.cs) is a mesh of its own: it doesn't know which prop or room part a
// triangle belongs to. So each moved thing is a body (its drawn vertices where the game has them, and its move as a
// matrix), and a collision triangle goes with the body it lies on:
//   - every corner within 30 cm of one of its drawn vertices;
//   - and, for a small body (at most 5 m across), inside its box grown by 10 cm.
// A triangle that fits several bodies goes with the smallest. The game's tree is kept and its boxes fitted again;
// corners shared with triangles that stay are copied, so nothing else is pulled along.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal sealed class CollisionBody
    {
        public string Id;
        public Vector3 Min = new Vector3(float.MaxValue), Max = new Vector3(float.MinValue);
        public Matrix4x4 Move;   // row vectors, game units
        public readonly List<Vector3> Points = new List<Vector3>();
        private Dictionary<(int, int, int), List<Vector3>> grid;

        public const float SmallSize = 500f, BoxSlack = 10f, Near = 30f;

        public void Add(Vector3 p)
        {
            Points.Add(p);
            Min = Vector3.Min(Min, p);
            Max = Vector3.Max(Max, p);
        }

        public float Volume { get { var s = Vector3.Max(Max - Min, new Vector3(1)); return s.X * s.Y * s.Z; } }
        public bool Small => Vector3.Max(Max - Min, Vector3.Zero) is var s && Math.Max(s.X, Math.Max(s.Y, s.Z)) <= SmallSize;

        private static (int, int, int) Cell(Vector3 p) => ((int)MathF.Floor(p.X / Near), (int)MathF.Floor(p.Y / Near), (int)MathF.Floor(p.Z / Near));

        /// <summary>Whether a collision corner lies on this body.</summary>
        public bool Holds(Vector3 c)
        {
            float slack = Small ? BoxSlack : Near;
            if (c.X < Min.X - slack || c.Y < Min.Y - slack || c.Z < Min.Z - slack || c.X > Max.X + slack || c.Y > Max.Y + slack || c.Z > Max.Z + slack)
                return false;
            if (grid == null)
            {
                grid = new Dictionary<(int, int, int), List<Vector3>>();
                foreach (var p in Points)
                {
                    if (!grid.TryGetValue(Cell(p), out var l)) grid[Cell(p)] = l = new List<Vector3>();
                    l.Add(p);
                }
            }
            // a vertex within Near is in this cell or one next to it (a cell is Near wide); then check the distance
            var (x, y, z) = Cell(c);
            for (int dx = -1; dx <= 1; dx++)
                for (int dy = -1; dy <= 1; dy++)
                    for (int dz = -1; dz <= 1; dz++)
                        if (grid.TryGetValue((x + dx, y + dy, z + dz), out var l) && l.Any(p => Vector3.DistanceSquared(p, c) <= Near * Near))
                            return true;
            return false;
        }
    }

    internal static class CollisionFollow
    {
        /// <summary>The level's moved things as bodies, from the moves list (PropMoves.Load).</summary>
        public static List<CollisionBody> Bodies(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            var r = new List<CollisionBody>();
            if (moves == null || moves.Count == 0) return r;
            if (moves.Keys.Any(k => RoomParts.Parse(k, out _, out _)))
                r.AddRange(RoomBodies(game, level, moves));
            if (moves.Keys.Any(k => !RoomParts.Parse(k, out _, out _) && !PropMoves.IsCopy(k, out _, out _)))
                r.AddRange(PropBodies(game, level, moves));
            return r.Where(b => b.Points.Count > 0 && !b.Move.IsIdentity).ToList();
        }

        /// <summary>Everything the level draws, unmoved, as bodies: each room part, and each prop's item (or loose shape)
        /// per node. Collision on none of them is loose (CollisionPieces.cs).</summary>
        public static List<CollisionBody> AllBodies(string game, string level)
        {
            var r = new List<CollisionBody>();
            string folder = RoomParts.Folder(game, level);
            if (folder != null)
            {
                var lvl = NafLevel.Load(folder, true);
                byte[] orig = lvl.Original;
                foreach (var p in RoomParts.Find(lvl))
                {
                    var b = new CollisionBody { Id = p.Id, Move = Matrix4x4.Identity };
                    foreach (var (vb, i) in p.Vertices) b.Add(RoomParts.Position(lvl, orig, lvl.Rooms[p.Room], vb, i));
                    r.Add(b);
                }
            }
            var x = XbdLevel.Load(game, level, true);
            foreach (var o in x.Objects)
            {
                var byNode = new Dictionary<int, CollisionBody>();
                foreach (var s in o.Shapes)
                {
                    var node = o.NodeFor(s);
                    if (node == null || s.Buffer < 0) continue;
                    if (!byNode.TryGetValue(node.Index, out var b))
                        byNode[node.Index] = b = new CollisionBody { Id = $"{o.Index}:{node.Index}", Move = Matrix4x4.Identity };
                    for (int i = 0; i < s.VertexCount; i++) b.Add(Vector3.Transform(PropPieces.Local(x, s, i), node.World));
                }
                r.AddRange(byNode.Values);
            }
            return r.Where(b => b.Points.Count > 0).ToList();
        }

        private static IEnumerable<CollisionBody> RoomBodies(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            string folder = RoomParts.Folder(game, level);
            if (folder == null) yield break;
            var lvl = NafLevel.Load(folder, true);
            byte[] orig = lvl.Original;
            foreach (var g in RoomParts.Find(lvl).GroupBy(p => p.Room))
            {
                moves.TryGetValue($"R{g.Key}", out var whole);
                var roomMid = (g.Select(p => p.Min).Aggregate(Vector3.Min) + g.Select(p => p.Max).Aggregate(Vector3.Max)) / 2;
                var room = lvl.Rooms[g.Key];
                foreach (var p in g)
                {
                    bool own = moves.TryGetValue(p.Id, out var m);
                    if (!own && whole.None) continue;
                    var b = new CollisionBody
                    {
                        Id = p.Id,
                        Move = (own ? PropMoves.Turn(p.Middle, m) : Matrix4x4.Identity) * (whole.None ? Matrix4x4.Identity : PropMoves.Turn(roomMid, whole)),
                    };
                    foreach (var (vb, i) in p.Vertices) b.Add(RoomParts.Position(lvl, orig, room, vb, i));
                    yield return b;
                }
            }
        }

        private static IEnumerable<CollisionBody> PropBodies(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            var x = XbdLevel.Load(game, level, true);
            var pieces = PropPieces.All(x);
            foreach (var o in x.Objects)
            {
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                // each node's move: its item's, about the item's middle, then the whole prop's (as PropMoves.Apply)
                var turn = o.Nodes.ToDictionary(n => n.Index, n => Matrix4x4.Identity);
                var itemOf = new Dictionary<int, string>();
                foreach (var item in PropMoves.Items(o))
                {
                    var nodes = PropMoves.Subtree(o, item);
                    foreach (var n in nodes) itemOf[n.Index] = $"{o.Index}.{item.Index}";
                    if (!moves.TryGetValue($"{o.Index}.{item.Index}", out var im)) continue;
                    var t = PropMoves.Turn(PropMoves.ItemPivot(o, item, nodes), im);
                    foreach (var n in nodes) turn[n.Index] = turn[n.Index] * t;
                }
                if (moves.TryGetValue(o.Index.ToString(), out var m))
                {
                    var t = PropMoves.Turn(PropMoves.Pivot(o, root), m);
                    foreach (var n in o.Nodes) turn[n.Index] = turn[n.Index] * t;
                }
                // a body per moved item (or the prop's loose shapes), and per moved piece on top of it
                var byItem = new Dictionary<string, CollisionBody>();
                foreach (var s in o.Shapes)
                {
                    var node = o.NodeFor(s);
                    if (node == null || s.Buffer < 0 || turn[node.Index].IsIdentity) continue;
                    string key = itemOf.TryGetValue(node.Index, out var it) ? it : o.Index.ToString();
                    if (!byItem.TryGetValue(key + "|" + node.Index, out var b))
                        byItem[key + "|" + node.Index] = b = new CollisionBody { Id = key, Move = turn[node.Index] };
                    for (int i = 0; i < s.VertexCount; i++) b.Add(Vector3.Transform(PropPieces.Local(x, s, i), node.World));
                }
                foreach (var b in byItem.Values) yield return b;
                foreach (var (itemId, list) in pieces)
                {
                    if (!itemId.StartsWith(o.Index + ".")) continue;
                    foreach (var pc in list)
                    {
                        if (!moves.TryGetValue(pc.Id, out var pm)) continue;
                        foreach (var s in pc.Triangles.Keys)
                        {
                            var node = o.NodeFor(s);
                            if (node == null) continue;
                            var b = new CollisionBody { Id = pc.Id, Move = PropMoves.Turn(pc.Middle, pm) * turn[node.Index] };
                            foreach (var (vs, i) in pc.Vertices)
                                if (vs == s) b.Add(Vector3.Transform(PropPieces.Local(x, s, i), node.World));
                            yield return b;
                        }
                    }
                }
            }
        }
    }
}
