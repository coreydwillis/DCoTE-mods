// DCoTE-mods - the game's state for one project: what dcotemod changed in the game folder, kept apart per project.
//
//   dcotemod state                                what is changed in the game now, and which project it belongs to
//   dcotemod state unknown                        game files in the mods folder that no project or mod pack owns
//   dcotemod state reset                          the game as it shipped: installed scripts, replaced sounds and
//                                                 textures, edited text, moved props and collision all undone
//   dcotemod state save <dir>                     a copy of those changes in <dir> (a project's game-state folder)
//   dcotemod state load <dir>                     reset, then the changes saved in <dir> put back
//   dcotemod state switch <dir> [--from <dir>] [--fresh]
//                                                 the game's changes go back to the project they belong to (saved
//                                                 in its folder), the game is reset, and <dir>'s changes are put
//                                                 in; <dir> then owns the game's state
//
// Each project's changes live in the game folder while it is open (the mods folder, and Pc Sound for sounds), so a
// second project would otherwise start with the first one's. Only files dcotemod knows it wrote are touched: the
// bundles listed by install, the files of replaced textures, the level files that moves, collision and text edits
// write, dcotemod's own lists, and sounds with a backup. Other things in the mods folder (mod packs the launcher put
// there, which list their files in .modpacks.txt, Vortex installs, DCoTEHook) are left alone. Saved state holds the
// project's own edited copies of game files and stays on this computer, in the project folder.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json.Nodes;

namespace DCoTEMods
{
    internal static class GameState
    {
        /// <summary>Which project's state is in the game now: the path of its game-state folder.</summary>
        private const string OwnerFile = ".dcotemod-project.txt";
        /// <summary>Changes found in the game with no project to give them to (switch --fresh): kept here.</summary>
        private const string Unowned = ".dcotemod-unowned-state";

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "show";
            switch (sub)
            {
                case "show":
                {
                    var files = OwnedModsFiles(game);
                    var sounds = Sounds.Replaced(game).ToList();
                    Console.WriteLine($"Belongs to: {Owner(game) ?? "(no project recorded)"}");
                    Console.WriteLine($"{files.Count} file(s) in the mods folder, {sounds.Count} replaced sound(s).");
                    foreach (string f in files) Console.WriteLine("  mods\\" + f);
                    foreach (string s in sounds) Console.WriteLine("  Pc Sound\\" + s);
                    return 0;
                }
                case "reset":
                    Reset(game, Console.WriteLine);
                    SetOwner(game, null);
                    return 0;
                case "save":
                    Save(game, Path.GetFullPath(opts.Arg(1, "folder to save into")), Console.WriteLine);
                    return 0;
                case "load":
                {
                    string dir = Path.GetFullPath(opts.Arg(1, "saved folder"));
                    Reset(game, Console.WriteLine);
                    Load(game, dir, Console.WriteLine);
                    SetOwner(game, dir);
                    return 0;
                }
                case "unknown":
                    foreach (string f in Unknown(game)) Console.WriteLine(f);
                    return 0;
                case "invalidate":
                    Invalidate(game, Workspace.From(opts, mustExist: false), opts.Get("levels"), opts.Flag("scripts"));
                    return 0;
                case "switch":
                    Switch(game, Path.GetFullPath(opts.Arg(1, "the project's game-state folder")), opts.Get("from"), opts.Flag("fresh"), Console.WriteLine);
                    return 0;
                default:
                    throw new ToolException($"unknown state command '{sub}' (show, reset, save, load, switch)");
            }
        }

