// DCoTE-mods - viewing and replacing the game's textures.
//
//   dcotemod texture list                         the files that hold textures: kind and path in the game folder
//   dcotemod texture info <file>                  its textures: id, width, height, format, mip levels, bytes
//   dcotemod texture export <file> --out DIR [--ids 1,2]   textures as DIR\<id>.png
//   dcotemod texture replace <file> <id> <image.png> [--work W] [--size keep|picture]
//   dcotemod texture restore <file> [<id>] | --all
//   dcotemod texture changed                      the textures replaced: <file>|<id>
//
// Level textures sit in Backgrounds\<LEVEL>\NifExport.pc.naf, object textures in Resources\Xbox\<NAME>.pc.xbd (and
// the shared ones in common.pc.xbd), each a complete DDS file at a known place in the file. A replacement is made in
// the original's size, format and number of mip levels, so it takes exactly the same bytes and can be written over
// it; or, with --size picture, in the picture's own size (a power of two, up to 4096): a larger texture (see Bigger).
// The game's own files are never changed: the edited copy goes to <game>\mods\<same path>, which the DCoTE Launcher
// hook (CoCHD.asi) and DCoTEHook make the game read instead. The menu pictures (MainMenu\*.dds, *.tga) are single
// files and are replaced the same way. Fonts are listed for viewing only: each is paired with a table of letter
// positions (.abc).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class Textures
    {
        private const string ChangedFile = ".dcotemod-textures.txt";

        public static int Run(Options opts)
        {
            string sub = opts.Arg(0, "texture command (list, info, export, replace, restore, users, index, scan, changed)");
            string game = Game.Locate(opts);
            switch (sub)
            {
                case "list":
                    foreach (var (kind, rel) in Containers(game))
                        Console.WriteLine(kind + "\t" + rel);
                    return 0;
                case "info": return Info(game, Rel(opts.Arg(1, "file")));
                case "export": return Export(game, opts);
                case "replace": return Replace(game, opts);
                case "restore": return Restore(game, opts);
                case "users": return Users(game, Rel(opts.Arg(1, "file")));
                case "index": return Index(game);
                case "scan": return TextureScan.Run(game, opts);
                case "changed":
                    foreach (var e in Changed(game)) Console.WriteLine(e);
                    return 0;
                default: throw new ToolException($"unknown texture command '{sub}' (list, info, export, replace, restore, users, index, scan, changed)");
            }
        }

        private static string Rel(string s) => s.Replace('/', '\\').Trim('\\');

        /// <summary>Every file that holds textures: (kind, path relative to the game folder). The path has backslashes on
        /// every system: the Studio, the list of replaced textures and mod packs compare it as text.</summary>
        public static IEnumerable<(string Kind, string Rel)> Containers(string game) =>
            FindContainers(game).Select(c => (c.Kind, Rel(c.Rel)));

        private static IEnumerable<(string Kind, string Rel)> FindContainers(string game)
        {
            foreach (string level in NafLevel.List(game))
                yield return ("level", Path.Combine("Backgrounds", level, NafLevel.ResourceFile));
            foreach (string x in XbdLevel.List(game))
                yield return ("objects", Path.Combine("Resources", "Xbox", x + ".pc.xbd"));
            if (File.Exists(Path.Combine(XbdLevel.Dir(game), "common.pc.xbd")))
                yield return ("common", Path.Combine("Resources", "Xbox", "common.pc.xbd"));
            foreach (var (kind, folder, patterns) in new[] { ("menu", "MainMenu", new[] { "*.dds", "*.tga" }), ("font", "Fonts", new[] { "*.tga", "*.bmp" }) })
            {
                string dir = Path.Combine(game, folder);
                if (!Directory.Exists(dir)) continue;
                foreach (string f in patterns.SelectMany(p => Directory.GetFiles(dir, p, SearchOption.AllDirectories))
                             .OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
                    yield return (kind, Path.GetRelativePath(game, f));
            }
        }

        /// <summary>The copy the game reads: the one in the mods folder if there is one.</summary>
        internal static string Effective(string game, string rel)
        {
            string mod = Path.Combine(Game.ModsDir(game), rel);
            return File.Exists(mod) ? mod : Path.Combine(game, rel);
        }

        /// <summary>Where each texture of a file is: id to (offset, size). Taken from the game's own copy; a copy in the
        /// mods folder has the same layout.</summary>
        internal static Dictionary<int, (int Offset, int Size)> Layout(string game, string rel)
        {
            string file = Path.Combine(game, rel);
            if (!File.Exists(file)) throw new ToolException("no such file in the game folder: " + rel);
            string name = Path.GetFileName(rel).ToLowerInvariant();
            if (name == NafLevel.ResourceFile.ToLowerInvariant())
                return NafLevel.Load(Path.GetDirectoryName(file)).Textures;
            if (name.EndsWith(".pc.xbd"))
                return ScanXbd(File.ReadAllBytes(file), rel);
            if (name.EndsWith(".dds") || name.EndsWith(".tga") || name.EndsWith(".bmp"))
                // one picture per file: a replacement may be a new file of another size, so measure the copy read
                return new Dictionary<int, (int, int)> { [0] = (0, (int)new FileInfo(PortableIO.Fs.P(Effective(game, rel))).Length) };
            throw new ToolException(rel + " does not hold textures. Run 'dcotemod texture list'.");
        }

        // .pc.xbd: entries one after another. A texture: u16 id, "DXTn", u16 width, u16 height, u32 size, a DDS file.
        // A vertex buffer: u16 id, u32 stride, u32 size, the vertices. (The same reading as XbdLevel.)
        private static Dictionary<int, (int, int)> ScanXbd(byte[] d, string rel)
        {
            var t = new Dictionary<int, (int, int)>();
            int p = 0;
            while (p + 10 <= d.Length)
            {
                int id = BitConverter.ToUInt16(d, p);
                if (d[p + 2] == 'D' && d[p + 3] == 'X')
                {
                    int size = BitConverter.ToInt32(d, p + 10);
                    if (size < 0 || p + 14 + size > d.Length) throw new ToolException(rel + ": a texture is cut short");
                    t[id] = (p + 14, size);
                    p += 14 + size;
                }
                else
                {
                    int size = BitConverter.ToInt32(d, p + 6);
                    if (size < 0 || p + 10 + size > d.Length) throw new ToolException(rel + ": not in the expected format at byte " + p);
                    p += 10 + size;
                }
            }
            return t;
        }

        internal static bool IsTga(string rel) => rel.EndsWith(".tga", StringComparison.OrdinalIgnoreCase);
        internal static bool IsBmp(string rel) => rel.EndsWith(".bmp", StringComparison.OrdinalIgnoreCase);

        private static int Info(string game, string rel)
        {
            var layout = Layout(game, rel);
            byte[] data = File.ReadAllBytes(Effective(game, rel));
            var changed = new HashSet<string>(Changed(game), StringComparer.OrdinalIgnoreCase);
            foreach (var kv in layout.OrderBy(k => k.Key))
            {
                byte[] bigger = Bigger(game, rel, kv.Key);
                var span = bigger != null ? new ReadOnlySpan<byte>(bigger) : new ReadOnlySpan<byte>(data, kv.Value.Offset, kv.Value.Size);
                string desc;
                if (IsTga(rel)) { var h = Tga.Header(span); desc = $"{h.Width}\t{h.Height}\tTGA{h.Bits}\t1"; }
                else if (IsBmp(rel)) desc = $"{BitConverter.ToInt32(span.Slice(18, 4))}\t{Math.Abs(BitConverter.ToInt32(span.Slice(22, 4)))}\tBMP\t1";
                else { var i = DdsInfo.Read(span); desc = $"{i.Width}\t{i.Height}\t{i.Format}\t{i.Mips}"; }
                Console.WriteLine($"{kv.Key}\t{desc}\t{kv.Value.Size}\t{(changed.Contains(rel + "|" + kv.Key) ? "replaced" : "")}");
            }
            return 0;
        }

        /// <summary>texture users FILE: for each texture, who uses it: "index TAB character|object TAB level TAB label".
        /// A level's own file is read from that level; the geometry file from its level's objects; common.pc.xbd from
        /// every level (slower).</summary>
        /// <summary>dcotemod texture index: who uses every texture of every level, in one pass, for the
        /// Textures screen's filters: file, index in it, character or object, level, label (c0 Name, o3).</summary>
        /// <summary>Textures of common.pc.xbd that are screens or HUD rather than models.</summary>
        private static readonly (int Id, string Label)[] CommonScreens =
        {
            (54, "Main menu background"), (41, "Inventory and journal"), (40, "Inventory item icons"),
            (45, "Subtitle and menu font"), (42, "Blood on the screen"), (55, "Dirt on the screen"),
            (0, "Player's hands"), (1, "Player's hands (bumps)"),
        };

        private static int Index(string game)
        {
            var geometry = NafLevel.List(game).ToList();
            foreach (string l in XbdLevel.List(game).ToList())
            {
                string real = XbdLevel.Find(game, l);
                if (real == null) continue;
                XbdLevel x;
                try { x = XbdLevel.Load(game, real); }
                catch (ToolException) { continue; }
                string bg = geometry.FirstOrDefault(g => string.Equals(g, real, StringComparison.OrdinalIgnoreCase));
                foreach (var u in x.Uses())
                {
                    string file = u.File switch
                    {
                        "level" => Path.Combine("Resources", "Xbox", real + ".pc.xbd"),
                        "common" => Path.Combine("Resources", "Xbox", "common.pc.xbd"),
                        _ => bg == null ? null : Path.Combine("Backgrounds", bg, NafLevel.ResourceFile),
                    };
                    if (file != null)
                        Console.WriteLine($"{Rel(file)}	{u.Index}	{u.Kind}	{real}	{u.Label}");
                }
            }
            // The screens and HUD drawn from common.pc.xbd (found by looking at them): the main menu among them.
            foreach (var (id, label) in CommonScreens)
                Console.WriteLine($"{Rel(Path.Combine("Resources", "Xbox", "common.pc.xbd"))}	{id}	screen	common	{label}");
            return 0;
        }

        private static int Users(string game, string rel)
        {
            string name = Path.GetFileName(rel).ToLowerInvariant();
            IEnumerable<string> levels; string file;
            if (name == "common.pc.xbd") { levels = XbdLevel.List(game); file = "common"; }
            else if (name.EndsWith(".pc.xbd")) { levels = new[] { name.Substring(0, name.Length - 7) }; file = "level"; }
            else if (name == NafLevel.ResourceFile.ToLowerInvariant())
            {
                string level = Path.GetFileName(Path.GetDirectoryName(rel));
                levels = XbdLevel.List(game).Where(l => string.Equals(l, level, StringComparison.OrdinalIgnoreCase));
                file = "geometry";
            }
            else return 0;
            foreach (string l in levels.ToList())
            {
                string real = XbdLevel.Find(game, l);
                if (real == null) continue;
                XbdLevel x;
                try { x = XbdLevel.Load(game, real); }
                catch (ToolException) { continue; }
                foreach (var u in x.Uses().Where(u => u.File == file).OrderBy(u => u.Index))
                    Console.WriteLine($"{u.Index}	{u.Kind}	{real}	{u.Label}");
            }
            return 0;
        }

        private static int Export(string game, Options opts)
        {
            string rel = Rel(opts.Arg(1, "file"));
            string outDir = opts.Get("out") ?? throw new ToolException("--out DIR is needed");
            if (IsBmp(rel)) throw new ToolException("BMP fonts are not exported; open the file itself");
            var layout = Layout(game, rel);
            var ids = opts.Get("ids") is string list ? new HashSet<int>(list.Split(',').Select(int.Parse)) : null;
            byte[] data = File.ReadAllBytes(Effective(game, rel));
            Directory.CreateDirectory(outDir);
            int n = 0;
            var keys = layout.Keys.Where(k => ids == null || ids.Contains(k)).OrderBy(k => k).ToList();
            System.Threading.Tasks.Parallel.ForEach(keys, id =>
            {
                var (off, size) = layout[id];
                byte[] bigger = Bigger(game, rel, id);
                var span = bigger != null ? new ReadOnlySpan<byte>(bigger) : new ReadOnlySpan<byte>(data, off, size);
                var img = IsTga(rel) ? Tga.Decode(span) : Dds.Decode(span);
                File.WriteAllBytes(Path.Combine(outDir, id + ".png"), Png.Encode(img, img.AlphaKind() != 0));
                System.Threading.Interlocked.Increment(ref n);
            });
            Console.WriteLine($"Wrote {n} texture(s) to {outDir}");
            return 0;
        }

        private static int Replace(string game, Options opts)
        {
            string rel = Rel(opts.Arg(1, "file"));
            int id = int.Parse(opts.Arg(2, "texture id"));
            string image = opts.Arg(3, "image (.png or .tga)");
            string size = opts.Get("size") ?? "keep";
            if (size != "keep" && size != "picture") throw new ToolException("--size is keep (the game's size) or picture (the picture's own)");
            var (pic, dest) = ReplaceOne(game, rel, id, image, size == "keep");
            if (opts.Get("work") is string work)
            {
                string keep = Path.Combine(work, "textures", rel, id + Path.GetExtension(image).ToLowerInvariant());
                Directory.CreateDirectory(Path.GetDirectoryName(keep));
                if (!string.Equals(Path.GetFullPath(keep), Path.GetFullPath(image), StringComparison.OrdinalIgnoreCase))
                    File.Copy(image, keep, true);
            }
            Console.WriteLine($"Replaced texture {id} of {rel} ({pic.Width}x{pic.Height} picture) in {dest}");
            if (!rel.EndsWith(".xbd", StringComparison.OrdinalIgnoreCase) && !rel.EndsWith(".naf", StringComparison.OrdinalIgnoreCase)
                && Game.HookLoadsPictures(game) == false)
                Console.WriteLine("Note: the installed launcher is too old to load replaced menu pictures from the mods folder. Update it with DCotELauncher_Setup.exe.");
            if (!Game.HasModsHook(game))
                Console.WriteLine("Note: neither the DCoTE Launcher nor DCoTEHook is installed, so the game won't read the mods folder yet.");
            return 0;
        }

        /// <summary>Replaces one texture with a picture (.png or .tga) in the copy in the mods folder (Game.ModsDir),
        /// and lists it. Returns the picture and the copy written.</summary>
        public static (RgbaImage Picture, string Dest) ReplaceOne(string game, string rel, int id, string image, bool keepSize = true)
        {
            rel = Rel(rel);
            if (IsBmp(rel)) throw new ToolException("fonts can't be replaced here: each goes with a table of letter positions");
            var layout = Layout(game, rel);
            if (!layout.TryGetValue(id, out var at)) throw new ToolException($"{rel} has no texture {id}. Run 'dcotemod texture info {rel}'.");
            if (!File.Exists(image)) throw new ToolException($"no picture at {image}");
            byte[] input = File.ReadAllBytes(image);
            RgbaImage pic = image.EndsWith(".tga", StringComparison.OrdinalIgnoreCase) ? Tga.Decode(input) : PngReader.Decode(input);

            byte[] original = File.ReadAllBytes(Path.Combine(game, rel));
            var span = new ReadOnlySpan<byte>(original, at.Offset, at.Size);
            string dest = Path.Combine(Game.ModsDir(game), rel);
            Directory.CreateDirectory(Path.GetDirectoryName(dest));
            if (IsTga(rel))
            {
                // a whole file of its own: its size may change
                var h = Tga.Header(span);
                var (w, hh) = keepSize ? (h.Width, h.Height) : NewSize(pic);
                File.WriteAllBytes(dest, Tga.Encode(ImageOps.Resize(pic, w, hh), h.Bits == 32 ? 32 : 24));
            }
            else
            {
                var info = DdsInfo.Read(span);
                var (w, hh) = keepSize ? (info.Width, info.Height) : NewSize(pic);
                byte[] pixels = info.EncodeData(ImageOps.Resize(pic, info.Width, info.Height));
                if (128 + pixels.Length != at.Size)
                    throw new ToolException($"texture {id} is not laid out as expected ({at.Size} bytes, {128 + pixels.Length} made); it was not changed");
                string big = Path.Combine(BigDir(game, rel), id + ".dds");
                bool bigger = w != info.Width || hh != info.Height;
                if (!Packed(rel))
                {
                    // a loose picture: the file is the texture
                    File.WriteAllBytes(dest, bigger ? DdsOfSize(span, info, pic, w, hh) : Concat(span.Slice(0, 128).ToArray(), pixels));
                }
                else
                {
                    // the same-layout copy gets the game's size (what reading the file expects); a larger one is kept
                    // beside it and put in when the game's copy is written (SaveWork)
                    byte[] current = WorkCopy(game, rel, original);
                    Array.Copy(pixels, 0, current, at.Offset + 128, pixels.Length);
                    if (bigger)
                    {
                        Directory.CreateDirectory(Path.GetDirectoryName(big));
                        File.WriteAllBytes(big, DdsOfSize(span, info, pic, w, hh));
                    }
                    else if (File.Exists(big)) File.Delete(big);
                    SaveWork(game, rel, current, original);
                }
            }
            var list = Changed(game);
            string entry = rel + "|" + id;
            if (!list.Contains(entry, StringComparer.OrdinalIgnoreCase)) list.Add(entry);
            SaveChanged(game, list);
            return (pic, dest);
        }

        /// <summary>The replaced textures inside .xbd/.naf files: (file, texture id).</summary>
        public static IEnumerable<(string Rel, int Id)> PackedEntries(string game) =>
            Changed(game).Select(l => (Rel: Rel(l.Substring(0, l.LastIndexOf('|'))), Id: int.TryParse(l.Substring(l.LastIndexOf('|') + 1), out int i) ? i : -1))
                .Where(e => e.Id >= 0 && Packed(e.Rel));

        /// <summary>A replaced texture as the player made it, for a mod pack: the picture kept in the project if there
        /// is one, else the texture read back from the mods folder's copy as a PNG. Returns the file written.</summary>
        public static string SavePicture(string game, string rel, int id, string work, string destNoExt)
        {
            string kept = work == null ? null : Path.Combine(work, "textures", rel);
            string pic = kept != null && Directory.Exists(kept)
                ? Directory.GetFiles(kept, id + ".*").FirstOrDefault(f => f.EndsWith(".png", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".tga", StringComparison.OrdinalIgnoreCase))
                : null;
            Directory.CreateDirectory(Path.GetDirectoryName(destNoExt));
            // a pack's picture is made in the size the texture has here (the player's dcotemod uses the picture's size)
            if (pic != null && Packed(rel) && Bigger(game, rel, id) == null)
            {
                byte[] input = File.ReadAllBytes(pic);
                var img0 = pic.EndsWith(".tga", StringComparison.OrdinalIgnoreCase) ? Tga.Decode(input) : PngReader.Decode(input);
                var info0 = DdsInfo.Read(new ReadOnlySpan<byte>(File.ReadAllBytes(Path.Combine(game, rel)), Layout(game, rel)[id].Offset, Layout(game, rel)[id].Size));
                if (img0.Width != info0.Width || img0.Height != info0.Height) pic = null;   // made again below, from the game-size texture
            }
            if (pic != null)
            {
                string dest = destNoExt + Path.GetExtension(pic).ToLowerInvariant();
                File.Copy(pic, dest, true);
                return dest;
            }
            var layout = Layout(game, rel);
            var (off, size) = layout[id];
            byte[] data = File.ReadAllBytes(Effective(game, rel));
            byte[] big = Bigger(game, rel, id);
            var span = big != null ? new ReadOnlySpan<byte>(big) : new ReadOnlySpan<byte>(data, off, size);
            var img = IsTga(rel) ? Tga.Decode(span) : Dds.Decode(span);
            string png = destNoExt + ".png";
            File.WriteAllBytes(png, Png.Encode(img, img.AlphaKind() != 0));
            return png;
        }

        private static int Restore(string game, Options opts)
        {
            var list = Changed(game);
            IEnumerable<string> which;
            if (opts.Flag("all")) which = list.ToList();
            else
            {
                string rel = Rel(opts.Arg(1, "file, or --all"));
                string id = opts.Positional.Count > 2 ? opts.Positional[2] : null;
                which = list.Where(e => e.StartsWith(rel + "|", StringComparison.OrdinalIgnoreCase) && (id == null || e.EndsWith("|" + id))).ToList();
            }
            int n = 0;
            foreach (var group in which.GroupBy(e => e.Substring(0, e.LastIndexOf('|')), StringComparer.OrdinalIgnoreCase))
            {
                string rel = group.Key, mod = Path.Combine(Game.ModsDir(game), rel);
                foreach (var e in group)
                {
                    list.RemoveAll(x => string.Equals(x, e, StringComparison.OrdinalIgnoreCase));
                    n++;
                    string big = Path.Combine(BigDir(game, rel), e.Substring(e.LastIndexOf('|') + 1) + ".dds");
                    if (File.Exists(big)) File.Delete(big);
                    // the picture kept in the project for this texture
                    string kept = opts.Get("work") is string work ? Path.Combine(work, "textures", rel) : null;
                    if (kept != null && Directory.Exists(kept))
                        foreach (string pic in Directory.GetFiles(kept, e.Substring(e.LastIndexOf('|') + 1) + ".*"))
                            File.Delete(pic);
                }
                bool rest = list.Any(e => e.StartsWith(rel + "|", StringComparison.OrdinalIgnoreCase));
                if (!rest || !Packed(rel))
                {
                    if (File.Exists(mod)) File.Delete(mod);
                    if (File.Exists(BasePath(game, rel))) File.Delete(BasePath(game, rel));
                    if (Directory.Exists(BigDir(game, rel))) Directory.Delete(BigDir(game, rel), true);
                    // a level's NifExport copy may also hold moved room parts: written again without the textures
                    if (Path.GetFileName(rel).Equals(NafLevel.ResourceFile, StringComparison.OrdinalIgnoreCase)
                        && PropMoves.Load(game).TryGetValue(Path.GetFileName(Path.GetDirectoryName(rel)), out var moved))
                        RoomParts.Write(game, Path.GetFileName(Path.GetDirectoryName(rel)), moved);
                    continue;
                }
                // put the game's bytes back for these textures only
                byte[] original = File.ReadAllBytes(Path.Combine(game, rel));
                byte[] current = WorkCopy(game, rel, original);
                var layout = Layout(game, rel);
                foreach (var e in group)
                {
                    var (off, size) = layout[int.Parse(e.Substring(e.LastIndexOf('|') + 1))];
                    Array.Copy(original, off, current, off, size);
                }
                SaveWork(game, rel, current, original);
            }
            if (n == 0) throw new ToolException("nothing to restore: no matching texture is replaced");
            SaveChanged(game, list);
            Console.WriteLine($"Restored {n} texture(s).");
            return 0;
        }

        // ---- larger textures inside packed files ---------------------------------------------------------------
        // A .pc.xbd or NifExport.pc.naf holds its textures one after another, each with its size (and in a .pc.xbd its
        // width and height) before it; nothing else points into them, and vertex buffers are found by reading the file
        // in order. So a texture can be made larger by writing the file again with the larger one in its place. Moved
        // pieces and room parts, and the other replaced textures, are written into a copy laid out as the game's file
        // (BasePath, the "work copy"); the larger textures are kept beside it as DDS files (BigDir) and put in when the
        // game's copy is written (SaveWork). Experimental until checked in the game: the community's 4x texture pack
        // replaces whole files this way.

        private const string BigFolder = ".dcotemod-textures";

        /// <summary>The copy laid out as the game's file, while some texture of it is larger.</summary>
        public static string BasePath(string game, string rel) => Path.Combine(Game.ModsDir(game), BigFolder, rel);

        internal static string BigDir(string game, string rel) => Path.Combine(Game.ModsDir(game), BigFolder, rel + ".bigger");

        /// <summary>A larger texture of a file (a whole DDS file), or null.</summary>
        public static byte[] Bigger(string game, string rel, int id)
        {
            string f = Path.Combine(BigDir(game, rel), id + ".dds");
            return File.Exists(f) ? File.ReadAllBytes(f) : null;
        }

        /// <summary>The copy of a packed file to change: laid out as the game's (orig), with what dcotemod wrote.</summary>
        public static byte[] WorkCopy(string game, string rel, byte[] orig)
        {
            foreach (string f in new[] { BasePath(game, rel), Path.Combine(Game.ModsDir(game), rel) })
                if (File.Exists(f) && new FileInfo(PortableIO.Fs.P(f)).Length == orig.Length) return File.ReadAllBytes(f);
            return (byte[])orig.Clone();
        }

        /// <summary>Writes the copy the game reads from a work copy: with the larger textures put in, or removed when it
        /// is the game's own file.</summary>
        public static void SaveWork(string game, string rel, byte[] data, byte[] orig)
        {
            string mod = Path.Combine(Game.ModsDir(game), rel), bas = BasePath(game, rel);
            var big = Directory.Exists(BigDir(game, rel))
                ? Directory.GetFiles(BigDir(game, rel), "*.dds").Where(f => int.TryParse(Path.GetFileNameWithoutExtension(f), out _))
                    .ToDictionary(f => int.Parse(Path.GetFileNameWithoutExtension(f)), File.ReadAllBytes)
                : new Dictionary<int, byte[]>();
            var copies = RoomParts.CopiesFor(game, rel);   // copies of room parts: their vertex banks go in too
            if (copies != null && copies.BankCount == 0) copies = null;
            if (big.Count == 0 && copies == null)
            {
                if (File.Exists(bas)) File.Delete(bas);
                if (data.AsSpan().SequenceEqual(orig)) { if (File.Exists(mod)) File.Delete(mod); return; }
                Directory.CreateDirectory(Path.GetDirectoryName(mod));
                File.WriteAllBytes(mod, data);
                return;
            }
            Directory.CreateDirectory(Path.GetDirectoryName(bas));
            File.WriteAllBytes(bas, data);
            Directory.CreateDirectory(Path.GetDirectoryName(mod));
            File.WriteAllBytes(mod, RoomParts.InsertBanks(big.Count > 0 ? Expand(rel, data, big) : data, copies));
        }

        /// <summary>The file with these textures (id to a whole DDS file) in place of its own.</summary>
        private static byte[] Expand(string rel, byte[] d, Dictionary<int, byte[]> big)
        {
            var o = new MemoryStream(d.Length + big.Values.Sum(b => b.Length));
            bool naf = rel.EndsWith(".naf", StringComparison.OrdinalIgnoreCase);
            int p = 0;
            if (naf)
            {
                // the vertex buffer banks come first, then the textures: u16 index, u32 size, the DDS, '*'
                int banks = BitConverter.ToInt32(d, 0);
                p = 4;
                for (int i = 0; i < banks; i++)
                {
                    for (int k = 0; k < 2; k++)
                    {
                        int count = BitConverter.ToInt32(d, p);
                        int stride = d[p + 4] != 0 ? 24 : 20;
                        p += 5 + count * stride;
                    }
                    p++;   // '*'
                }
                int textures = BitConverter.ToInt32(d, p);
                p += 4;
                o.Write(d, 0, p);
                for (int i = 0; i < textures; i++)
                {
                    int id = BitConverter.ToUInt16(d, p), size = BitConverter.ToInt32(d, p + 2);
                    if (big.TryGetValue(id, out var b))
                    {
                        o.Write(d, p, 2);
                        o.Write(BitConverter.GetBytes(b.Length));
                        o.Write(b);
                        o.WriteByte((byte)'*');
                    }
                    else o.Write(d, p, 6 + size + 1);
                    p += 6 + size + 1;
                }
                o.Write(d, p, d.Length - p);
                return o.ToArray();
            }
            // .pc.xbd: entries one after another (see ScanXbd)
            while (p + 10 <= d.Length)
            {
                int id = BitConverter.ToUInt16(d, p);
                if (d[p + 2] == 'D' && d[p + 3] == 'X')
                {
                    int size = BitConverter.ToInt32(d, p + 10);
                    if (big.TryGetValue(id, out var b))
                    {
                        var info = DdsInfo.Read(b);
                        o.Write(d, p, 6);   // id and the format's name
                        o.Write(BitConverter.GetBytes((ushort)info.Width));
                        o.Write(BitConverter.GetBytes((ushort)info.Height));
                        o.Write(BitConverter.GetBytes(b.Length));
                        o.Write(b);
                    }
                    else o.Write(d, p, 14 + size);
                    p += 14 + size;
                }
                else
                {
                    int size = BitConverter.ToInt32(d, p + 6);
                    o.Write(d, p, 10 + size);
                    p += 10 + size;
                }
            }
            o.Write(d, p, d.Length - p);
            return o.ToArray();
        }

        /// <summary>A texture's size from a picture: each side the power of two nearest to it, 4 to 4096.</summary>
        private static (int, int) NewSize(RgbaImage pic)
        {
            static int P(int v) { int r = 4; while (r < 4096 && r * 3 / 2 < v) r *= 2; return r; }
            return (P(pic.Width), P(pic.Height));
        }

        /// <summary>A whole DDS file like the game's (its format, and a full mip chain if it had more than one level) in
        /// another size.</summary>
        private static byte[] DdsOfSize(ReadOnlySpan<byte> game, DdsInfo info, RgbaImage pic, int w, int h)
        {
            int mips = 1;
            if (info.Mips > 1) for (int s = Math.Max(w, h); s > 1; s /= 2) mips++;
            var made = new DdsInfo { Width = w, Height = h, Mips = mips, Format = info.Format };
            byte[] header = game.Slice(0, 128).ToArray();
            BitConverter.GetBytes(h).CopyTo(header, 12);
            BitConverter.GetBytes(w).CopyTo(header, 16);
            int linear = info.Format == "RGBA32" ? w * 4 : Math.Max(1, (w + 3) / 4) * Math.Max(1, (h + 3) / 4) * (info.Format == "DXT1" ? 8 : 16);
            BitConverter.GetBytes(linear).CopyTo(header, 20);
            if (info.Mips > 1) BitConverter.GetBytes(mips).CopyTo(header, 28);
            return Concat(header, made.EncodeData(ImageOps.Resize(pic, w, h)));
        }

        private static byte[] Concat(byte[] a, byte[] b)
        {
            var r = new byte[a.Length + b.Length];
            a.CopyTo(r, 0);
            b.CopyTo(r, a.Length);
            return r;
        }

        private static bool Packed(string rel) =>
            rel.EndsWith(".xbd", StringComparison.OrdinalIgnoreCase) || rel.EndsWith(".naf", StringComparison.OrdinalIgnoreCase);

        /// <summary>Replaced loose pictures (mods-relative), whose mods copy is the player's own file.</summary>
        public static IEnumerable<string> LooseReplaced(string game) =>
            Changed(game).Select(l => Rel(l.Split('|')[0])).Distinct(StringComparer.OrdinalIgnoreCase)
                .Where(r => !Packed(r) && File.Exists(Path.Combine(Game.ModsDir(game), r)));

        /// <summary>Containers (.xbd/.naf) with a replaced picture inside.</summary>
        public static IEnumerable<string> PackedReplaced(string game) =>
            Changed(game).Select(l => Rel(l.Split('|')[0])).Distinct(StringComparer.OrdinalIgnoreCase).Where(Packed);

        private static List<string> Changed(string game)
        {
            string f = Path.Combine(Game.ModsDir(game), ChangedFile);
            return File.Exists(f) ? File.ReadAllLines(f).Where(l => l.Contains('|')).ToList() : new List<string>();
        }

        private static void SaveChanged(string game, List<string> list)
        {
            string f = Path.Combine(Game.ModsDir(game), ChangedFile);
            if (list.Count == 0) { if (File.Exists(f)) File.Delete(f); return; }
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            File.WriteAllLines(f, list);
        }
    }
}
