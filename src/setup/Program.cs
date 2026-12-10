using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Windows.Forms;

namespace DCoTE.Studio.Setup
{
    static class Program
    {
        static readonly string LogFile = Path.Combine(Path.GetTempPath(), "DCoTEModStudio_Setup.log");
        const string TemporaryUninstallerPrefix = "DCoTEModStudio_Uninstall-";

        [STAThread]
        static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string exe = Application.ExecutablePath;
            bool uninstall = Has(args, "/uninstall") ||
                             string.Equals(Path.GetFileName(exe), Installer.Uninstaller, StringComparison.OrdinalIgnoreCase);
            bool silent = Has(args, "/silent");
            bool register = !Has(args, "/noregister");
            string from = Value(args, "/dir=");
            try
            {
                if (from == null && uninstall && Installer.IsInstalled(Path.GetDirectoryName(exe)))
                    from = Path.GetDirectoryName(exe);
                string registered = register ? Installer.RegisteredFolder() : null;
                string folder = Installer.Normalize(from ?? registered ?? Installer.DefaultFolder);
                bool managed = Installer.IsInstalled(folder);
                bool desktop = !Has(args, "/nodesktop") &&
                               (!managed || register && Installer.HasShortcut(Environment.SpecialFolder.DesktopDirectory, folder));
                bool startMenu = !Has(args, "/nostartmenu") &&
                                 (!managed || register && Installer.HasShortcut(Environment.SpecialFolder.Programs, folder));

                int parent;
                if (int.TryParse(Value(args, "/wait="), out parent))
                {
                    try
                    {
                        using (var process = Process.GetProcessById(parent))
                            if (!process.WaitForExit(15000))
                                throw new IOException("Studio's uninstaller is still closing. Try again.");
                    }
                    catch (ArgumentException) { } // It already closed.
                }

                if (uninstall && managed &&
                    string.Equals(exe, Path.Combine(folder, Installer.Uninstaller), StringComparison.OrdinalIgnoreCase))
                {
                    // The installed executable is locked until this process exits. Use a small temporary copy
                    // to remove the registered copy along with the other installed files.
                    string temp = Path.Combine(Path.GetTempPath(), TemporaryUninstallerPrefix + Guid.NewGuid().ToString("N") + ".exe");
                    File.Copy(exe, temp);
                    Process.Start(new ProcessStartInfo(temp, string.Join(" ", new[]
                    {
                        "/uninstall", Installer.Quote("/dir=" + folder),
                        "/wait=" + Process.GetCurrentProcess().Id,
                        silent ? "/silent" : "",
                        register ? "" : "/noregister"
                    })) { UseShellExecute = false });
                    return 0;
                }
                if (silent)
                {
                    if (!uninstall && !Has(args, "/install"))
                        throw new InvalidOperationException("Use /install /silent or /uninstall /silent.");
                    Run(folder, uninstall, desktop, startMenu, register);
                }
                else
                {
                    using (var form = new SetupForm(folder, registered != null || uninstall, uninstall, desktop, startMenu, register))
                        Application.Run(form);
                }
                return 0;
            }
            catch (Exception ex)
            {
                Report(ex, silent);
                return 1;
            }
            finally
            {
                if (uninstall && Value(args, "/wait=") != null)
                    RemoveTemporaryCopy(exe);
            }
        }

        static void RemoveTemporaryCopy(string exe)
        {
            string leaf = Path.GetFileName(exe);
            string stem = Path.GetFileNameWithoutExtension(leaf);
            string temp = Path.GetFullPath(Path.GetTempPath()).TrimEnd(Path.DirectorySeparatorChar);
            Guid id;
            if (!string.Equals(Path.GetDirectoryName(exe), temp, StringComparison.OrdinalIgnoreCase) ||
                !string.Equals(Path.GetExtension(leaf), ".exe", StringComparison.OrdinalIgnoreCase) ||
                !stem.StartsWith(TemporaryUninstallerPrefix, StringComparison.Ordinal) ||
                !Guid.TryParseExact(stem.Substring(TemporaryUninstallerPrefix.Length), "N", out id))
                return;

            // Only the generated leaf goes to cmd. The actual temp path is set without shell parsing.
            try
            {
                Process.Start(new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "cmd.exe"),
                    "/d /c if exist " + leaf + " (\"%SystemRoot%\\System32\\ping.exe\" -n 3 127.0.0.1 >nul & del /q " + leaf + ")")
                {
                    WorkingDirectory = temp,
                    CreateNoWindow = true,
                    UseShellExecute = false
                });
            }
            catch (System.ComponentModel.Win32Exception) { }
        }

        static bool Has(string[] args, string key)
        {
            return args.Any(a => string.Equals(a, key, StringComparison.OrdinalIgnoreCase));
        }

        static string Value(string[] args, string prefix)
        {
            var arg = args.FirstOrDefault(a => a.StartsWith(prefix, StringComparison.OrdinalIgnoreCase));
            return arg == null ? null : arg.Substring(prefix.Length);
        }

        public static void Run(string folder, bool uninstall, bool desktop, bool startMenu, bool register)
        {
            using (var gate = new Mutex(false, @"Local\DCoTEModStudio_Setup"))
            {
                bool held;
                try { held = gate.WaitOne(0); }
                catch (AbandonedMutexException) { held = true; }
                if (!held)
                    throw new InvalidOperationException("Another Studio setup is running. Close it and try again.");
                try
                {
                    if (uninstall) Installer.Uninstall(folder, register);
                    else Installer.Install(folder, desktop, startMenu, register);
                    File.WriteAllText(LogFile, (uninstall ? "Removed " : "Installed ") + folder + Environment.NewLine);
                }
                finally { gate.ReleaseMutex(); }
            }
        }

        public static void Report(Exception ex, bool silent)
        {
            try { File.WriteAllText(LogFile, ex + Environment.NewLine); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            if (!silent)
                MessageBox.Show(ex.Message, Installer.Product + " Setup", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }
}