        /// <summary>Discard stale generated output after a source reset, including output kept by Restore Originals.</summary>
        private static void Invalidate(string game, Workspace work, string levels, bool scripts)
        {
            string snapshot = Path.Combine(work.Root, "game-state");
            string owner = Owner(game);
            bool ownsLiveState = owner == null || Same(owner, snapshot);
            string savedMods = Path.Combine(snapshot, "mods");
            string liveMods = Game.ModsDir(game);

            string Family(string name) => System.Text.RegularExpressions.Regex.Replace(name, @"_pt\d+$", "",
                System.Text.RegularExpressions.RegexOptions.IgnoreCase);
            string[] families = (levels ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries)
                .Select(s => Family(s.Trim())).Where(s => s.Length > 0).ToArray();
            bool Matches(string name) => scripts && (levels == null || families.Any(f =>
                name.Equals(f, StringComparison.OrdinalIgnoreCase) || name.StartsWith(f + "_", StringComparison.OrdinalIgnoreCase)));

            static void ClearList(string mods, Func<string, bool> matches)
            {
                string manifest = Path.Combine(mods, ".dcotemod-installed.txt");
                if (!File.Exists(manifest)) return;
                var keep = new List<string>();
                foreach (string raw in File.ReadAllLines(manifest))
                {
                    string rel = raw.Trim().Replace('\\', '/');
                    string stem = Path.GetFileNameWithoutExtension(rel);
                    if (Packs.ModPack.SafeRelative(rel) && rel.Equals("Scripts/" + stem + ".bat", StringComparison.OrdinalIgnoreCase) && matches(stem))
                        File.Delete(Path.Combine(mods, rel));
                    else
                        keep.Add(raw);
                }
                if (keep.Count == 0) File.Delete(manifest);
                else File.WriteAllLines(manifest, keep);
            }

            if (scripts)
            {
                ClearList(savedMods, Matches);
                if (Directory.Exists(work.Bat))
                    foreach (string bat in Directory.GetFiles(work.Bat, "*.bat").Where(f => Matches(Path.GetFileNameWithoutExtension(f))))
                        File.Delete(bat);
                string stock = Game.ScriptsDir(game);
                string backup = Path.Combine(stock, Game.BackupFolder);
                if (ownsLiveState)
                    ClearList(liveMods, Matches);
                if (ownsLiveState && Directory.Exists(backup))
                    foreach (string bat in Game.Bundles(backup).Where(f => Matches(Path.GetFileNameWithoutExtension(f))))
                        File.Copy(bat, Path.Combine(stock, Path.GetFileName(bat)), true);
            }

            if (File.Exists(Path.Combine(savedMods, ModCommands.SettingsListFile)))
                ModCommands.ApplySettings(work.Root, game, Console.WriteLine, savedMods);
            if (ownsLiveState && File.Exists(Path.Combine(liveMods, ModCommands.SettingsListFile)))
                ModCommands.ApplySettings(work.Root, game, Console.WriteLine, liveMods);

            if (ownsLiveState)
                Console.WriteLine("Cleared stale reset outputs. Rebuild to apply remaining script edits.");
            else
                Console.WriteLine($"Cleared this project's stale outputs in {work.Root}. The game currently holds changes from {owner}. Reopen this project before rebuilding and applying changes.");
        }

        public static string Owner(string game)
        {
            string f = Path.Combine(Game.ModsDir(game), OwnerFile);
            if (!File.Exists(f)) return null;
            string s = File.ReadAllText(f).Trim();
            return s.Length == 0 ? null : s;
        }

        private static void SetOwner(string game, string dir)
        {
            string f = Path.Combine(Game.ModsDir(game), OwnerFile);
            if (dir == null)
            {
                if (File.Exists(f)) File.Delete(f);
                return;
            }
            Directory.CreateDirectory(Game.ModsDir(game));
            File.WriteAllText(f, dir);
        }

        private static bool Same(string a, string b) =>
            a != null && b != null && string.Equals(Path.GetFullPath(a).TrimEnd('\\', '/'), Path.GetFullPath(b).TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase);

        /// <summary>Gives the game's state to the project with the game-state folder <paramref name="to"/>. The state
        /// now in the game goes to its owner (or <paramref name="from"/> when none is recorded). With no owner and no
        /// from, the changes are the opened project's own (projects made before this existed), unless
        /// <paramref name="fresh"/> (a new project), when they are kept aside in the mods folder.</summary>
        public static void Switch(string game, string to, string from, bool fresh, Action<string> log)
        {
            string owner = Owner(game) ?? from;
            if (Same(owner, to))
            {
                SetOwner(game, to);
                log("The game already holds this project's changes.");
                return;
            }
            bool any = OwnedModsFiles(game).Count > 0 || Sounds.Replaced(game).Any();
            if (owner == null && !fresh && !Directory.Exists(to))
            {
                // an older project, opened for the first time: what is in the game is its own
                SetOwner(game, to);
                log("The game's current changes now belong to this project.");
                return;
            }
            if (any)
            {
                string keep = owner != null && Directory.Exists(Path.GetDirectoryName(Path.GetFullPath(owner)))
                    ? owner : Path.Combine(Game.ModsDir(game), Unowned);
                Save(game, keep, log);
                log($"Kept the game's changes in {keep}.");
            }
            Reset(game, log);
            if (Directory.Exists(to))
                Load(game, to, log);
            SetOwner(game, to);
        }

