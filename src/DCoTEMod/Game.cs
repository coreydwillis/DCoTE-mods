// DCoTE-mods - finding the game folder and its script bundles.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Microsoft.Win32;

namespace DCoTEMods
{
    internal static class Game
    {
        /// <summary>Folder (inside Scripts) where install keeps the untouched original .bat files.</summary>
        public const string BackupFolder = "_dcotemod_original";

        public static bool IsGameDir(string dir) =>
            dir != null && File.Exists(Path.Combine(dir, "Scripts", "01_house.bat")) &&
            Directory.Exists(Path.Combine(dir, "Engine"));

        public static string Locate(Options opts)
        {
            string given = opts.Get("game");
            if (given != null)
            {
                if (!IsGameDir(given))
                    throw new ToolException($"'{given}' is not the game folder (expected Scripts\\01_house.bat and Engine\\ in it).");
                return Path.GetFullPath(given);
            }
            foreach (string dir in Candidates())
                if (IsGameDir(dir))
                    return Path.GetFullPath(dir);
            throw new ToolException("Game folder not found. Pass --game \"<folder with Engine and Scripts>\".");
        }

        private static IEnumerable<string> Candidates()
        {
            // GOG (Galaxy and the offline installer register the same key)
            yield return Reg(@"SOFTWARE\WOW6432Node\GOG.com\Games\1189711155", "path");
            yield return Reg(@"SOFTWARE\GOG.com\Games\1189711155", "path");
            // Steam (app 22340): the default library, then the libraries listed in libraryfolders.vdf
            string steam = Reg(@"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath") ?? Reg(@"SOFTWARE\Valve\Steam", "InstallPath");
            if (steam != null)
            {
                foreach (string lib in SteamLibraries(steam))
                    yield return Path.Combine(lib, "steamapps", "common", "Call of Cthulhu");
            }
            if (!OperatingSystem.IsWindows())
            {
                foreach (string dir in UnixCandidates())
                    yield return dir;
                yield break;
            }
            // retail (Bethesda installer) and common defaults
            string pf86 = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86);
            yield return Path.Combine(pf86, "Bethesda Softworks", "Call Of Cthulhu DCoTE");
            yield return Path.Combine(pf86, "GOG Galaxy", "Games", "Call of Cthulhu - DCotE");
            yield return Path.Combine(pf86, "GOG Games", "Call of Cthulhu - DCotE");
        }

