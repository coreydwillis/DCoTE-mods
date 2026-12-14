// DCoTE-mods - playing on macOS and Linux, with DCoTE Recomp.
//
// DCoTE Recomp is the native version of the game's program. It comes with the DCoTE Launcher for macOS and Linux, and
// reads the mods folder by itself. This finds it in the installed launcher and starts it as the launcher does.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class Recomp
    {
        private const string Program = "DCoTERecomp";
        private const string LauncherId = "io.github.coreydwillis.DCoTELauncher";
        private const string InLinuxLauncher = "share/dcote-launcher/helpers/DCoTE_Recomp/bin/" + Program;
        private const string InMacLauncher = "Contents/Helpers/DCoTE Recomp.app/Contents/MacOS/" + Program;
        private const string Download = "https://github.com/coreydwillis/DCotE-Launcher/releases";

        private static string Home => Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);

        /// <summary>The command that runs DCoTE Recomp, and the folder it keeps its log in.</summary>
        internal sealed class Found
        {
            public List<string> Command;
            public string Data;
        }

        /// <summary>From --recomp or DCOTE_RECOMP, else from the installed launcher. Null when there is none.</summary>
        public static Found Find(string given)
        {
            given ??= Environment.GetEnvironmentVariable("DCOTE_RECOMP");
            if (!string.IsNullOrEmpty(given))
            {
                // also the launcher or DCoTE Recomp itself, as an app
                string file = new[] { given, Path.Combine(given, InMacLauncher), Path.Combine(given, "Contents/MacOS", Program) }.FirstOrDefault(File.Exists);
                return file == null ? throw new ToolException($"DCoTE Recomp isn't in '{given}'.") : Native(file);
            }
            foreach (string file in Candidates())
                if (File.Exists(file))
                    return Native(file);
            if (!OperatingSystem.IsLinux())
                return null;
            foreach (string root in new[] { "/var/lib/flatpak", Path.Combine(Home, ".local/share/flatpak") })
                if (File.Exists(Path.Combine(root, "app", LauncherId, "current/active/files", InLinuxLauncher)))
                    return new Found
                    {
                        Command = new List<string> { "flatpak", "run", "--command=/app/" + InLinuxLauncher, LauncherId },
                        Data = Path.Combine(Home, ".var/app", LauncherId, "data/dcote-recomp"),
                    };
            return null;
        }

        private static IEnumerable<string> Candidates()
        {
            if (OperatingSystem.IsMacOS())
            {
                // whatever the player named it: the launcher is "Dark Corners of the Earth Launcher.app"
                foreach (string apps in new[] { "/Applications", Path.Combine(Home, "Applications") })
                    if (Directory.Exists(apps))
                        foreach (string app in Directory.GetDirectories(apps, "*.app"))
                            yield return Path.Combine(app, InMacLauncher);
                foreach (string app in Spotlight(LauncherId))   // and in any other folder
                    yield return Path.Combine(app, InMacLauncher);
            }
            else
            {
                // Mod Studio's Flatpak has its own, as it can't start the launcher's
                yield return Path.Combine(AppContext.BaseDirectory, "DCoTE_Recomp/bin", Program);
                foreach (string prefix in new[] { Path.Combine(Home, ".local"), "/usr/local", "/usr" })
                    yield return Path.Combine(prefix, InLinuxLauncher);
            }
        }

        /// <summary>The folders of an app, from its bundle identifier, as macOS' search knows them.</summary>
        private static string[] Spotlight(string id)
        {
            try
            {
                var start = new ProcessStartInfo("/usr/bin/mdfind") { UseShellExecute = false, RedirectStandardOutput = true };
                start.ArgumentList.Add($"kMDItemCFBundleIdentifier == '{id}'");
                using var p = Process.Start(start);
                string found = p.StandardOutput.ReadToEnd();
                p.WaitForExit();
                return found.Split('\n', StringSplitOptions.RemoveEmptyEntries);
            }
            catch (System.ComponentModel.Win32Exception) { return Array.Empty<string>(); }
        }

        private static Found Native(string file)
        {
            string data;
            if (OperatingSystem.IsMacOS())
                data = Path.Combine(Home, "Library/Application Support/DCoTE Recomp");
            else
            {
                string xdg = Environment.GetEnvironmentVariable("XDG_DATA_HOME") ?? "";
                data = Path.Combine(xdg.StartsWith('/') ? xdg : Path.Combine(Home, ".local/share"), "dcote-recomp");
            }
            return new Found { Command = new List<string> { Path.GetFullPath(file) }, Data = data };
        }

        /// <summary>Whether the game runs, also when the launcher started it.</summary>
        public static bool IsRunning() => Process.GetProcessesByName(Program).Length != 0;

        public static Found Need(Options opts) => Find(opts.Get("recomp")) ?? throw new ToolException(
            "Playing needs DCoTE Recomp, which comes with the DCoTE Launcher. Install the launcher from " + Download +
            ", or pass --recomp \"<the DCoTERecomp program>\".");

        /// <summary>Makes the game's code for this computer from the player's copy. Quick when that's already done.</summary>
        public static void Prepare(Found recomp, string game)
        {
            Progress.Step("Preparing the game");
            string error = null, last = null;
            var start = StartInfo(recomp, "--prepare", game);
            start.RedirectStandardOutput = true;
            using var p = Begin(start);
            for (string line; (line = p.StandardOutput.ReadLine()) != null;)
            {
                last = line;
                if (line.StartsWith("error ")) error = line.Substring(6);
                else if (line.StartsWith("progress ") && double.TryParse(line.AsSpan(9), System.Globalization.NumberStyles.Float,
                             System.Globalization.CultureInfo.InvariantCulture, out double part))
                    Progress.Report((long)(part * 1000), 1000, "Preparing the game");
            }
            p.WaitForExit();
            if (p.ExitCode != 0)
                throw new ToolException("The game couldn't be prepared: " + (error ?? last ?? "exit " + p.ExitCode));
        }

        /// <summary>Starts the game. Returns once it has run for a few seconds, or, with wait, when it has ended.</summary>
        public static int Start(Found recomp, string game, bool wait)
        {
            string log = Path.Combine(recomp.Data, "game.log");
            if (File.Exists(log))
                File.Move(log, log + ".prev", true);   // so a reason is never read from an earlier run
            // The shell sends the game's output away: else it would hold Mod Studio's pipe until the game ends.
            var command = StartInfo(recomp, "CoCMainWin32.exe", game);
            var start = new ProcessStartInfo("/bin/sh") { UseShellExecute = false };
            foreach (string a in new[] { "-c", "exec \"$@\" </dev/null >/dev/null 2>&1", "sh", command.FileName }.Concat(command.ArgumentList))
                start.ArgumentList.Add(a);
            using var p = Begin(start);
            if (!wait && !p.WaitForExit(4000))
            {
                Console.WriteLine("Started the game with DCoTE Recomp. Its log: " + log);
                return 0;
            }
            if (wait)
            {
                Console.WriteLine("Game process ID: " + p.Id);
                p.WaitForExit();
            }
            string reason = Failure(log, p.ExitCode);
            if (reason == null)
                return 0;
            Console.Error.WriteLine("The game stopped: " + reason);
            Console.Error.WriteLine("Its log: " + log);
            return 1;
        }

        /// <summary>Why the game ended, from its log, or null when the player quit. As in the launcher.</summary>
        internal static string Failure(string log, int status)
        {
            string text = "";
            try { text = File.ReadAllText(log); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            string Last(string pattern) => Regex.Matches(text, pattern, RegexOptions.Multiline).LastOrDefault()?.Groups[1].Value.Trim();
            string said = Last("^(?:\\[rt\\] fatal|\\[user32\\] MessageBox \"[^\"\\n]*\"): (.+)");
            bool quit = Regex.IsMatch(text, @"^\[(?:crt\] _?exit\(|k32\] (?:TerminateProcess|ExitProcess)|rt\] guest entry point returned)", RegexOptions.Multiline);
            bool drew = Regex.IsMatch(text, @"^\[d3d9\] \d+x\d+, ", RegexOptions.Multiline);
            bool killed = status > 128;   // ended by a signal, which is also how Stop closes it
            if (!killed && (quit || status == 0) && (drew || said == null))
                return null;
            return said ?? Last(@"^\[rt\] (signal .+)") ?? (status == 137 || status == 143 ? null : "exit " + status);
        }

        private static ProcessStartInfo StartInfo(Found recomp, params string[] arguments)
        {
            var start = new ProcessStartInfo(recomp.Command[0]) { UseShellExecute = false };
            foreach (string a in recomp.Command.Skip(1).Concat(arguments))
                start.ArgumentList.Add(a);
            return start;
        }

        private static Process Begin(ProcessStartInfo start)
        {
            try { return Process.Start(start); }
            catch (System.ComponentModel.Win32Exception e) { throw new ToolException($"Could not start {start.FileName}: {e.Message}"); }
        }
    }
}
