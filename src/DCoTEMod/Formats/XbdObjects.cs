// DCoTE-mods - reading the dynamic objects of a level (props, doors, machinery, skinned meshes in their bind pose):
// Resources\Xbox\<LEVEL>.xbd (a chunk archive; its DYNL chunk holds the objects) and <LEVEL>.pc.xbd (their DDS
// textures and vertex buffers). The layout is described in docs/formats/levels-and-objects.md. Trololp's notes in
// COC_DCoTE_export (linked in CREDITS.md) were the starting point; this reader is a separate implementation.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Numerics;

namespace DCoTEMods.Formats
{
    internal sealed class XbdNode
    {
        public int Index, Type, Parent, Child, Sibling, Id;
        public Matrix4x4 Local, World; // row vectors: p' = p * M (Direct3D)
    }

    internal sealed class XbdShape
    {
        public string Kind; // normal, alpha, skinned
        public byte Flags;
        public float[] Center = new float[4]; // vertices are Center.xyz + raw / 32767 * Center.w
        public int TextureSet, VertexCount, VertexFormat, VirtualBuffer, FirstVertex, Mesh;
        public bool Strip;
        public ushort[] Indices;
        public int Bones;
        // filled in by XbdLevel.MapBuffers
        public int Buffer = -1, Stride;

        public IEnumerable<(int, int, int)> Triangles() =>
            new NafTriShape { Strip = Strip, Indices = Indices }.Triangles();
    }

    internal sealed class XbdObject
    {
        public int Index;
        public readonly List<XbdNode> Nodes = new List<XbdNode>();
        public readonly List<NafTextureSet> TextureSets = new List<NafTextureSet>();
        public readonly List<XbdShape> Shapes = new List<XbdShape>();

        public XbdNode NodeFor(XbdShape s) =>
            Nodes.FirstOrDefault(n => n.Id == s.Mesh && n.Type == 1) ?? Nodes.FirstOrDefault(n => n.Id == s.Mesh);
    }

    internal sealed class XbdBuffer
    {
        public int Id, Stride, Count, Offset;
    }

    internal sealed class XbdLevel
    {
        public string Name;
        public readonly Dictionary<string, byte[]> Chunks = new Dictionary<string, byte[]>();
        public readonly List<XbdObject> Objects = new List<XbdObject>();
        public readonly Dictionary<int, (int Offset, int Size)> Textures = new Dictionary<int, (int, int)>();
        public readonly List<XbdBuffer> Buffers = new List<XbdBuffer>();
        public byte[] Resources, CommonResources;
        public readonly Dictionary<int, (int Offset, int Size)> CommonTextures = new Dictionary<int, (int, int)>();
        public readonly List<string> Warnings = new List<string>();

        public static string Dir(string game) => Path.Combine(game, "Resources", "Xbox");

        /// <summary>Archives that have objects and resources, by name (e.g. 01_HOUSE).</summary>
        public static IEnumerable<string> List(string game)
        {
            string dir = Dir(game);
            if (!Directory.Exists(dir))
                return Enumerable.Empty<string>();
            return Directory.GetFiles(dir, "*.pc.xbd")
                .Select(f => Path.GetFileName(f).Substring(0, Path.GetFileName(f).Length - ".pc.xbd".Length))
                .Where(n => File.Exists(Path.Combine(dir, n + ".xbd")) && !n.Equals("common", StringComparison.OrdinalIgnoreCase))
                .OrderBy(n => n, StringComparer.OrdinalIgnoreCase);
        }

        /// <summary>The archive for a level folder name, or null.</summary>
        public static string Find(string game, string level) =>
            List(game).FirstOrDefault(n => string.Equals(n, level, StringComparison.OrdinalIgnoreCase));

        public static XbdLevel Load(string game, string name)
        {
            string dir = Dir(game);
            var x = new XbdLevel { Name = name };
            x.ReadChunks(File.ReadAllBytes(Path.Combine(dir, name + ".xbd")));
            x.Resources = File.ReadAllBytes(Path.Combine(dir, name + ".pc.xbd"));
            x.ReadResources(x.Resources, x.Textures, x.Buffers);
            // textures shared by all levels: object texture ids below 20000
            string common = Path.Combine(dir, "common.pc.xbd");
            if (File.Exists(common))
            {
                x.CommonResources = File.ReadAllBytes(common);
                x.ReadResources(x.CommonResources, x.CommonTextures, new List<XbdBuffer>());
            }
            if (x.Chunks.TryGetValue("DYNL", out var dynl))
                x.ReadObjects(dynl);
            x.MapBuffers();
            return x;
        }

