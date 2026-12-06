// DCoTE-mods - baked lighting after moving props, stage 1: contact shadows (docs/roadmap.md, "Baked lighting").
// A level's light is baked into the vertex colours of its rooms and into lightmaps (DXT textures), both in
// NifExport.pc.naf. A moved prop leaves its shadow on the floor where it stood and casts none where it now is. So,
// each time the level's NifExport copy is written (RoomParts.Write), for every moved item (a prop's single things,
// as dcotemod model places lists them), copied prop and moved room part:
//   - its footprint is the outline (convex hull, seen from above) of its vertices, at the height of its lowest one;
//   - where it stood, the floor is lifted to the light of the floor in a ring around the footprint;
//   - where it now stands, the floor is darkened: fully inside the outline, fading out over a soft edge outside it.
// Only surfaces that face up and lie near the item's bottom are touched, so a hanging lamp casts nothing and a wall
// is left alone. A shape with a lightmap is shaded in its lightmap only (the light is the vertex colour times the
// lightmap, so doing both would darken it twice); others in their vertex colours. The game's own vertex colours and
// lightmaps are always the starting point, so writing again gives the same result and resetting the moves takes it
// away. A lightmap the player replaced, or made larger, is not changed: its shapes are shaded by vertex instead.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class ContactShadows
    {
        private const float Darkest = 0.5f;        // the light left under the middle of a moved item
        private const float MinSoft = 12f, MaxSoft = 45f;   // the soft edge outside the outline, in game units (cm)
        private const float Near = 10f, Far = 40f;          // a surface this far above or below the item's bottom: full, none
        private const float Up = 0.6f;              // a surface whose normal points up at least this much is a floor
        private const float MaxSpan = 6 * 100f;     // a footprint wider than this (a whole room, a wall) casts nothing
        private const float MinSpan = 8f;           // nor one smaller than this (a removed item, a cup)

        internal sealed class Footprint
        {
            public Vector2[] Hull;
            public Vector2 Min, Max;
            public float Bottom, Soft;
            public bool Lift;   // the old place (lift the shadow) rather than the new one (cast it)

            /// <summary>How far a point is outside the outline (negative inside), seen from above.</summary>
            public float Distance(Vector2 p)
            {
                if (Hull.Length == 1) return Vector2.Distance(p, Hull[0]);
                float best = float.MaxValue;
                bool inside = Hull.Length >= 3;
                for (int i = 0; i < Hull.Length; i++)
                {
                    var a = Hull[i];
                    var b = Hull[(i + 1) % Hull.Length];
                    var e = b - a;
                    float t = e.LengthSquared() > 0 ? Math.Clamp(Vector2.Dot(p - a, e) / e.LengthSquared(), 0, 1) : 0;
                    best = Math.Min(best, Vector2.Distance(p, a + t * e));
                    if (e.X * (p.Y - a.Y) - e.Y * (p.X - a.X) < 0) inside = false;   // the hull is counter-clockwise
                }
                return inside ? -best : best;
            }

            /// <summary>How much of the shadow a surface point gets: 1 inside, fading to 0 at the soft edge.</summary>
            public float Amount(Vector3 p, Vector3 normal)
            {
                if (normal.Z < Up) return 0;
                float h = Math.Abs(p.Z - Bottom);
                if (h >= Far) return 0;
                if (p.X < Min.X - Soft || p.Y < Min.Y - Soft || p.X > Max.X + Soft || p.Y > Max.Y + Soft) return 0;
                float d = Distance(new Vector2(p.X, p.Y));
                float a = 1 - Smooth(-Soft * 0.25f, Soft, d);
                return a * (1 - Smooth(Near, Far, h));
            }

            /// <summary>Whether a surface point is in the ring around the outline whose light lifts the old shadow.</summary>
            public bool InRing(Vector3 p, Vector3 normal, out float weight)
            {
                weight = 0;
                if (normal.Z < Up || Math.Abs(p.Z - Bottom) >= Near * 2) return false;
                float d = Distance(new Vector2(p.X, p.Y));
                if (d < Soft || d > Soft + Ring) return false;
                weight = 1 / (1 + d - Soft);
                return true;
            }

            public float Ring => Math.Max(30f, Soft * 2);
            public float Reach => Soft + Ring;
        }

        private static float Smooth(float a, float b, float x)
        {
            float t = Math.Clamp((x - a) / (b - a), 0, 1);
            return t * t * (3 - 2 * t);
        }

        /// <summary>A footprint from points in the level, or null when it is too small or too large to cast one.</summary>
        internal static Footprint Make(IEnumerable<Vector3> points, bool lift)
        {
            var pts = points.ToList();
            if (pts.Count == 0) return null;
            var flat = pts.Select(p => new Vector2(p.X, p.Y)).ToList();
            var min = flat.Aggregate(Vector2.Min);
            var max = flat.Aggregate(Vector2.Max);
            float span = Vector2.Distance(min, max);
            if (span < MinSpan || span > MaxSpan) return null;
            return new Footprint
            {
                Hull = Hull(flat), Min = min, Max = max, Bottom = pts.Min(p => p.Z), Lift = lift,
                Soft = Math.Clamp(span * 0.2f, MinSoft, MaxSoft),
            };
        }

        // Andrew's monotone chain, counter-clockwise
        private static Vector2[] Hull(List<Vector2> pts)
        {
            var p = pts.Select(v => (MathF.Round(v.X, 1), MathF.Round(v.Y, 1))).Distinct().Select(t => new Vector2(t.Item1, t.Item2))
                .OrderBy(v => v.X).ThenBy(v => v.Y).ToList();
            if (p.Count < 3) return p.ToArray();
            static float Cross(Vector2 o, Vector2 a, Vector2 b) => (a.X - o.X) * (b.Y - o.Y) - (a.Y - o.Y) * (b.X - o.X);
            var h = new Vector2[2 * p.Count];
            int k = 0;
            for (int i = 0; i < p.Count; i++)
            {
                while (k >= 2 && Cross(h[k - 2], h[k - 1], p[i]) <= 0) k--;
                h[k++] = p[i];
            }
            for (int i = p.Count - 2, t = k + 1; i >= 0; i--)
            {
                while (k >= t && Cross(h[k - 2], h[k - 1], p[i]) <= 0) k--;
                h[k++] = p[i];
            }
            return h.Take(k - 1).ToArray();
        }

        // ---- the moved props' footprints ---------------------------------------------------------------------------

        /// <summary>The old and new footprints of the level's moved items and copies (not pieces: they move inside an
        /// item and rarely change what is under it).</summary>
        public static List<Footprint> PropFootprints(string game, string level, Dictionary<string, PropMoves.Move> moves)
        {
            var r = new List<Footprint>();
            if (moves == null || !moves.Keys.Any(k => !RoomParts.Parse(k, out _, out _) && !PropPieces.IsPiece(k))) return r;
            XbdLevel x;
            try { x = XbdLevel.Load(game, level, true); }
            catch (ToolException) { return r; }
            foreach (var o in x.Objects)
            {
                var root = o.Nodes.FirstOrDefault(n => n.Parent < 0) ?? o.Nodes.FirstOrDefault();
                if (root == null) continue;
                var items = PropMoves.Items(o);
                // each node's move, as PropMoves.Apply makes it: an item's own, then the whole prop's
                var delta = new Dictionary<int, Matrix4x4>();
                foreach (var item in items)
                {
                    if (!moves.TryGetValue($"{o.Index}.{item.Index}", out var im)) continue;
                    var nodes = PropMoves.Subtree(o, PropMoves.Wrapper(o, item));
                    var t = PropMoves.Turn(PropMoves.ItemPivot(o, item, nodes), im);
                    foreach (var n in nodes) delta[n.Index] = t;
                }
                if (moves.TryGetValue(o.Index.ToString(), out var pm))
                {
                    var t = PropMoves.Turn(PropMoves.Pivot(o, root), pm);
                    foreach (var n in o.Nodes) delta[n.Index] = delta.TryGetValue(n.Index, out var d) ? d * t : t;
                }
                foreach (var item in items)
                {
                    var nodes = PropMoves.Subtree(o, item);
                    var pts = Points(x, o, nodes);
                    if (delta.Count > 0 && nodes.Any(n => delta.ContainsKey(n.Index)))
                    {
                        Add(r, pts.Select(p => p.P), true);
                        Add(r, pts.Select(p => delta.TryGetValue(p.Node, out var t) ? Vector3.Transform(p.P, t) : p.P), false);
                    }
                    // copies of the prop, or of this item, cast a shadow where they are; the original keeps its own
                    foreach (var (key, m) in moves)
                    {
                        if (!PropMoves.IsCopy(key, out int of, out int copyItem, out _) || of != o.Index) continue;
                        if (copyItem >= 0 && copyItem != item.Index) continue;
                        var top = copyItem < 0 ? null : item;
                        var t = PropMoves.Turn(top == null ? PropMoves.Pivot(o, root) : PropMoves.ItemPivot(o, top, nodes), m);
                        Add(r, pts.Select(p => Vector3.Transform(p.P, t)), false);
                    }
                }
            }
            return r;
        }

        private static void Add(List<Footprint> r, IEnumerable<Vector3> pts, bool lift)
        {
            var f = Make(pts, lift);
            if (f != null) r.Add(f);
        }

        /// <summary>The vertices of the shapes the nodes place, in the level (box corners for skinned shapes).</summary>
        private static List<(Vector3 P, int Node)> Points(XbdLevel x, XbdObject o, List<XbdNode> nodes)
        {
            var set = nodes.ToHashSet();
            var r = new List<(Vector3, int)>();
            foreach (var s in o.Shapes)
            {
                var n = o.NodeFor(s);
                if (n == null || !set.Contains(n)) continue;
                if (s.Kind != "skinned" && s.Buffer >= 0 && s.Buffer < x.Buffers.Count)
                {
                    for (int i = 0; i < s.VertexCount; i++)
                        r.Add((Vector3.Transform(PropPieces.Local(x, s, i), n.World), n.Index));
                    continue;
                }
                foreach (var c in PropMoves.ShapeCorners(o, new List<XbdNode> { n })) r.Add((c, n.Index));
            }
            return r;
        }

        // ---- shading the room ------------------------------------------------------------------------------------

        /// <summary>Puts the game's own lightmaps back into data (all but the ones the player replaced or made larger),
        /// then shades the room under the footprints. skip: vertices of moved room parts (they carry their own light).
        /// Returns (vertex colours changed, lightmap texels changed, lightmaps changed).</summary>
        public static (int Vertices, int Texels, int Lightmaps) Apply(string game, string rel, NafLevel lvl, byte[] orig, byte[] data,
            List<Footprint> prints, HashSet<(int, int)> skip)
        {
            var replaced = Textures.PackedEntries(game).Where(e => string.Equals(e.Rel, rel, StringComparison.OrdinalIgnoreCase))
                .Select(e => e.Id).ToHashSet();
            var ours = new HashSet<int>();
            foreach (int id in lvl.TextureSets.Select(t => t.Lightmap).Where(id => id >= 0).Distinct())
            {
                if (!lvl.Textures.TryGetValue(id, out var at) || replaced.Contains(id) || Textures.Bigger(game, rel, id) != null) continue;
                Array.Copy(orig, at.Offset, data, at.Offset, at.Size);
                string format;
                try { format = DdsInfo.Read(new ReadOnlySpan<byte>(orig, at.Offset, at.Size)).Format; }
                catch (ToolException) { continue; }
                if (format is "DXT1" or "DXT3" or "DXT5" or "RGBA32") ours.Add(id);
            }
            if (prints.Count == 0) return (0, 0, 0);
            bool Close(Footprint f, Vector3 c, float radius) =>
                c.X + radius >= f.Min.X - f.Reach && c.X - radius <= f.Max.X + f.Reach && c.Y + radius >= f.Min.Y - f.Reach
                && c.Y - radius <= f.Max.Y + f.Reach && c.Z + radius >= f.Bottom - Far && c.Z - radius <= f.Bottom + Far;

            // the shapes near a footprint, split into those shaded by lightmap and by vertex colour
            var byLightmap = new Dictionary<int, List<int>>();
            var byVertex = new List<int>();
            for (int si = 0; si < lvl.Shapes.Count; si++)
            {
                var s = lvl.Shapes[si];
                var c = new Vector3(s.Center[0], s.Center[1], s.Center[2]);
                if (!prints.Any(f => Close(f, c, s.Center[3]))) continue;
                int lm = lvl.TextureSets[s.TextureSet].Lightmap;
                if (lm >= 0 && ours.Contains(lm))
                {
                    if (!byLightmap.TryGetValue(lm, out var list)) byLightmap[lm] = list = new List<int>();
                    list.Add(si);
                }
                else byVertex.Add(si);
            }
            int vertices = Vertices(lvl, orig, data, byVertex, prints, skip);
            int texels = 0, maps = 0;
            foreach (var (id, shapes) in byLightmap)
            {
                int n = Lightmap(lvl, orig, data, id, shapes, prints, skip);
                texels += n;
                if (n > 0) maps++;
            }
            return (vertices, texels, maps);
        }

        private static Vector3 Position(NafLevel lvl, byte[] d, NafTriShape s, int local) =>
            RoomParts.Position(lvl, d, lvl.Rooms[s.Room], s.VertexBuffer, s.FirstVertex + local);

        private static IEnumerable<(int, int, int)> Faces(NafTriShape s) =>
            s.Triangles().Where(t => t.Item1 < s.VertexCount && t.Item2 < s.VertexCount && t.Item3 < s.VertexCount);

        /// <summary>The colour each point should take: lifted to its ring's light under old footprints, then darkened
        /// under new ones. ring: per old footprint, the average light around it (or null).</summary>
        private static Vector3 Shade(Vector3 colour, Vector3 p, Vector3 normal, List<Footprint> prints, Vector3?[] ring)
        {
            for (int i = 0; i < prints.Count; i++)
            {
                if (!prints[i].Lift || ring[i] is not Vector3 around) continue;
                float a = prints[i].Amount(p, normal);
                if (a > 0) colour = Vector3.Lerp(colour, Vector3.Max(colour, around), a);
            }
            float keep = 1;
            foreach (var f in prints)
                if (!f.Lift) keep = Math.Min(keep, 1 - (1 - Darkest) * f.Amount(p, normal));
            return colour * keep;
        }

        private static Vector3?[] Rings(List<Footprint> prints, IEnumerable<(Vector3 P, Vector3 N, Vector3 C)> samples)
        {
            var sum = new Vector3[prints.Count];
            var weight = new float[prints.Count];
            foreach (var (p, n, c) in samples)
                for (int i = 0; i < prints.Count; i++)
                    if (prints[i].Lift && prints[i].InRing(p, n, out float w)) { sum[i] += c * w; weight[i] += w; }
            return Enumerable.Range(0, prints.Count).Select(i => weight[i] > 0 ? sum[i] / weight[i] : (Vector3?)null).ToArray();
        }

        // ---- vertex colours: RGBA at byte 8 of each vertex, at half brightness ---------------------------------------

        private static int Vertices(NafLevel lvl, byte[] orig, byte[] data, List<int> shapes, List<Footprint> prints, HashSet<(int, int)> skip)
        {
            // each vertex's place and normal (the average of its faces'), from the game's own geometry
            var at = new Dictionary<(int, int), (Vector3 P, Vector3 N)>();
            foreach (int si in shapes)
            {
                var s = lvl.Shapes[si];
                foreach (var (a, b, c) in Faces(s))
                {
                    Vector3 pa = Position(lvl, orig, s, a), pb = Position(lvl, orig, s, b), pc = Position(lvl, orig, s, c);
                    var n = Vector3.Cross(pb - pa, pc - pa);
                    foreach (int v in new[] { a, b, c })
                    {
                        var key = (s.VertexBuffer, s.FirstVertex + v);
                        at[key] = at.TryGetValue(key, out var e) ? (e.P, e.N + n) : (v == a ? pa : v == b ? pb : pc, n);
                    }
                }
            }
            Vector3 Colour(byte[] d, int o) => new Vector3(d[o], d[o + 1], d[o + 2]);
            int Offset((int Vb, int I) k) => lvl.VertexBuffers[k.Vb].Offset + k.I * lvl.VertexBuffers[k.Vb].Stride + 8;
            var verts = at.Where(kv => !skip.Contains(kv.Key)).Select(kv => (kv.Key, kv.Value.P, N: Vector3.Normalize(kv.Value.N))).ToList();
            var ring = Rings(prints, verts.Select(v => (v.P, v.N, Colour(orig, Offset(v.Key)))));
            int changed = 0;
            foreach (var (key, p, n) in verts)
            {
                int o = Offset(key);
                var c = Colour(orig, o);
                var s = Shade(c, p, n, prints, ring);
                if (Vector3.DistanceSquared(s, c) < 0.25f) continue;
                data[o] = (byte)Math.Clamp(MathF.Round(s.X), 0, 255);
                data[o + 1] = (byte)Math.Clamp(MathF.Round(s.Y), 0, 255);
                data[o + 2] = (byte)Math.Clamp(MathF.Round(s.Z), 0, 255);
                changed++;
            }
            return changed;
        }

        // ---- lightmaps: the shapes' faces drawn in lightmap space (UV set 2, at byte 16), each texel shaded at the
        // place in the level it lights ------------------------------------------------------------------------------

        private static int Lightmap(NafLevel lvl, byte[] orig, byte[] data, int id, List<int> shapes, List<Footprint> prints, HashSet<(int, int)> skip)
        {
            var (offset, size) = lvl.Textures[id];
            var dds = new ReadOnlySpan<byte>(orig, offset, size);
            var info = DdsInfo.Read(dds);
            var img = Dds.Decode(dds);
            int w = img.Width, h = img.Height;
            var where = new Vector3[w * h];
            var normal = new Vector3[w * h];
            var covered = new bool[w * h];
            foreach (int si in shapes)
            {
                var s = lvl.Shapes[si];
                var vb = lvl.VertexBuffers[s.VertexBuffer];
                Vector2 Uv(int v)
                {
                    int o = vb.Offset + (s.FirstVertex + v) * vb.Stride + 16;
                    return new Vector2(BitConverter.ToInt16(orig, o) / 32767f * w, BitConverter.ToInt16(orig, o + 2) / 32767f * h);
                }
                foreach (var (a, b, c) in Faces(s))
                {
                    if (skip.Contains((s.VertexBuffer, s.FirstVertex + a))) continue;   // a moved room part's own face
                    Vector3 pa = Position(lvl, orig, s, a), pb = Position(lvl, orig, s, b), pc = Position(lvl, orig, s, c);
                    var n = Vector3.Cross(pb - pa, pc - pa);
                    if (n.LengthSquared() < 1e-8f) continue;
                    n = Vector3.Normalize(n);
                    if (n.Z < Up) continue;   // only floors take or give the shadow
                    if (!prints.Any(f => Math.Abs(Math.Min(pa.Z, Math.Min(pb.Z, pc.Z)) - f.Bottom) < Far + 1 || Math.Abs(Math.Max(pa.Z, Math.Max(pb.Z, pc.Z)) - f.Bottom) < Far + 1)) continue;
                    Vector2 ta = Uv(a), tb = Uv(b), tc = Uv(c);
                    float area = (tb.X - ta.X) * (tc.Y - ta.Y) - (tb.Y - ta.Y) * (tc.X - ta.X);
                    if (MathF.Abs(area) < 1e-6f) continue;
                    int x0 = (int)MathF.Floor(Math.Min(ta.X, Math.Min(tb.X, tc.X))), x1 = (int)MathF.Ceiling(Math.Max(ta.X, Math.Max(tb.X, tc.X)));
                    int y0 = (int)MathF.Floor(Math.Min(ta.Y, Math.Min(tb.Y, tc.Y))), y1 = (int)MathF.Ceiling(Math.Max(ta.Y, Math.Max(tb.Y, tc.Y)));
                    if (x1 - x0 > 2 * w || y1 - y0 > 2 * h) continue;   // wraps more than the texture: not a lightmap layout
                    for (int y = y0; y <= y1; y++)
                        for (int x = x0; x <= x1; x++)
                        {
                            var q = new Vector2(x + 0.5f, y + 0.5f);
                            float u = ((tb.X - q.X) * (tc.Y - q.Y) - (tb.Y - q.Y) * (tc.X - q.X)) / area;
                            float v = ((tc.X - q.X) * (ta.Y - q.Y) - (tc.Y - q.Y) * (ta.X - q.X)) / area;
                            float t = 1 - u - v;
                            const float e = -0.02f;
                            if (u < e || v < e || t < e) continue;
                            int px = ((x % w) + w) % w, py = ((y % h) + h) % h, k = py * w + px;
                            if (covered[k]) continue;
                            covered[k] = true;
                            where[k] = pa * u + pb * v + pc * t;
                            normal[k] = n;
                        }
                }
            }
            Vector3 Px(byte[] p, int k) => new Vector3(p[4 * k], p[4 * k + 1], p[4 * k + 2]);
            var ring = Rings(prints, Enumerable.Range(0, w * h).Where(k => covered[k]).Select(k => (where[k], normal[k], Px(img.Pixels, k))));
            var shaded = (byte[])img.Pixels.Clone();
            var change = new Vector3[w * h];   // shaded minus the game's, per texel
            var changed = new bool[w * h];
            int count = 0;
            for (int k = 0; k < w * h; k++)
            {
                if (!covered[k]) continue;
                var c = Px(img.Pixels, k);
                var s = Shade(c, where[k], normal[k], prints, ring);
                if (Vector3.DistanceSquared(s, c) < 0.25f) continue;
                Put(shaded, k, s);
                change[k] = s - c;
                changed[k] = true;
                count++;
            }
            if (count == 0) return 0;
            // texels just outside the faces are blended in by filtering: they take their neighbours' change (added, not
            // multiplied, so a near-black texel next to a lifted one doesn't jump to a bright colour)
            for (int pass = 0; pass < 2; pass++)
            {
                var next = (bool[])changed.Clone();
                for (int y = 0; y < h; y++)
                    for (int x = 0; x < w; x++)
                    {
                        int k = y * w + x;
                        if (changed[k] || covered[k]) continue;
                        Vector3 sum = Vector3.Zero;
                        int n = 0;
                        for (int dy = -1; dy <= 1; dy++)
                            for (int dx = -1; dx <= 1; dx++)
                            {
                                int nx = x + dx, ny = y + dy;
                                if (nx < 0 || ny < 0 || nx >= w || ny >= h || !changed[ny * w + nx]) continue;
                                sum += change[ny * w + nx];
                                n++;
                            }
                        if (n == 0) continue;
                        change[k] = sum / n;
                        Put(shaded, k, Px(img.Pixels, k) + change[k]);
                        next[k] = true;
                    }
                changed = next;
            }
            Write(data, offset, info, new RgbaImage { Width = w, Height = h, Pixels = shaded }, changed);
            return count;
        }

        private static void Put(byte[] p, int k, Vector3 c)
        {
            p[4 * k] = (byte)Math.Clamp(MathF.Round(c.X), 0, 255);
            p[4 * k + 1] = (byte)Math.Clamp(MathF.Round(c.Y), 0, 255);
            p[4 * k + 2] = (byte)Math.Clamp(MathF.Round(c.Z), 0, 255);
        }

        /// <summary>Writes the shaded picture into the texture at offset, every mip level: only the 4x4 blocks that hold
        /// a changed texel are encoded again, so the rest of the lightmap keeps the game's own bytes.</summary>
        private static void Write(byte[] data, int offset, DdsInfo info, RgbaImage img, bool[] changed)
        {
            int at = offset + 128;
            var level = img;
            var mask = changed;
            int w = img.Width, h = img.Height;
            for (int m = 0; m < info.Mips; m++)
            {
                if (info.Format == "RGBA32")
                {
                    for (int k = 0; k < w * h; k++)
                        if (mask[k])
                        {
                            data[at + 4 * k] = level.Pixels[4 * k + 2];
                            data[at + 4 * k + 1] = level.Pixels[4 * k + 1];
                            data[at + 4 * k + 2] = level.Pixels[4 * k];
                        }
                    at += w * h * 4;
                }
                else
                {
                    int kind = info.Format == "DXT1" ? 1 : info.Format == "DXT3" ? 3 : 5, block = kind == 1 ? 8 : 16;
                    // keep each texel's alpha as the game has it (DXT1 lightmaps are opaque, the others carry alpha)
                    byte[] enc = Dxt.Encode(level, kind);
                    int bw = (w + 3) / 4, bh = (h + 3) / 4;
                    for (int by = 0; by < bh; by++)
                        for (int bx = 0; bx < bw; bx++)
                        {
                            bool any = false;
                            for (int y = by * 4; y < Math.Min(h, by * 4 + 4) && !any; y++)
                                for (int x = bx * 4; x < Math.Min(w, bx * 4 + 4); x++)
                                    if (mask[y * w + x]) { any = true; break; }
                            if (!any) continue;
                            int b = by * bw + bx;
                            Array.Copy(enc, b * block, data, at + b * block, block);
                        }
                    at += bw * bh * block;
                }
                if (m + 1 >= info.Mips || (w == 1 && h == 1)) break;
                int nw = Math.Max(1, w / 2), nh = Math.Max(1, h / 2);
                var half = new bool[nw * nh];
                for (int y = 0; y < h; y++)
                    for (int x = 0; x < w; x++)
                        if (mask[y * w + x]) half[Math.Min(nh - 1, y / 2) * nw + Math.Min(nw - 1, x / 2)] = true;
                level = ImageOps.Half(level);
                mask = half;
                w = nw;
                h = nh;
            }
        }
    }
}
