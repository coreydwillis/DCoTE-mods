// DCoTE-mods - converting levels and objects to glTF for viewing:
//   dcotemod level list                                        levels with geometry
//   dcotemod level info <LEVEL>                                rooms, shapes, textures
//   dcotemod level export <LEVEL> [--out F.glb] [--rooms 0,3] [--no-objects] [--no-textures] [--scale S]
//                            [--unmoved] [--parts]   --unmoved: props and room parts where the game has them;
//                                                    --parts: a node per room part ("Part R3.12", see RoomParts.cs)
//   dcotemod level textures <LEVEL> --out DIR                  every texture as PNG
//   dcotemod level collision <LEVEL> [--points|--obj F|--import F|--reset]   the collision (see Collision.cs)
//   dcotemod level names <LEVEL> [--all]                       the names of its doors, pickups and other dynamic objects
//   dcotemod level uses <LEVEL>                                the spots the player can use (look at, press) and their scripts
//   dcotemod level logic <LEVEL> [--json]                      what starts its scripts, its globals and events, and what
//                                                              multiplayer shares of them (see LevelLogic.cs)
//   dcotemod model list [<LEVEL>]                              archives, or the objects and characters in one
//   dcotemod model export <LEVEL> <n,cN|all> [--out F.glb] [--no-textures] [--scale S] [--pose NAME]   (cN: character N;
//                            --pose attention, clasped, behind or akimbo: characters posed for a picture)
// The .glb files are for viewing on your own PC (DCoTE Mod Studio's Levels and Models screens, Blender, any glTF
// viewer). They hold the game's geometry and textures, so they must not be shared or committed.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Text.Json.Nodes;
using System.Threading.Tasks;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class Levels
    {
        public static int Run(Options opts)
        {
            string sub = opts.Arg(0, "level command (list, info, export, textures, collision, names, uses, logic)");
            switch (sub)
            {
                case "list": return List(opts);
                case "info": return Info(opts);
                case "export": return Export(opts);
                case "textures": return Textures(opts);
                case "collision": return Collision.Run(opts);
                case "names": return DynamicObjects.Run(opts);
                case "uses": return DynamicObjects.RunUses(opts);
                case "logic": return LevelLogic.Run(opts);
                default: throw new ToolException($"unknown level command '{sub}' (list, info, export, textures, collision, names, uses, logic)");
            }
        }

        public static int Models(Options opts)
        {
            string sub = opts.Arg(0, "model command (list, export)");
            switch (sub)
            {
                case "list": return ModelList(opts);
                case "export": return ModelExport(opts);
                case "move": return PropMoves.Run(opts, false);
                case "moves": return PropMoves.Run(opts, true);
                case "places": return PropMoves.Places(opts);
                case "tree": return PropMoves.Tree(opts);
                case "items":
                {
                    string game = Game.Locate(opts);
                    var xi = XbdLevel.Load(game, ResolveXbd(game, opts.Arg(1, "archive name")));
                    return ObjectItems.List(xi, opts.Positional.Count > 2 ? int.Parse(opts.Positional[2]) : (int?)null);
                }
                default: throw new ToolException($"unknown model command '{sub}' (list, export)");
            }
        }

        private static int List(Options opts)
        {
            string game = Game.Locate(opts);
            foreach (string name in NafLevel.List(game))
            {
                var dir = Path.Combine(NafLevel.BackgroundsDir(game), name);
                long size = new FileInfo(PortableIO.Fs.P(Path.Combine(dir, NafLevel.ResourceFile))).Length;
                string objects = XbdLevel.Find(game, name) != null ? "objects" : "";
                Console.WriteLine($"{name,-32} {size / 1048576.0,6:0.0} MB  {objects}");
            }
            return 0;
        }

        private static int Info(Options opts)
        {
            string game = Game.Locate(opts);
            var level = NafLevel.Load(NafLevel.Find(game, opts.Arg(1, "level name")), opts.Flag("unmoved"));
            Console.WriteLine($"{level.Name}: format {level.Version}, {level.Rooms.Count} rooms, {level.Shapes.Count} shapes, " +
                              $"{level.VertexBuffers.Sum(v => v.Count)} vertices, {level.Textures.Count} textures");
            foreach (var room in level.Rooms)
            {
                var shapes = level.Shapes.Where(s => s.Room == room.Index).ToList();
                int tris = shapes.Sum(s => s.Triangles().Count());
                Console.WriteLine($"  {room.Index,3}  {room.Name,-48} {shapes.Count,5} shapes {tris,7} triangles");
            }
            return 0;
        }

        private static int Textures(Options opts)
        {
            string game = Game.Locate(opts);
            var level = NafLevel.Load(NafLevel.Find(game, opts.Arg(1, "level name")), opts.Flag("unmoved"));
            string outDir = opts.Get("out") ?? throw new ToolException("pass --out <folder>");
            Directory.CreateDirectory(outDir);
            Parallel.ForEach(level.Textures.Keys, i =>
            {
                var img = Dds.Decode(level.Texture(i));
                File.WriteAllBytes(Path.Combine(outDir, $"{i:000}.png"), Png.Encode(img, img.AlphaKind() != 0));
            });
            Console.WriteLine($"Wrote {level.Textures.Count} textures to {outDir}");
            return 0;
        }

        private static float Scale(Options opts)
        {
            float scale = 0.01f;
            if (opts.Get("scale") is string s && !float.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out scale))
                throw new ToolException("--scale must be a number (the default, 0.01, gives metres)");
            return scale;
        }

        private static void Write(string output, byte[] glb, Stopwatch watch)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(output)));
            File.WriteAllBytes(output, glb);
            Console.WriteLine($"Wrote {Path.GetFullPath(output)} ({glb.Length / 1048576.0:0.0} MB) in {watch.Elapsed.TotalSeconds:0.0} s.");
            Console.WriteLine("It contains the game's geometry and textures: keep it on your own PC.");
        }

        private static int Export(Options opts)
        {
            string game = Game.Locate(opts);
            var watch = Stopwatch.StartNew();
            var level = NafLevel.Load(NafLevel.Find(game, opts.Arg(1, "level name")), opts.Flag("unmoved"));
            HashSet<int> rooms = null;
            if (opts.Get("rooms") is string list)
                rooms = new HashSet<int>(list.Split(',').Select(r => int.TryParse(r.Trim(), out int n) ? n : -1).Where(n => n >= 0));
            XbdLevel objects = null;
            string xbd = opts.Flag("no-objects") ? null : XbdLevel.Find(game, level.Name);
            if (xbd != null)
            {
                objects = XbdLevel.Load(game, xbd, opts.Flag("unmoved"));
                objects.Background = level;
                foreach (var w in objects.Warnings) Console.WriteLine("Note: " + w);
            }
            var ex = new GltfExporter(Scale(opts), !opts.Flag("no-textures"));
            ex.AddLevel(level, rooms, opts.Flag("parts") ? RoomParts.Find(level) : null);
            if (objects != null)
                ex.AddObjects(objects, null, opts.Flag("parts") ? PropPieces.All(objects) : null);
            Write(opts.Get("out") ?? level.Name + ".glb", ex.Finish(level.Name, "level"), watch);
            return 0;
        }

        private static int ModelList(Options opts)
        {
            string game = Game.Locate(opts);
            string name = opts.Positional.Count > 1 ? opts.Positional[1] : null;
            if (name == null && opts.Flag("all"))
            {
                // every archive's contents, each line led by "ARCHIVE<tab>" (for the app's filters)
                // the levels, then common (the weapons and pickups every level shares, its DYNC chunk)
                var all = XbdLevel.List(game).ToList();
                if (File.Exists(Path.Combine(XbdLevel.Dir(game), "common.xbd"))) all.Add("common");
                foreach (string n in all)
                {
                    XbdLevel a;
                    try { a = XbdLevel.Load(game, n); }
                    catch (ToolException e) { Console.WriteLine($"{n}	Note: {e.Message}"); continue; }
                    Console.WriteLine(n);
                    foreach (string line in Lines(a)) Console.WriteLine(n + "	" + line);
                }
                return 0;
            }
            if (name == null)
            {
                foreach (string n in XbdLevel.List(game))
                    Console.WriteLine(n);
                return 0;
            }
            foreach (string line in Lines(XbdLevel.Load(game, ResolveXbd(game, name)))) Console.WriteLine(line);
            return 0;
        }

        private static IEnumerable<string> Lines(XbdLevel x)
        {
            foreach (var o in x.Objects)
            {
                int tris = o.Shapes.Sum(s => s.Triangles().Count());
                string kinds = string.Join(", ", o.Shapes.GroupBy(s => s.Kind).Select(g => $"{g.Count()} {g.Key}"));
                yield return $"{o.Index,3}  {o.Nodes.Count,5} nodes  {o.Shapes.Count,4} shapes ({kinds})  {tris,7} triangles";
            }
            foreach (var c in x.Characters)
            {
                var parts = c.Detailed.ToList();
                int tris = parts.Sum(s => s.Triangles().Count());
                // class and variant: what a script's CreateModel("Name", class, variant) asks for
                yield return $"c{c.Index,-3} {c.Name}  {c.Nodes.Count} bones  {parts.Count} parts  {tris} triangles  class {c.Class} variant {c.Variant}";
            }
            foreach (var w in x.Warnings) yield return "Note: " + w;
        }

        private static string ResolveXbd(string game, string name) =>
            (string.Equals(name, "common", StringComparison.OrdinalIgnoreCase) && File.Exists(Path.Combine(XbdLevel.Dir(game), "common.xbd")) ? "common" : null)
            ?? XbdLevel.List(game).FirstOrDefault(n => string.Equals(n, name, StringComparison.OrdinalIgnoreCase))
            ?? throw new ToolException($"no archive '{name}' in {XbdLevel.Dir(game)}. Run 'dcotemod model list'.");

        private static int ModelExport(Options opts)
        {
            string game = Game.Locate(opts);
            var watch = Stopwatch.StartNew();
            var x = XbdLevel.Load(game, ResolveXbd(game, opts.Arg(1, "archive name")));
            // some object textures live with the level geometry
            if (NafLevel.List(game).FirstOrDefault(n => string.Equals(n, x.Name, StringComparison.OrdinalIgnoreCase)) is string bg)
                x.Background = NafLevel.Load(NafLevel.Find(game, bg));
            string which = opts.Arg(2, "object number, cN for character N, or all");
            HashSet<int> only = null, chars = null;
            var ex = new GltfExporter(Scale(opts), !opts.Flag("no-textures"));
            // one item of an object (n.node, or n.rest), at the middle; or --spread: the items side by side
            if (which.Contains('.') && int.TryParse(which.Substring(0, which.IndexOf('.')), out int itemOf))
            {
                var o = x.Objects.FirstOrDefault(v => v.Index == itemOf) ?? throw new ToolException($"{x.Name} has no object {itemOf}");
                var group = ObjectItems.Groups(o).FirstOrDefault(gr => gr.Id == which);
                if (group.Shapes == null) throw new ToolException($"object {itemOf} has no item {which} (dcotemod model items {x.Name} {itemOf})");
                var (lo, hi) = ObjectItems.Box(o, group.Shapes);
                var mid = -(lo + hi) / 2;
                ex.ShapeFilter = group.Shapes.Contains;
                ex.ShapeOffset = _ => mid;
                only = new HashSet<int> { itemOf };
                chars = new HashSet<int>();
            }
            else if (which != "all")
            {
                var items = which.Split(',').Select(v => v.Trim()).ToList();
                only = new HashSet<int>(items.Select(v => int.TryParse(v, out int n) ? n : -1));
                chars = new HashSet<int>(items.Where(v => v.StartsWith("c", StringComparison.OrdinalIgnoreCase))
                    .Select(v => int.TryParse(v.Substring(1), out int n) ? n : -1));
                if (!x.Objects.Any(o => only.Contains(o.Index)) && !x.Characters.Any(c => chars.Contains(c.Index)))
                    throw new ToolException($"{x.Name} has no object or character {which}. Run 'dcotemod model list {x.Name}'.");
            }
            foreach (var w in x.Warnings) Console.WriteLine("Note: " + w);
            if (opts.Flag("spread") && only != null && ex.ShapeFilter == null)
            {
                var offsets = new Dictionary<XbdShape, Vector3>();
                foreach (var o in x.Objects.Where(v => only.Contains(v.Index)))
                    foreach (var kv in ObjectItems.Spread(o, ObjectItems.Groups(o))) offsets[kv.Key] = kv.Value;
                if (offsets.Count > 0) ex.ShapeOffset = s => offsets.TryGetValue(s, out var v) ? v : Vector3.Zero;
            }
            if (opts.Get("pose") is string pose)   // --pose NAME: characters posed for a picture (CharacterPoses)
                foreach (var c in x.Characters.Where(c => chars == null || chars.Contains(c.Index)))
                    CharacterPoses.Apply(c, pose, opts.Flag("bones"));
            ex.AddObjects(x, only);
            ex.AddCharacters(x, chars);
            Write(opts.Get("out") ?? $"{x.Name}_{which.Replace(',', '_')}.glb", ex.Finish(x.Name, "objects"), watch);
            return 0;
        }
    }

    /// <summary>Converts level geometry and objects to one glTF file. Game space is Z up in centimetres; glTF is Y up,
    /// scaled by <c>scale</c>. Baked lighting goes into COLOR_0, lightmap UVs into TEXCOORD_1, detail UVs into
    /// TEXCOORD_2; each material's extras name its lightmap and detail textures (DCoTE Mod Studio's viewer uses them).</summary>
    internal sealed class GltfExporter
    {
        private readonly GltfBuilder g = new GltfBuilder();
        private readonly float scale;
        private readonly bool withTextures;
        /// <summary>Only these shapes of objects (one item of an object), and where each is moved to (in game units).</summary>
        public Func<XbdShape, bool> ShapeFilter;
        public Func<XbdShape, Vector3> ShapeOffset;
        private readonly Dictionary<(string, int), int> textures = new Dictionary<(string, int), int>();
        private readonly Dictionary<(string, int), int> alpha = new Dictionary<(string, int), int>();
        private readonly Dictionary<string, int> materials = new Dictionary<string, int>();

        public GltfExporter(float scale, bool withTextures)
        {
            this.scale = scale;
            this.withTextures = withTextures;
        }

        private Vector3 ToGltf(Vector3 p) => new Vector3(p.X * scale, p.Z * scale, -p.Y * scale);

        private void Decode(string source, IEnumerable<int> ids, Func<int, byte[]> dds)
        {
            if (!withTextures) return;
            var list = ids.Distinct().Where(i => i >= 0 && !textures.ContainsKey((source, i))).ToList();
            var results = new (byte[] Png, int Alpha, bool Normal)[list.Count];
            Parallel.For(0, list.Count, i =>
            {
                var data = dds(list[i]);
                if (data == null || data.Length == 0) return;
                try
                {
                    var img = Dds.Decode(data);
                    int a = img.AlphaKind();
                    results[i] = (Png.Encode(img, a != 0), a, LooksLikeNormalMap(img));
                }
                catch (ToolException) { }
            });
            for (int i = 0; i < list.Count; i++)
            {
                if (results[i].Png == null) continue;
                textures[(source, list[i])] = g.Texture(results[i].Png, $"{source}_{list[i]}");
                alpha[(source, list[i])] = results[i].Alpha;
                if (results[i].Normal) normalMaps.Add((source, list[i]));
            }
        }

        private readonly HashSet<(string, int)> normalMaps = new HashSet<(string, int)>();

        // The game's normal maps keep X and Y in red/alpha and green, with blue near zero: an olive picture
        // (mean red and green near the middle, little blue). Colour textures are rarely like that.
        private static bool LooksLikeNormalMap(RgbaImage img)
        {
            long r = 0, gr = 0, b = 0, n = 0;
            for (int i = 0; i + 3 < img.Pixels.Length; i += 4 * 7)
            {
                r += img.Pixels[i]; gr += img.Pixels[i + 1]; b += img.Pixels[i + 2]; n++;
            }
            if (n == 0) return false;
            double mr = r / (double)n, mg = gr / (double)n, mb = b / (double)n;
            return mb < 40 && Math.Abs(mr - 128) < 45 && Math.Abs(mg - 128) < 45;
        }

        /// <summary>A prop's skinned shape whose texture set names a normal map as its colour (seen in
        /// 02_STREETS_ONE_PT1 object 14): the object's other colour texture that no skinned shape uses, or null.</summary>
        private NafTextureSet? ColourFor(string source, XbdObject o, NafTextureSet set)
        {
            if (!normalMaps.Contains((source, set.Diffuse))) return null;
            var skinnedSets = new HashSet<int>(o.Shapes.Where(q => q.Kind == "skinned").Select(q => q.TextureSet));
            var other = o.TextureSets.Where((t, i) => !skinnedSets.Contains(i) && textures.ContainsKey((source, t.Diffuse))
                                                      && !normalMaps.Contains((source, t.Diffuse))).Select(t => t.Diffuse).Distinct().ToList();
            return other.Count == 1 ? new NafTextureSet { Diffuse = other[0], Lightmap = -1, Detail = set.Diffuse } : null;
        }

        private int Material(string source, NafTextureSet set, int setIndex, int flags)
        {
            string key = $"{source}/{setIndex}/{flags & 0x0B}";
            if (materials.TryGetValue(key, out int m)) return m;
            var pbr = new JsonObject { ["metallicFactor"] = 0.0, ["roughnessFactor"] = 1.0 };
            var mat = new JsonObject { ["name"] = $"{source}_set{setIndex}_f{flags:x2}", ["pbrMetallicRoughness"] = pbr };
            // shape flags: the low two bits are the blend mode (0 opaque, 1 alpha, 2 multiply, 3 add); 0x08 is an
            // alpha cut-out. glTF has no multiply or add, so those are BLEND here and named in the extras.
            string blend = (flags & 3) switch { 1 => "alpha", 2 => "multiply", 3 => "add", _ => "opaque" };
            int a = 0;
            if (textures.TryGetValue((source, set.Diffuse), out int diffuse))
            {
                pbr["baseColorTexture"] = new JsonObject { ["index"] = diffuse };
                a = alpha[(source, set.Diffuse)];
            }
            if (blend != "opaque")
            {
                mat["alphaMode"] = "BLEND";
                mat["doubleSided"] = true;
            }
            else if ((flags & 0x08) != 0 || a != 0)
            {
                mat["alphaMode"] = "MASK";
                mat["alphaCutoff"] = 0.5;
                mat["doubleSided"] = true;
            }
            var extras = new JsonObject { ["set"] = setIndex, ["flags"] = flags, ["blend"] = blend };
            if (textures.TryGetValue((source, set.Lightmap), out int lm)) extras["lightmap"] = lm;
            if (textures.TryGetValue((source, set.Detail), out int detail)) extras["detail"] = detail;
            mat["extras"] = new JsonObject { ["dcote"] = extras };
            return materials[key] = g.Material(mat);
        }

        // --- level geometry ------------------------------------------------------------------------------------

        /// <param name="parts">with these (RoomParts.Find), each room is a node per part, "Part R3.12", that one can
        /// pick and move on its own</param>
        public void AddLevel(NafLevel level, HashSet<int> onlyRooms, List<RoomPart> parts = null)
        {
            var shapes = level.Shapes.Where(s => onlyRooms == null || onlyRooms.Contains(s.Room)).ToList();
            Decode("level", shapes.SelectMany(s =>
            {
                var t = level.TextureSets[s.TextureSet];
                return new[] { t.Diffuse, t.Lightmap, t.Detail };
            }).Where(level.Textures.ContainsKey), i => level.Texture(i).ToArray());

            int parent = g.Node(new JsonObject { ["name"] = "Rooms", ["extras"] = new JsonObject { ["dcote"] = new JsonObject { ["group"] = "rooms" } } });
            foreach (var room in level.Rooms)
            {
                if (onlyRooms != null && !onlyRooms.Contains(room.Index))
                    continue;
                if (parts != null)
                {
                    int node = -1;
                    foreach (var part in parts.Where(p => p.Room == room.Index))
                    {
                        var pp = new JsonArray();
                        foreach (var group in part.Triangles.Keys.Select(si => (si, s: level.Shapes[si]))
                                     .GroupBy(t => Material("level", level.TextureSets[t.s.TextureSet], t.s.TextureSet, t.s.Flags)))
                        {
                            var b = new MeshData();
                            foreach (var (si, s) in group) AddLevelShape(b, level, room, s, part.Triangles[si]);
                            var p = b.Primitive(g);
                            if (p == null) continue;
                            p["material"] = group.Key;
                            pp.Add(p);
                        }
                        if (pp.Count == 0) continue;
                        if (node < 0)
                            node = g.Node(new JsonObject
                            {
                                ["name"] = room.Name,
                                ["extras"] = new JsonObject { ["dcote"] = new JsonObject { ["room"] = room.Index } },
                            }, parent);
                        g.Node(new JsonObject
                        {
                            ["name"] = "Part " + part.Id,
                            ["mesh"] = g.Mesh("Part " + part.Id, pp),
                            ["extras"] = new JsonObject { ["dcote"] = new JsonObject { ["room"] = room.Index, ["part"] = part.Index } },
                        }, node);
                    }
                    continue;
                }
                var prims = new JsonArray();
                foreach (var group in shapes.Where(s => s.Room == room.Index)
                             .GroupBy(s => Material("level", level.TextureSets[s.TextureSet], s.TextureSet, s.Flags)))
                {
                    var b = new MeshData();
                    foreach (var s in group) AddLevelShape(b, level, room, s);
                    var p = b.Primitive(g);
                    if (p == null) continue;
                    p["material"] = group.Key;
                    prims.Add(p);
                }
                if (prims.Count == 0)
                    continue;
                g.Node(new JsonObject
                {
                    ["name"] = room.Name,
                    ["mesh"] = g.Mesh(room.Name, prims),
                    ["extras"] = new JsonObject { ["dcote"] = new JsonObject { ["room"] = room.Index } },
                }, parent);
            }
        }

        /// <param name="only">just these triangles (a room part's), with only the vertices they use</param>
        private void AddLevelShape(MeshData b, NafLevel level, NafRoom room, NafTriShape s, List<(int, int, int)> only = null)
        {
            var vb = level.VertexBuffers[s.VertexBuffer];
            byte[] d = level.Resources;
            int first = b.Count;
            var used = only == null ? null : only.SelectMany(t => new[] { t.Item1, t.Item2, t.Item3 }).Distinct().OrderBy(i => i).ToList();
            var at = used?.Select((v, k) => (v, k)).ToDictionary(x => x.v, x => x.k);
            foreach (int i in used ?? Enumerable.Range(0, s.VertexCount))
            {
                int o = vb.Offset + (s.FirstVertex + i) * vb.Stride;
                var p = new Vector3(room.Origin[0], room.Origin[1], room.Origin[2]) + Raw(d, o) * room.Scale;
                b.Add(ToGltf(p));
                // baked lighting, stored at half brightness (the game doubles it); written as linear values
                b.Color(Light(d[o + 8]), Light(d[o + 9]), Light(d[o + 10]), d[o + 11] / 255f);
                b.Uv0(I16(d, o + 12) * vb.UScale, I16(d, o + 14) * vb.VScale);
                b.Uv1(I16(d, o + 16), I16(d, o + 18));
                if (vb.Stride == 24)
                    b.Uv2(I16(d, o + 20) * vb.DetailUScale, I16(d, o + 22) * vb.DetailVScale);
                else
                    b.Uv2(0, 0);
            }
            if (only != null)
            {
                foreach (var (x, y, z) in only)
                    b.Triangle(first + at[x], first + at[y], first + at[z]);
                return;
            }
            foreach (var (x, y, z) in s.Triangles())
                if (x < s.VertexCount && y < s.VertexCount && z < s.VertexCount)
                    b.Triangle(first + x, first + y, first + z);
        }

        private static float I16(byte[] d, int o) => BitConverter.ToInt16(d, o) / 32767f;
        private static Vector3 Raw(byte[] d, int o) => new Vector3(I16(d, o), I16(d, o + 2), I16(d, o + 4));
        private static float Light(byte v) => MathF.Pow(v / 255f * 2f, 2.2f);

        // --- objects ---------------------------------------------------------------------------------------------

        /// <param name="pieces">with these (PropPieces.All), the items made of several separate things are a node per
        /// piece, "Piece 4.62/1", that one can pick and move on its own</param>
        public void AddObjects(XbdLevel x, HashSet<int> only, Dictionary<string, List<PropPiece>> pieces = null) =>
            AddObjects(x, x.Objects.Where(o => only == null || only.Contains(o.Index)).ToList(), false, pieces);

        /// <summary>Characters in their bind pose: the most detailed meshes and the rigid parts, without the
        /// skeleton.</summary>
        public void AddCharacters(XbdLevel x, HashSet<int> only) =>
            AddObjects(x, x.Characters.Where(o => only == null || only.Contains(o.Index)).ToList(), true);

        private void AddObjects(XbdLevel x, List<XbdObject> objects, bool characters, Dictionary<string, List<PropPiece>> pieces = null)
        {
            if (objects.Count == 0) return;
            Func<XbdObject, IEnumerable<XbdShape>> shapesOf = o => characters ? o.Detailed : o.Shapes;
            Decode("obj", objects.SelectMany(o => shapesOf(o).Where(s => s.TextureSet < o.TextureSets.Count).SelectMany(s =>
            {
                var t = o.TextureSets[s.TextureSet];
                return new[] { t.Diffuse, t.Lightmap, t.Detail };
            })).Where(x.HasTexture), i => x.Texture(i).ToArray());

            string groupName = characters ? "characters" : "objects", key = characters ? "character" : "object";
            int parent = g.Node(new JsonObject { ["name"] = characters ? "Characters" : "Objects", ["extras"] = new JsonObject { ["dcote"] = new JsonObject { ["group"] = groupName } } });
            foreach (var o in objects)
            {
                string title = characters ? o.Name : $"Object {o.Index}";
                int objectNode = g.Node(new JsonObject
                {
                    ["name"] = title,
                    ["extras"] = new JsonObject { ["dcote"] = new JsonObject { [key] = o.Index } },
                }, parent);
                var mine = pieces?.Where(kv => kv.Key.StartsWith(o.Index + ".")).SelectMany(kv => kv.Value).ToList() ?? new List<PropPiece>();
                var pieced = mine.SelectMany(pc => pc.Triangles.Keys).ToHashSet();
                foreach (var pc in mine)
                {
                    var pp = new JsonArray();
                    foreach (var group in pc.Triangles.Keys.GroupBy(s => s.TextureSet >= o.TextureSets.Count ? -1
                                 : Material("obj", o.TextureSets[s.TextureSet], o.Index * 1000 + s.TextureSet, s.Flags)))
                    {
                        var b = new MeshData();
                        foreach (var s in group) AddObjectShape(b, x, s, o.NodeFor(s)?.World ?? Matrix4x4.Identity, o, pc.Triangles[s]);
                        var p = b.Primitive(g);
                        if (p == null) continue;
                        if (group.Key >= 0) p["material"] = group.Key;
                        pp.Add(p);
                    }
                    if (pp.Count == 0) continue;
                    g.Node(new JsonObject
                    {
                        ["name"] = "Piece " + pc.Id,
                        ["mesh"] = g.Mesh("piece " + pc.Id, pp),
                        ["extras"] = new JsonObject { ["dcote"] = new JsonObject { [key] = o.Index, ["kind"] = "piece" } },
                    }, objectNode);
                }
                foreach (var meshGroup in shapesOf(o).Where(s => s.Buffer >= 0 && !pieced.Contains(s) && (characters || ShapeFilter == null || ShapeFilter(s))).GroupBy(s => s.Mesh))
                {
                    var node = o.NodeFor(meshGroup.First());
                    var world = node?.World ?? Matrix4x4.Identity;
                    if (!characters && ShapeOffset != null)
                        world *= Matrix4x4.CreateTranslation(ShapeOffset(meshGroup.First()));
                    var prims = new JsonArray();
                    foreach (var group in meshGroup.GroupBy(s => s.TextureSet >= o.TextureSets.Count ? -1
                                 : !characters && s.Kind == "skinned" && ColourFor("obj", o, o.TextureSets[s.TextureSet]) is NafTextureSet fixedSet
                                     ? Material("obj", fixedSet, o.Index * 1000 + 500 + s.TextureSet, s.Flags)
                                     : Material("obj", o.TextureSets[s.TextureSet], (characters ? 1000000 : 0) + o.Index * 1000 + s.TextureSet, s.Flags)))
                    {
                        var b = new MeshData();
                        foreach (var s in group) AddObjectShape(b, x, s, world, o);   // skinned: posed by the skeleton, as the rigid parts are
                        var p = b.Primitive(g);
                        if (p == null) continue;
                        if (group.Key >= 0) p["material"] = group.Key;
                        prims.Add(p);
                    }
                    if (prims.Count == 0) continue;
                    string kind = meshGroup.First().Kind;
                    g.Node(new JsonObject
                    {
                        // skinned meshes of props (ropes, arms, creatures) are posed by animation in the game; here they are in their rest pose
                        ["name"] = characters ? $"{title} {meshGroup.First().Part}" : $"Object {o.Index} mesh {meshGroup.Key}{(kind == "skinned" ? " (animated)" : "")}",
                        ["mesh"] = g.Mesh($"mesh {meshGroup.Key}", prims),
                        ["extras"] = new JsonObject { ["dcote"] = new JsonObject { [key] = o.Index, ["kind"] = kind } },
                    }, objectNode);
                }
            }
        }

        // A skinned vertex (36 bytes): position, ..., four bone indices at 12, four weights (bytes) at 16, normal, UV at 28.
        private static Vector3 Skin(byte[] d, int o, Vector3 local, Matrix4x4[] bones, Matrix4x4 fallback, XbdShape s, int vertex)
        {
            var sum = Vector3.Zero;
            float total = 0;
            for (int k = 0; k < 4; k++)
            {
                int bone = s.BoneOf(vertex, d[o + 12 + k]), w = d[o + 16 + k];
                if (w == 0 || bone < 0 || bone >= bones.Length) continue;
                sum += Vector3.Transform(local, bones[bone]) * w;
                total += w;
            }
            return total > 0 ? sum / total : Vector3.Transform(local, fallback);
        }

        /// <param name="only">just these triangles (a piece's), with only the vertices they use</param>
        private void AddObjectShape(MeshData b, XbdLevel x, XbdShape s, Matrix4x4 world, XbdObject owner = null, List<(int, int, int)> only = null)
        {
            var buf = x.Buffers[s.Buffer];
            byte[] d = x.Resources;
            var center = new Vector3(s.Center[0], s.Center[1], s.Center[2]);
            bool skinned = s.Kind == "skinned";
            bool hasColor = !skinned && (s.VertexFormat & 0x40) != 0;
            int texSets = skinned ? 1 : (s.VertexFormat >> 8) & 0xF;
            int uvAt = skinned ? 28 : 12, colorAt = 12 + 4 * texSets;
            int first = b.Count;
            // a prop's skinned shape: each bone's inverse bind matrix, then the world matrix of the node it follows
            Matrix4x4[] bones = null;
            if (skinned && owner != null && s.InverseBind.Count == s.Bones && s.Bones > 0)
            {
                bones = new Matrix4x4[s.Bones];
                for (int k = 0; k < s.Bones; k++)
                {
                    var n = owner.Nodes.FirstOrDefault(q => q.Id == s.BoneNodes[k] && q.Type == 1) ?? owner.Nodes.FirstOrDefault(q => q.Id == s.BoneNodes[k]);
                    if (n == null) { bones = null; break; }
                    bones[k] = s.InverseBind[k] * n.World;
                }
            }
            var used = only?.SelectMany(t => new[] { t.Item1, t.Item2, t.Item3 }).Distinct().OrderBy(i => i).ToList();
            var at = used?.Select((v, k) => (v, k)).ToDictionary(q => q.v, q => q.k);
            foreach (int i in used ?? Enumerable.Range(0, s.VertexCount))
            {
                int o = buf.Offset + (s.FirstVertex + i) * s.Stride;
                var local = center + Raw(d, o) * s.Center[3];
                b.Add(ToGltf(bones != null ? Skin(d, o, local, bones, world, s, i) : Vector3.Transform(local, world)));
                if (hasColor)
                    b.Color(Light(d[o + colorAt]), Light(d[o + colorAt + 1]), Light(d[o + colorAt + 2]), d[o + colorAt + 3] / 255f);
                else
                    b.Color(1, 1, 1, 1);
                if (texSets > 0)
                    b.Uv0(BitConverter.ToInt16(d, o + uvAt) / 327.67f, BitConverter.ToInt16(d, o + uvAt + 2) / 327.67f);
                else
                    b.Uv0(0, 0);
                if (texSets > 1)
                    b.Uv1(BitConverter.ToInt16(d, o + uvAt + 4) / 327.67f, BitConverter.ToInt16(d, o + uvAt + 6) / 327.67f);
                else
                    b.Uv1(0, 0);
                b.Uv2(0, 0);
            }
            // a mirrored node matrix turns the faces inside out
            bool flip = world.GetDeterminant() < 0;
            if (only != null)
            {
                foreach (var (p, q, r) in only)
                    if (flip) b.Triangle(first + at[p], first + at[r], first + at[q]);
                    else b.Triangle(first + at[p], first + at[q], first + at[r]);
                return;
            }
            foreach (var (p, q, r) in s.Triangles())
                if (p < s.VertexCount && q < s.VertexCount && r < s.VertexCount)
                {
                    if (flip) b.Triangle(first + p, first + r, first + q);
                    else b.Triangle(first + p, first + q, first + r);
                }
        }

        public byte[] Finish(string name, string kind)
        {
            g.Extras["dcote"] = new JsonObject { ["name"] = name, ["kind"] = kind, ["scale"] = scale };
            return g.ToGlb();
        }

        private sealed class MeshData
        {
            private readonly List<float> pos = new List<float>(), color = new List<float>(), uv0 = new List<float>(), uv1 = new List<float>(), uv2 = new List<float>();
            private readonly List<uint> idx = new List<uint>();
            private bool anyUv2;
            public int Count => pos.Count / 3;
            public void Add(Vector3 p) { pos.Add(p.X); pos.Add(p.Y); pos.Add(p.Z); }
            public void Color(float r, float g, float b, float a) { color.Add(r); color.Add(g); color.Add(b); color.Add(a); }
            public void Uv0(float u, float v) { uv0.Add(u); uv0.Add(v); }
            public void Uv1(float u, float v) { uv1.Add(u); uv1.Add(v); }
            public void Uv2(float u, float v) { uv2.Add(u); uv2.Add(v); if (u != 0 || v != 0) anyUv2 = true; }
            public void Triangle(int a, int b, int c) { idx.Add((uint)a); idx.Add((uint)b); idx.Add((uint)c); }

            public JsonObject Primitive(GltfBuilder g)
            {
                if (idx.Count == 0) return null;
                var attributes = new JsonObject
                {
                    ["POSITION"] = g.Floats(pos.ToArray(), 3, bounds: true),
                    ["TEXCOORD_0"] = g.Floats(uv0.ToArray(), 2),
                    ["TEXCOORD_1"] = g.Floats(uv1.ToArray(), 2),
                    ["COLOR_0"] = g.Floats(color.ToArray(), 4),
                };
                if (anyUv2) attributes["TEXCOORD_2"] = g.Floats(uv2.ToArray(), 2);
                return new JsonObject { ["attributes"] = attributes, ["indices"] = g.Indices(idx.ToArray(), Count) };
            }
        }
    }
}