        private void ReadChunks(byte[] d)
        {
            if (d.Length < 12 || d[0] != 'K' || d[1] != 'N' || d[2] != 'H' || d[3] != 'C')
                throw new ToolException(Name + ".xbd is not a chunk archive");
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n; i++)
            {
                if (p + 8 > d.Length) throw new ToolException(Name + ".xbd is cut short");
                string sig = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (size < 0 || p + 8 + size > d.Length) throw new ToolException(Name + ".xbd is cut short");
                Chunks[sig] = d.AsSpan(p + 8, size).ToArray();
                p += 8 + size;
            }
        }

        // .pc.xbd: entries one after another. A texture: u16 index, "DXTn", u16 width, u16 height, u32 size, a DDS
        // file. A vertex buffer: u16 index, u32 stride, u32 size, the vertices.
        private void ReadResources(byte[] d, Dictionary<int, (int, int)> textures, List<XbdBuffer> buffers)
        {
            int p = 0;
            while (p + 10 <= d.Length)
            {
                int id = BitConverter.ToUInt16(d, p);
                if (d[p + 2] == 'D' && d[p + 3] == 'X')
                {
                    int size = BitConverter.ToInt32(d, p + 10);
                    if (size < 0 || p + 14 + size > d.Length) throw new ToolException(Name + ".pc.xbd: a texture is cut short");
                    textures[id] = (p + 14, size);
                    p += 14 + size;
                }
                else
                {
                    int stride = BitConverter.ToInt32(d, p + 2), size = BitConverter.ToInt32(d, p + 6);
                    if (stride <= 0 || stride > 256 || size < 0 || p + 10 + size > d.Length)
                        throw new ToolException(Name + ".pc.xbd: not in the expected format at byte " + p);
                    buffers.Add(new XbdBuffer { Id = id, Stride = stride, Count = size / stride, Offset = p + 10 });
                    p += 10 + size;
                }
            }
        }

        private void ReadObjects(byte[] d)
        {
            var r = new NafLevel.Reader(d, Name + ".xbd DYNL");
            r.I32(); // version 1
            int count = r.I32();
            for (int i = 0; i < count; i++)
            {
                int nodes = r.U16();
                if (nodes == 0xFFFF)
                    continue;
                var o = new XbdObject { Index = i };
                for (int k = 0; k < nodes; k++)
                {
                    var n = new XbdNode { Index = k, Type = r.U16(), Parent = Opt(r.U16()), Child = Opt(r.U16()), Sibling = Opt(r.U16()), Id = r.U16() };
                    r.U16();
                    n.Local = Matrix(r);
                    n.World = Matrix(r);
                    o.Nodes.Add(n);
                }
                r.I32();
                int sets = r.U16();
                for (int k = 0; k < sets; k++)
                    o.TextureSets.Add(new NafTextureSet { Diffuse = Opt(r.U16()), Lightmap = Opt(r.U16()), Detail = Opt(r.U16()) });
                foreach (string kind in new[] { "normal", "alpha", "skinned" })
                {
                    int shapes = r.I32();
                    for (int k = 0; k < shapes; k++)
                        o.Shapes.Add(Shape(r, kind));
                }
                Objects.Add(o);
            }
        }

        private static int Opt(int v) => v == 0xFFFF ? -1 : v;

        private static Matrix4x4 Matrix(NafLevel.Reader r) => new Matrix4x4(
            r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(),
            r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32());

        private static XbdShape Shape(NafLevel.Reader r, string kind)
        {
            r.Sync();
            var s = new XbdShape { Kind = kind, Flags = r.U8() };
            for (int k = 0; k < 4; k++) s.Center[k] = r.F32();
            r.U16();
            s.TextureSet = r.U16();
            s.VertexCount = r.I32();
            s.VertexFormat = r.I32();
            s.VirtualBuffer = r.I32();
            s.FirstVertex = r.I32();
            uint faces = r.U32();
            s.Strip = (faces & 0x40000000) != 0;
            int prims = (int)(faces & 0x3fffffff);
            int count = s.Strip ? prims : prims * 3;
            s.Indices = new ushort[count];
            for (int k = 0; k < count; k++) s.Indices[k] = (ushort)r.U16();
            s.Mesh = r.I32();
            if (r.U8() != 0)
            {
                // vertex morph targets (faces, flags): skipped, the base shape is shown
                r.U8();
                int targets = r.U8(), verts = r.U16();
                r.Skip(12);
                int a = r.U8(), b = r.U8(), c = r.U8(), sparse = r.U8();
                if (sparse != 0)
                    for (int t = 0; t < targets; t++) r.Skip(r.U16() * 2 * (a + b + c + 1));
                else
                    r.Skip(targets * verts * (a + b + c) * 2);
            }
            if (kind == "skinned")
            {
                r.I32(); r.I32();
                r.I32(); // faces
                r.I32(); // vertices
                s.Bones = r.I32();
                r.I32(); // its own virtual buffer id
                r.Skip(count * 2); // a second copy of the index buffer
                int palette = r.U16(), combos = r.U16();
                for (int k = 0; k < combos; k++) r.Skip(20 + palette * 4);
                r.I32();
                r.Skip(s.Bones * 68);
                r.Skip(72);
            }
            return s;
        }