        /// <summary>The game's own files back: nothing dcotemod changed for a project stays.</summary>
        public static void Reset(string game, Action<string> log)
        {
            string mods = Game.ModsDir(game);
            int n = 0;
            foreach (string rel in OwnedModsFiles(game))
            {
                string f = Path.Combine(mods, rel);
                if (File.Exists(f)) { File.Delete(f); n++; }
                Prune(mods, Path.GetDirectoryName(f));
            }
            foreach (string folder in new[] { ".dcotemod-textures", ".dcotemod-collision" })
                if (Directory.Exists(Path.Combine(mods, folder)))
                    Directory.Delete(Path.Combine(mods, folder), true);
            // scripts installed straight into Scripts\ (no hook): the backup back
            string scripts = Game.ScriptsDir(game), backup = Path.Combine(scripts, Game.BackupFolder);
            int bundles = 0;
            if (Directory.Exists(backup))
                foreach (string bat in Game.Bundles(backup))
                {
                    string live = Path.Combine(scripts, Path.GetFileName(bat));
                    if (!File.Exists(live) || !File.ReadAllBytes(live).AsSpan().SequenceEqual(File.ReadAllBytes(bat)))
                    {
                        File.Copy(bat, live, true);
                        bundles++;
                    }
                }
            // sounds: each backup over the replacement
            string sounds = Sounds.SoundDir(game), soundBackup = Path.Combine(sounds, Sounds.BackupFolder);
            int s = 0;
            foreach (string rel in Sounds.Replaced(game).ToList())
            {
                File.Copy(Path.Combine(soundBackup, rel), Path.Combine(sounds, rel), true);
                File.Delete(Path.Combine(soundBackup, rel));
                Prune(soundBackup, Path.GetDirectoryName(Path.Combine(soundBackup, rel)));
                s++;
            }
            if (Directory.Exists(soundBackup) && !Directory.EnumerateFileSystemEntries(soundBackup).Any())
                Directory.Delete(soundBackup);
            log($"Reset the game: {n} file(s) removed from the mods folder, {s} sound(s) and {bundles} script bundle(s) restored.");
        }

        public static void Save(string game, string dir, Action<string> log)
        {
            string mods = Game.ModsDir(game);
            string modsOut = Path.Combine(dir, "mods"), soundsOut = Path.Combine(dir, "sounds");
            foreach (string d in new[] { modsOut, soundsOut })
                if (Directory.Exists(d)) Directory.Delete(d, true);
            Directory.CreateDirectory(dir);
            var files = OwnedModsFiles(game);
            foreach (string folder in new[] { ".dcotemod-textures", ".dcotemod-collision" })
                if (Directory.Exists(Path.Combine(mods, folder)))
                    files.AddRange(Directory.GetFiles(Path.Combine(mods, folder), "*", SearchOption.AllDirectories).Select(f => Path.GetRelativePath(mods, f)));
            foreach (string rel in files.Distinct(StringComparer.OrdinalIgnoreCase))
                Copy(Path.Combine(mods, rel), Path.Combine(modsOut, rel));
            var sounds = Sounds.Replaced(game).ToList();
            foreach (string rel in sounds)
                Copy(Path.Combine(Sounds.SoundDir(game), rel), Path.Combine(soundsOut, rel));
            File.WriteAllText(Path.Combine(dir, "README.txt"),
                "The game files this project changed, kept while another project is open (dcotemod state).\r\n" +
                "They are your edited copies of the game's files: keep them on this computer, don't share them.\r\n");
            log($"Saved {files.Count} file(s) and {sounds.Count} sound(s) of this project's changes.");
        }

