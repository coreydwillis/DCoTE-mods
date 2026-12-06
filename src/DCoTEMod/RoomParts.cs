// DCoTE-mods - the parts of a level's rooms, and moving them.
// A room (NifExport.naf) is one block of scenery: the road, the fences and barriers on it and the rocks beside it
// are all tri-shapes of one room, drawn from shared vertex buffers. A part is a connected piece of it: triangles
// that share vertices (or vertices at the same place), with small pieces whose boxes touch joined into one (a
// barrier's boards and posts). Parts are numbered per room in the order the files draw them, always from the game's
// own geometry, so the numbers stay the same after a move: R<room>.<part>, such as R3.12, or R<room> for the whole
// room. dcotemod model move takes these ids like a prop's; the moves are kept in the same list
// (<game>\mods\.dcotemod-moves.json) and written into copies of the level's NifExport.pc.naf (the vertices) and
// NifExport.naf (each tri-shape's bounding sphere, which the game culls by) in the mods folder. The collision mesh
// (the PHYS chunk of the level's .xbd) stays where it was. The baked lighting under moved props and parts is shaded
// again in the same copy (ContactShadows.cs).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal sealed class RoomPart
    {
        public int Room, Index;
        public string Id => $"R{Room}.{Index}";
        /// <summary>The part's triangles: shape index (in NafLevel.Shapes) to its triangles (shape-local vertices).</summary>
        public readonly Dictionary<int, List<(int, int, int)>> Triangles = new Dictionary<int, List<(int, int, int)>>();
        /// <summary>Its vertices: (vertex buffer, index in the buffer).</summary>
        public readonly HashSet<(int, int)> Vertices = new HashSet<(int, int)>();
        public Vector3 Min = new Vector3(float.MaxValue), Max = new Vector3(float.MinValue);   // game units, unmoved
        public Vector3 Middle => (Min + Max) / 2;
        public int TriangleCount => Triangles.Values.Sum(t => t.Count);
    }

    internal static class RoomParts
    {
        private const float Touch = 2f;          // game units (cm): boxes this close are one part
        private const float Large = 4 * 100f;    // a piece wider than this (the ground, a wall, a road sign) takes no others in

        /// <summary>The parts of every room, found in the game's own vertices (level.Original).</summary>
        public static List<RoomPart> Find(NafLevel level)
        {
            var all = new List<RoomPart>();
            foreach (var room in level.Rooms)
                all.AddRange(Find(level, room));
            return all;
        }

        public static Vector3 Position(NafLevel level, byte[] data, NafRoom room, int vb, int index)
        {
            var b = level.VertexBuffers[vb];
            int o = b.Offset + index * b.Stride;
            return new Vector3(room.Origin[0], room.Origin[1], room.Origin[2])
                   + new Vector3(BitConverter.ToInt16(data, o), BitConverter.ToInt16(data, o + 2), BitConverter.ToInt16(data, o + 4)) / 32767f * room.Scale;
        }

        private static List<RoomPart> Find(NafLevel level, NafRoom room)
        {
            byte[] d = level.Original;
            var shapes = level.Shapes.Select((s, i) => (s, i)).Where(t => t.s.Room == room.Index).ToList();
            // every vertex the room's triangles use, numbered; joined by triangles and by sharing a place
            var ids = new Dictionary<(int, int), int>();
            var keys = new List<(int, int)>();
            int Id((int, int) key)
            {
                if (!ids.TryGetValue(key, out int v)) { v = ids[key] = keys.Count; keys.Add(key); }
                return v;
            }
            var parent = new List<int>();
            int Root(int v) { while (parent[v] != v) v = parent[v] = parent[parent[v]]; return v; }
            void Join(int a, int b) { a = Root(a); b = Root(b); if (a != b) parent[Math.Max(a, b)] = Math.Min(a, b); }
            var place = new Dictionary<(short, short, short), int>();
            var tris = new List<(int Shape, (int, int, int) Tri, int A)>();
            foreach (var (s, si) in shapes)
            {
                var vb = level.VertexBuffers[s.VertexBuffer];
                foreach (var (x, y, z) in s.Triangles())
                {
                    if (x >= s.VertexCount || y >= s.VertexCount || z >= s.VertexCount) continue;
                    int[] v = new int[3];
                    int[] local = { x, y, z };
                    for (int k = 0; k < 3; k++)
                    {
                        v[k] = Id((s.VertexBuffer, s.FirstVertex + local[k]));
                        while (parent.Count < keys.Count)
                        {
                            int n = parent.Count;
                            parent.Add(n);
                            int o = vb.Offset + (s.FirstVertex + local[k]) * vb.Stride;
                            var at = (BitConverter.ToInt16(d, o), BitConverter.ToInt16(d, o + 2), BitConverter.ToInt16(d, o + 4));
                            if (place.TryGetValue(at, out int same)) Join(n, same); else place[at] = n;
                        }
                    }
                    Join(v[0], v[1]);
                    Join(v[1], v[2]);
                    tris.Add((si, (x, y, z), v[0]));
                }
            }
            // the pieces' boxes, then small pieces that touch joined into one
            var box = new Dictionary<int, (Vector3 Min, Vector3 Max)>();
            for (int v = 0; v < keys.Count; v++)
            {
                int r = Root(v);
                var p = Position(level, d, room, keys[v].Item1, keys[v].Item2);
                box[r] = box.TryGetValue(r, out var b) ? (Vector3.Min(b.Min, p), Vector3.Max(b.Max, p)) : (p, p);
            }
            var small = box.Where(kv => Vector3.Distance(kv.Value.Min, kv.Value.Max) < Large).OrderBy(kv => kv.Value.Min.X).ToList();
            for (int i = 0; i < small.Count; i++)
                for (int j = i + 1; j < small.Count && small[j].Value.Min.X <= small[i].Value.Max.X + Touch; j++)
                {
                    var (a, b) = (small[i].Value, small[j].Value);
                    if (a.Min.Y <= b.Max.Y + Touch && b.Min.Y <= a.Max.Y + Touch && a.Min.Z <= b.Max.Z + Touch && b.Min.Z <= a.Max.Z + Touch)
                        Join(small[i].Key, small[j].Key);
                }
            // numbered in drawing order
            var parts = new List<RoomPart>();
            var partOf = new Dictionary<int, RoomPart>();
            foreach (var (si, tri, a) in tris)
            {
                int r = Root(a);
                if (!partOf.TryGetValue(r, out var part))
                {
                    part = partOf[r] = new RoomPart { Room = room.Index, Index = parts.Count };
                    parts.Add(part);
                }
                if (!part.Triangles.TryGetValue(si, out var list)) part.Triangles[si] = list = new List<(int, int, int)>();
                list.Add(tri);
                var s = level.Shapes[si];
                foreach (int lv in new[] { tri.Item1, tri.Item2, tri.Item3 })
                    if (part.Vertices.Add((s.VertexBuffer, s.FirstVertex + lv)))
                    {
                        var p = Position(level, d, room, s.VertexBuffer, s.FirstVertex + lv);
                        part.Min = Vector3.Min(part.Min, p);
                        part.Max = Vector3.Max(part.Max, p);
                    }
            }
            return parts;
        }

        /// <summary>A room part or room id (R3.12, R3): the room, and the part or -1 for the whole room.</summary>
        public static bool Parse(string id, out int room, out int part)
        {
            room = part = -1;
            if (id.Length < 2 || (id[0] != 'R' && id[0] != 'r')) return false;
            var p = id.Substring(1).Split('.');
            if (!int.TryParse(p[0], NumberStyles.None, CultureInfo.InvariantCulture, out room)) return false;
            if (p.Length == 1) return true;
            return p.Length == 2 && int.TryParse(p[1], NumberStyles.None, CultureInfo.InvariantCulture, out part);
        }

        /// <summary>The level folder (Backgrounds\NAME) of an archive's level name, or null.</summary>
        public static string Folder(string game, string level)
        {
            string name = NafLevel.List(game).FirstOrDefault(n => string.Equals(n, level, StringComparison.OrdinalIgnoreCase));
            return name == null ? null : Path.Combine(NafLevel.BackgroundsDir(game), name);
        }

        /// <summary>dcotemod model places LEVEL --rooms: R{room} for each room (its middle and size), then R{room}.{part}
        /// for each part, with its triangle count.</summary>
        public static void Places(string game, string level, Action<string, Vector3, Vector3, int, string> line)
        {
            string folder = Folder(game, level);
            if (folder == null) return;
            var lvl = NafLevel.Load(folder, true);
            foreach (var g in Find(lvl).GroupBy(p => p.Room))
            {
                var lo = g.Select(p => p.Min).Aggregate(Vector3.Min);
                var hi = g.Select(p => p.Max).Aggregate(Vector3.Max);
                line($"R{g.Key}", (lo + hi) / 2, hi - lo, g.Sum(p => p.TriangleCount), "");
                foreach (var p in g)
                    line(p.Id, p.Middle, p.Max - p.Min, p.TriangleCount, "");
            }
        }

        public static bool Exists(string game, string level, string id)
        {
            if (!Parse(id, out int room, out int part)) return false;
            string folder = Folder(game, level);
            if (folder == null) return false;
            var lvl = NafLevel.Load(folder, true);
            if (room >= lvl.Rooms.Count) return false;
            return part < 0 || Find(lvl).Any(p => p.Room == room && p.Index == part);
        }

        /// <summary>Each room part's box, as the game places it, and what the project's moves do to it (its own move
        /// about its middle, then its room's), for the use points standing on it (UsePoints.On).</summary>
        public static List<UsePoints.Box> Boxes(string game, string level, IDictionary<string, PropMoves.Move> moves)
        {
            var r = new List<UsePoints.Box>();
            string folder = Folder(game, level);
            if (folder == null) return r;
            var parts = Find(NafLevel.Load(folder, true));
            foreach (var g in parts.GroupBy(p => p.Room))
            {
                var whole = default(PropMoves.Move);
                bool roomMoved = moves != null && moves.TryGetValue($"R{g.Key}", out whole) && !whole.None;
                var roomMid = (g.Select(p => p.Min).Aggregate(Vector3.Min) + g.Select(p => p.Max).Aggregate(Vector3.Max)) / 2;
                foreach (var p in g)
                {
                    var b = new UsePoints.Box { Id = p.Id, Min = p.Min, Max = p.Max };
                    var m = default(PropMoves.Move);
                    bool own = moves != null && moves.TryGetValue(p.Id, out m) && !m.None;
                    if (own || roomMoved)
                    {
                        b.Moved = true;
                        b.Removed = (own && m.Removed) || (roomMoved && whole.Removed);
                        b.Delta = (own ? PropMoves.Turn(p.Middle, m) : Matrix4x4.Identity) * (roomMoved ? PropMoves.Turn(roomMid, whole) : Matrix4x4.Identity);
                    }
                    r.Add(b);
                }
            }
            return r;
        }

        /// <summary>Writes the level's NifExport copies in the mods folder with its moved room parts (keeping replaced
        /// textures), or takes them away when nothing is moved or replaced. Returns notes for the user.</summary>
        public static List<string> Write(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            var notes = new List<string>();
            string folder = Folder(game, level);
            if (folder == null) return notes;
            var mine = moves?.Where(kv => Parse(kv.Key, out _, out _)).ToDictionary(kv => kv.Key, kv => kv.Value)
                       ?? new Dictionary<string, PropMoves.Move>();
            string resFile = Path.Combine(folder, NafLevel.ResourceFile), sceneFile = Path.Combine(folder, NafLevel.SceneFile);
            string resMod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, resFile));
            string sceneMod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, sceneFile));
            var lvl = NafLevel.Load(folder, true);
            byte[] orig = lvl.Original;
            byte[] data = Textures.WorkCopy(game, Path.GetRelativePath(game, resFile), orig);   // with its replaced textures
            foreach (var vb in lvl.VertexBuffers)
                Array.Copy(orig, vb.Offset, data, vb.Offset, vb.Count * vb.Stride);   // the vertices start from the game's
            byte[] scene = File.ReadAllBytes(sceneFile);
            var touched = new HashSet<int>();
            var prints = ContactShadows.PropFootprints(game, level, moves);
            var movedVertices = new HashSet<(int, int)>();
            if (mine.Count > 0)
            {
                var parts = Find(lvl);
                // each vertex's move: its part's own, about the part's middle, then its room's, about the room's middle
                var turn = new Dictionary<(int, int), Matrix4x4>();
                foreach (var g in parts.GroupBy(p => p.Room))
                {
                    mine.TryGetValue($"R{g.Key}", out var whole);
                    var roomMid = (g.Select(p => p.Min).Aggregate(Vector3.Min) + g.Select(p => p.Max).Aggregate(Vector3.Max)) / 2;
                    foreach (var p in g)
                    {
                        bool own = mine.TryGetValue(p.Id, out var m);
                        if (!own && whole.None) continue;
                        var t = (own ? PropMoves.Turn(p.Middle, m) : Matrix4x4.Identity) * (whole.None ? Matrix4x4.Identity : PropMoves.Turn(roomMid, whole));
                        foreach (var v in p.Vertices) turn[v] = t;
                        foreach (int si in p.Triangles.Keys) touched.Add(si);
                    }
                }
                var roomOf = new Dictionary<(int, int), NafRoom>();
                foreach (var s in lvl.Shapes)
                    for (int i = 0; i < s.VertexCount; i++) roomOf.TryAdd((s.VertexBuffer, s.FirstVertex + i), lvl.Rooms[s.Room]);
                // a moved part (a barrier, a crate) lifts its old shadow and casts a new one, as a moved prop does
                foreach (var p in parts)
                {
                    if (!p.Vertices.Any(turn.ContainsKey)) continue;
                    var old = p.Vertices.Select(v => Position(lvl, orig, roomOf[v], v.Item1, v.Item2)).ToList();
                    var t = turn[p.Vertices.First(turn.ContainsKey)];
                    foreach (var f in new[] { ContactShadows.Make(old, true), ContactShadows.Make(old.Select(q => Vector3.Transform(q, t)), false) })
                        if (f != null) prints.Add(f);
                }
                movedVertices.UnionWith(turn.Keys);
                int clamped = 0;
                foreach (var (v, t) in turn)
                {
                    var room = roomOf[v];
                    var p = Vector3.Transform(Position(lvl, orig, room, v.Item1, v.Item2), t);
                    var raw = (p - new Vector3(room.Origin[0], room.Origin[1], room.Origin[2])) / room.Scale * 32767f;
                    var b = lvl.VertexBuffers[v.Item1];
                    int o = b.Offset + v.Item2 * b.Stride;
                    float[] c = { raw.X, raw.Y, raw.Z };
                    for (int k = 0; k < 3; k++)
                    {
                        float r = MathF.Round(c[k]);
                        if (r > 32767 || r < -32768) { clamped++; r = Math.Clamp(r, -32768, 32767); }
                        BitConverter.GetBytes((short)r).CopyTo(data, o + 2 * k);
                    }
                }
                if (clamped > 0)
                    notes.Add($"{clamped} vertex value(s) went past the edge of their room's space and were held at it: move those parts less far");
                // the moved shapes' bounding spheres, from their new vertices
                foreach (int si in touched)
                {
                    var s = lvl.Shapes[si];
                    var room = lvl.Rooms[s.Room];
                    var pts = Enumerable.Range(0, s.VertexCount).Select(i => Position(lvl, data, room, s.VertexBuffer, s.FirstVertex + i)).ToList();
                    if (pts.Count == 0) continue;
                    var mid = (pts.Aggregate(Vector3.Min) + pts.Aggregate(Vector3.Max)) / 2;
                    float radius = pts.Max(p => Vector3.Distance(p, mid));
                    float[] sphere = { mid.X, mid.Y, mid.Z, radius };
                    for (int k = 0; k < 4; k++) BitConverter.GetBytes(sphere[k]).CopyTo(scene, s.CenterAt + 4 * k);
                    var r = lvl.Rooms[s.Room];
                    if (mid.X - radius < r.Min[0] || mid.Y - radius < r.Min[1] || mid.Z - radius < r.Min[2]
                        || mid.X + radius > r.Max[0] || mid.Y + radius > r.Max[1] || mid.Z + radius > r.Max[2])
                        notes.Add($"a part of room {s.Room} ({r.Name}) now reaches outside the room's box: the game may hide it when you look from another room");
                }
            }
            // the baked light under what moved (ContactShadows.cs); always run, so it puts the game's lightmaps back
            var (vertices, texels, lightmaps) = ContactShadows.Apply(game, Path.GetRelativePath(game, resFile), lvl, orig, data, prints, movedVertices);
            if (vertices + texels > 0)
                notes.Add($"baked light: shadows moved for {prints.Count(f => !f.Lift)} moved thing(s), {vertices} vertex colour(s) and {texels} lightmap texel(s) in {lightmaps} lightmap(s) changed");
            Textures.SaveWork(game, Path.GetRelativePath(game, resFile), data, orig);
            Save(sceneMod, touched.Count > 0 ? scene : null, null);
            return notes.Distinct().ToList();
        }

        // writes the copy, or takes it away when it is the game's own file again
        private static void Save(string mod, byte[] data, byte[] same)
        {
            if (data == null || (same != null && data.AsSpan().SequenceEqual(same)))
            {
                if (File.Exists(mod)) File.Delete(mod);
                return;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(mod));
            File.WriteAllBytes(mod, data);
        }
    }
}
