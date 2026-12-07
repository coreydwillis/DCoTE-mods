// DCoTE-mods - reading a level's static geometry: Backgrounds\<LEVEL>\NifExport.naf (rooms and tri-shapes),
// NifExport.pc.naf (vertex buffers and DDS textures), banks.inf (UV scales) and rooms.txt (room names).
// The layout is described in docs/formats/levels-and-objects.md. Trololp's notes in COC_DCoTE_export (linked in
// CREDITS.md) were the starting point; this reader is a separate implementation.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

namespace DCoTEMods.Formats
{
    internal sealed class NafRoom
    {
        public int Index;
        public string Name;
        public float[] Min = new float[3], Max = new float[3];
        /// <summary>Vertex positions are Origin + raw / 32767 * Scale.</summary>
        public float[] Origin = new float[3];
        public float Scale;
    }

    /// <summary>Texture indexes of a tri-shape: diffuse, lightmap and detail (-1 when unused).</summary>
    internal struct NafTextureSet
    {
        public int Diffuse, Lightmap, Detail;
    }

    internal sealed class NafTriShape
    {
        public byte Flags;
        public float[] Center = new float[4];   // bounding sphere: middle and radius, in game units
        public int CenterAt;                     // where Center is in NifExport.naf (RoomMoves rewrites it)
        public int Room, TextureSet, VertexCount, VertexBuffer, FirstVertex;
        public bool Strip;
        public ushort[] Indices;

        /// <summary>The shape's faces as a plain triangle list (strips are unrolled, degenerate triangles dropped).</summary>
        public IEnumerable<(int, int, int)> Triangles()
        {
            if (!Strip)
            {
                for (int i = 0; i + 2 < Indices.Length; i += 3)
                    yield return (Indices[i], Indices[i + 1], Indices[i + 2]);
                yield break;
            }
            for (int i = 0; i + 2 < Indices.Length; i++)
            {
                int a = Indices[i], b = Indices[i + 1], c = Indices[i + 2];
                if (a == b || b == c || a == c)
                    continue;
                yield return (i & 1) == 0 ? (a, b, c) : (b, a, c);
            }
        }
    }

    internal sealed class NafVertexBuffer
    {
        public int Count, Stride;
        public int Offset; // into NafLevel.Resources
        public float UScale = 1, VScale = 1, DetailUScale = 1, DetailVScale = 1;
    }

    internal sealed class NafLevel
    {
        public string Name, Folder;
        public int Version;
        public readonly List<NafRoom> Rooms = new List<NafRoom>();
        public readonly List<NafTextureSet> TextureSets = new List<NafTextureSet>();
        public readonly List<NafTriShape> Shapes = new List<NafTriShape>();
        public readonly List<NafVertexBuffer> VertexBuffers = new List<NafVertexBuffer>();
        /// <summary>Texture index to (offset, size) of its DDS data in Resources.</summary>
        public readonly Dictionary<int, (int Offset, int Size)> Textures = new Dictionary<int, (int, int)>();
        public byte[] Resources;
        /// <summary>The game's own NifExport.pc.naf: the vertices before any room part was moved (RoomParts finds the
        /// parts in it). The same array as Resources when the mods folder has no copy.</summary>
        public byte[] Original;

        public const string SceneFile = "NifExport.naf", ResourceFile = "NifExport.pc.naf";

        public static string BackgroundsDir(string game) => Path.Combine(game, "Backgrounds");

        /// <summary>The level folders that have geometry, by name.</summary>
        public static IEnumerable<string> List(string game)
        {
            string dir = BackgroundsDir(game);
            if (!Directory.Exists(dir))
                return Enumerable.Empty<string>();
            return Directory.GetDirectories(dir)
                .Where(d => File.Exists(Path.Combine(d, SceneFile)) && File.Exists(Path.Combine(d, ResourceFile)))
                .Select(Path.GetFileName)
                .OrderBy(n => n, StringComparer.OrdinalIgnoreCase);
        }

        public static string Find(string game, string name)
        {
            string match = List(game).FirstOrDefault(n => string.Equals(n, name, StringComparison.OrdinalIgnoreCase));
            if (match == null)
                throw new ToolException($"no level '{name}' with geometry in {BackgroundsDir(game)}. Run 'dcotemod level list'.");
            return Path.Combine(BackgroundsDir(game), match);
        }

