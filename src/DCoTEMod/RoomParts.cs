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
using System.Text;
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
            // a copied part casts a shadow where it is put, as a copied prop does
            var copyKeys = moves?.Where(kv => IsCopy(kv.Key) && !kv.Value.Removed).ToList();
            if (copyKeys != null && copyKeys.Count > 0)
            {
                var byId = Find(lvl).ToDictionary(p => p.Id);
                var roomOf = new Dictionary<(int, int), NafRoom>();
                foreach (var s in lvl.Shapes)
                    for (int i = 0; i < s.VertexCount; i++) roomOf.TryAdd((s.VertexBuffer, s.FirstVertex + i), lvl.Rooms[s.Room]);
                foreach (var (key, m) in copyKeys)
                {
                    IsCopy(key, out int room, out int part, out _);
                    if (!byId.TryGetValue($"R{room}.{part}", out var p)) continue;
                    var t = PropMoves.Turn(p.Middle, m);
                    var f = ContactShadows.Make(p.Vertices.Select(v => Vector3.Transform(Position(lvl, orig, roomOf[v], v.Item1, v.Item2), t)), false);
                    if (f != null) prints.Add(f);
                }
            }
            // the baked light under what moved (ContactShadows.cs); always run, so it puts the game's lightmaps back
            var (vertices, texels, lightmaps) = ContactShadows.Apply(game, Path.GetRelativePath(game, resFile), lvl, orig, data, prints, movedVertices);
            if (vertices + texels > 0)
                notes.Add($"baked light: shadows moved for {prints.Count(f => !f.Lift)} moved thing(s), {vertices} vertex colour(s) and {texels} lightmap texel(s) in {lightmaps} lightmap(s) changed");
            Textures.SaveWork(game, Path.GetRelativePath(game, resFile), data, orig);   // with the copies' banks (CopiesFor)
            var copies = BuildCopies(game, level, moves);
            if (copies != null) notes.AddRange(copies.Notes);
            bool copied = copies != null && copies.Shapes.Count > 0;
            Save(sceneMod, touched.Count > 0 || copied ? AddShapes(scene, lvl, copies) : null, null);
            // the new buffers' texture coordinate scales
            string infFile = Path.Combine(folder, "banks.inf");
            string infMod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, infFile));
            if (copied && copies.BanksInf.Count > 0 && File.Exists(infFile))
            {
                string text = File.ReadAllText(infFile, Encoding.Latin1);
                string nl = text.Contains("\r\n") ? "\r\n" : "\n";
                var add = copies.BanksInf.SelectMany(l => l.Split(' '));
                Save(infMod, Encoding.Latin1.GetBytes(text.TrimEnd() + nl + string.Join(nl, add) + nl), null);
            }
            else Save(infMod, null, null);
            return notes.Distinct().ToList();
        }

        // ---- copies of room parts --------------------------------------------------------------------------------
        // "CR3.12-1" is copy 1 of part R3.12: the part's triangles drawn again from new vertices, placed by the copy's
        // move about the part's middle. The vertices go into new vertex buffer banks after the game's (each bank holds a
        // 20-byte and a 24-byte buffer, as every bank of the game's does, and mirrors the bank its vertices came from,
        // with the same texture coordinate scales in banks.inf), so every buffer of the game's keeps its place. The
        // triangles are new tri-shapes at the end of NifExport.naf, in the part's own room, with its shapes' textures.
        // Like a copied prop, a copy has no collision of its own.

        /// <summary>"CR3.12-1": copy 1 of room part R3.12.</summary>
        public static bool IsCopy(string id, out int room, out int part, out int k)
        {
            room = part = k = -1;
            if (id.Length < 6 || (id[0] != 'C' && id[0] != 'c')) return false;
            var p = id.Substring(1).Split('-');
            if (p.Length != 2 || !Parse(p[0], out room, out part) || part < 0) return false;
            return int.TryParse(p[1], NumberStyles.None, CultureInfo.InvariantCulture, out k) && k > 0;
        }

        public static bool IsCopy(string id) => IsCopy(id, out _, out _, out _);

        internal sealed class Copies
        {
            public byte[] Banks = Array.Empty<byte>();   // the new banks, to go after the game's
            public int BankCount;
            public readonly List<byte[]> Shapes = new List<byte[]>();          // new tri-shape records for NifExport.naf
            public readonly List<string> BanksInf = new List<string>();        // banks.inf groups for the new buffers
            public readonly List<string> Notes = new List<string>();
        }

        private const int MaxBufferVertices = 65535;

        /// <summary>The level's copies of room parts (level: its name as the moves list has it), or null when it has none.</summary>
        internal static Copies BuildCopies(string game, string level, IDictionary<string, PropMoves.Move> moves)
        {
            var list = moves?.Where(kv => IsCopy(kv.Key) && !kv.Value.Removed).OrderBy(kv => kv.Key, StringComparer.Ordinal).ToList();
            if (list == null || list.Count == 0) return null;
            string folder = Folder(game, level);
            if (folder == null) return null;
            var lvl = NafLevel.Load(folder, true);
            byte[] orig = lvl.Original;
            byte[] scene = File.ReadAllBytes(Path.Combine(folder, NafLevel.SceneFile));
            var parts = Find(lvl).ToDictionary(p => p.Id);
            var inf = BanksInf(Path.Combine(folder, "banks.inf"));
            var c = new Copies();
            // new banks: each mirrors a bank of the game's; a full one starts another
            var banks = new List<(int Source, MemoryStream[] Data, int[] Count)>();
            var open = new Dictionary<int, int>();   // source bank -> its newest new bank
            int clamped = 0;
            foreach (var (key, m) in list)
            {
                IsCopy(key, out int room, out int part, out _);
                if (!parts.TryGetValue($"R{room}.{part}", out var p)) { c.Notes.Add($"{key}: {level} has no room part R{room}.{part}, so it is not copied"); continue; }
                var t = PropMoves.Turn(p.Middle, m);
                var r = lvl.Rooms[p.Room];
                var origin = new Vector3(r.Origin[0], r.Origin[1], r.Origin[2]);
                foreach (var (si, tris) in p.Triangles.OrderBy(kv => kv.Key))
                {
                    var s = lvl.Shapes[si];
                    var vb = lvl.VertexBuffers[s.VertexBuffer];
                    int src = s.VertexBuffer / 2, half = s.VertexBuffer % 2;
                    var used = tris.SelectMany(x => new[] { x.Item1, x.Item2, x.Item3 }).Distinct().ToList();
                    if (!open.TryGetValue(src, out int bi) || banks[bi].Count[half] + used.Count > MaxBufferVertices)
                    {
                        banks.Add((src, new[] { new MemoryStream(), new MemoryStream() }, new int[2]));
                        open[src] = bi = banks.Count - 1;
                    }
                    var bank = banks[bi];
                    int first = bank.Count[half];
                    var local = new Dictionary<int, int>();
                    var pts = new List<Vector3>();
                    foreach (int v in used)
                    {
                        local[v] = local.Count;
                        var vert = new byte[vb.Stride];
                        Array.Copy(orig, vb.Offset + (s.FirstVertex + v) * vb.Stride, vert, 0, vb.Stride);
                        var at = Vector3.Transform(Position(lvl, orig, r, s.VertexBuffer, s.FirstVertex + v), t);
                        var raw = (at - origin) / r.Scale * 32767f;
                        float[] q = { raw.X, raw.Y, raw.Z };
                        for (int k = 0; k < 3; k++)
                        {
                            float f = MathF.Round(q[k]);
                            if (f > 32767 || f < -32768) { clamped++; f = Math.Clamp(f, -32768, 32767); }
                            BitConverter.GetBytes((short)f).CopyTo(vert, 2 * k);
                        }
                        pts.Add(origin + new Vector3(BitConverter.ToInt16(vert, 0), BitConverter.ToInt16(vert, 2), BitConverter.ToInt16(vert, 4)) / 32767f * r.Scale);
                        bank.Data[half].Write(vert);
                    }
                    bank.Count[half] += used.Count;
                    var mid = (pts.Aggregate(Vector3.Min) + pts.Aggregate(Vector3.Max)) / 2;
                    float radius = pts.Max(x => Vector3.Distance(x, mid));
                    if (mid.X - radius < r.Min[0] || mid.Y - radius < r.Min[1] || mid.Z - radius < r.Min[2]
                        || mid.X + radius > r.Max[0] || mid.Y + radius > r.Max[1] || mid.Z + radius > r.Max[2])
                        c.Notes.Add($"{key} reaches outside room {p.Room}'s box ({r.Name}): the game may hide it when you look from another room");
                    var rec = new MemoryStream();
                    var w = new BinaryWriter(rec);
                    w.Write((byte)'*');
                    w.Write(s.Flags);
                    w.Write(mid.X); w.Write(mid.Y); w.Write(mid.Z); w.Write(radius);
                    w.Write((ushort)s.Room);
                    w.Write((ushort)s.TextureSet);
                    w.Write(used.Count);
                    w.Write(BitConverter.ToInt32(scene, s.CenterAt + 24));   // the field after the vertex count, as the shape has it
                    w.Write(lvl.VertexBuffers.Count + 2 * bi + half);
                    w.Write(first);
                    w.Write((uint)tris.Count);
                    foreach (var (a, b, d) in tris)
                    {
                        w.Write((ushort)local[a]); w.Write((ushort)local[b]); w.Write((ushort)local[d]);
                    }
                    w.Flush();
                    c.Shapes.Add(rec.ToArray());
                }
            }
            if (clamped > 0)
                c.Notes.Add($"{clamped} vertex value(s) of copied parts went past the edge of their room's space and were held at it: place those copies closer to the original");
            if (c.Shapes.Count == 0) return c.Notes.Count > 0 ? c : null;
            var all = new MemoryStream();
            for (int bi = 0; bi < banks.Count; bi++)
            {
                var (src, data, count) = banks[bi];
                for (int half = 0; half < 2; half++)
                {
                    var svb = lvl.VertexBuffers[2 * src + half];
                    all.Write(BitConverter.GetBytes(count[half]));
                    all.WriteByte(orig[svb.Offset - 1]);   // the stride flag, as the bank it mirrors has it
                    data[half].Position = 0;
                    data[half].CopyTo(all);
                    if (count[half] > 0 && inf.TryGetValue(2 * src + half, out var values))
                        c.BanksInf.Add((lvl.VertexBuffers.Count + 2 * bi + half).ToString(CultureInfo.InvariantCulture) + " " + values);
                }
                all.WriteByte((byte)'*');
            }
            c.Banks = all.ToArray();
            c.BankCount = banks.Count;
            return c;
        }

        // banks.inf: the first number, then vertex buffer index -> its other six values, as written
        private static Dictionary<int, string> BanksInf(string file)
        {
            var r = new Dictionary<int, string>();
            if (!File.Exists(file)) return r;
            var t = File.ReadAllText(file).Split((char[])null, StringSplitOptions.RemoveEmptyEntries);
            for (int i = 1; i + 6 < t.Length; i += 7)
                if (int.TryParse(t[i], NumberStyles.Integer, CultureInfo.InvariantCulture, out int vb))
                    r[vb] = string.Join(" ", t.Skip(i + 1).Take(6));
            return r;
        }

        /// <summary>A NifExport.pc.naf (the game's layout, or one with larger textures) with the copies' banks after its
        /// own, before the textures.</summary>
        internal static byte[] InsertBanks(byte[] d, Copies c)
        {
            if (c == null || c.BankCount == 0) return d;
            int banks = BitConverter.ToInt32(d, 0), p = 4;
            for (int i = 0; i < banks; i++)
            {
                for (int k = 0; k < 2; k++)
                    p += 5 + BitConverter.ToInt32(d, p) * (d[p + 4] != 0 ? 24 : 20);
                if (d[p] != (byte)'*') throw new ToolException("NifExport.pc.naf: a vertex buffer bank does not end where it should");
                p++;
            }
            var r = new byte[d.Length + c.Banks.Length];
            Array.Copy(d, 0, r, 0, p);
            c.Banks.CopyTo(r, p);
            Array.Copy(d, p, r, p + c.Banks.Length, d.Length - p);
            BitConverter.GetBytes(banks + c.BankCount).CopyTo(r, 0);
            return r;
        }

        /// <summary>NifExport.naf with the copies' tri-shapes after the game's (before its closing u32).</summary>
        private static byte[] AddShapes(byte[] scene, NafLevel lvl, Copies c)
        {
            if (c == null || c.Shapes.Count == 0 || lvl.Shapes.Count == 0) return scene;
            int countAt = lvl.Shapes[0].CenterAt - 2 - 4;   // the shape count, then '*' and the flags of the first
            if (BitConverter.ToInt32(scene, countAt) != lvl.Shapes.Count || BitConverter.ToInt32(scene, scene.Length - 4) != 0)
                throw new ToolException("NifExport.naf is not laid out as expected: room part copies can't be added");
            int add = c.Shapes.Sum(s => s.Length), end = scene.Length - 4;
            var r = new byte[scene.Length + add];
            Array.Copy(scene, 0, r, 0, end);
            int p = end;
            foreach (var s in c.Shapes) { s.CopyTo(r, p); p += s.Length; }
            Array.Copy(scene, end, r, p, 4);
            BitConverter.GetBytes(lvl.Shapes.Count + c.Shapes.Count).CopyTo(r, countAt);
            return r;
        }

        /// <summary>The copies' banks for a level's NifExport.pc.naf (rel: its path in the game folder), or null: for
        /// Textures.SaveWork, so replacing a texture keeps them.</summary>
        internal static Copies CopiesFor(string game, string rel)
        {
            if (!Path.GetFileName(rel).Equals(NafLevel.ResourceFile, StringComparison.OrdinalIgnoreCase)) return null;
            string level = Path.GetFileName(Path.GetDirectoryName(rel));
            var moves = PropMoves.Load(game);
            var mine = moves.FirstOrDefault(kv => string.Equals(kv.Key, level, StringComparison.OrdinalIgnoreCase)).Value;
            return BuildCopies(game, level, mine);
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
