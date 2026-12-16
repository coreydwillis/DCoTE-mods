// DCoTE-mods - moving props (the objects of a level's DYNL chunk):
//   dcotemod model move <LEVEL> <n>[.k] --by X,Y,Z [--turn DEG] [--scale F]   move prop n (or its item k) by X,Y,Z
//                                                               metres (Z is up), turn it about its own middle and
//                                                               scale it, adding to any earlier move
//   dcotemod model move <LEVEL> <n>[.k] --set X,Y,Z,DEG[,F[,TILT,ROLL]]  the whole move at once, replacing an earlier
//                                                               one; TILT and ROLL turn it about the game's X and Y
//   dcotemod model move <LEVEL> <n> --reset | --all             put it (or every prop) back
//   dcotemod model move <LEVEL> <id> --remove | --restore       take it out of the level (shrunk to nothing where it
//                                                               is, with its collision), or bring it back
//   dcotemod model move <LEVEL> C<n>-<k> --set ...              copy k of prop n (k = 1, 2, ...): a second copy of the
//                                                               whole prop, placed by its move from where prop n is in
//                                                               the game (a zero move keeps it, on top of prop n);
//                                                               --reset deletes the copy (experimental, see Apply)
//   dcotemod model move <LEVEL> C<n>.<i>-<k> --set ...          copy k of item i of prop n: the prop's record again,
//                                                               with everything but the item shrunk to nothing
//   dcotemod model moves [--json]                               the props moved so far
//   dcotemod model places <LEVEL> [--pieces] [--rooms]          where each prop and item is: n[.k], middle X,Y,Z and
//                                                               size W,D,H in metres (the game's own place, before any
//                                                               move), its parts, and the meshes it draws; with
//                                                               --rooms also each room (Rr) and room part (Rr.k), with
//                                                               its triangle count (see RoomParts.cs); with --pieces
//                                                               the pieces of items that draw several separate
//                                                               things, n.k/p (see PropPieces.cs)
// A prop is placed by the matrices of its nodes in DYNL (see docs/formats/levels-and-objects.md): the moved copy of
// the level's .xbd goes to <game>\mods\Resources\Xbox, the same file text edits write, so both are applied together
// (GameText.Apply calls Apply here). The game's own files are not changed. Moves are listed in
// <game>\mods\.dcotemod-moves.json in game units (centimetres), degrees and a scale ([x, y, z, turn],
// [x, y, z, turn, scale], [x, y, z, turn, scale, tilt, roll], or with an eighth value 1 when it is removed). A moved item turns and scales about the middle of the box its parts fit in, the "middle"
// that places gives; a moved item of a moved prop moves with the prop.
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

        public struct Move
        {
            public Vector3 By; public float Turn;
            public float Scale;   // 0 for none (1)
            public float Tilt, Roll;   // degrees about the game's X and Y, before the turn
            public bool Removed;       // taken out of the level: shrunk to nothing about its middle (Turn)
            public float Size => Scale == 0 ? 1 : Scale;
            public bool None => By == Vector3.Zero && Turn == 0 && (Scale == 0 || Scale == 1) && Tilt == 0 && Roll == 0 && !Removed;
            public JsonArray Json(float unit) => Removed
                ? new JsonArray(By.X / unit, By.Y / unit, By.Z / unit, Turn, Size, Tilt, Roll, 1)
                : Tilt != 0 || Roll != 0
                ? new JsonArray(By.X / unit, By.Y / unit, By.Z / unit, Turn, Size, Tilt, Roll)
                : Scale == 0 || Scale == 1
                ? new JsonArray(By.X / unit, By.Y / unit, By.Z / unit, Turn)
                : new JsonArray(By.X / unit, By.Y / unit, By.Z / unit, Turn, Scale);
        }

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
                            m[kv.Key.ToString()] = kv.Value.Json(Metre);
                        o[lv.Key] = m;
                    }
                    Console.WriteLine(o.ToJsonString());
                    return 0;
                }
                foreach (var lv in moves)
                    foreach (var kv in lv.Value)
                        Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}\t{1}\t{2:0.###},{3:0.###},{4:0.###}\t{5:0.#}\t{6:0.###}",
                            lv.Key, kv.Key, kv.Value.By.X / Metre, kv.Value.By.Y / Metre, kv.Value.By.Z / Metre, kv.Value.Turn, kv.Value.Size));
                return 0;
            }
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            if (!moves.TryGetValue(level, out var mine)) moves[level] = mine = new Dictionary<string, Move>();
            if (opts.Flag("all")) mine.Clear();
            else
            {
                // "n" moves prop n as a whole; "n.k" moves one item of it, node k (dcotemod model places); "Rr" a whole
                // room and "Rr.k" one part of it (dcotemod model places --rooms)
                string id = opts.Arg(2, "prop number");
                if (RoomParts.IsCopy(id, out int copyRoom, out int copyPart, out int copyK))
                {
                    id = $"CR{copyRoom}.{copyPart}-{copyK}";
                    if (!RoomParts.Exists(game, level, $"R{copyRoom}.{copyPart}")) throw new ToolException($"{level} has no room part R{copyRoom}.{copyPart} to copy (dcotemod model places {level} --rooms)");
                }
                else if (IsCopy(id, out int copyOf, out int copyItem, out _))
                {
                    var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
                    string what = copyItem < 0 ? copyOf.ToString() : $"{copyOf}.{copyItem}";
                    if (!Exists(props, what)) throw new ToolException($"{level} has no prop or item {what} to copy (dcotemod model places {level})");
                }
                else if (UsePoints.IsUse(id, out int use))
                {
                    var dobs = Chunk(File.ReadAllBytes(file), "DOBS").ToArray();
                    if (use >= UsePoints.Read(dobs).Count) throw new ToolException($"{level} has no use point {id} (dcotemod level uses {level})");
                }
                else if (PropPieces.IsPiece(id))
                {
                    if (!PropPieces.Exists(game, level, id)) throw new ToolException($"{level} has no piece {id} (dcotemod model places {level} --pieces)");
                }
                else if (RoomParts.Parse(id, out int room, out int part))
                {
                    id = part < 0 ? $"R{room}" : $"R{room}.{part}";
                    if (!RoomParts.Exists(game, level, id)) throw new ToolException($"{level} has no room or room part {id} (dcotemod model places {level} --rooms)");
                }
                else
                {
                    var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
                    if (!Exists(props, id)) throw new ToolException($"{level} has no prop or item {id} (dcotemod model places {level})");
                }
                if (opts.Flag("reset")) mine.Remove(id);
                else
                {
                    mine.TryGetValue(id, out var m);
                    if (opts.Get("set") is string set)
                    {
                        var p = set.Split(',');
                        if (p.Length < 4 || p.Length > 8 || p.Length == 6 || !p.All(v => float.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out _)))
                            throw new ToolException("--set takes X,Y,Z,TURN, X,Y,Z,TURN,SCALE or X,Y,Z,TURN,SCALE,TILT,ROLL[,REMOVED] (metres, degrees, times, 1 for removed), such as 0,0,1.5,90,1");
                        m = new Move { By = new Vector3(F(p[0]), F(p[1]), F(p[2])) * Metre, Turn = ((F(p[3]) % 360) + 360) % 360,
                                       Scale = p.Length >= 5 ? F(p[4]) : 0, Tilt = p.Length >= 7 ? Deg(F(p[5])) : 0, Roll = p.Length >= 7 ? Deg(F(p[6])) : 0,
                                       Removed = p.Length == 8 && F(p[7]) != 0 };
                    }
                    if (opts.Get("by") is string by)
                    {
                        var p = by.Split(',');
                        if (p.Length != 3 || !p.All(v => float.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out _)))
                            throw new ToolException("--by takes X,Y,Z in metres, such as 0,0,1.5");
                        m.By += new Vector3(F(p[0]), F(p[1]), F(p[2])) * Metre;
                    }
                    if (opts.Get("turn") is string t)
                        m.Turn = ((m.Turn + F(t)) % 360 + 360) % 360;
                    if (opts.Get("scale") is string sc)
                        m.Scale = m.Size * F(sc);
                    if (opts.Flag("remove")) m.Removed = true;
                    if (opts.Flag("restore")) m.Removed = false;
                    if (m.Scale is < 0.01f and not 0 or > 100f) throw new ToolException("the scale is between 0.01 and 100");
                    if (m.None && !IsCopy(id, out _, out _) && !RoomParts.IsCopy(id)) mine.Remove(id); else mine[id] = m;   // a copy stays, even unmoved
                }
            }
            if (mine.Count == 0) moves.Remove(level);
            Save(game, moves);
            Write(game, file);
            moves.TryGetValue(level, out var now);
            foreach (string note in RoomParts.Write(game, level, now).Concat(PropPieces.Write(game, level, now)))
                Console.WriteLine("Note: " + note);
            Console.WriteLine(moves.ContainsKey(level) ? $"{level}: {moves[level].Count} prop(s) or part(s) moved." : $"{level}: no props moved.");
            if (!Game.HasModsHook(game))
                Console.WriteLine("Note: neither the DCoTE Launcher nor DCoTEHook is installed, so the game won't read the mods folder yet.");
            return 0;
        }

        /// <summary>dcotemod model places LEVEL: each prop's number, middle and size in metres, as the game places it.</summary>
        public static int Places(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            // --moved: the mods folder's copy, with the moves in it (to check them)
            string read = opts.Flag("moved") && File.Exists(Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, file))) ? Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, file)) : file;
            var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(read), "DYNL").ToArray(), level);
            if (opts.Flag("ids"))   // --ids: how the level numbers its nodes (dense or not, repeated or not)
            {
                var all = props.SelectMany(p => p.Nodes.Select(n => (p, n))).ToList();
                var ids = all.Where(x => x.n.Id != 0xFFFF).Select(x => x.n.Id).ToList();
                Console.WriteLine($"objects {props.Count}, nodes {all.Count}, with id {ids.Count}, distinct {ids.Distinct().Count()}, min {ids.DefaultIfEmpty(0).Min()}, max {ids.DefaultIfEmpty(0).Max()}");
                int gaps = 0;
                var set = ids.ToHashSet();
                for (int i = 0; i <= ids.DefaultIfEmpty(0).Max(); i++) if (!set.Contains(i)) gaps++;
                Console.WriteLine($"ids missing below max: {gaps}");
                int k = 0;
                foreach (var (p, n) in all.Take(40))
                    Console.WriteLine($"  obj {p.Index} node {n.Index} type {n.Type} id {n.Id} (running index {k++})");
                foreach (var p in props)
                    Console.WriteLine($"obj {p.Index}: nodes {p.Nodes.Count}, ids {string.Join(",", p.Nodes.Select(n => n.Id).Take(12))}, meshes {string.Join(",", p.Shapes.Select(s => s.Mesh).Take(8))}");
                return 0;
            }
            foreach (var o in props)
            {
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                var pts = o.Shapes.Select(sh => Vector3.Transform(new Vector3(sh.Center[0], sh.Center[1], sh.Center[2]), o.NodeFor(sh)?.World ?? root.World)).ToList();
                var mid = Pivot(o, root);
                var size = pts.Count > 1 ? pts.Aggregate(Vector3.Max) - pts.Aggregate(Vector3.Min) : Vector3.Zero;
                Line(o.Index.ToString(), mid, size, o.Shapes.Count, "");
                foreach (var item in Items(o))
                {
                    var nodes = Subtree(o, item);
                    int parts = ShapeMiddles(o, nodes).Count;
                    if (parts == 0) continue;   // helpers with nothing drawn
                    var c = ShapeCorners(o, nodes);
                    var lo = c.Aggregate(Vector3.Min);
                    var hi = c.Aggregate(Vector3.Max);
                    Line($"{o.Index}.{item.Index}", (lo + hi) / 2, hi - lo, parts, string.Join(",", Meshes(o, nodes)));
                }
            }
            if (opts.Flag("pieces"))
            {
                // the items made of several separate things: 4.62/0, 4.62/1, ...
                var x = XbdLevel.Load(game, level, true);
                foreach (var (item, pieces) in PropPieces.All(x))
                    foreach (var pc in pieces)
                        Line(pc.Id, pc.Middle, pc.Max - pc.Min, pc.TriangleCount, "");
            }
            if (opts.Flag("rooms"))
                RoomParts.Places(game, level, Line);   // the rooms and their parts: R3, R3.0, R3.1, ...
            return 0;
        }

        /// <summary>dcotemod model tree LEVEL n[.k]: the nodes of a prop (or of one item), indented under their parents,
        /// with what each draws: its shapes, their meshes and triangles, and the middle of its parts in metres.</summary>
        public static int Tree(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            string id = opts.Arg(2, "prop number");
            // common.xbd keeps its objects in DYNC (the weapons and items every level shares)
            bool character = id.StartsWith("c", StringComparison.OrdinalIgnoreCase);   // c8: a character's skeleton
            if (character) id = id.Substring(1);
            var xl = character ? XbdLevel.Load(game, level) : null;
            var props = character ? xl.Characters
                : level == "COMMON" ? XbdLevel.Load(game, "common").Objects
                : XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
            var p = id.Split('.');
            var o = int.TryParse(p[0], out int oi) ? props.FirstOrDefault(x => x.Index == oi) : null;
            if (o == null) throw new ToolException($"{level} has no prop {p[0]}");
            var top = p.Length > 1 && int.TryParse(p[1], out int k) ? o.Nodes.FirstOrDefault(n => n.Index == k) : o.Nodes.FirstOrDefault(n => n.Parent < 0);
            if (top == null) throw new ToolException($"prop {p[0]} has no node {id}");
            var items = Items(o).Select(n => n.Index).ToHashSet();
            var depth = new Dictionary<int, int> { [top.Index] = 0 };
            foreach (var n in Subtree(o, top))
            {
                int d = n == top ? 0 : depth[n.Parent] + 1;
                depth[n.Index] = d;
                var shapes = o.Shapes.Where(sh => o.NodeFor(sh) == n).ToList();
                string draws = shapes.Count == 0 ? "" : string.Format(CultureInfo.InvariantCulture, "  {0} shape(s), mesh {1}, {2} triangles, at {3}",
                    shapes.Count, string.Join(",", shapes.Select(sh => sh.Mesh).Distinct()), shapes.Sum(sh => sh.Triangles().Count()),
                    Fmt(ShapeMiddles(o, new List<XbdNode> { n }).Aggregate(Vector3.Zero, (a, b) => a + b) / Math.Max(1, shapes.Count) / Metre));
                if (character)
                {
                    var parts = o.Shapes.Where(sh => o.NodeFor(sh) == n).Select(sh => $"{sh.Part} ({sh.Kind}" +
                        (sh.Kind == "skinned" && sh.TextureSet < o.TextureSets.Count && xl != null
                            ? $", texture {o.TextureSets[sh.TextureSet].Diffuse} (slot {xl.TextureSlot(o.TextureSets[sh.TextureSet].Diffuse)}), normal map {sh.NormalMap} (slot {xl.TextureSlot(sh.NormalMap)})" : "") + ")");
                    var w = n.World;
                    Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}node {1} (type {2}, id {3})  at {4}  axes {5:0.##},{6:0.##},{7:0.##} / {8:0.##},{9:0.##},{10:0.##} / {11:0.##},{12:0.##},{13:0.##}{14}",
                        new string(' ', 2 * d), n.Index, n.Type, n.Id, Fmt(n.World.Translation / Metre),
                        w.M11, w.M12, w.M13, w.M21, w.M22, w.M23, w.M31, w.M32, w.M33, parts.Any() ? "  draws " + string.Join(", ", parts) : ""));
                    continue;
                }
                Console.WriteLine($"{new string(' ', 2 * d)}node {n.Index} (type {n.Type}, id {n.Id}){(items.Contains(n.Index) ? "  [item]" : "")}{draws}");
            }
            return 0;
        }

        private static string Fmt(Vector3 v) => string.Format(CultureInfo.InvariantCulture, "{0:0.##},{1:0.##},{2:0.##}", v.X, v.Y, v.Z);

        private static void Line(string id, Vector3 mid, Vector3 size, int shapes, string meshes) =>
            Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0}\t{1:0.####},{2:0.####},{3:0.####}\t{4:0.##},{5:0.##},{6:0.##}\t{7}\t{8}",
                id, mid.X / Metre, mid.Y / Metre, mid.Z / Metre, size.X / Metre, size.Y / Metre, size.Z / Metre, shapes, meshes));

        /// <summary>The mesh numbers the nodes' shapes use: the level export names each mesh "Object n mesh m".</summary>
        private static IEnumerable<int> Meshes(XbdObject o, List<XbdNode> nodes)
        {
            var set = nodes.ToHashSet();
            return o.Shapes.Where(sh => o.NodeFor(sh) is XbdNode n && set.Contains(n)).Select(sh => sh.Mesh).Distinct().OrderBy(x => x);
        }

        /// <summary>Where an item turns and scales about: the middle of the box its parts fit in.</summary>
        internal static Vector3 ItemPivot(XbdObject o, XbdNode item, List<XbdNode> nodes)
        {
            var c = ShapeCorners(o, nodes);
            return c.Count == 0 ? item.World.Translation : (c.Aggregate(Vector3.Min) + c.Aggregate(Vector3.Max)) / 2;
        }

        private const float ItemSpan = 3 * Metre;   // a node wider than this, with several drawn parts below, is a group

        /// <summary>The placed items of a prop. A prop is a tree of nodes, often a whole floor's furniture and doors: a
        /// node is split into its children while it draws nothing itself, has more than one drawn child and spreads
        /// over more than a few metres; what is left are the single things (a chair, a door, a lamp).</summary>
        public static List<XbdNode> Items(XbdObject o)
        {
            var r = new List<XbdNode>();
            var root = o.Nodes.FirstOrDefault(n => n.Parent < 0);
            if (root == null) return r;
            var kids = o.Nodes.Where(n => n.Parent >= 0).ToLookup(n => n.Parent);
            var own = o.Shapes.Select(o.NodeFor).Where(n => n != null).GroupBy(n => n.Index).ToDictionary(g => g.Key, g => g.Count());
            var drawn = new Dictionary<int, List<Vector3>>();
            List<Vector3> Mids(XbdNode n) => drawn.TryGetValue(n.Index, out var m) ? m : drawn[n.Index] = ShapeMiddles(o, Subtree(o, n));
            void Split(XbdNode n, bool top)
            {
                var parts = kids[n.Index].Where(k => Mids(k).Count > 0).ToList();
                bool ownShapes = own.ContainsKey(n.Index);
                if (!ownShapes && parts.Count == 1) { Split(parts[0], top); return; }
                var m = Mids(n);
                float span = m.Count > 1 ? Vector3.Distance(m.Aggregate(Vector3.Min), m.Aggregate(Vector3.Max)) : 0;
                if (!ownShapes && parts.Count > 1 && span > ItemSpan)
                    foreach (var p in parts) Split(p, false);
                else if (m.Count > 0)
                    r.Add(n);
            }
            Split(root, true);
            return r;
        }

        /// <summary>The highest node above an item that holds only it: a chain of nodes with one child each and no shape
        /// of their own, below the prop's root. Moving that moves the same shapes, and keeps a DOBS object named on a
        /// wrapper node (the save point of an Elder Sign is the node above its symbol) with what it draws.</summary>
        public static XbdNode Wrapper(XbdObject o, XbdNode item)
        {
            var byIndex = o.Nodes.ToDictionary(n => n.Index);
            var shaped = o.Shapes.Select(o.NodeFor).Where(n => n != null).Select(n => n.Index).ToHashSet();
            var top = item;
            while (top.Parent >= 0 && byIndex.TryGetValue(top.Parent, out var up) && up.Parent >= 0 && !shaped.Contains(up.Index)
                   && o.Nodes.Count(n => n.Parent == up.Index) == 1)
                top = up;
            return top;
        }

        /// <summary>The box each item of a prop takes in the level, as the game places it (its vertices, read from x,
        /// the level loaded unmoved; a shape whose vertices can't be read counts by its corners), and the node its move
        /// starts at (the item's wrapper). Items that draw nothing have no box.</summary>
        internal static List<(UsePoints.Box Box, int Top)> ItemBoxes(XbdLevel x, XbdObject o)
        {
            var r = new List<(UsePoints.Box, int)>();
            foreach (var item in Items(o))
            {
                var top = Wrapper(o, item);
                var nodes = Subtree(o, top);
                var set = nodes.ToHashSet();
                var pts = new List<Vector3>();
                foreach (var sh in o.Shapes)
                {
                    if (o.NodeFor(sh) is not XbdNode n || !set.Contains(n)) continue;
                    if (sh.Kind == "skinned" || sh.Buffer < 0 || x == null || sh.Buffer >= x.Buffers.Count) { pts.AddRange(ShapeCorners(o, new List<XbdNode> { n })); continue; }
                    for (int i = 0; i < sh.VertexCount; i++)
                        pts.Add(Vector3.Transform(PropPieces.Local(x, sh, i), n.World));
                }
                if (pts.Count == 0) continue;
                r.Add((new UsePoints.Box { Id = $"{o.Index}.{item.Index}", Min = pts.Aggregate(Vector3.Min), Max = pts.Aggregate(Vector3.Max) }, top.Index));
            }
            return r;
        }

        /// <summary>A node and every node below it.</summary>
        public static List<XbdNode> Subtree(XbdObject o, XbdNode top)
        {
            var inside = new HashSet<int> { top.Index };
            var r = new List<XbdNode> { top };
            foreach (var n in o.Nodes)   // parents come before their children
                if (n.Parent >= 0 && inside.Contains(n.Parent) && inside.Add(n.Index)) r.Add(n);
            return r;
        }

        /// <summary>The middles of the shapes the given nodes place, in the level.</summary>
        private static List<Vector3> ShapeMiddles(XbdObject o, List<XbdNode> nodes)
        {
            var set = nodes.ToHashSet();
            var r = new List<Vector3>();
            foreach (var sh in o.Shapes)
            {
                var n = o.NodeFor(sh);
                if (n != null && set.Contains(n))
                    r.Add(Vector3.Transform(new Vector3(sh.Center[0], sh.Center[1], sh.Center[2]), n.World));
            }
            return r;
        }

        /// <summary>The corners of the boxes the shapes' vertices fit in (middle plus or minus the shape's scale),
        /// in the level: how much room the nodes' shapes take.</summary>
        internal static List<Vector3> ShapeCorners(XbdObject o, List<XbdNode> nodes)
        {
            var set = nodes.ToHashSet();
            var r = new List<Vector3>();
            foreach (var sh in o.Shapes)
            {
                var n = o.NodeFor(sh);
                if (n == null || !set.Contains(n)) continue;
                float w = sh.Center[3];
                for (int k = 0; k < 8; k++)
                    r.Add(Vector3.Transform(new Vector3(sh.Center[0] + ((k & 1) != 0 ? w : -w), sh.Center[1] + ((k & 2) != 0 ? w : -w),
                        sh.Center[2] + ((k & 4) != 0 ? w : -w)), n.World));
            }
            return r;
        }

        private static bool Exists(List<XbdObject> props, string id)
        {
            var p = id.Split('.');
            if (!int.TryParse(p[0], out int oi)) return false;
            var o = props.FirstOrDefault(x => x.Index == oi);
            if (o == null) return false;
            return p.Length == 1 || (p.Length == 2 && int.TryParse(p[1], out int k) && Items(o).Any(n => n.Index == k));
        }

        private static float F(string s) => float.Parse(s, NumberStyles.Float, CultureInfo.InvariantCulture);

        /// <summary>An angle as -180 to 180 for a tilt or roll, 0 to 360 kept for the turn by the caller.</summary>
        private static float Deg(float d) { d = ((d % 360) + 360) % 360; return d > 180 ? d - 360 : d; }

        /// <summary>Writes the level's copy in the mods folder from the game's own: text edits, then moves; or removes
        /// it when it has neither.</summary>
        public static void Write(string game, string file)
        {
            byte[] data = File.ReadAllBytes(file);
            byte[] changed = GameText.Rewritten(game, file, data);
            changed = Apply(game, file, changed ?? data) ?? changed;
            changed = Collision.Apply(game, file, changed ?? data) ?? changed;   // your collision for the level
            changed = UseAdds.Apply(game, Path.GetFileNameWithoutExtension(file).ToUpperInvariant(), changed ?? data) ?? changed;   // new use points: DOBS grows, so after the rest
            changed = CharacterCopies.Apply(game, Path.GetFileNameWithoutExtension(file).ToUpperInvariant(), changed ?? data) ?? changed;   // bodies from other levels: CHAR and RESL grow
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
            bool propsMoved = mine.Keys.Any(k => !RoomParts.Parse(k, out _, out _) && !RoomParts.IsCopy(k));   // only room parts: the level file changes only if use points move
            var props = XbdLevel.ParseObjects(Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), level);
            byte[] d = (byte[])data.Clone();
            int at = ChunkAt(d, "DYNL");
            if (at < 0) return null;
            var boxes = new List<UsePoints.Box>();   // every item's box, and the moved ones' moves, for the use points on them
            var art = XbdLevel.Load(game, level, true);
            var artOf = art.Objects.GroupBy(a => a.Index).ToDictionary(g => g.Key, g => g.First());
            foreach (var o in props)
            {
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                // where each node ends up in the level; a moved node's local matrix follows from its parent's
                // an item's own move first, about its own middle; then the whole prop's, as one piece
                var world = o.Nodes.ToDictionary(n => n.Index, n => n.World);
                var changed = new HashSet<int>();
                var removed = new HashSet<int>();
                foreach (var item in Items(o))
                {
                    if (!mine.TryGetValue($"{o.Index}.{item.Index}", out var im)) continue;
                    var nodes = Subtree(o, Wrapper(o, item));   // with the nodes that only hold it (an Elder Sign's save point)
                    var t = Turn(ItemPivot(o, item, nodes), im);
                    foreach (var n in nodes) { world[n.Index] = world[n.Index] * t; changed.Add(n.Index); if (im.Removed) removed.Add(n.Index); }
                }
                if (mine.TryGetValue(o.Index.ToString(), out var m))
                {
                    var t = Turn(Pivot(o, root), m);
                    foreach (var n in o.Nodes) { world[n.Index] = world[n.Index] * t; changed.Add(n.Index); if (m.Removed) removed.Add(n.Index); }
                }
                foreach (var b in artOf.TryGetValue(o.Index, out var ao) ? ItemBoxes(art, ao) : new List<(UsePoints.Box Box, int Top)>())
                {
                    boxes.Add(b.Box);
                    var top = o.Nodes.First(n => n.Index == b.Top);
                    if (!changed.Contains(top.Index) || !Matrix4x4.Invert(top.World, out var winv)) continue;
                    b.Box.Delta = winv * world[top.Index];
                    b.Box.Moved = true;
                    b.Box.Removed = removed.Contains(top.Index);
                }
                foreach (var n in o.Nodes)
                {
                    if (n.LocalAt < 0 || !changed.Contains(n.Index)) continue;
                    var local = n.Local;
                    if (n.Parent < 0) local = world[n.Index];
                    else if (!changed.Contains(n.Parent) && Matrix4x4.Invert(world[n.Parent], out var inv))
                        local = world[n.Index] * inv;   // the top of a moved item: relative to its parent, which stays
                    Put(d, at + n.LocalAt, local);
                    Put(d, at + n.LocalAt + 64, world[n.Index]);
                }
            }
            if (mine.Keys.Any(PropPieces.IsPiece))
                PropPieces.Centers(XbdLevel.Load(game, level, true), mine, d, at);   // moved pieces: their shapes' new middles
            var copies = mine.Where(kv => IsCopy(kv.Key, out _, out _)).OrderBy(kv => kv.Key, StringComparer.Ordinal).ToList();
            var copyIds = new Dictionary<string, Dictionary<int, int>>();   // each copy's node ids: the original's -> the copy's
            if (copies.Count > 0)
                d = AddCopies(d, at, Chunk(File.ReadAllBytes(file), "DYNL").ToArray(), props, copies, copyIds);
            // the use points of moved props and room parts go with them; moved use points go where they were put
            if (mine.Keys.Any(k => RoomParts.Parse(k, out _, out _))) boxes.AddRange(RoomParts.Boxes(game, level, mine));
            byte[] origDobs = Chunk(File.ReadAllBytes(file), "DOBS").ToArray();
            bool usesMoved = UsePoints.Apply(d, ChunkAt(d, "DOBS"), origDobs, mine, boxes);
            d = SavePoints.AddForCopies(d, origDobs, copyIds);   // copied Elder Signs are save points too (DOBS grows: after the same-size edits)
            return propsMoved || usesMoved ? d : null;
        }

        /// <summary>"C4-2": copy 2 of prop 4; "C4.62-1": copy 1 of item 62 of prop 4.</summary>
        public static bool IsCopy(string id, out int of, out int k) => IsCopy(id, out of, out _, out k);

        public static bool IsCopy(string id, out int of, out int item, out int k)
        {
            of = item = k = -1;
            if (id.Length < 4 || (id[0] != 'C' && id[0] != 'c')) return false;
            var p = id.Substring(1).Split('-');
            if (p.Length != 2) return false;
            var q = p[0].Split('.');
            if (q.Length > 2 || !int.TryParse(q[0], NumberStyles.None, CultureInfo.InvariantCulture, out of)) return false;
            if (q.Length == 2 && !int.TryParse(q[1], NumberStyles.None, CultureInfo.InvariantCulture, out item)) return false;
            return int.TryParse(p[1], NumberStyles.None, CultureInfo.InvariantCulture, out k) && k > 0;
        }

        /// <summary>Copies of props, added at the end of the DYNL chunk (at: where its data starts in d): each is the
        /// prop's record from the game's own chunk (orig) with its node matrices moved, so it draws the same shapes
        /// from the same vertex buffers, in another place. The chunk's object count and size grow; nothing else in the
        /// archive points into DYNL. The other chunks (DOBS, PHYS) don't know the copy, so it is drawn but has no
        /// collision of its own and does nothing a scripted object does: experimental.</summary>
        private static byte[] AddCopies(byte[] d, int at, byte[] orig, List<XbdObject> props, List<KeyValuePair<string, Move>> copies,
                                        Dictionary<string, Dictionary<int, int>> copyIds)
        {
            var extra = new List<byte>();
            int added = 0;
            // node ids are one space for the whole level (shapes find their node by id, DOBS names nodes by id): a copy
            // that kept the original's ids had its shapes placed by the original's nodes, so it was drawn on top of
            // the original and never seen. Each copy's nodes get new ids, above every id the level uses
            int nextId = props.SelectMany(p => p.Nodes).Where(n => n.Id != 0xFFFF).Select(n => n.Id).DefaultIfEmpty(0).Max() + 1;
            foreach (var (key, m) in copies)
            {
                IsCopy(key, out int of, out int itemIndex, out _);
                var o = props.FirstOrDefault(x => x.Index == of);
                var root = o?.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o?.Nodes.FirstOrDefault();
                if (o == null || root == null || o.EndAt <= o.StartAt) continue;
                var item = itemIndex < 0 ? null : Items(o).FirstOrDefault(n => n.Index == itemIndex);
                if (itemIndex >= 0 && item == null) continue;
                byte[] rec = orig.AsSpan(o.StartAt, o.EndAt - o.StartAt).ToArray();
                // a copy of one item: the rest of the prop's record shrunk to nothing about the item's middle
                // with the nodes that only hold the item (an Elder Sign's save point, the node above its symbol)
                var keep = item == null ? null : Subtree(o, Wrapper(o, item)).Select(n => n.Index).ToHashSet();
                var pivot = item == null ? Pivot(o, root) : ItemPivot(o, item, Subtree(o, item));
                var t = Turn(pivot, m);
                var gone = Turn(pivot, new Move { Removed = true });
                var world = o.Nodes.ToDictionary(n => n.Index, n => n.World * (keep == null || keep.Contains(n.Index) ? t : gone * t));
                foreach (var n in o.Nodes)
                {
                    if (n.LocalAt < 0) continue;
                    var w = world[n.Index];
                    int rel = n.LocalAt - o.StartAt;
                    // each local matrix from its parent's new place, so the copy is the same whichever the game reads
                    var local = w;
                    if (n.Parent >= 0 && world.TryGetValue(n.Parent, out var pw) && Matrix4x4.Invert(pw, out var inv)) local = w * inv;
                    else if (n.Parent >= 0) local = n.Local;
                    Put(rec, rel, local);
                    Put(rec, rel + 64, w);
                }
                // the game numbers nodes in one run from 30000 (dcotemod model places <LEVEL> --ids): each object takes
                // the next block, its header node sharing its first id, and its nodes keep their own order inside the
                // block. A copy takes the next free block and keeps that order (new = block + old - the object's first)
                var own = o.Nodes.Where(n => n.LocalAt >= 0 && n.Id != 0xFFFF).Select(n => n.Id).ToList();
                var ids = new Dictionary<int, int>();
                if (own.Count > 0)
                {
                    int lo = own.Min(), span = own.Max() - lo + 1;
                    if (nextId + span >= 0xFFFF) throw new ToolException("too many copies in this level: the game's node ids have run out");
                    foreach (int id in own.Distinct()) ids[id] = nextId + id - lo;
                    nextId += span;
                }
                foreach (var n in o.Nodes)
                    if (n.LocalAt >= 0 && ids.TryGetValue(n.Id, out int nid))
                        BitConverter.GetBytes((ushort)nid).CopyTo(rec, n.LocalAt - 4 - o.StartAt);   // u16 id, u16, then Local
                // the nodes the copy keeps (an item copy: the item and what holds only it), for the objects on them
                copyIds[key] = keep == null ? ids : ids.Where(kv => o.Nodes.Any(n => n.Id == kv.Key && keep.Contains(n.Index))).ToDictionary(kv => kv.Key, kv => kv.Value);
                foreach (var s in o.Shapes)
                {
                    if (s.MeshAt >= 0 && ids.TryGetValue(s.Mesh, out int mid))
                        BitConverter.GetBytes(mid).CopyTo(rec, s.MeshAt - o.StartAt);
                    for (int b = 0; b < s.BoneNodeAt.Count; b++)
                        if (ids.TryGetValue(s.BoneNodes[b], out int bid))
                            BitConverter.GetBytes(bid).CopyTo(rec, s.BoneNodeAt[b] - o.StartAt);
                }
                extra.AddRange(rec);
                added++;
            }
            if (added == 0) return d;
            int size = BitConverter.ToInt32(d, at - 4);
            var r = new byte[d.Length + extra.Count];
            Array.Copy(d, 0, r, 0, at + size);
            extra.CopyTo(r, at + size);
            Array.Copy(d, at + size, r, at + size + extra.Count, d.Length - at - size);
            BitConverter.GetBytes(size + extra.Count).CopyTo(r, at - 4);
            BitConverter.GetBytes(BitConverter.ToInt32(d, at + 4) + added).CopyTo(r, at + 4);
            return r;
        }

        /// <summary>The scale of a removed thing: too small to see or touch, but a matrix the game can still invert.</summary>
        internal const float Gone = 0.001f;

        // row vectors: scaled and turned about the pivot (Z up), then along By
        internal static Matrix4x4 Turn(Vector3 pivot, Move m) =>
            Matrix4x4.CreateTranslation(-pivot) * Matrix4x4.CreateScale(m.Removed ? Gone : m.Size) * Matrix4x4.CreateRotationX(m.Tilt * MathF.PI / 180f)
            * Matrix4x4.CreateRotationY(m.Roll * MathF.PI / 180f) * Matrix4x4.CreateRotationZ(m.Turn * MathF.PI / 180f)
            * Matrix4x4.CreateTranslation(pivot + m.By);

        /// <summary>Where a prop turns about: the middle of its parts (each shape's centre, placed by its node), as
        /// a prop's root node is often at the level's origin.</summary>
        internal static Vector3 Pivot(XbdObject o, XbdNode root)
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
        internal static int ChunkAt(byte[] d, string sig)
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

        internal static ReadOnlySpan<byte> Chunk(byte[] d, string sig)
        {
            int at = ChunkAt(d, sig);
            if (at < 0) throw new ToolException("the level has no " + sig + " chunk");
            return d.AsSpan(at, BitConverter.ToInt32(d, at - 4));
        }

        // ---- the list -------------------------------------------------------------------------------------------

        public static Dictionary<string, Dictionary<string, Move>> Load(string game)
        {
            var r = new Dictionary<string, Dictionary<string, Move>>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var lv in o)
                    {
                        var m = new Dictionary<string, Move>();
                        if (lv.Value is JsonObject props)
                            foreach (var kv in props)
                                if (kv.Value is JsonArray a && a.Count >= 4)
                                    m[kv.Key] = new Move { By = new Vector3(a[0].GetValue<float>(), a[1].GetValue<float>(), a[2].GetValue<float>()), Turn = a[3].GetValue<float>(),
                                                           Scale = a.Count >= 5 ? a[4].GetValue<float>() : 0,
                                                           Tilt = a.Count >= 7 ? a[5].GetValue<float>() : 0, Roll = a.Count >= 7 ? a[6].GetValue<float>() : 0,
                                                           Removed = a.Count >= 8 && a[7].GetValue<float>() != 0 };
                        r[lv.Key] = m;
                    }
            }
            catch (JsonException) { throw new ToolException(f + " is not valid JSON"); }
            return r;
        }

        /// <summary>Writes the list from plain numbers, as mod packs keep them (ScriptBuilder.BuildLevels).</summary>
        public static void SaveList(string game, IDictionary<string, IDictionary<string, double[]>> moves)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (moves.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            var o = new JsonObject();
            foreach (var lv in moves)
            {
                var m = new JsonObject();
                foreach (var kv in lv.Value)
                {
                    var a = new JsonArray();
                    foreach (double v in kv.Value) a.Add(v);
                    m[kv.Key] = a;
                }
                o[lv.Key.ToUpperInvariant()] = m;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString());
        }

        /// <summary>The list as plain numbers, for a mod pack (dcotemod mods export).</summary>
        public static Dictionary<string, Dictionary<string, double[]>> Plain(string game)
        {
            var r = new Dictionary<string, Dictionary<string, double[]>>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                foreach (var lv in o)
                    if (lv.Value is JsonObject props)
                    {
                        var m = new Dictionary<string, double[]>(StringComparer.Ordinal);
                        foreach (var kv in props)
                            if (kv.Value is JsonArray a && a.Count >= 4)
                                m[kv.Key] = a.Select(v => v.GetValue<double>()).ToArray();
                        if (m.Count > 0) r[lv.Key] = m;
                    }
            return r;
        }

        private static void Save(string game, Dictionary<string, Dictionary<string, Move>> moves)
        {
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (moves.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            var o = new JsonObject();
            foreach (var lv in moves.OrderBy(k => k.Key))
            {
                var m = new JsonObject();
                foreach (var kv in lv.Value.OrderBy(k => k.Key, StringComparer.Ordinal))
                    m[kv.Key.ToString()] = kv.Value.Json(1);
                o[lv.Key] = m;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllText(f, o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
        }
    }
}