        /// <param name="unmoved">the room parts where the game has them, not where dcotemod model move put them (the
        /// mods folder's replaced textures are kept)</param>
        public static NafLevel Load(string folder, bool unmoved = false)
        {
            var level = new NafLevel { Folder = folder, Name = Path.GetFileName(folder.TrimEnd('\\', '/')) };
            level.ReadScene(File.ReadAllBytes(Path.Combine(folder, SceneFile)));
            string game = Path.GetDirectoryName(Path.GetDirectoryName(Path.TrimEndingDirectorySeparator(Path.GetFullPath(folder))));
            string own = Path.Combine(folder, ResourceFile), copy = XbdLevel.ModCopy(game, own);
            level.Resources = File.ReadAllBytes(copy);
            level.Original = copy == own ? level.Resources : File.ReadAllBytes(own);
            if (level.Original.Length != level.Resources.Length)
            {
                // a longer copy (larger textures, or the banks of copied room parts after the game's): read as the game's
                // when the game's own vertex buffers are where they are in the game's file, else it is from elsewhere.
                // Unmoved (the writers, which lay their changes over the game's file) reads the game's own file.
                var keep = level.Resources;
                level.Resources = level.Original;
                level.ReadResources();
                if (!unmoved && SameBuffers(level, keep))
                {
                    level.VertexBuffers.Clear();
                    level.Textures.Clear();
                    level.Resources = keep;
                    level.ReadResources();
                }
            }
            else level.ReadResources();
            if (unmoved && level.Original != level.Resources)
            {
                level.Resources = (byte[])level.Resources.Clone();
                foreach (var vb in level.VertexBuffers)
                    Array.Copy(level.Original, vb.Offset, level.Resources, vb.Offset, vb.Count * vb.Stride);
            }
            level.ReadBanks(Path.Combine(folder, "banks.inf"));
            level.ReadRoomNames(Path.Combine(folder, "rooms.txt"));
            foreach (var s in level.Shapes)
            {
                if (s.Room < 0 || s.Room >= level.Rooms.Count || s.VertexBuffer >= level.VertexBuffers.Count)
                    throw new ToolException($"{level.Name}: a tri-shape points to a room or vertex buffer that does not exist");
                var vb = level.VertexBuffers[s.VertexBuffer];
                if (s.FirstVertex + s.VertexCount > vb.Count)
                    throw new ToolException($"{level.Name}: a tri-shape reaches past the end of its vertex buffer");
            }
            return level;
        }

        private void ReadScene(byte[] data)
        {
            var r = new Reader(data, SceneFile);
            Version = r.I32();
            int rooms = r.I32();
            for (int i = 0; i < rooms; i++)
            {
                r.Sync();
                var room = new NafRoom { Index = i, Name = "Room " + i };
                for (int k = 0; k < 3; k++) room.Min[k] = r.F32();
                for (int k = 0; k < 3; k++) room.Max[k] = r.F32();
                int planes = r.I32();
                for (int p = 0; p < planes; p++)
                {
                    r.Skip(16);
                    r.Skip(4 * r.I32());
                }
                for (int k = 0; k < 3; k++) room.Origin[k] = r.F32();
                room.Scale = r.F32();
                Rooms.Add(room);
            }
            // portals between rooms
            for (int i = 0; i < rooms; i++)
            {
                r.Sync();
                int n = r.U16();
                for (int p = 0; p < n; p++)
                {
                    r.U16();
                    r.Skip(12 * r.U16());
                }
            }
            r.Sync();
            int unknown = r.U16();
            r.U16();
            r.Skip(unknown * 10);
            int sets = r.U16();
            for (int i = 0; i < sets; i++)
                TextureSets.Add(new NafTextureSet { Diffuse = Index(r.U16()), Lightmap = Index(r.U16()), Detail = Index(r.U16()) });
            int shapes = r.I32();
            for (int i = 0; i < shapes; i++)
            {
                r.Sync();
                var s = new NafTriShape { Flags = r.U8(), CenterAt = r.Pos };
                for (int k = 0; k < 4; k++) s.Center[k] = r.F32();
                s.Room = r.U16();
                s.TextureSet = r.U16();
                s.VertexCount = r.I32();
                r.I32();
                s.VertexBuffer = r.I32();
                s.FirstVertex = r.I32();
                uint faces = r.U32();
                s.Strip = (faces & 0x40000000) != 0;
                int prims = (int)(faces & 0x3fffffff);
                int count = s.Strip ? prims : prims * 3;
                s.Indices = new ushort[count];
                for (int k = 0; k < count; k++)
                    s.Indices[k] = (ushort)r.U16();
                if (s.TextureSet >= TextureSets.Count)
                    throw new ToolException($"{Name}: a tri-shape uses texture set {s.TextureSet}, but there are {TextureSets.Count}");
                Shapes.Add(s);
            }
        }

        private static int Index(int v) => v == 0xFFFF ? -1 : v;