        public static void Load(string game, string dir, Action<string> log)
        {
            string mods = Game.ModsDir(game);
            string modsIn = Path.Combine(dir, "mods"), soundsIn = Path.Combine(dir, "sounds");
            int n = 0, s = 0, kept = 0;
            // a file changed in the game after these were kept (a sound replaced again after Restore Originals) is
            // newer than the kept copy: it stays, so loading never brings an older change back over a newer one
            string readme = Path.Combine(dir, "README.txt");
            DateTime savedAt = File.Exists(readme) ? File.GetLastWriteTimeUtc(readme) : DateTime.MaxValue;
            bool Newer(string live) => File.Exists(live) && File.GetLastWriteTimeUtc(live) > savedAt.AddSeconds(2);
            if (Directory.Exists(modsIn))
                foreach (string f in Directory.GetFiles(modsIn, "*", SearchOption.AllDirectories))
                {
                    string target = Path.Combine(mods, Path.GetRelativePath(modsIn, f));
                    if (Newer(target) && !Path.GetFileName(target).StartsWith(".dcotemod", StringComparison.OrdinalIgnoreCase)) { kept++; continue; }
                    Copy(f, target);
                    n++;
                }
            if (Directory.Exists(soundsIn))
                foreach (string f in Directory.GetFiles(soundsIn, "*", SearchOption.AllDirectories))
                {
                    string rel = Path.GetRelativePath(soundsIn, f);
                    string target = Path.Combine(Sounds.SoundDir(game), rel);
                    string backup = Path.Combine(Sounds.SoundDir(game), Sounds.BackupFolder, rel);
                    if (!File.Exists(target)) continue;   // not a sound of this game
                    if (File.Exists(backup) && Newer(target)) { kept++; continue; }   // replaced again since: the newer stays
                    if (!File.Exists(backup)) Copy(target, backup);
                    File.Copy(f, target, true);
                    s++;
                }
            log($"Put back {n} file(s) and {s} sound(s) of this project's changes." + (kept > 0 ? $" {kept} changed again since were kept as they are." : ""));
        }

        /// <summary>The files in the mods folder that dcotemod wrote for the player's edits (relative paths).</summary>
        public static List<string> OwnedModsFiles(string game)
        {
            string mods = Game.ModsDir(game);
            var owned = new List<string>();
            if (!Directory.Exists(mods)) return owned;
            var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            void Add(string rel)
            {
                rel = rel.Trim().Replace('/', '\\');
                if (rel.Length > 0 && Packs.ModPack.SafeRelative(rel) && File.Exists(Path.Combine(mods, rel)) && seen.Add(rel)) owned.Add(rel);
            }
            // packs' files: never ours, unless install wrote them after (the installed list says so)
            string manifest = Path.Combine(mods, ".modpacks.txt");
            var packs = new HashSet<string>(File.Exists(manifest) ? File.ReadAllLines(manifest).Select(l => l.Trim().Replace('/', '\\')) : Array.Empty<string>(),
                StringComparer.OrdinalIgnoreCase);
            void AddOwn(string rel) { if (!packs.Contains(rel.Replace('/', '\\'))) Add(rel); }

            string installed = Game.InstalledList(game);
            if (File.Exists(installed))
            {
                foreach (string l in File.ReadAllLines(installed)) Add(l);
                Add(Path.GetFileName(installed));
            }
            string settings = Path.Combine(mods, ModCommands.SettingsListFile);   // the Settings screen's XMLs
            if (File.Exists(settings))
            {
                foreach (string l in File.ReadAllLines(settings)) Add(l);
                Add(ModCommands.SettingsListFile);
            }
            string textures = Path.Combine(mods, ".dcotemod-textures.txt");
            if (File.Exists(textures))
            {
                foreach (string l in File.ReadAllLines(textures).Where(l => l.Contains('|')))
                    AddOwn(l.Split('|')[0]);
                Add(".dcotemod-textures.txt");
            }
            // the level files moves write: the level's .xbd and .pc.xbd, and its geometry
            var levels = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            string moves = Path.Combine(mods, ".dcotemod-moves.json");
            if (File.Exists(moves))
            {
                try { if (JsonNode.Parse(File.ReadAllText(moves)) is JsonObject o) foreach (var kv in o) levels.Add(kv.Key); }
                catch (System.Text.Json.JsonException) { }
                Add(".dcotemod-moves.json");
            }
            string uses = Path.Combine(mods, UseAdds.ListFile);   // added use points: written into the level's .xbd copy
            if (File.Exists(uses))
            {
                try { if (JsonNode.Parse(File.ReadAllText(uses)) is JsonObject o) foreach (var kv in o) levels.Add(kv.Key); }
                catch (System.Text.Json.JsonException) { }
                Add(UseAdds.ListFile);
            }
            string collision = Path.Combine(mods, ".dcotemod-collision");
            if (Directory.Exists(collision))
                foreach (string f in Directory.GetFiles(collision))
                    levels.Add(Path.GetFileNameWithoutExtension(f));
            string xbox = Path.Combine(mods, "Resources", "Xbox");
            bool text = File.Exists(Path.Combine(mods, ".dcotemod-text.json"));
            if (text) Add(".dcotemod-text.json");
            if (File.Exists(Path.Combine(mods, Shaders.ListFile)))   // changed or replaced shaders
            {
                Add(Shaders.ListFile);
                foreach (string f in Shaders.OwnedFiles(game)) AddOwn(f);
            }
            if (File.Exists(Path.Combine(mods, Tables.ListFile)))   // changed tuning tables: common.xbd's copy and loose copies
            {
                Add(Tables.ListFile);
                AddOwn(Path.Combine("Resources", "Xbox", "common.xbd"));
                foreach (string f in Tables.LooseFiles(game)) AddOwn(f);
            }
            if (Directory.Exists(xbox))
                foreach (string f in Directory.GetFiles(xbox))
                {
                    string name = Path.GetFileName(f);
                    string level = name.Split('.')[0];
                    bool xbd = name.EndsWith(".xbd", StringComparison.OrdinalIgnoreCase) && !name.EndsWith(".pc.xbd", StringComparison.OrdinalIgnoreCase);
                    if ((xbd && (text || levels.Contains(level))) || (!xbd && levels.Contains(level)))
                        AddOwn(Path.GetRelativePath(mods, f));
                }
            string backgrounds = Path.Combine(mods, "Backgrounds");
            if (Directory.Exists(backgrounds))
                foreach (string d in Directory.GetDirectories(backgrounds).Where(d => levels.Contains(Path.GetFileName(d))))
                    foreach (string f in Directory.GetFiles(d, "*", SearchOption.AllDirectories))
                        AddOwn(Path.GetRelativePath(mods, f));
            return owned;
        }

