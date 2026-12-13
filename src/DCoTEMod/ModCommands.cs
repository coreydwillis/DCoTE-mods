// DCoTE-mods - mod pack commands (format: docs/mod-packs.md).
//   dcotemod mods [list] | enable <id>... | disable <id>... | move <id> up|down | apply | clear
//   dcotemod pack new <id> | export
//   dcotemod xml list | dump | values | get | set
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class ModCommands
    {
        /// <summary>The Studio keeps settings tweaks here: { "Inventory": { "tommygunammo/Max_Quantity": "400" } }.</summary>
        public const string SettingsEditsFile = "settings.json";

        private static ModLibrary Library(Options opts)
        {
            var lib = new ModLibrary(Game.Locate(opts));
            foreach (var kv in lib.Broken)
                Console.Error.WriteLine($"WARNING: {kv.Key}: {kv.Value}");
            return lib;
        }

        /// <summary>Records this dcotemod.exe in modpacks.json, so the launcher can build script packs with it.</summary>
        private static void RememberTool(ModLibrary lib)
        {
            string self = Environment.ProcessPath;
            if (self != null && !string.Equals(lib.Tool, self, StringComparison.OrdinalIgnoreCase))
                lib.Tool = self;
        }

        /// <summary>Whether the game plays the launcher's Czech dub: on in CoCHD.ini, and imported.</summary>
        private static bool CzechDubOn(string game)
        {
            string ini = Path.Combine(game, "Engine", "scripts", "CoCHD.ini");
            if (!File.Exists(Path.Combine(CzechDubDir(game), ".imported")) || !File.Exists(ini)) return false;
            bool audio = false;
            foreach (string line in File.ReadLines(ini))
            {
                string text = line.Trim();
                if (text.StartsWith("["))
                    audio = text.StartsWith("[Audio]", StringComparison.OrdinalIgnoreCase);
                else if (audio && text.Split('=')[0].Trim().Equals("CzechDub", StringComparison.OrdinalIgnoreCase))
                    return text.Contains('=') && text.Split('=')[1].Trim().StartsWith("1");
            }
            return false;
        }

        private static string CzechDubDir(string game) => Path.Combine(Game.ModsDir(game), ".VoicePacks", "Czech");

        /// <summary>Names the sounds this project replaced that the Czech dub also has: the dub is kept in its own
        /// folder, and the game plays it before the files in Pc Sound, where replaced sounds go.</summary>
        private static void CheckCzechDub(string game, Action<string> log)
        {
            if (!CzechDubOn(game)) return;
            var hidden = Sounds.Replaced(game).Where(rel => File.Exists(Path.Combine(CzechDubDir(game), "Pc Sound", rel))).ToList();
            if (hidden.Count > 0)
                log($"warning: the Czech dub is on, and the game plays it instead of {hidden.Count} sound(s) this project replaced: {string.Join(", ", hidden.Take(5))}{(hidden.Count > 5 ? ", ..." : "")}. Set Game voices to Original voices on the launcher's Game page to hear yours.");
        }

        /// <summary>What mod packs left in the mods folder, checked before the Studio installs a project or replaces a
        /// sound. The game reads the mods folder before its own files, so a pack's copy wins over the project's change:
        /// with no pack turned on, the files a pack put there (listed in .modpacks.txt) are removed, except those the
        /// project's own install wrote since; with packs on, each pack file that hides one of the project's replaced
        /// sounds is named. Returns the number of files removed.</summary>
        public static int CheckPackFiles(string game, Action<string> log)
        {
            CheckCzechDub(game, log);
            var lib = new ModLibrary(game);
            string manifest = Path.Combine(lib.Overlay, ModLibrary.Manifest);
            if (!File.Exists(manifest)) return 0;
            var listed = File.ReadAllLines(manifest).Select(l => l.Trim().Replace('/', '\\')).Where(l => l.Length > 0 && ModPack.SafeRelative(l)).ToList();
            if (lib.EnabledPacks().Count > 0)
            {
                var replaced = new HashSet<string>(Sounds.Replaced(game), StringComparer.OrdinalIgnoreCase);
                foreach (string rel in listed)
                    if (rel.StartsWith("Pc Sound\\", StringComparison.OrdinalIgnoreCase) && replaced.Contains(rel.Substring(9)))
                        log($"warning: a mod pack that is on puts mods\\{rel} in the game, and the game plays it instead of the sound this project replaced. Turn the pack off (Mods in the DCoTE Launcher) to hear yours.");
                return 0;
            }
            string installedList = Game.InstalledList(game);
            var ours = new HashSet<string>(File.Exists(installedList) ? File.ReadAllLines(installedList).Select(l => l.Trim().Replace('/', '\\')) : Array.Empty<string>(), StringComparer.OrdinalIgnoreCase);
            int n = 0;
            foreach (string rel in listed)
            {
                if (ours.Contains(rel)) continue;
                string f = Path.Combine(lib.Overlay, rel);
                if (!File.Exists(f)) continue;
                File.Delete(f);
                n++;
                for (string d = Path.GetDirectoryName(f); d != null && d.Length > lib.Overlay.Length && Directory.Exists(d) && !Directory.EnumerateFileSystemEntries(d).Any(); d = Path.GetDirectoryName(d))
                    Directory.Delete(d);
            }
            File.Delete(manifest);
            if (n > 0)
                log($"Removed {n} file(s) that mod packs, all turned off now, had left in the mods folder: the game read them before this project's changes (scripts, sounds).");
            return n;
        }

        public static int Mods(Options opts)
        {
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "list";
            var lib = Library(opts);
            switch (sub)
            {
                case "list":
                    if (lib.Packs.Count == 0)
                        Console.WriteLine($"No mod packs in {lib.Root}");
                    foreach (var p in lib.Packs)
                    {
                        var what = new List<string>();
                        if (p.Scripts.Count > 0) what.Add($"{p.Scripts.Count} script(s)");
                        if (p.Settings.Count > 0) what.Add($"{p.Settings.Count} setting(s)");
                        int files = p.OverrideFiles().Count;
                        if (files > 0) what.Add($"{files} file(s)");
                        Console.WriteLine($"  [{(lib.IsEnabled(p.Id) ? "x" : " ")}] {p.Id,-24} {p.Name} {p.Version}" +
                                          (what.Count > 0 ? "  (" + string.Join(", ", what) + ")" : "") + (p.NewGame ? "  [new game]" : ""));
                    }
                    return 0;
                case "enable":
                case "disable":
                    if (opts.Positional.Count < 2)
                        throw new ToolException("which pack? (dcotemod mods list)");
                    foreach (string id in opts.Positional.Skip(1))
                        lib.SetEnabled(id, sub == "enable");
                    RememberTool(lib);
                    lib.Save();
                    Console.WriteLine($"{(sub == "enable" ? "Enabled" : "Disabled")}: {string.Join(", ", opts.Positional.Skip(1))}. Run 'dcotemod mods apply' (the launcher does it on Play).");
                    return 0;
                case "move":
                    lib.Move(opts.Arg(1, "pack id"), opts.Arg(2, "up or down") == "up" ? -1 : 1);
                    lib.Save();
                    return 0;
                case "apply":
                    return Apply(lib, opts);
                case "import":
                {
                    string zip = opts.Arg(1, "a .zip with a mod pack");
                    string id = lib.ImportZip(zip);
                    Console.WriteLine($"Added {lib.Get(id)?.Name ?? id} ({id}). Turn it on with: dcotemod mods enable {id}");
                    return 0;
                }
                case "clear":
                    int n = lib.Clear();
                    Console.WriteLine($"Removed {n} file(s) that mod packs had put in {lib.Overlay}.");
                    return 0;
                default:
                    throw new ToolException($"unknown mods command '{sub}' (list, enable, disable, move, apply, clear, import)");
            }
        }

        private static int Apply(ModLibrary lib, Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            RememberTool(lib);
            lib.Save();
            var enabled = lib.EnabledPacks();
            if (enabled.Count == 0)
            {
                int n = lib.Clear();
                Console.WriteLine("No mod packs enabled" + (n > 0 ? $"; removed {n} file(s) from {lib.Overlay}." : "."));
                return 0;
            }
            Console.WriteLine("Applying: " + string.Join(", ", enabled.Select(p => p.Name)));
            ScriptBuilder builder = enabled.Any(p => p.NeedsTool) ? new ScriptBuilder(lib.Game, lib.CacheDir, Console.WriteLine, enabled.Any(p => p.HasScripts)) : null;
            var r = lib.Apply(builder, Console.WriteLine);
            foreach (string w in r.Warnings) Console.WriteLine("  warning: " + w);
            foreach (string e in r.Errors) Console.Error.WriteLine("ERROR: " + e);
            Console.WriteLine($"Applied {r.Applied.Count} pack(s), {r.Files} file(s) in {lib.Overlay}.");
            if (r.NewGame)
                Console.WriteLine("Some of these packs only take effect in a new game.");
            if (r.Files > 0 && !HookPresent(lib.Game))
                Console.WriteLine("Note: the game reads the mods folder only with the DCoTE Launcher's CoCHD.asi (or sucklead's DCoTEHook).");
            return r.Errors.Count == 0 ? 0 : 1;
        }

        private static bool HookPresent(string game) =>
            File.Exists(Path.Combine(game, "Engine", "CoCHD.asi")) || File.Exists(Path.Combine(game, "Engine", "scripts", "CoCHD.asi"))
            || File.Exists(Path.Combine(game, "Engine", "HookDll.dll"));

        // ---- making packs ---------------------------------------------------------------------

        public static int Pack(Options opts)
        {
            string sub = opts.Arg(0, "pack command (new, export, logo)");
            switch (sub)
            {
                case "new": return New(opts);
                case "export": return Export(opts);
                case "logo": return LogoCheck(opts);
                case "load": return Load(opts);
                default: throw new ToolException($"unknown pack command '{sub}' (new, export, logo, load)");
            }
        }

        /// <summary>dcotemod pack load &lt;pack folder or .zip&gt; --work &lt;project&gt;: a pack's changes put back into a
        /// project, the way export takes them out. Script edits go into the project's extracted scripts (each script
        /// whole or not at all), new scripts are written, settings join settings.json, and moved props, text,
        /// collision, use points and tuning tables join the project's own lists in the game folder, which are written
        /// again. Shader constants and shader replacements go into the project's shaders. Other replaced files are listed.
        /// --dry-run says what would change and writes nothing.</summary>
        private static int Load(Options opts)
        {
            string game = Game.Locate(opts);
            string src = Path.GetFullPath(opts.Arg(1, "a pack folder or .zip"));
            bool dry = opts.Flag("dry-run");
            var w = Workspace.From(opts, mustExist: true);
            var lib = new ModLibrary(game);
            string temp = null;
            try
            {
                string folder = src;
                if (File.Exists(src) && src.EndsWith(".zip", StringComparison.OrdinalIgnoreCase))
                    folder = temp = lib.UnzipToTemp(src);
                else if (!File.Exists(Path.Combine(src, ModPack.FileName)))
                    throw new ToolException(src + " is not a mod pack (no " + ModPack.FileName + ")");
                ModPack p = ModPack.Load(folder);
                if (opts.Flag("shaders-only"))
                {
                    if (!p.HasShaders && !p.OverrideFiles().Any(ModPack.IsShaderFile))
                        throw new ToolException("This pack contains no shader changes.");
                    Shaders.LoadPack(game, w.Root, p, dry);
                    return 0;
                }
                Console.WriteLine($"{(dry ? "Would load" : "Loading")} {p.Name} {p.Version} ({p.Id}) into {w.Root}");
                int problems = 0;

                // scripts: each script whole or not at all
                var enc = Encoding.GetEncoding(1252);
                string full = Path.GetFullPath(Path.Combine(w.Root, "src")) + Path.DirectorySeparatorChar;
                foreach (var sp in p.Scripts)
                {
                    string dest = Path.GetFullPath(Path.Combine(w.Root, "src", sp.File.Replace('/', Path.DirectorySeparatorChar)));
                    if (!ModPack.SafeRelative(sp.File) || !dest.StartsWith(full, StringComparison.OrdinalIgnoreCase) ||
                        !sp.File.EndsWith(".hfs", StringComparison.OrdinalIgnoreCase))
                    {
                        Console.WriteLine($"  refused {sp.File}: not a script path inside the project");
                        problems++;
                        continue;
                    }
                    try
                    {
                        string text;
                        if (sp.New)
                        {
                            text = "";
                            foreach (var e in sp.Edits) text = e.Apply(text);
                            if (File.Exists(dest))
                            {
                                if (File.ReadAllText(dest, enc).Replace("\r\n", "\n") == text.Replace("\r\n", "\n"))
                                {
                                    Console.WriteLine($"  new script {sp.File}: already the same here");
                                    continue;
                                }
                                Console.WriteLine($"  left out new script {sp.File}: the project has a different script there");
                                problems++;
                                continue;
                            }
                        }
                        else
                        {
                            if (!File.Exists(dest))
                                throw new ModPackException("the project has no " + sp.File + " (extract the scripts first)");
                            text = File.ReadAllText(dest, enc);
                            string before = text;
                            foreach (var e in sp.Edits)
                                if (!AlreadyIn(text, e)) text = e.Apply(text);
                            if (text == before)
                            {
                                Console.WriteLine($"  script {sp.File}: already has these edits");
                                continue;
                            }
                        }
                        Console.WriteLine($"  {(sp.New ? "new script" : "script")} {sp.File}{(sp.New ? "" : $": {sp.Edits.Count} edit(s)")}");
                        if (!dry)
                        {
                            Directory.CreateDirectory(Path.GetDirectoryName(dest));
                            File.WriteAllText(dest, text, enc);
                        }
                    }
                    catch (ModPackException ex)
                    {
                        Console.WriteLine($"  left out {sp.File}: {ex.Message}");
                        problems++;
                    }
                }

                // settings: into settings.json, each checked against the game's XML
                if (p.Settings.Count > 0)
                {
                    string file = Path.Combine(w.Root, SettingsEditsFile);
                    var all = File.Exists(file) ? MiniJson.Parse(File.ReadAllText(file, Encoding.UTF8)) as Dictionary<string, object> : null;
                    all ??= new Dictionary<string, object>();
                    string exe = Path.Combine(game, "Engine", "CoCMainWin32.exe");
                    foreach (var e in p.Settings)
                    {
                        string xml = SettingsXml.Normalize(e.Xml);
                        try
                        {
                            if (SettingsXml.Find(xml) == null) throw new ToolException("unknown settings XML " + xml);
                            SettingsXml.Set(SettingsXml.ReadFromExe(exe, xml), e.Path, e.Value);
                        }
                        catch (Exception ex) when (ex is ToolException || ex is ModPackException || ex is ArgumentException)
                        {
                            Console.WriteLine($"  left out setting {xml}: {e.Path} ({ex.Message})");
                            problems++;
                            continue;
                        }
                        if (!(all.TryGetValue(xml, out object o) && o is Dictionary<string, object> values))
                            all[xml] = values = new Dictionary<string, object>();
                        values[e.Path] = e.Value;
                        Console.WriteLine($"  setting {xml}: {e.Path} = {e.Value}");
                    }
                    if (!dry)
                        File.WriteAllText(file, MiniJson.Write(all), new UTF8Encoding(false));
                }

                // level changes: the pack's join the project's own lists (the pack wins where both change a thing)
                bool levels = p.Levels.Count + p.Text.Count + p.Collision.Count + p.Uses.Count + p.Tables.Count > 0;
                if (levels)
                {
                    string owner = GameState.Owner(game);
                    string mine = Path.GetFullPath(Path.Combine(w.Root, "game-state"));
                    if (!string.IsNullOrEmpty(owner) && !string.Equals(Path.GetFullPath(owner).TrimEnd('\\', '/'), mine.TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase))
                        throw new ToolException("the game folder holds another project's changes now (" + owner + "): open this project in the Studio first");
                    var moves = new Dictionary<string, IDictionary<string, double[]>>(StringComparer.OrdinalIgnoreCase);
                    foreach (var lv in PropMoves.Plain(game)) moves[lv.Key] = new Dictionary<string, double[]>(lv.Value);
                    foreach (var lv in p.Levels)
                    {
                        if (!moves.TryGetValue(lv.Key, out var m)) moves[lv.Key] = m = new Dictionary<string, double[]>();
                        foreach (var kv in lv.Value) m[kv.Key] = kv.Value;
                        Console.WriteLine($"  level {lv.Key}: {lv.Value.Count} prop move(s)");
                    }
                    var text = new Dictionary<int, string>(GameText.Listed(game));
                    foreach (var kv in p.Text) text[kv.Key] = kv.Value;
                    if (p.Text.Count > 0) Console.WriteLine($"  {p.Text.Count} text line(s)");
                    var collision = new Dictionary<string, CollisionEdit>(StringComparer.OrdinalIgnoreCase);
                    foreach (string lv in Collision.Edited(game)) collision[lv] = Collision.EditOf(game, lv);
                    foreach (var kv in p.Collision)
                    {
                        if (collision.TryGetValue(kv.Key, out var have))
                        {
                            foreach (int r in kv.Value.Removed) if (!have.Removed.Contains(r)) have.Removed.Add(r);
                            have.Added.AddRange(kv.Value.Added);
                        }
                        else collision[kv.Key] = kv.Value;
                        Console.WriteLine($"  level {kv.Key}: collision, {kv.Value.Removed.Count} triangle(s) removed, {kv.Value.Added.Count} added");
                    }
                    var uses = new Dictionary<string, IList<UseAdd>>(StringComparer.OrdinalIgnoreCase);
                    foreach (var kv in UseAdds.Plain(game)) uses[kv.Key] = new List<UseAdd>(kv.Value);
                    foreach (var kv in p.Uses)
                    {
                        if (!uses.TryGetValue(kv.Key, out var list)) uses[kv.Key] = list = new List<UseAdd>();
                        foreach (var u in kv.Value)
                        {
                            for (int i = list.Count - 1; i >= 0; i--)
                                if (string.Equals(list[i].Name, u.Name, StringComparison.OrdinalIgnoreCase)) list.RemoveAt(i);
                            list.Add(u);
                        }
                        Console.WriteLine($"  level {kv.Key}: {kv.Value.Count} use point(s)");
                    }
                    var tables = Tables.Plain(game).ToDictionary(t => t.Index);
                    foreach (var t in p.Tables) tables[t.Index] = t;
                    if (p.Tables.Count > 0) Console.WriteLine($"  {p.Tables.Count} tuning table(s)");
                    if (!dry)
                    {
                        // written as packs are (the same code), into the game's mods folder, then kept as the project's lists
                        // (its closing count is of every file in the mods folder here, not what changed: left out)
                        Action<string> log = l => { if (!l.StartsWith("Levels:")) Console.WriteLine(l); };
                        var builder = new ScriptBuilder(game, lib.CacheDir, log);
                        builder.BuildLevels(moves, text, new List<TextureReplace>(), collision, uses, tables.Values.ToList(),
                                            new Dictionary<string, IDictionary<int, double[]>>(), Game.ModsDir(game), log);
                        PropMoves.SaveList(game, moves);
                        GameText.SaveList(game, text);
                        UseAdds.SaveList(game, uses);
                        Tables.SaveList(game, tables.Values.ToDictionary(t => t.Index, Tables.FromPack));
                        foreach (var kv in collision) Collision.SaveEdit(game, kv.Key, kv.Value);
                    }
                }

                // what a project can't take back this way
                try { Shaders.LoadPack(game, w.Root, p, dry); }
                catch (Exception ex) when (ex is ToolException || ex is IOException || ex is UnauthorizedAccessException)
                {
                    problems++;
                    Console.WriteLine("  not loaded: shader changes (" + ex.Message + ")");
                }
                if (p.Textures.Count > 0) Console.WriteLine($"  not loaded: {p.Textures.Count} replaced picture(s) in packed files (the pictures are in {Path.Combine(folder, "textures")})");
                foreach (string rel in p.OverrideFiles().Where(rel => !ModPack.IsShaderFile(rel)))
                    Console.WriteLine($"  not loaded: file {rel} (replace it from the Studio)");
                Console.WriteLine(problems == 0 ? (dry ? "Nothing written (--dry-run)." : "Loaded.") : $"{(dry ? "Would load" : "Loaded")} with {problems} part(s) left out (see above).");
                return problems == 0 ? 0 : 1;
            }
            finally
            {
                if (temp != null && Directory.Exists(temp))
                    Directory.Delete(temp, true);
            }
        }

        /// <summary>Whether a script already holds an edit (loaded before), so loading a pack again changes nothing.</summary>
        private static bool AlreadyIn(string source, TextEdit e)
        {
            string s = source.Replace("\r\n", "\n"), text = (e.Text ?? "").Replace("\r\n", "\n"), find = (e.Find ?? "").Replace("\r\n", "\n");
            if (text.Length == 0) return e.Op == "replace" ? find.Length > 0 && !s.Contains(find) : true;
            switch (e.Op)
            {
                case "insert_after": return s.Contains(find + text);
                case "insert_before": return s.Contains(text + find);
                case "append": return s.TrimEnd().EndsWith(text.TrimEnd());
                default: return !s.Contains(find) && s.Contains(text);
            }
        }

        private static string PackFolder(Options opts, string id)
        {
            string out_ = opts.Get("out");
            if (out_ != null)
                return Path.GetFullPath(out_);
            return Path.Combine(Game.Locate(opts), ModLibrary.PacksFolder, id);
        }

        private static int New(Options opts)
        {
            string name = opts.Get("name") ?? opts.Arg(1, "pack id");
            string id = ModPack.MakeId(opts.Positional.Count > 1 ? opts.Positional[1] : name);
            string folder = PackFolder(opts, id);
            if (File.Exists(Path.Combine(folder, ModPack.FileName)))
                throw new ToolException("there is already a pack in " + folder);
            var p = new ModPack { Id = id, Name = name, Version = "1.0", Author = opts.Get("author", ""), Description = opts.Get("description", ""), Folder = folder };
            p.Save();
            Directory.CreateDirectory(p.FilesDir);
            Console.WriteLine("Created " + Path.Combine(folder, ModPack.FileName));
            return 0;
        }

        /// <summary>pack logo &lt;file&gt;: whether a picture can be a pack's logo (PackLogo's rules). Prints its kind and
        /// size, or why not (exit 1). The Mod Studio runs it when you pick a logo.</summary>
        private static int LogoCheck(Options opts)
        {
            string file = Path.GetFullPath(opts.Arg(1, "picture file"));
            string why = PackLogo.CheckFile(file, out string kind, out int w, out int h);
            if (why != null)
                throw new ToolException(why);
            Console.WriteLine($"ok	{kind}	{w}x{h}	{new FileInfo(file).Length}");
            return 0;
        }

        /// <summary>Copies the author's logo into the pack as logo.png or logo.jpg, after checking it, or removes the
        /// pack's logo (--no-logo). Neither: the pack keeps the logo it has, if it still passes.</summary>
        private static void SetLogo(ModPack p, Options opts)
        {
            string src = opts.Get("logo");
            bool remove = opts.Flag("no-logo") || src != null && src.Trim().Length == 0;
            string kind = null;
            int w = 0, h = 0;
            if (!remove && src != null)
            {
                src = Path.GetFullPath(src);
                string why = PackLogo.CheckFile(src, out kind, out w, out h);
                if (why != null)
                    throw new ToolException(why + " (" + src + ")");
            }
            if (remove || src != null)
                foreach (string old in new[] { "logo.png", "logo.jpg" })
                {
                    string f = Path.Combine(p.Folder, old);
                    if (File.Exists(f) && (remove || !string.Equals(Path.GetFullPath(f), Path.GetFullPath(src), StringComparison.OrdinalIgnoreCase)))
                        File.Delete(f);
                }
            if (remove)
            {
                p.Logo = "";
                return;
            }
            if (src != null)
            {
                string name = kind == "png" ? "logo.png" : "logo.jpg";
                string dest = Path.Combine(p.Folder, name);
                Directory.CreateDirectory(p.Folder);
                if (!string.Equals(src, Path.GetFullPath(dest), StringComparison.OrdinalIgnoreCase))
                    File.Copy(src, dest, true);
                p.Logo = name;
                Console.WriteLine($"  logo {name} ({w} x {h})");
                return;
            }
            if (p.Logo.Length > 0 && p.LogoFile(out string bad) == null)
            {
                Console.WriteLine("  logo left out: " + bad);
                p.Logo = "";
            }
        }

        /// <summary>Makes a pack from the work folder's changed scripts, the Studio's settings tweaks and the
        /// replaced sounds. Scripts become find/replace edits, so no game script goes into the pack.</summary>
        private static int Export(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string game = Game.Locate(opts);
            string name = opts.Get("name") ?? throw new ToolException("--name is required");
            string id = ModPack.MakeId(opts.Get("id") ?? name);
            string folder = PackFolder(opts, id);
            ModPack p = File.Exists(Path.Combine(folder, ModPack.FileName)) ? ModPack.Load(folder) : new ModPack { Folder = folder };
            p.Id = id;
            p.Name = name;
            p.Version = opts.Get("version", p.Version ?? "1.0");
            p.Author = opts.Get("author", p.Author ?? "");
            p.Description = opts.Get("description", p.Description ?? "");
            p.Attribution = opts.Get("attribution", p.Attribution ?? "");
            p.MadeWith = opts.Get("made-with", "dcotemod");
            p.Updated = DateTime.Now.ToString("yyyy-MM-dd");
            p.NewGame = opts.Flag("new-game") || p.NewGame;
            if (opts.Get("ai-art") != null)
            {
                p.AiArt = ModPack.NormalizeAi(opts.Get("ai-art"));
                if (p.AiArt.Length == 0)
                    throw new ToolException("--ai-art takes yes or no");
            }
            p.AiNote = opts.Get("ai-note", p.AiNote ?? "");
            if (p.AiArt != "yes")
                p.AiNote = "";
            p.Scripts.Clear();
            p.Settings.Clear();
            p.Changes.Clear();
            p.Levels.Clear();
            p.Text.Clear();
            p.Collision.Clear();
            p.Uses.Clear();
            p.Tables.Clear();
            p.Shaders.Clear();
            p.Textures.Clear();
            if (opts.Get("tags") != null)
                p.Tags = opts.Get("tags").Split(',').Select(t => t.Trim()).Where(t => t.Length > 0).ToList();

            // scripts
            var w = Workspace.From(opts, mustExist: false);
            if (File.Exists(w.HashFile) && !opts.Flag("no-scripts"))
            {
                var changed = w.ChangedSources(out var added);
                // new scripts (the Mod Studio's Add menu makes them): their whole text, built into their level's bundle
                foreach (string a in added)
                {
                    var (tree, rel) = w.Locate(a);
                    if (tree.Bundle != null)
                    {
                        Console.WriteLine($"  skipped {a}: a new script in {tree.Bundle}'s own tree can't go in a pack yet");
                        continue;
                    }
                    string whole = File.ReadAllText(Path.Combine(w.Root, a), Encoding.GetEncoding(1252));
                    p.Scripts.Add(new ScriptPatch { File = rel.Replace('\\', '/'), New = true, Edits = { new TextEdit { Op = "append", Text = whole } } });
                    Console.WriteLine($"  new script {rel.Replace('\\', '/')}");
                }
                if (changed.Count > 0)
                {
                    var lib = new ModLibrary(game);
                    var builder = new ScriptBuilder(game, lib.CacheDir, Console.WriteLine);
                    foreach (string c in changed)
                    {
                        var (tree, rel) = w.Locate(c);
                        if (tree.Bundle != null)
                        {
                            Console.WriteLine($"  skipped {c}: edits to {tree.Bundle}'s own copy of a script can't go in a pack yet");
                            continue;
                        }
                        string script = rel.Replace('\\', '/');
                        var originals = builder.Sources(script);
                        if (!originals.TryGetValue("", out string original))
                            throw new ToolException("the game has no script " + script);
                        string edited = File.ReadAllText(Path.Combine(w.Root, c), Encoding.GetEncoding(1252));
                        var edits = ScriptDiff.Edits(original, edited);
                        if (edits.Count == 0) continue;
                        p.Scripts.Add(new ScriptPatch { File = script, Edits = edits });
                        Console.WriteLine($"  script {script}: {edits.Count} edit(s)");
                    }
                }
            }

            // moved props and copies (dcotemod model move), and changed text (dcotemod text set): as numbers and
            // text, never the level files, which the player's dcotemod rebuilds from the game's own
            if (!opts.Flag("no-levels"))
            {
                foreach (var lv in PropMoves.Plain(game))
                {
                    p.Levels[lv.Key.ToUpperInvariant()] = lv.Value;
                    Console.WriteLine($"  level {lv.Key}: {lv.Value.Count} prop move(s)");
                }
                foreach (var kv in GameText.Listed(game)) p.Text[kv.Key] = kv.Value;
                if (p.Text.Count > 0) Console.WriteLine($"  {p.Text.Count} text line(s)");
                // changed collision: which of the game's triangles go and the ones you added, never the game's own
                foreach (string lv in Collision.Edited(game))
                {
                    var e = Collision.EditOf(game, lv);
                    if (e.Empty) continue;
                    p.Collision[lv] = e;
                    Console.WriteLine($"  level {lv}: collision, {e.Removed.Count} triangle(s) removed, {e.Added.Count} added");
                }
                // changed tuning tables (dcotemod table set): the change, never the game's numbers
                p.Tables.AddRange(Tables.Plain(game));
                if (p.Tables.Count > 0) Console.WriteLine($"  {p.Tables.Count} tuning table(s)");
                // added use points (dcotemod level uses --add): where and which script; their scripts go in as scripts
                foreach (var kv in UseAdds.Plain(game))
                {
                    p.Uses[kv.Key] = kv.Value;
                    Console.WriteLine($"  level {kv.Key}: {kv.Value.Count} use point(s) added");
                }
            }

            // settings tweaks
            string bodyFade = Path.Combine(p.FilesDir, BodyFadePath);
            string bodyPolicy = opts.Flag("no-settings") ? null : ReadBodyPolicy(w.Root);
            if (bodyPolicy != null)
            {
                Directory.CreateDirectory(Path.GetDirectoryName(bodyFade));
                File.WriteAllText(bodyFade, bodyPolicy);
            }
            else if (File.Exists(bodyFade))
                File.Delete(bodyFade);
            if (!opts.Flag("no-settings"))
            {
                p.Settings.AddRange(ProjectSettings(w, game, !opts.Flag("no-scripts")));
                if (p.Settings.Count > 0)
                    Console.WriteLine($"  {p.Settings.Count} setting(s)");
            }

            // replaced sounds: the player's own files go in files\Pc Sound
            string soundsOut = Path.Combine(p.FilesDir, "Pc Sound");
            if (Directory.Exists(soundsOut))
                Directory.Delete(soundsOut, true);
            if (!opts.Flag("no-sounds"))
            {
                foreach (string rel in Sounds.Replaced(game))
                {
                    string dest = Path.Combine(soundsOut, rel);
                    Directory.CreateDirectory(Path.GetDirectoryName(dest));
                    File.Copy(Path.Combine(Sounds.SoundDir(game), rel), dest, true);
                    Console.WriteLine("  sound " + rel);
                }
            }
            // replaced shaders (dcotemod shader replace): the author's own compiled files, in files\Resources\PC\SHADERS
            string shadersOut = Path.Combine(p.FilesDir, "Resources", "PC", "SHADERS");
            if (Directory.Exists(shadersOut))
                Directory.Delete(shadersOut, true);
            if (!opts.Flag("no-shaders"))
                Shaders.AddToPack(game, p);
            // replaced pictures: loose ones (the player's own image) go in files\ at the same path
            foreach (string rel in Textures.LooseReplaced(game))
            {
                string dest = Path.Combine(p.FilesDir, rel);
                Directory.CreateDirectory(Path.GetDirectoryName(dest));
                File.Copy(Path.Combine(Game.ModsDir(game), rel), dest, true);
                Console.WriteLine("  texture " + rel);
            }
            // replaced pictures inside packed files: the picture itself (yours), never the game's file; the player's
            // dcotemod encodes it into their own copy
            string picsOut = Path.Combine(p.Folder, "textures");
            if (Directory.Exists(picsOut))
                Directory.Delete(picsOut, true);
            if (!opts.Flag("no-textures"))
                foreach (var (trel, tid) in Textures.PackedEntries(game))
                {
                    string saved = Textures.SavePicture(game, trel, tid, w.Root, Path.Combine(picsOut, trel, tid.ToString()));
                    p.Textures.Add(new TextureReplace { File = trel, Id = tid, Image = saved });
                    Console.WriteLine($"  texture {tid} of {trel}");
                }
            if (Directory.Exists(p.FilesDir) && !Directory.EnumerateFileSystemEntries(p.FilesDir).Any())
                Directory.Delete(p.FilesDir);

            // what the pack changes, for the launcher's Mods page: made here, never written by hand
            foreach (var sp in p.Scripts)
                p.Changes.Add(sp.New ? $"New script {sp.File}" : $"Script {sp.File}: {sp.Edits.Count} edit{(sp.Edits.Count == 1 ? "" : "s")}");
            foreach (var lv in p.Levels)
                p.Changes.Add($"Level {lv.Key}: {lv.Value.Count} prop{(lv.Value.Count == 1 ? "" : "s")} moved or copied");
            if (p.Text.Count > 0)
                p.Changes.Add($"Text: {p.Text.Count} line{(p.Text.Count == 1 ? "" : "s")} changed");
            foreach (var c in p.Collision)
                p.Changes.Add($"Collision of {c.Key}: {c.Value.Removed.Count} triangle{(c.Value.Removed.Count == 1 ? "" : "s")} removed, {c.Value.Added.Count} added");
            foreach (var s in p.Shaders)
                p.Changes.Add($"Shader {s.Key}: {s.Value.Count} constant{(s.Value.Count == 1 ? "" : "s")} changed");
            foreach (var t in p.Tables)
                p.Changes.Add($"Tuning table {(t.Name == "" ? t.Index.ToString() : t.Name)} changed");
            foreach (var u in p.Uses)
                p.Changes.Add($"Level {u.Key}: {u.Value.Count} use point{(u.Value.Count == 1 ? "" : "s")} added");
            foreach (var g in p.Textures.GroupBy(t => t.File, StringComparer.OrdinalIgnoreCase))
                p.Changes.Add($"Textures replaced in {g.Key}: {g.Count()}");
            foreach (var e in p.Settings)
                p.Changes.Add($"Setting {e.Xml}: {e.Path} = {e.Value}");
            foreach (string f in p.OverrideFiles())
                p.Changes.Add(f.Equals(BodyFadePath, StringComparison.OrdinalIgnoreCase)
                    ? "Bodies After Death policy" : f.StartsWith(@"Pc Sound\", StringComparison.OrdinalIgnoreCase)
                    ? "Sound replaced: " + f.Substring(9)
                    : ModPack.IsShaderFile(f) ? "Shader replaced: " + f.Split('\\').Last() : "Picture replaced: " + f);
            if (p.NewGame)
                p.Changes.Add("Start a new game to see the changes");

            SetLogo(p, opts);
            p.Save();
            Console.WriteLine($"Exported '{p.Name}' to {folder}");
            if (p.Scripts.Count + p.Settings.Count + p.OverrideFiles().Count + p.Levels.Count + p.Text.Count + p.Textures.Count + p.Collision.Count + p.Uses.Count + p.Tables.Count + p.Shaders.Count == 0)
                Console.WriteLine("(it is empty: nothing was changed)");
            return 0;
        }

        public static List<SettingEdit> ReadSettingsEdits(string file)
        {
            var list = new List<SettingEdit>();
            if (!(MiniJson.Parse(File.ReadAllText(file, Encoding.UTF8)) is Dictionary<string, object> o))
                return list;
            foreach (var kv in o)
                if (kv.Value is Dictionary<string, object> values)
                    foreach (var v in values)
                        list.Add(new SettingEdit { Xml = SettingsXml.Normalize(kv.Key), Path = v.Key, Value = MiniJson.Str(values, v.Key, "") });
            return list;
        }

        private static List<SettingEdit> ProjectSettings(Workspace work, string game, bool includeSpawns)
        {
            string file = Path.Combine(work.Root, SettingsEditsFile);
            var edits = File.Exists(file) ? ReadSettingsEdits(file) : new List<SettingEdit>();
            if (!includeSpawns || !File.Exists(work.HashFile))
                return edits;

            // Each generated spawn has one metadata header. Start scripts without a header do not add a character.
            const string header = "// DCoTE Mod Studio settings: ";
            var originals = work.LoadHashes();
            var counts = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            foreach (string source in work.SourceFiles().Where(source => !originals.ContainsKey(source)))
            {
                var (_, relative) = work.Locate(source);
                string[] path = relative.Replace('\\', '/').Split('/');
                if (path.Length < 3 || !path[0].Equals("scripts", StringComparison.OrdinalIgnoreCase))
                    continue;
                string metadata = File.ReadLines(Path.Combine(work.Root, source), SettingsXml.Encoding)
                    .Skip(1).FirstOrDefault();
                if (metadata == null || !metadata.StartsWith(header, StringComparison.Ordinal))
                    continue;
                string[] fields = metadata.Substring(header.Length).Split(';').Select(field => field.Trim()).ToArray();
                if (!fields.Contains("kind=spawn", StringComparer.Ordinal))
                    continue;
                string part = fields.FirstOrDefault(field => field.StartsWith("part=", StringComparison.Ordinal));
                string level = part == null ? path[1] : Uri.UnescapeDataString(part.Substring(5));
                if (level.Length == 0)
                    level = path[1];
                counts.TryGetValue(level, out int count);
                counts[level] = count + 1;
            }
            if (counts.Count == 0)
                return edits;

            const string pool = "PoolSizes";
            const string suffix = "/StaticPools/HfSkeletonAnimPlayer";
            string xml = SettingsXml.ReadFromExe(Path.Combine(game, "Engine", "CoCMainWin32.exe"), pool);
            foreach (var leaf in SettingsXml.Leaves(xml))
            {
                string path = SettingsXml.Display(leaf.Path);
                if (!path.EndsWith(suffix, StringComparison.OrdinalIgnoreCase) ||
                    !int.TryParse(leaf.Value.Trim(), NumberStyles.None, CultureInfo.InvariantCulture, out int stock))
                    continue;
                string level = path.Substring(0, path.Length - suffix.Length);
                counts.TryGetValue(level, out int spawns);
                int part = level.LastIndexOf("_PT", StringComparison.OrdinalIgnoreCase);
                if (part >= 0 && counts.TryGetValue(level.Substring(0, part), out int sharedSpawns))
                    spawns += sharedSpawns;
                if (spawns == 0)
                    continue;

                // The game can exhaust this fixed pool before the second added character finishes loading.
                // Reserve two slots per spawn for its main animation player and room for a transition.
                int minimum = checked(stock + 2 * spawns);
                var current = edits.FindLast(edit => edit.Xml.Equals(pool, StringComparison.OrdinalIgnoreCase) &&
                    SettingsXml.Display(edit.Path).Equals(path, StringComparison.OrdinalIgnoreCase));
                if (current == null)
                    edits.Add(new SettingEdit { Xml = pool, Path = path, Value = minimum.ToString(CultureInfo.InvariantCulture) });
                else if (!int.TryParse(current.Value, NumberStyles.None, CultureInfo.InvariantCulture, out int configured) ||
                    configured < minimum)
                    current.Value = minimum.ToString(CultureInfo.InvariantCulture);
            }
            return edits;
        }

        // ---- the settings XMLs ----------------------------------------------------------------

        public static int Xml(Options opts)
        {
            string sub = opts.Arg(0, "xml command (list, dump, values, get, set)");
            switch (sub)
            {
                case "list":
                    foreach (var e in SettingsXml.Table)
                        Console.WriteLine($"  {e.Name,-24} <{e.Root}>");
                    return 0;
                case "dump":
                {
                    string game = Game.Locate(opts);
                    string exe = Path.Combine(game, "Engine", "CoCMainWin32.exe");
                    string outDir = opts.Get("out");
                    var names = opts.Flag("all") ? SettingsXml.Table.Select(e => e.Name).ToList() : new List<string> { opts.Arg(1, "xml name (dcotemod xml list) or --all") };
                    foreach (string n in names)
                    {
                        string text = SettingsXml.ReadFromExe(exe, n);
                        if (outDir == null) { Console.Write(text); continue; }
                        Directory.CreateDirectory(outDir);
                        string f = Path.Combine(outDir, SettingsXml.Normalize(n) + ".xml");
                        File.WriteAllText(f, text, SettingsXml.Encoding);
                        Console.WriteLine("wrote " + f);
                    }
                    return 0;
                }
                case "values":
                {
                    // path <TAB> value <TAB> comment; with --all every XML, its name first (the Studio's Settings screen)
                    bool all = opts.Flag("all");
                    var names = all ? SettingsXml.Table.Select(e => e.Name).ToList() : new List<string> { opts.Arg(1, "xml name or --all") };
                    foreach (string n in names)
                        foreach (var l in SettingsXml.Leaves(Current(opts, n)))
                            Console.WriteLine((all ? n + "\t" : "") + SettingsXml.Display(l.Path) + "\t" + Flat(l.Value.Trim()) + "\t" + Flat(l.Comment ?? ""));
                    return 0;
                }
                case "get":
                    Console.WriteLine(SettingsXml.Get(Current(opts, opts.Arg(1, "xml name")), opts.Arg(2, "path")) ?? throw new ToolException("no such setting"));
                    return 0;
                case "set":
                {
                    // stores a tweak in the work folder's settings.json (exported with 'pack export')
                    string xml = SettingsXml.Normalize(opts.Arg(1, "xml name"));
                    if (SettingsXml.Find(xml) == null) throw new ToolException("unknown settings XML " + xml);
                    string path = opts.Arg(2, "path"), value = opts.Arg(3, "value");
                    string original = SettingsXml.ReadFromExe(Path.Combine(Game.Locate(opts), "Engine", "CoCMainWin32.exe"), xml);
                    SettingsXml.Set(original, path, value); // throws if there is no such setting
                    var w = Workspace.From(opts, mustExist: false);
                    string file = Path.Combine(w.Root, SettingsEditsFile);
                    var all = File.Exists(file) ? MiniJson.Parse(File.ReadAllText(file, Encoding.UTF8)) as Dictionary<string, object> : null;
                    all ??= new Dictionary<string, object>();
                    if (!(all.TryGetValue(xml, out object o) && o is Dictionary<string, object> values))
                        all[xml] = values = new Dictionary<string, object>();
                    if (opts.Flag("reset") || SettingsXml.Get(original, path) == value) values.Remove(path);
                    else values[path] = value;
                    if (values.Count == 0) all.Remove(xml);
                    Directory.CreateDirectory(w.Root);
                    File.WriteAllText(file, MiniJson.Write(all), new UTF8Encoding(false));
                    Console.WriteLine($"{xml}: {path} = {value}");
                    return 0;
                }
                case "apply":
                    ApplySettings(Workspace.From(opts, mustExist: false).Root, Game.Locate(opts), Console.WriteLine);
                    return 0;
                default:
                    throw new ToolException($"unknown xml command '{sub}' (list, dump, values, get, set, apply)");
            }
        }

        /// <summary>The list of settings XMLs <see cref="ApplySettings"/> wrote in the mods folder.</summary>
        public const string SettingsListFile = ".dcotemod-settings.txt";
        private static readonly string BodyFadePath = Path.Combine("Settings", "DCoTEBodyFade.ini");

        private static string ReadBodyPolicy(string work)
        {
            string path = Path.Combine(work, "project.dcotemod");
            if (!File.Exists(path)) return null;
            bool project = false;
            foreach (string line in File.ReadLines(path))
            {
                string text = line.Trim();
                if (text.StartsWith("[", StringComparison.Ordinal))
                    project = text.Equals("[project]", StringComparison.Ordinal);
                if (!project || !text.StartsWith("bodies_keep=", StringComparison.Ordinal))
                    continue;
                if (int.TryParse(text.Substring("bodies_keep=".Length), NumberStyles.Integer, CultureInfo.InvariantCulture, out int keep) &&
                    (keep == -1 || keep == 0 || keep == 60 || keep == 300 || keep == 900))
                    return "[Bodies]\r\nKeepSeconds=" + keep.ToString(CultureInfo.InvariantCulture) + "\r\n";
                return null;
            }
            return null;
        }

        /// <summary>Writes the project's settings.json into mods\Settings\&lt;name&gt;.xml, which the game hook reads in
        /// place of the XMLs built into the exe, so Install and Run use them without a mod pack. The XMLs it wrote last
        /// time go first, so a value set back to the game's leaves no file.</summary>
        public static void ApplySettings(string work, string game, Action<string> log, string outputMods = null)
        {
            string mods = outputMods ?? Game.ModsDir(game);
            string list = Path.Combine(mods, SettingsListFile);
            var edits = ProjectSettings(new Workspace(work), game, includeSpawns: true);
            string exe = Path.Combine(game, "Engine", "CoCMainWin32.exe");
            var texts = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (var e in edits)
            {
                if (!texts.TryGetValue(e.Xml, out string cur))
                    cur = SettingsXml.ReadFromExe(exe, e.Xml);
                texts[e.Xml] = SettingsXml.Set(cur, e.Path, e.Value);
            }
            if (texts.TryGetValue("settings", out string settings) &&
                SettingsXml.Get(settings, LevelRun.StartLevel) is string start &&
                edits.Any(e => e.Xml == "settings" && SettingsXml.Display(e.Path).Equals(LevelRun.StartLevel, StringComparison.OrdinalIgnoreCase)))
            {
                string levelsPath = Path.Combine(mods, SettingsXml.OverlayPath("Levels"));
                string levelsXml = texts.TryGetValue("Levels", out string currentLevels) ? currentLevels :
                    File.Exists(levelsPath) && (!File.Exists(list) ||
                        !File.ReadAllLines(list).Any(rel => rel.Trim().Replace('\\', '/').Equals("Settings/Levels.xml", StringComparison.OrdinalIgnoreCase)))
                        ? SettingsXml.Encoding.GetString(File.ReadAllBytes(levelsPath)) : SettingsXml.ReadFromExe(exe, "Levels");
                LevelRun.ValidateStart(levelsXml, start);
                log($"Settings: New Game start level is {start}.");
            }
            var prepared = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (var kv in texts)
            {
                string rel = SettingsXml.OverlayPath(kv.Key);
                int capacity = SettingsXml.Encoding.GetByteCount(SettingsXml.ReadFromExe(exe, kv.Key));
                prepared[rel] = SettingsXml.Fit(kv.Key, kv.Value, capacity);
            }
            string policy = ReadBodyPolicy(work);
            if (policy != null)
                prepared[BodyFadePath] = policy;
            if (File.Exists(list))
            {
                foreach (string rel in File.ReadAllLines(list).Select(l => l.Trim().Replace('\\', '/')))
                {
                    string file = Path.GetFileName(rel);
                    bool ownedSetting = rel.Equals("Settings/DCoTEBodyFade.ini", StringComparison.OrdinalIgnoreCase) ||
                        (rel.Equals("Settings/" + file, StringComparison.OrdinalIgnoreCase) &&
                         file.EndsWith(".xml", StringComparison.OrdinalIgnoreCase) && SettingsXml.Find(file) != null);
                    if (ownedSetting &&
                        !prepared.ContainsKey(rel.Replace('/', Path.DirectorySeparatorChar)))
                        File.Delete(Path.Combine(mods, rel));
                }
                File.Delete(list);
            }
            if (prepared.Count == 0)
            {
                log("Settings: none changed, so the game uses its own.");
                return;
            }
            foreach (var entry in prepared)
            {
                string dest = Path.Combine(mods, entry.Key);
                Directory.CreateDirectory(Path.GetDirectoryName(dest));
                File.WriteAllBytes(dest, SettingsXml.Encoding.GetBytes(entry.Value));
            }
            var written = prepared.Keys.ToList();
            File.WriteAllLines(list, written);
            if (policy != null)
                log("Bodies After Death: native policy written (requires the updated GOG game hook).");
            log($"Settings: {edits.Count} changed value(s) written to {string.Join(", ", written.Select(r => "mods\\" + r))}.");
            if (!Game.HasModsHook(game))
                log("  No game hook reads the mods folder here: install the DCoTE Launcher (or DCoTEHook) for the game to use them.");
        }

        private static string Flat(string s) => s.Replace("\t", " ").Replace("\r", " ").Replace("\n", " ");

        /// <summary>An XML from the exe, with the work folder's tweaks applied unless --original.</summary>
        private static string Current(Options opts, string name)
        {
            string game = Game.Locate(opts);
            string text = SettingsXml.ReadFromExe(Path.Combine(game, "Engine", "CoCMainWin32.exe"), name);
            if (opts.Flag("original"))
                return text;
            string file = Path.Combine(Workspace.From(opts, mustExist: false).Root, SettingsEditsFile);
            if (File.Exists(file))
                foreach (var e in ReadSettingsEdits(file).Where(e => e.Xml == SettingsXml.Normalize(name)))
                    text = SettingsXml.Set(text, e.Path, e.Value);
            return text;
        }
    }
}