        /// <summary>macOS and Linux: the folder the DCoTE Launcher takes the game out of GOG's installer into, then Heroic,
        /// Lutris, Bottles, Wine and CrossOver, other drives, and Steam's libraries last: DCoTE Recomp can't run the
        /// Steam copy, whose program is encrypted. Anywhere else, pass --game.</summary>
        private static IEnumerable<string> UnixCandidates()
        {
            string home = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
            foreach (string games in new[] { Path.Combine(home, "Games"), Path.Combine(home, "Games", "Heroic") })
                foreach (string dir in Folders(games))
                    yield return dir;
            var steams = new[]
            {
                Path.Combine(home, ".steam", "steam"),
                Path.Combine(home, ".local", "share", "Steam"),
                Path.Combine(home, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam"),
                Path.Combine(home, "Library", "Application Support", "Steam"),
            };
            var driveCs = new List<string> { Path.Combine(home, ".wine", "drive_c") };
            string bottles = Path.Combine(home, "Library", "Application Support", "CrossOver", "Bottles");
            if (System.IO.Directory.Exists(bottles))
                driveCs.AddRange(System.IO.Directory.GetDirectories(bottles).Select(b => Path.Combine(b, "drive_c")));
            foreach (string prefixes in new[]
                     {
                         Path.Combine(home, "Games"), Path.Combine(home, "Games", "Heroic", "Prefixes"),
                         Path.Combine(home, ".local", "share", "wineprefixes"), Path.Combine(home, ".local", "share", "bottles", "bottles"),
                         Path.Combine(home, ".var", "app", "com.usebottles.bottles", "data", "bottles", "bottles"),
                     })
                driveCs.AddRange(Folders(prefixes).Select(p => Path.Combine(p, "drive_c")));
            foreach (string mounts in new[] { "/run/media", "/media" })
                driveCs.AddRange(Folders(mounts).SelectMany(Folders));
            foreach (string mounts in new[] { "/mnt", "/var/mnt" })
                driveCs.AddRange(Folders(mounts));
            foreach (string c in driveCs)
            {
                yield return c;
                yield return Path.Combine(c, "Games", "DCoTE");
                yield return Path.Combine(c, "Games", "Call of Cthulhu - DCotE");
                yield return Path.Combine(c, "GOG Games", "Call of Cthulhu - DCotE");
                yield return Path.Combine(c, "Program Files (x86)", "GOG Galaxy", "Games", "Call of Cthulhu - DCotE");
                yield return Path.Combine(c, "Program Files (x86)", "Bethesda Softworks", "Call Of Cthulhu DCoTE");
            }
            foreach (string steam in steams.Where(System.IO.Directory.Exists))
                foreach (string lib in SteamLibraries(steam))
                    yield return Path.Combine(lib, "steamapps", "common", "Call of Cthulhu");
        }

        /// <summary>The folders in a folder, or none when it isn't there or can't be read.</summary>
        private static string[] Folders(string dir)
        {
            try { return System.IO.Directory.Exists(dir) ? System.IO.Directory.GetDirectories(dir) : Array.Empty<string>(); }
            catch (IOException) { return Array.Empty<string>(); }
            catch (UnauthorizedAccessException) { return Array.Empty<string>(); }
        }

        private static IEnumerable<string> SteamLibraries(string steam)
        {
            yield return steam;
            string vdf = Path.Combine(steam, "steamapps", "libraryfolders.vdf");
            if (!File.Exists(vdf))
                yield break;
            foreach (string line in File.ReadLines(vdf))
            {
                string t = line.Trim();
                if (!t.StartsWith("\"path\"", StringComparison.OrdinalIgnoreCase))
                    continue;
                string[] parts = t.Split('"');
                if (parts.Length >= 4)
                    yield return parts[3].Replace(@"\\", @"\");
            }
        }

        private static string Reg(string key, string value)
        {
            if (!OperatingSystem.IsWindows())
                return null;
            try
            {
                using var k = Registry.LocalMachine.OpenSubKey(key);
                return k?.GetValue(value) as string;
            }
            catch
            {
                return null;
            }
        }

        public static string ScriptsDir(string game) => Path.Combine(game, "Scripts");

        /// <summary>The untouched bundles: the install backup if there is one, else the live ones.</summary>
        public static string OriginalScriptsDir(string game)
        {
            string backup = Path.Combine(ScriptsDir(game), BackupFolder);
            return Directory.Exists(backup) && Directory.GetFiles(backup, "*.bat").Length > 0 ? backup : ScriptsDir(game);
        }

        /// <summary>The mods folder the game reads through a hook, which Vortex installs into too.</summary>
        public static string ModsDir(string game) => ModsOverride ?? Path.Combine(game, "mods");

        /// <summary>Set while mod packs' levels are built (ScriptBuilder.BuildLevels): moves and text are read from
        /// and written to this folder instead of the mods folder, which keeps the player's own edits.</summary>
        public static string ModsOverride;

        /// <summary>The bundles "dcotemod install" put in the mods folder, listed so restore removes only those.</summary>
        public static string InstalledList(string game) => Path.Combine(ModsDir(game), ".dcotemod-installed.txt");

        /// <summary>Whether the game reads the mods folder: the DCoTE Launcher's CoCHD.asi, or sucklead's DCoTEHook.
        /// On macOS and Linux, DCoTE Recomp reads it without a hook, so the game's own files are never changed there.</summary>
        public static bool HasModsHook(string game) =>
            !OperatingSystem.IsWindows() ||
            File.Exists(Path.Combine(game, "Engine", "scripts", "CoCHD.asi")) ||
            File.Exists(Path.Combine(ModsDir(game), "Engine", "DCoTEHook.dll"));

        /// <summary>Whether the installed hook also redirects pictures the game loads through d3dx9 (the main menu's
        /// .tga files): DCoTE Launcher builds from PR #9 on. Null when the DCoTE Launcher is not installed.</summary>
        public static bool? HookLoadsPictures(string game)
        {
            if (!OperatingSystem.IsWindows()) return true;
            string asi = Path.Combine(game, "Engine", "scripts", "CoCHD.asi");
            if (!File.Exists(asi)) return null;
            byte[] d = File.ReadAllBytes(asi), want = System.Text.Encoding.ASCII.GetBytes("D3DXCreateTextureFromFileA");
            return d.AsSpan().IndexOf(want) >= 0;
        }

        public static string[] Bundles(string dir) =>
            Directory.GetFiles(dir, "*.bat").OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToArray();
    }
}
