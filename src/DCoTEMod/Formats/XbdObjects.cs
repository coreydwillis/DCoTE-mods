// DCoTE-mods - reading the dynamic objects of a level (props, doors, machinery, skinned meshes in their bind pose)
// and its characters (people and creatures, in their bind pose): Resources\Xbox\<LEVEL>.xbd (a chunk archive; its
// DYNL chunk holds the objects, CHAR the characters) and <LEVEL>.pc.xbd (their DDS textures and vertex buffers). The layout is described in docs/formats/levels-and-objects.md. Trololp's notes in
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
        public int LocalAt = -1;       // DYNL only: where Local starts in the chunk (World follows it)
    }

    internal sealed class XbdShape
    {
        public string Kind; // normal, alpha, skinned
        public byte Flags;
        public float[] Center = new float[4]; // vertices are Center.xyz + raw / 32767 * Center.w
        public int CenterAt;                  // where Center is in the DYNL chunk (PropPieces rewrites it)
        public int TextureSet, VertexCount, VertexFormat, VirtualBuffer, FirstVertex, Mesh;
        public int MeshAt = -1;                // DYNL only: where Mesh is in the chunk (PropMoves gives copies new ids)
        public readonly List<int> BoneNodeAt = new List<int>();   // DYNL only: where each of BoneNodes is
        public bool Strip;
        public ushort[] Indices;
        public int Bones;
        public readonly List<Matrix4x4> InverseBind = new List<Matrix4x4>();   // props' skinned shapes: per bone
        public readonly List<int> BoneNodes = new List<int>();
        public readonly List<string> BoneNames = new List<string>();   // characters' skinned shapes: each bone's name
        public readonly List<XbdBonePalette> Palettes = new List<XbdBonePalette>();   // skinned: which bones each vertex range uses

        /// <summary>A skinned vertex's bone number as an index into BoneNodes: through its range's palette.</summary>
        public int BoneOf(int vertex, int local)
        {
            XbdBonePalette pick = Palettes.Count == 1 ? Palettes[0] : null;
            foreach (var p in Palettes)
                if (vertex >= p.VertexStart && vertex < p.VertexStart + p.VertexCount) { pick = p; break; }
            if (pick == null || local >= pick.Bones.Length) return local;
            int b = pick.Bones[local];
            return b >= 0 && b < Bones ? b : -1;
        }
        public int NormalMap = -1;   // characters: the id of the normal map (not used for drawing yet)
        public string Part = "";   // a character's mesh name, such as #LOD[0]{1} (level of detail 0, part 1) or eyeL
        // filled in by XbdLevel.MapBuffers
        public int Buffer = -1, Stride;
        // characters: where this mesh is in the CHAR chunk, and where its normal map, colour texture and virtual
        // buffer ids are (-1 where it has none), for dcotemod character copy
        public int MeshStart = -1, MeshEnd = -1, NormalAt = -1, TextureAt = -1, BufferAt = -1;

        public IEnumerable<(int, int, int)> Triangles() =>
            new NafTriShape { Strip = Strip, Indices = Indices }.Triangles();
    }

    internal sealed class XbdBonePalette
    {
        public int FaceStart, FaceCount, VertexStart, VertexCount;
        public int[] Bones;   // palette slot -> index into the shape's BoneNodes (-1: empty)
    }

    internal sealed class XbdObject
    {
        public int Index;
        public string Name = "";   // characters only, such as "Cultist Variant #1"
        public int Class, Variant; // characters only
        public int StartAt, EndAt; // DYNL and CHAR: where its record starts and ends in the chunk (PropMoves copies props)
        // CHAR only, for `dcotemod character study`: the fields not understood yet, kept as read
        public int[] Unknown = new int[5];          // the five u32 after class and variant
        public int[] PhysicsHead = new int[2];      // the two u32 after the count of 24-byte records
        public int PhysicsCount;                    // how many 24-byte records (a node id and five floats)
        public byte[] Tail = new byte[0];           // the 11 bytes after the meshes
        public int MeshesAt = -1, TailAt = -1;      // characters: where the meshes and those 11 bytes start in CHAR
        public readonly List<(uint A, uint B)> Pairs = new List<(uint, uint)>();   // the u32 pairs at the end
        public readonly List<string> BoneNames = new List<string>();
        public readonly List<XbdNode> Nodes = new List<XbdNode>();
        public readonly List<NafTextureSet> TextureSets = new List<NafTextureSet>();
        public readonly List<XbdShape> Shapes = new List<XbdShape>();

        /// <summary>For a character, the meshes of the most detailed level (the others are simpler copies).</summary>
        public IEnumerable<XbdShape> Detailed => Shapes.Where(s => !s.Part.StartsWith("#LOD[") || s.Part.StartsWith("#LOD[0]"));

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
        public readonly List<XbdObject> Characters = new List<XbdObject>();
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

        /// <summary>The copy the game reads: a texture replacement in the mods folder has the same layout.</summary>
        internal static string ModCopy(string game, string file)
        {
            // while a texture of it is larger, the copy laid out as the game's file (Textures.BasePath)
            string bas = DCoTEMods.Textures.BasePath(game, Path.GetRelativePath(game, file));
            if (File.Exists(bas)) return bas;
            string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, file));
            return File.Exists(mod) ? mod : file;
        }

        /// <param name="unmoved">the props where the game has them, not where dcotemod model move put them (the
        /// Mod Studio's Levels viewer moves them itself)</param>
        public static XbdLevel Load(string game, string name, bool unmoved = false)
        {
            string dir = Dir(game);
            var x = new XbdLevel { Name = name, gameDir = game };
            string xbd = Path.Combine(dir, name + ".xbd");
            x.ReadChunks(File.ReadAllBytes(unmoved ? xbd : ModCopy(game, xbd)));   // with moved props, unless unmoved
            string res = Path.Combine(dir, name + ".pc.xbd"), resCopy = ModCopy(game, res);
            x.Resources = File.ReadAllBytes(resCopy);
            x.ReadResources(x.Resources, x.Textures, x.Buffers);
            if (unmoved && resCopy != res)
            {
                // the mods folder's copy keeps its replaced textures, with the game's own vertices (PropPieces)
                byte[] own = File.ReadAllBytes(res);
                if (own.Length == x.Resources.Length)
                    foreach (var b in x.Buffers)
                        Array.Copy(own, b.Offset, x.Resources, b.Offset, b.Count * b.Stride);
            }
            // textures shared by all levels: object texture ids below 20000
            string common = Path.Combine(dir, "common.pc.xbd");
            if (File.Exists(common))
            {
                x.CommonResources = File.ReadAllBytes(ModCopy(game, common));
                x.ReadResources(x.CommonResources, x.CommonTextures, new List<XbdBuffer>());
            }
            if (x.Chunks.TryGetValue("DYNL", out var dynl))
                x.ReadObjects(dynl);
            else if (x.Chunks.TryGetValue("DYNC", out var dync))
                x.ReadObjects(dync);   // common.xbd: the objects every level shares (weapons, pickups), as in DYNL
            if (x.Chunks.TryGetValue("CHAR", out var chars))
            {
                try { x.ReadCharacters(chars); }
                catch (ToolException e)
                {
                    x.Characters.Clear();
                    x.Warnings.Add("the characters could not be read: " + e.Message);
                }
            }
            x.NumberTextures();
            if (x.Chunks.ContainsKey("DYNC") && !x.Chunks.ContainsKey("DYNL"))
                x.NumberCommonTextures();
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

        /// <summary>The props of a DYNL chunk alone (no resources): for finding where their matrices are.</summary>
        public static List<XbdObject> ParseObjects(byte[] dynl, string name)
        {
            var x = new XbdLevel { Name = name };
            x.ReadObjects(dynl);
            return x.Objects;
        }

        private void ReadObjects(byte[] d)
        {
            var r = new NafLevel.Reader(d, Name + ".xbd DYNL");
            r.I32(); // version 1
            int count = r.I32();
            for (int i = 0; i < count; i++)
            {
                int start = r.Pos;
                int nodes = r.U16();
                if (nodes == 0xFFFF)
                    continue;
                var o = new XbdObject { Index = i, StartAt = start };
                ReadNodes(r, o, nodes);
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
                o.EndAt = r.Pos;
                Objects.Add(o);
            }
        }

        private static void ReadNodes(NafLevel.Reader r, XbdObject o, int nodes)
        {
            for (int k = 0; k < nodes; k++)
            {
                var n = new XbdNode { Index = k, Type = r.U16(), Parent = Opt(r.U16()), Child = Opt(r.U16()), Sibling = Opt(r.U16()), Id = r.U16() };
                r.U16();
                n.LocalAt = r.Pos;
                n.Local = Matrix(r);
                n.World = Matrix(r);
                o.Nodes.Add(n);
            }
        }

        // CHAR: a u32 version (1) and a u32 character count. Each character: a u32 length and its name; seven u32
        // (class, variant and five not yet understood); its nodes, as in DYNL (the skeleton is a 3ds Max biped);
        // a u32 size and that many bytes of zero-separated bone names; a u32 count, two u32 and that many 24-byte
        // records (a node id and five floats, likely physics); its meshes; then 11 bytes, a u32 count and that many
        // pairs of u32 (likely its animations). A mesh starts with the u32 id of the node it hangs from, a u8 type
        // (2 skinned, 1 static), a u8 length and its name.
        private void ReadCharacters(byte[] d)
        {
            var r = new NafLevel.Reader(d, Name + ".xbd CHAR");
            r.I32();
            int count = r.I32();
            for (int i = 0; i < count; i++)
            {
                var o = new XbdObject { Index = i, StartAt = r.Pos };
                o.Name = r.Text(r.I32()).Trim();
                o.Class = r.I32();
                o.Variant = r.I32();
                for (int k = 0; k < 5; k++) o.Unknown[k] = r.I32();
                ReadNodes(r, o, r.U16());
                // a character's world matrices are not filled in (identity): build them from the local ones
                foreach (var n in o.Nodes)
                    n.World = WorldOf(o, n, 0);
                o.BoneNames.AddRange(r.Text(r.I32()).Split('\0'));
                int records = r.I32();
                o.PhysicsCount = records;
                o.PhysicsHead[0] = r.I32();
                o.PhysicsHead[1] = r.I32();
                r.Skip(records * 24);
                var ids = new HashSet<int>(o.Nodes.Select(n => n.Id));
                o.MeshesAt = r.Pos;
                while (r.Pos + 6 <= r.Length && ids.Contains(r.PeekI32()))
                {
                    int meshStart = r.Pos;
                    var s = CharacterMesh(r);
                    s.MeshStart = meshStart;
                    s.MeshEnd = r.Pos;
                    if (s.Kind == "skinned")
                    {
                        // a character has no texture sets: give each texture one, so it draws like an object
                        int set = o.TextureSets.FindIndex(t => t.Diffuse == s.TextureSet);
                        if (set < 0)
                        {
                            set = o.TextureSets.Count;
                            o.TextureSets.Add(new NafTextureSet { Diffuse = s.TextureSet, Lightmap = -1, Detail = -1 });
                        }
                        s.TextureSet = set;
                        // each bone's node: the one its inverse bind matrix undoes, back to the node the mesh hangs
                        // from (the names don't say: the skeleton's name list is not in node order). The skeleton
                        // then poses the skinned meshes as it places the rigid parts (the eyes)
                        var holder = o.NodeFor(s)?.World ?? Matrix4x4.Identity;
                        foreach (var inv in s.InverseBind)
                        {
                            XbdNode best = null;
                            float err = float.MaxValue;
                            foreach (var n in o.Nodes)
                            {
                                float e = Distance(inv * n.World, holder);
                                if (e < err) { err = e; best = n; }
                            }
                            s.BoneNodes.Add(best != null && err < 5f ? best.Id : -1);
                        }
                    }
                    o.Shapes.Add(s);
                }
                int tail = r.Pos;
                o.TailAt = tail;
                r.Skip(11);
                o.Tail = d.AsSpan(tail, 11).ToArray();
                int pairs = r.I32();
                for (int k = 0; k < pairs; k++) o.Pairs.Add((r.U32(), r.U32()));
                o.EndAt = r.Pos;
                Characters.Add(o);
            }
            if (r.Pos != r.Length)
                throw new ToolException($"{Name}.xbd CHAR: {r.Length - r.Pos} bytes left over");
        }

        // how far apart two matrices are: their axes, and their places in metres (game units are cm)
        private static float Distance(Matrix4x4 a, Matrix4x4 b) =>
            MathF.Abs(a.M11 - b.M11) + MathF.Abs(a.M12 - b.M12) + MathF.Abs(a.M13 - b.M13)
            + MathF.Abs(a.M21 - b.M21) + MathF.Abs(a.M22 - b.M22) + MathF.Abs(a.M23 - b.M23)
            + MathF.Abs(a.M31 - b.M31) + MathF.Abs(a.M32 - b.M32) + MathF.Abs(a.M33 - b.M33)
            + (MathF.Abs(a.M41 - b.M41) + MathF.Abs(a.M42 - b.M42) + MathF.Abs(a.M43 - b.M43)) / 100f;

        private static Matrix4x4 WorldOf(XbdObject o, XbdNode n, int depth)
        {
            if (n.Parent < 0 || n.Parent >= o.Nodes.Count || depth > o.Nodes.Count)
                return n.Local;
            return n.Local * WorldOf(o, o.Nodes[n.Parent], depth + 1);   // row vectors: child, then parent
        }

        private XbdShape CharacterMesh(NafLevel.Reader r)
        {
            int node = r.I32();
            int type = r.U8();
            string part = r.Text(r.U8());
            r.I32();
            r.U8();
            if (type == 1)
            {
                // a rigid part (the eyes): an object shape, placed by its node
                var rigid = Shape(r, "normal");
                rigid.TextureAt = rigid.CenterAt + 18;
                rigid.BufferAt = rigid.CenterAt + 28;
                rigid.Mesh = node;
                rigid.Part = part;
                return rigid;
            }
            if (type != 2)
                throw new ToolException($"{Name}.xbd CHAR: a mesh of unknown type {type} at byte {r.Pos}");
            // a skinned mesh, Direct3D style: the vertices are in the bind pose, in the space of the node it hangs from
            var s = new XbdShape { Kind = "skinned", Mesh = node, Part = part };
            s.VertexCount = r.I32();
            if (r.U8() != 0)
                SkipMorphs(r);
            for (int k = 0; k < 4; k++) s.Center[k] = r.F32();
            r.U16();
            r.U16();
            int faces = r.I32();
            s.NormalAt = r.Pos;
            s.TextureAt = r.Pos + 2;
            s.BufferAt = r.Pos + 4;
            s.NormalMap = r.U16();         // texture ids (see Texture): the normal map, then the colour texture,
            s.TextureSet = r.U16();        // which ReadCharacters turns into a texture set
            s.VirtualBuffer = r.I32();
            s.Bones = r.I32();
            s.Indices = new ushort[faces * 3];
            for (int k = 0; k < s.Indices.Length; k++) s.Indices[k] = (ushort)r.U16();
            // the bone combinations, as in a prop's skinned shape (Shape)
            int palette = r.U16(), combos = r.U16();
            for (int k = 0; k < combos; k++)
            {
                r.I32();                   // attribute
                int faceStart = r.I32(), faceCount = r.I32(), vertexStart = r.I32(), vertexCount = r.I32();
                var ids = new int[palette];
                for (int j = 0; j < palette; j++) ids[j] = r.I32();
                s.Palettes.Add(new XbdBonePalette { FaceStart = faceStart, FaceCount = faceCount, VertexStart = vertexStart, VertexCount = vertexCount, Bones = ids });
            }
            r.I32();                       // the most bones one vertex uses
            for (int k = 0; k < s.Bones; k++)
            {
                s.InverseBind.Add(Matrix(r));   // the bone's inverse bind matrix
                s.BoneNames.Add(r.Text(r.U8()).TrimEnd('\0').Trim());   // and its name: ReadCharacters finds its node
            }
            r.Skip(68);                    // a Direct3D material: diffuse, ambient, specular, emissive, power
            if (r.Pos < r.Length && r.PeekByte() == '#')
                r.U8();
            return s;
        }

        private static void SkipMorphs(NafLevel.Reader r)
        {
            r.U8();
            int targets = r.U8(), verts = r.U16();
            r.Skip(12);
            int a = r.U8(), b = r.U8(), c = r.U8(), sparse = r.U8();
            if (sparse != 0)
                for (int t = 0; t < targets; t++) r.Skip(r.U16() * 2 * (a + b + c + 1));
            else
                r.Skip(targets * verts * (a + b + c) * 2);
        }

        private static int Opt(int v) => v == 0xFFFF ? -1 : v;

        private static Matrix4x4 Matrix(NafLevel.Reader r) => new Matrix4x4(
            r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(),
            r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32(), r.F32());

        private static XbdShape Shape(NafLevel.Reader r, string kind)
        {
            r.Sync();
            var s = new XbdShape { Kind = kind, Flags = r.U8(), CenterAt = r.Pos };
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
            s.MeshAt = r.Pos;
            s.Mesh = r.I32();
            if (r.U8() != 0)
                SkipMorphs(r);   // vertex morph targets (faces, flags): skipped, the base shape is shown
            if (kind == "skinned")
            {
                r.I32(); r.I32();
                r.I32(); // faces
                r.I32(); // vertices
                s.Bones = r.I32();
                r.I32(); // its own virtual buffer id
                // a second index list, in the order of the skinned vertex buffer (the first one is not: drawn with it,
                // the triangles join far-apart vertices). Seen in 02_STREETS_ONE_PT1, objects 13, 14 and 16
                for (int k = 0; k < count; k++) s.Indices[k] = (ushort)r.U16();
                // Direct3D bone combinations: each draws a range of the vertices with a palette of up to `palette`
                // bones, and a vertex's bone numbers count in its range's palette (a character of 50 bones is drawn
                // in two ranges of 25: read straight, one hand follows the other hand's bones)
                int palette = r.U16(), combos = r.U16();
                for (int k = 0; k < combos; k++)
                {
                    r.I32();                                   // attribute
                    int faceStart = r.I32(), faceCount = r.I32(), vertexStart = r.I32(), vertexCount = r.I32();
                    var ids = new int[palette];
                    for (int j = 0; j < palette; j++) ids[j] = r.I32();   // -1 (0xFFFFFFFF): not used
                    s.Palettes.Add(new XbdBonePalette { FaceStart = faceStart, FaceCount = faceCount, VertexStart = vertexStart, VertexCount = vertexCount, Bones = ids });
                }
                r.I32();
                for (int k = 0; k < s.Bones; k++)
                {
                    s.InverseBind.Add(Matrix(r));   // the bone's inverse bind matrix
                    s.BoneNodeAt.Add(r.Pos);
                    s.BoneNodes.Add(r.I32());       // and the node it follows
                }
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
        // vertex format share pooled buffers (see MapStatic); skinned shapes each have their own, in the same order as
        // their ids.
        private void MapBuffers()
        {
            var shapes = Objects.SelectMany(o => o.Shapes).ToList();
            var all = shapes.Concat(Characters.SelectMany(o => o.Shapes)).ToList();
            // the static shapes of characters (their rigid parts) and objects share each vertex format's pools
            MapStatic(all.Where(s => s.Kind != "skinned"));
            // skinned meshes (the characters' first, then the objects') each have a buffer of their own, stored in the
            // order of their ids; a buffer can hold a few more vertices than its mesh uses
            var used = new HashSet<XbdBuffer>(all.Where(s => s.Buffer >= 0).Select(s => Buffers[s.Buffer]));
            int after = -1;
            foreach (var s in all.Where(s => s.Kind == "skinned").OrderBy(s => s.VirtualBuffer))
            {
                var pick = Buffers.Select((b, i) => (b, i))
                    .Where(t => t.i > after && !used.Contains(t.b) && t.b.Stride >= 28 && t.b.Count >= s.VertexCount
                                && t.b.Count <= s.VertexCount + s.VertexCount / 10 + 8)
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

        private void MapStatic(IEnumerable<XbdShape> statics)
        {
                        foreach (var group in statics.GroupBy(s => s.VertexFormat))
            {
                int stride = PackedStride(group.Key);
                var candidates = Buffers.Where(b => b.Stride == stride).ToList();
                if (candidates.Count == 0)
                {
                    Warnings.Add($"no vertex buffer for {group.Count()} shapes of vertex format 0x{group.Key:x}");
                    continue;
                }
                foreach (var s in group) s.Stride = stride;
                // The game fills a format's pooled buffers like a first-fit allocator, in the order of the shapes'
                // virtual buffer ids: a new shape goes where the last one in a buffer ended, and when a buffer is full
                // the next shape starts at 0 in a new one (10_AIR_FILLED_TUNNELS_PT2: 40000 vertices, then 28040 more;
                // 08_BOAT: four buffers). Shapes that share another's vertices repeat its range. Replaying that order
                // splits the shapes into one run per buffer; which buffer each run is the files don't say (not their
                // order), so each run takes the buffer of its exact size where its triangles are tightest. Drawn from the wrong buffer,
                // a shape's triangles fly apart across the level.
                var runs = new List<List<XbdShape>>();
                var fill = new List<int>();
                var runOf = new Dictionary<(int, int), int>();
                var loose = new List<XbdShape>();
                foreach (var s in group.OrderBy(s => s.VirtualBuffer))
                {
                    if (!runOf.TryGetValue((s.FirstVertex, s.VertexCount), out int k))
                    {
                        k = fill.IndexOf(s.FirstVertex);
                        // a new buffer starts at 0 once the last one is mostly full (a shape at 0 before that
                        // shares the first shape's vertices)
                        if (k < 0 && s.FirstVertex == 0 && runs.Count < candidates.Count
                            && (fill.Count == 0 || fill[^1] > candidates.Max(b => b.Count) / 2))
                        {
                            runs.Add(new List<XbdShape>());
                            fill.Add(0);
                            k = runs.Count - 1;
                        }
                        if (k < 0) { loose.Add(s); continue; }
                        fill[k] += s.VertexCount;
                        runOf[(s.FirstVertex, s.VertexCount)] = k;
                    }
                    runs[k].Add(s);
                }
                var costs = new List<(double Cost, int Run, XbdBuffer Buffer)>();
                for (int k = 0; k < runs.Count; k++)
                {
                    int end = runs[k].Max(s => s.FirstVertex + s.VertexCount);
                    var sample = runs[k].Where(s => s.VertexCount >= 8).Take(64).ToList();
                    if (sample.Count == 0) sample = runs[k].Take(64).ToList();
                    foreach (var b in candidates.Where(b => b.Count >= end))
                        costs.Add((sample.Average(s => MeanEdge(s, b)) + (b.Count == fill[k] ? 0 : 1), k, b));   // a run fills its buffer exactly
                }
                // every run its own buffer, the pairing with the smallest total cost (a handful of runs: all are tried)
                var bufferOf = new XbdBuffer[runs.Count];
                var trial = new XbdBuffer[runs.Count];
                var taken = new HashSet<XbdBuffer>();
                double bestCost = double.MaxValue;
                int bestPlaced = -1;
                void Pair(int k, double cost, int placed)
                {
                    if (k == runs.Count)
                    {
                        if (placed > bestPlaced || (placed == bestPlaced && cost < bestCost))
                        {
                            bestPlaced = placed;
                            bestCost = cost;
                            trial.CopyTo(bufferOf, 0);
                        }
                        return;
                    }
                    foreach (var c in costs.Where(c => c.Run == k && !taken.Contains(c.Buffer)))
                    {
                        taken.Add(c.Buffer);
                        trial[k] = c.Buffer;
                        Pair(k + 1, cost + c.Cost * runs[k].Count, placed + runs[k].Count);
                        taken.Remove(c.Buffer);
                    }
                    trial[k] = null;
                    Pair(k + 1, cost, placed);
                }
                if (runs.Count <= 8)
                    Pair(0, 0, 0);
                taken = new HashSet<XbdBuffer>(bufferOf.Where(b => b != null));
                int dropped = 0;
                for (int k = 0; k < runs.Count; k++)
                    foreach (var s in runs[k])
                        if (bufferOf[k] != null) s.Buffer = Buffers.IndexOf(bufferOf[k]);
                        else { s.Buffer = -1; dropped++; }
                // shapes that fit no run (part of another shape's range): the buffer whose vertices fit them and make
                // the tightest triangles
                var mine = taken.Count > 0 ? taken.ToList() : candidates;
                foreach (var s in loose)
                {
                    var pick = mine.Where(b => Fits(s, b, stride)).OrderBy(b => MeanEdge(s, b)).FirstOrDefault();
                    if (pick != null) s.Buffer = Buffers.IndexOf(pick);
                    else { s.Buffer = -1; dropped++; }
                }
                if (dropped > 0)
                    Warnings.Add($"{dropped} shape(s) of vertex format 0x{group.Key:x} left out: no vertex buffer matches them");
            }
        }

        /// <summary>The mean edge length of the shape's triangles drawn from buffer b, in units of its radius: small
        /// for the right vertices, near 1 or more for vertices of some other shape.</summary>
        private double MeanEdge(XbdShape s, XbdBuffer b)
        {
            double sum = 0; int n = 0;
            foreach (var (i0, i1, i2) in s.Triangles())
                foreach (var (p, q) in new[] { (i0, i1), (i1, i2), (i0, i2) })
                {
                    if (p >= s.VertexCount || q >= s.VertexCount) continue;
                    int op = b.Offset + (s.FirstVertex + p) * s.Stride, oq = b.Offset + (s.FirstVertex + q) * s.Stride;
                    double dx = BitConverter.ToInt16(Resources, op) - BitConverter.ToInt16(Resources, oq);
                    double dy = BitConverter.ToInt16(Resources, op + 2) - BitConverter.ToInt16(Resources, oq + 2);
                    double dz = BitConverter.ToInt16(Resources, op + 4) - BitConverter.ToInt16(Resources, oq + 4);
                    sum += Math.Sqrt(dx * dx + dy * dy + dz * dz) / 32767; n++;
                }
            return n == 0 ? 9 : sum / n;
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
        /// own textures (NifExport.pc.naf); from 20000 up, this archive's (the level's .pc.xbd, see NumberTextures);
        /// below that, the textures shared by all levels (common.pc.xbd).</summary>
        public bool HasTexture(int id) => !Texture(id).IsEmpty;

        /// <summary>Where a level texture id (20000 up) is in the level's .pc.xbd, or -1.</summary>
        public int TextureSlot(int id) => id >= LevelTextureBase && (id & 0x8000) == 0 ? (levelTexture.TryGetValue(id, out int k) ? k : id - LevelTextureBase) : -1;

        public ReadOnlySpan<byte> Texture(int id)
        {
            if (id < 0) return default;
            if ((id & 0x8000) != 0)
                return Background != null ? Background.Texture(id & 0x7FFF) : default;
            if (id >= LevelTextureBase)
            {
                int index = levelTexture.TryGetValue(id, out int k) ? k : id - LevelTextureBase;
                return Textures.TryGetValue(index, out var t) ? new ReadOnlySpan<byte>(Resources, t.Offset, t.Size) : default;
            }
            if (!CommonTextures.TryGetValue(CommonIndex(id), out var c)) return default;
            var own = new ReadOnlySpan<byte>(CommonResources, c.Offset, c.Size);
            return gameDir != null && FullTexture(gameDir, CommonIndex(id)) is byte[] full ? full : own;
        }

        private string gameDir;

        // common.pc.xbd holds most weapon and item textures only as 4x4 stand-ins (entries 2 to 28: DXT5, three mip
        // levels); the real ones are in the levels' .pc.xbd files, among the textures nothing in the level names, for
        // the weapons that level has. Nothing found so far says which is which, so this table was made by matching:
        // each stand-in's colours against the 4x4 mip level of every such texture, keeping only clear winners (a best
        // match well ahead of the next). It holds numbers only: the entry of common.pc.xbd, and the level file and
        // entry its full texture was found at. A stand-in not listed stays as it is.
        private static readonly Dictionary<int, (string Level, int Index)> CommonSources = new Dictionary<int, (string, int)>
        {
            { 2, ("03_STREETS_TWO_PT1", 40) }, { 5, ("04_JAIL_BREAK", 39) }, { 6, ("04_JAIL_BREAK", 40) },
            { 7, ("03_STREETS_TWO_PT1", 32) }, { 8, ("05_STREETS_THREE_PT2", 45) }, { 9, ("03_STREETS_TWO_PT1", 30) },
            { 11, ("09_REEF", 70) }, { 12, ("09_REEF", 70) }, { 16, ("09_REEF", 72) },
            { 20, ("07_ESOTERIC_ORDER_PT2", 54) }, { 21, ("05_STREETS_THREE_PT2", 45) }, { 22, ("03_STREETS_TWO_PT1", 37) },
            { 23, ("04_JAIL_BREAK", 50) }, { 24, ("04_JAIL_BREAK", 46) }, { 26, ("07_ESOTERIC_ORDER_PT1", 53) },
            { 28, ("02_STREETS_ONE_PT1", 27) },
        };

        private static readonly Dictionary<(string, int), byte[]> fullTextures = new Dictionary<(string, int), byte[]>();

        /// <summary>The full texture for a stand-in of common.pc.xbd (a whole DDS file, from the level the table
        /// names, read from the mods folder's copy when there is one so a replaced texture shows), or null.</summary>
        internal static byte[] FullTexture(string game, int commonIndex)
        {
            if (!CommonSources.TryGetValue(commonIndex, out var src)) return null;
            string file = Path.Combine(Dir(game), src.Level + ".pc.xbd");
            if (!File.Exists(file)) return null;
            lock (fullTextures)
            {
                if (fullTextures.TryGetValue((game.ToLowerInvariant(), commonIndex), out var cached)) return cached;
                byte[] found = null;
                try
                {
                    byte[] d = File.ReadAllBytes(ModCopy(game, file));
                    int p = 0;
                    while (p + 10 <= d.Length && found == null)
                    {
                        int id = BitConverter.ToUInt16(d, p);
                        if (d[p + 2] == 'D' && d[p + 3] == 'X')
                        {
                            int size = BitConverter.ToInt32(d, p + 10);
                            if (size < 128 || p + 14 + size > d.Length) break;
                            if (id == src.Index && BitConverter.ToInt32(d, p + 14 + 16) > 4)   // wider than a stand-in
                                found = d.AsSpan(p + 14, size).ToArray();
                            p += 14 + size;
                        }
                        else
                        {
                            int stride = BitConverter.ToInt32(d, p + 2), size = BitConverter.ToInt32(d, p + 6);
                            if (stride <= 0 || stride > 256 || size < 0) break;
                            p += 10 + size;
                        }
                    }
                }
                catch (IOException) { }
                fullTextures[(game.ToLowerInvariant(), commonIndex)] = found;
                return found;
            }
        }

        /// <summary>Who uses which texture: (file, index in that file, "character" or "object", label). File is
        /// "level" (this level's .pc.xbd), "geometry" (NifExport.pc.naf) or "common" (common.pc.xbd). Labels are the
        /// ids the Models screen uses: c{n} Name for characters, o{n} for props.</summary>
        public IEnumerable<(string File, int Index, string Kind, string Label)> Uses()
        {
            var seen = new HashSet<(string, int, string)>();
            IEnumerable<(string, int, string, string)> One(int id, string kind, string label)
            {
                if (id < 0 || id == 0xFFFF) yield break;
                (string, int) at = (id & 0x8000) != 0 ? ("geometry", id & 0x7FFF)
                    : id >= LevelTextureBase ? ("level", levelTexture.TryGetValue(id, out int k) ? k : id - LevelTextureBase)
                    : ("common", CommonIndex(id));
                if (seen.Add((at.Item1, at.Item2, label)))
                    yield return (at.Item1, at.Item2, kind, label);
            }
            foreach (var o in Objects)
                foreach (var t in o.TextureSets)
                    foreach (int id in new[] { t.Diffuse, t.Lightmap, t.Detail })
                        foreach (var u in One(id, "object", "o" + o.Index)) yield return u;
            foreach (var c in Characters)
            {
                string label = "c" + c.Index + " " + c.Name;
                foreach (var sh in c.Shapes)
                {
                    if (sh.TextureSet >= 0 && sh.TextureSet < c.TextureSets.Count)
                        foreach (var u in One(c.TextureSets[sh.TextureSet].Diffuse, "character", label)) yield return u;
                    foreach (var u in One(sh.NormalMap, "character", label)) yield return u;
                }
            }
        }

        private const int LevelTextureBase = 20000;
        private readonly Dictionary<int, int> commonTexture = new Dictionary<int, int>();

        /// <summary>Where a texture id below 20000 sits in common.pc.xbd. The levels name them by place in the file;
        /// common.xbd's own objects (weapons, hands, pickups) name them by ids the game hands out as it loads them,
        /// numbered as for a level's ids from 20000 (see NumberCommonTextures).</summary>
        private int CommonIndex(int id) => commonTexture.TryGetValue(id, out int k) ? k : id;

        // common.xbd: its objects name textures 112 and up (the game's own ids), in the order common.pc.xbd holds
        // them: the ids they use, in order, are its first textures (the player's hands are 0 and 1, as the Textures
        // screen found by looking). A one-id gap is a texture no object names (the hands' bump map, 113); a wider gap
        // is ids given to something else. Checked by eye on the weapons.
        private void NumberCommonTextures()
        {
            var ids = Objects.SelectMany(o => o.TextureSets).SelectMany(t => new[] { t.Diffuse, t.Lightmap, t.Detail })
                .Where(id => id >= 0 && id < LevelTextureBase).Distinct().OrderBy(id => id).ToList();
            int index = 0;
            for (int i = 0; i < ids.Count; i++)
            {
                if (i > 0) index += ids[i] - ids[i - 1] <= 2 ? ids[i] - ids[i - 1] : 1;
                commonTexture[ids[i]] = index;
            }
        }
        private readonly Dictionary<int, int> levelTexture = new Dictionary<int, int>();

        // Texture ids from 20000 up are handed out by the game as it creates the level's resources, textures and
        // vertex buffers alike, so they don't number the .pc.xbd's textures directly. The file holds, in order: the
        // textures the objects use (by id), others nothing here names (effects, pickups), the characters' own
        // textures (by id), then any the objects use with higher ids. A character's own textures are the ones no
        // object uses, numbered just before its vertex buffers. Checked on every level: each character's normal
        // map lands on a normal map.
        private void NumberTextures()
        {
            bool Level(int id) => id >= LevelTextureBase && (id & 0x8000) == 0;
            var objectIds = new HashSet<int>(Objects.SelectMany(o => o.TextureSets)
                .SelectMany(t => new[] { t.Diffuse, t.Lightmap, t.Detail }).Where(Level));
            var skinned = Characters.SelectMany(c => c.Shapes.Where(s => s.Kind == "skinned").Select(s => (c, s))).ToList();
            var characterIds = new HashSet<int>(skinned.SelectMany(t => new[] { t.c.TextureSets[t.s.TextureSet].Diffuse, t.s.NormalMap }).Where(Level));
            int firstBuffer = skinned.Count > 0 ? skinned.Min(t => t.s.VirtualBuffer) : int.MaxValue;
            var own = characterIds.Where(id => !objectIds.Contains(id) && id >= firstBuffer - 3).OrderBy(id => id).ToList();
            var rest = objectIds.Concat(characterIds).Where(id => !own.Contains(id)).Distinct().OrderBy(id => id).ToList();
            var low = own.Count > 0 ? rest.Where(id => id < own[0]).ToList() : rest;
            var high = own.Count > 0 ? rest.Where(id => id > own[own.Count - 1]).ToList() : new List<int>();
            int n = Textures.Count;
            for (int i = 0; i < low.Count; i++) levelTexture[low[i]] = i;
            for (int i = 0; i < own.Count; i++) levelTexture[own[i]] = n - high.Count - own.Count + i;
            for (int i = 0; i < high.Count; i++) levelTexture[high[i]] = n - high.Count + i;
            if (low.Count + own.Count + high.Count > n)
                Warnings.Add($"the objects and characters name {low.Count + own.Count + high.Count} textures, but {Name}.pc.xbd has {n}");
            // A character whose colour texture id is one the level's objects use (Joe Sargent's names the bus's) has
            // its own colour texture just before its normal map, as every character's does: use that one. Not when
            // other characters share the normal map (the FBI agents and Hoover in 06_REFINERY_PT1): their colour ids
            // are right, and the texture before the shared normal map is someone else's (there, a rifle). Nor unless the
            // texture before it is a character's colour: when it is another character's normal map (the Deep Ones in
            // 08_BOAT and 10_AIR_FILLED_TUNNELS_PT1, the Tainted Man) or no character's (Charles Gilman, first in
            // 02_STREETS_ONE_PT3), the colour id is right, one a body lying in the level shares
            var normalSlots = new HashSet<int>(skinned.Select(t => levelTexture.TryGetValue(t.s.NormalMap, out int k) ? k : -1));
            var colourSlots = new HashSet<int>(own.Select(id => levelTexture[id]).Where(k => !normalSlots.Contains(k)));
            var normalUsers = new Dictionary<int, HashSet<XbdObject>>();
            foreach (var c in Characters)
                foreach (var s in c.Shapes.Where(s => s.Kind == "skinned"))
                {
                    if (!normalUsers.TryGetValue(s.NormalMap, out var who)) normalUsers[s.NormalMap] = who = new HashSet<XbdObject>();
                    who.Add(c);
                }
            foreach (var c in Characters)
                foreach (var s in c.Shapes.Where(s => s.Kind == "skinned" && s.TextureSet < c.TextureSets.Count))
                {
                    var set = c.TextureSets[s.TextureSet];
                    if (!Level(set.Diffuse) || !objectIds.Contains(set.Diffuse) || !levelTexture.TryGetValue(s.NormalMap, out int normal) || normal < 1
                        || normalUsers[s.NormalMap].Count > 1 || !colourSlots.Contains(normal - 1))
                        continue;
                    int id = OwnColourBase + normal - 1;
                    levelTexture[id] = normal - 1;
                    c.TextureSets[s.TextureSet] = new NafTextureSet { Diffuse = id, Lightmap = set.Lightmap, Detail = set.Detail };
                }
        }

        // ids for the colour textures found by their normal maps (NumberTextures): above any the game hands out
        private const int OwnColourBase = 0x10000;
    }
}
