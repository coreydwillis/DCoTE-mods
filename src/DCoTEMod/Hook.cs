// DCoTE-mods - the game hook: the Complete Launcher's CoCHD.asi, loaded by the ASI loader (Engine\dinput8.dll), is
// what makes the game read <game>\mods. The tools carry a copy (hook\ next to dcotemod.exe, put there by build.ps1);
// dcotemod hook says how the game's compares, and installs or updates it. dcotemod run updates an older one first,
// so a fix to the hook reaches the game with the next Run.
using System;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace DCoTEMods
{
    internal static class Hook
    {
        private const string Asi = @"Engine\scripts\CoCHD.asi", Loader = @"Engine\dinput8.dll";

        private static string Bundled(string name) => Path.Combine(AppContext.BaseDirectory, "hook", name);

        private static Version VersionOf(string file)
        {
            var v = FileVersionInfo.GetVersionInfo(file);
            return new Version(v.FileMajorPart, v.FileMinorPart, v.FileBuildPart, Math.Max(0, v.FilePrivatePart));
        }

        private static string Short(Version v) => v.ToString(3);

        public enum State { NoBundled, Missing, Older, Current, Newer, OtherBuild }

        /// <summary>How the game's hook compares with the bundled one. A hook of the same version but other bytes is
        /// another build of that version (the bundled one is whatever the launcher repository last built): it is kept,
        /// and only hook --install replaces it.</summary>
        public static (State State, string Text) Check(string game)
        {
            string mine = Bundled("CoCHD.asi"), theirs = Path.Combine(game, Asi);
            if (!File.Exists(mine))
                return (State.NoBundled, "This dcotemod has no game hook with it (hook\\CoCHD.asi): it can't install or update the game's.");
            if (!File.Exists(theirs))
                return (State.Missing, $"The game has no CoCHD.asi: it reads the mods folder only through another hook (DCoTEHook), if any. " +
                                       $"dcotemod hook --install puts in version {Short(VersionOf(mine))}.");
            Version a = VersionOf(theirs), b = VersionOf(mine);
            // The launcher restarted its numbers below 1.0 at 0.3.8, so a 1.x hook predates every 0.x one.
            if (a.Major >= 1 && b.Major == 0)
                return (State.Older, $"The game's hook {Short(a)} is from before the launcher's version numbers restarted, so it is older than this dcotemod's {Short(b)}.");
            if (a > b) return (State.Newer, $"The game's hook {Short(a)} is newer than this dcotemod's {Short(b)}: kept.");
            if (a < b)
                return (State.Older, $"The game's hook {Short(a)} is older than this dcotemod's {Short(b)}.");
            if (!File.ReadAllBytes(theirs).AsSpan().SequenceEqual(File.ReadAllBytes(mine)))
                return (State.OtherBuild, $"The game's hook is version {Short(a)}, another build of the same version as this dcotemod's: kept. " +
                                          "dcotemod hook --install replaces it.");
            return (State.Current, $"The game's hook is current ({Short(a)}).");
        }

        /// <summary>Installs the bundled hook when the game's is older, or missing when missing is true (and the ASI
        /// loader when the game has none). explicit (hook --install): another build of the same version too. The old
        /// one is kept as CoCHD.asi.bak. Returns what was done, or null.</summary>
        public static string Update(string game, bool missing, bool explicitly = false)
        {
            var (state, _) = Check(game);
            if (state != State.Older && !(missing && state == State.Missing) && !(explicitly && state == State.OtherBuild)) return null;
            string theirs = Path.Combine(game, Asi), loader = Path.Combine(game, Loader);
            string was = File.Exists(theirs) ? Short(VersionOf(theirs)) : null;
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(theirs));
                if (File.Exists(theirs)) File.Copy(theirs, theirs + ".bak", true);
                File.Copy(Bundled("CoCHD.asi"), theirs, true);
                bool addedLoader = false;
                if (!File.Exists(loader) && File.Exists(Bundled("dinput8.dll")))
                {
                    File.Copy(Bundled("dinput8.dll"), loader);
                    addedLoader = true;
                }
                string now = Short(VersionOf(theirs));
                return (was == null ? $"Installed the game hook {now}" : $"Updated the game hook {was} to {now} (the old one is CoCHD.asi.bak)")
                       + (addedLoader ? ", with the ASI loader that loads it (Engine\\dinput8.dll)" : "") + ".";
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException)
            {
                throw new ToolException($"Could not write the game hook into {Path.GetDirectoryName(theirs)}: {e.Message} " +
                                        "Close the game, or check that the game folder can be written.");
            }
        }

        /// <summary>dcotemod hook [--install]: the game hook's state; --install updates an older one or puts one in.</summary>
        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            if (opts.Flag("install"))
            {
                string done = Update(game, true, true);
                Console.WriteLine(done ?? Check(game).Text);
                return 0;
            }
            var (state, text) = Check(game);
            Console.WriteLine(text);
            if (opts.Flag("json"))
                Console.WriteLine("{\"state\":\"" + state.ToString().ToLowerInvariant() + "\"}");
            return 0;
        }
    }
}