        // whether d (a copy) starts with the same vertex buffers as the level read so far (the game's file)
        private static bool SameBuffers(NafLevel level, byte[] d)
        {
            try
            {
                int banks = BitConverter.ToInt32(d, 0), p = 4, i = 0;
                if (2 * banks < level.VertexBuffers.Count) return false;
                for (int b = 0; b < banks && i < level.VertexBuffers.Count; b++)
                {
                    for (int k = 0; k < 2; k++, i++)
                    {
                        int count = BitConverter.ToInt32(d, p), stride = d[p + 4] != 0 ? 24 : 20;
                        var vb = level.VertexBuffers[i];
                        if (vb.Offset != p + 5 || vb.Count != count || vb.Stride != stride) return false;
                        p += 5 + count * stride;
                    }
                    if (d[p++] != (byte)'*') return false;
                }
                return true;
            }
            catch (ArgumentException) { return false; }
            catch (IndexOutOfRangeException) { return false; }
        }

        private void ReadResources()
        {
            var r = new Reader(Resources, ResourceFile);
            int banks = r.I32();
            for (int i = 0; i < banks; i++)
            {
                for (int k = 0; k < 2; k++)
                {
                    var vb = new NafVertexBuffer { Count = r.I32(), Stride = r.U8() != 0 ? 24 : 20 };
                    vb.Offset = r.Pos;
                    r.Skip(vb.Count * vb.Stride);
                    VertexBuffers.Add(vb);
                }
                r.Sync();
            }
            int textures = r.I32();
            for (int i = 0; i < textures; i++)
            {
                int index = r.U16();
                int size = r.I32();
                Textures[index] = (r.Pos, size);
                r.Skip(size);
                r.Sync();
            }
        }

        // banks.inf: a number, then 7 values per vertex buffer: index, UV scale (u, v), lightmap scale (u, v),
        // detail UV scale (u, v)
        private void ReadBanks(string file)
        {
            if (!File.Exists(file))
                return;
            var t = File.ReadAllText(file).Split((char[])null, StringSplitOptions.RemoveEmptyEntries);
            for (int i = 1; i + 6 < t.Length; i += 7)
            {
                if (!int.TryParse(t[i], out int vb) || vb < 0 || vb >= VertexBuffers.Count)
                    continue;
                var b = VertexBuffers[vb];
                b.UScale = Float(t[i + 1], 1);
                b.VScale = Float(t[i + 2], 1);
                b.DetailUScale = Float(t[i + 5], 1);
                b.DetailVScale = Float(t[i + 6], 1);
            }
        }

        private static float Float(string s, float fallback) =>
            float.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out float f) && f != 0 ? f : fallback;

        // rooms.txt: "<index> *<NAME>" per line
        private void ReadRoomNames(string file)
        {
            if (!File.Exists(file))
                return;
            foreach (string line in File.ReadAllLines(file, Encoding.Latin1))
            {
                var parts = line.Trim().Split(new[] { ' ' }, 2);
                if (parts.Length == 2 && int.TryParse(parts[0], out int i) && i >= 0 && i < Rooms.Count)
                    Rooms[i].Name = parts[1].TrimStart('*').Trim();
            }
        }

        /// <summary>The DDS file of a texture, or null.</summary>
        public ReadOnlySpan<byte> Texture(int index) =>
            Textures.TryGetValue(index, out var t) ? new ReadOnlySpan<byte>(Resources, t.Offset, t.Size) : default;

        internal sealed class Reader
        {
            private readonly byte[] d;
            private readonly string file;
            public int Pos;

            public Reader(byte[] data, string file)
            {
                d = data;
                this.file = file;
            }

            private void Need(int n)
            {
                if (Pos + n > d.Length || n < 0)
                    throw new ToolException($"{file}: unexpected end of the file at byte {Pos}");
            }

            public byte U8() { Need(1); return d[Pos++]; }
            public int U16() { Need(2); int v = BitConverter.ToUInt16(d, Pos); Pos += 2; return v; }
            public int I32() { Need(4); int v = BitConverter.ToInt32(d, Pos); Pos += 4; return v; }
            public uint U32() { Need(4); uint v = BitConverter.ToUInt32(d, Pos); Pos += 4; return v; }
            public float F32() { Need(4); float v = BitConverter.ToSingle(d, Pos); Pos += 4; return v; }
            public void Skip(int n) { Need(n); Pos += n; }
            public int Length => d.Length;
            public int PeekI32() { Need(4); return BitConverter.ToInt32(d, Pos); }
            public byte PeekByte() { Need(1); return d[Pos]; }

            /// <summary>n bytes of text; a closing zero byte, if any, is dropped.</summary>
            public string Text(int n)
            {
                Need(n);
                string s = System.Text.Encoding.Latin1.GetString(d, Pos, n).TrimEnd('\0');
                Pos += n;
                return s;
            }

            public void Sync()
            {
                int at = Pos;
                if (U8() != '*')
                    throw new ToolException($"{file}: not in the expected format at byte {at} (this level may be from another version of the game)");
            }
        }
    }
}