        /// <summary>Packed vertex size for a Direct3D vertex format: int16 position (6), int16 normal (6), int16 UV
        /// pairs (4 each), colour (4).</summary>
        private static int PackedStride(int fvf)
        {
            int stride = 6;
            if ((fvf & 0x10) != 0) stride += 6;
            stride += 4 * ((fvf >> 8) & 0xF);
            if ((fvf & 0x40) != 0) stride += 4;
            return stride;
        }

        // Shapes name their vertex buffer by a virtual id that the files don't resolve directly. Static shapes of one
        // vertex format share a pooled buffer; skinned shapes each have their own, in the same order as their ids.
        // A candidate is right when the decoded vertices reach exactly the shape's bounding radius.
        private void MapBuffers()
        {
            var shapes = Objects.SelectMany(o => o.Shapes).ToList();
            foreach (var group in shapes.Where(s => s.Kind != "skinned").GroupBy(s => s.VertexFormat))
            {
                int stride = PackedStride(group.Key);
                int need = group.Max(s => s.FirstVertex + s.VertexCount);
                var best = Buffers.Where(b => b.Stride == stride && b.Count >= need)
                    .OrderByDescending(b => group.Count(s => Fits(s, b, stride)))
                    .ThenBy(b => b.Count).FirstOrDefault();
                if (best == null)
                {
                    Warnings.Add($"no vertex buffer for {group.Count()} shapes of vertex format 0x{group.Key:x}");
                    continue;
                }
                foreach (var s in group) { s.Buffer = Buffers.IndexOf(best); s.Stride = stride; }
            }
            var used = new HashSet<XbdBuffer>(shapes.Where(s => s.Buffer >= 0).Select(s => Buffers[s.Buffer]));
            int after = -1;
            foreach (var s in shapes.Where(s => s.Kind == "skinned").OrderBy(s => s.VirtualBuffer))
            {
                var pick = Buffers.Select((b, i) => (b, i))
                    .Where(t => t.i > after && !used.Contains(t.b) && t.b.Stride >= 28 && t.b.Count >= s.VertexCount && Fits(s, t.b, t.b.Stride))
                    .Select(t => (int?)t.i).FirstOrDefault();
                if (pick == null)
                {
                    Warnings.Add($"no vertex buffer found for a skinned shape of {s.VertexCount} vertices");
                    continue;
                }
                s.Buffer = after = pick.Value;
                s.Stride = Buffers[s.Buffer].Stride;
                used.Add(Buffers[s.Buffer]);
            }
        }

        private bool Fits(XbdShape s, XbdBuffer b, int stride)
        {
            if (s.FirstVertex + s.VertexCount > b.Count || s.VertexCount == 0)
                return false;
            double max = 0;
            for (int i = 0; i < s.VertexCount; i++)
            {
                int o = b.Offset + (s.FirstVertex + i) * stride;
                double x = BitConverter.ToInt16(Resources, o), y = BitConverter.ToInt16(Resources, o + 2), z = BitConverter.ToInt16(Resources, o + 4);
                max = Math.Max(max, x * x + y * y + z * z);
            }
            double ratio = Math.Sqrt(max) / 32767;
            return ratio > 0.98 && ratio < 1.001;
        }

        /// <summary>The level geometry (NifExport) of the same level, for texture ids with the 0x8000 bit.</summary>
        public NafLevel Background;

        /// <summary>An object texture id names one of three texture lists: with the 0x8000 bit, the level geometry's
        /// own textures (NifExport.pc.naf); from 20000 up, this archive's (the level's .pc.xbd); below that, the
        /// textures shared by all levels (common.pc.xbd).</summary>
        public bool HasTexture(int id) => !Texture(id).IsEmpty;

        public ReadOnlySpan<byte> Texture(int id)
        {
            if (id < 0) return default;
            if ((id & 0x8000) != 0)
                return Background != null ? Background.Texture(id & 0x7FFF) : default;
            if (id >= LevelTextureBase)
                return Textures.TryGetValue(id - LevelTextureBase, out var t) ? new ReadOnlySpan<byte>(Resources, t.Offset, t.Size) : default;
            return CommonTextures.TryGetValue(id, out var c) ? new ReadOnlySpan<byte>(CommonResources, c.Offset, c.Size) : default;
        }

        private const int LevelTextureBase = 20000;
    }
}