        private static readonly string[] GameData = { ".xbd", ".naf", ".dds", ".tga", ".bmp", ".bat", ".ogg", ".xml", ".hfs", ".png", ".jpg" };

        /// <summary>Game files in the mods folder that no list knows: not a project's (OwnedModsFiles), not a mod
        /// pack's (.modpacks.txt, ModPacks\) and not dcotemod's own lists and folders (names starting with a dot).
        /// Left by an older version, another tool or by hand: nothing resets them, and the game reads them.</summary>
        public static List<string> Unknown(string game)
        {
            string mods = Game.ModsDir(game);
            var r = new List<string>();
            if (!Directory.Exists(mods)) return r;
            var known = new HashSet<string>(OwnedModsFiles(game), StringComparer.OrdinalIgnoreCase);
            string manifest = Path.Combine(mods, ".modpacks.txt");
            if (File.Exists(manifest))
                foreach (string l in File.ReadAllLines(manifest)) known.Add(l.Trim().Replace('/', '\\'));
            foreach (string f in Directory.GetFiles(mods, "*", SearchOption.AllDirectories))
            {
                string rel = Path.GetRelativePath(mods, f);
                if (rel.Split('\\').Any(part => part.StartsWith("."))) continue;
                if (rel.StartsWith("ModPacks\\", StringComparison.OrdinalIgnoreCase)) continue;
                if (!GameData.Any(e => rel.EndsWith(e, StringComparison.OrdinalIgnoreCase))) continue;
                if (!known.Contains(rel)) r.Add(rel);
            }
            return r;
        }

        private static void Copy(string from, string to)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(to));
            File.Copy(from, to, true);
        }

        /// <summary>Removes empty folders from <paramref name="dir"/> up to (not including) <paramref name="root"/>.</summary>
        private static void Prune(string root, string dir)
        {
            root = Path.GetFullPath(root).TrimEnd('\\');
            for (string d = Path.GetFullPath(dir); d.Length > root.Length && d.StartsWith(root, StringComparison.OrdinalIgnoreCase); d = Path.GetDirectoryName(d))
            {
                if (!Directory.Exists(d) || Directory.EnumerateFileSystemEntries(d).Any()) break;
                Directory.Delete(d);
            }
        }
    }
}
