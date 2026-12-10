using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using Microsoft.Win32;

namespace DCoTE.Studio.Setup
{
    static class Installer
    {
        public const string Product = "DCoTE Mod Studio";
        public const string Studio = "DCoTEModStudio.exe";
        public const string Tool = "dcotemod.exe";
        public const string Uninstaller = "DCoTEModStudio_Uninstall.exe";
        const string Receipt = ".studio-install";
        const string RegistryKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\DCoTEModStudio";

        public static string Version { get { return Assembly.GetExecutingAssembly().GetName().Version.ToString(3); } }
        public static string DefaultFolder
        {
            get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", Product); }
        }

        public static string RegisteredFolder()
        {
            using (var key = Registry.CurrentUser.OpenSubKey(RegistryKey))
            {
                var path = key == null ? null : key.GetValue("InstallLocation") as string;
                return path != null && File.Exists(Path.Combine(path, Receipt)) ? path : null;
            }
        }

        public static bool IsInstalled(string folder)
        {
            return !string.IsNullOrWhiteSpace(folder) && File.Exists(Path.Combine(folder, Receipt));
        }

        public static bool IsPortableCopy(string folder)
        {
            return !string.IsNullOrWhiteSpace(folder) && File.Exists(Path.Combine(folder, Studio)) &&
                   File.Exists(Path.Combine(folder, Tool));
        }

        public static bool HasShortcut(Environment.SpecialFolder folder, string installFolder)
        {
            var shortcut = Path.Combine(Environment.GetFolderPath(folder), Product + ".lnk");
            return File.Exists(shortcut) && SamePath(ShortcutTarget(shortcut), Path.Combine(installFolder, Studio));
        }

        public static string Normalize(string folder)
        {
            if (string.IsNullOrWhiteSpace(folder) || !Path.IsPathRooted(folder))
                throw new InvalidOperationException("Choose a full path for the Studio folder.");
            string full = Path.GetFullPath(folder).TrimEnd(Path.DirectorySeparatorChar);
            string root = Path.GetPathRoot(full + Path.DirectorySeparatorChar);
            if (string.Equals(full, root.TrimEnd(Path.DirectorySeparatorChar), StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException("Choose a folder inside the drive.");
            return full;
        }

        static bool SamePath(string a, string b)
        {
            return string.Equals(a, b, StringComparison.OrdinalIgnoreCase);
        }

        // The receipt and payload use relative file names. Refuse junctions and links inside the install folder
        // so an update or uninstall cannot change files outside it through an existing child path.
        static string ManagedPath(string root, string relative)
        {
            string[] parts = relative.Split('/');
            if (parts.Any(p => p.Length == 0 || p == "." || p == ".." || p.EndsWith(".") || p.EndsWith(" ") ||
                               p.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0 || p.IndexOf('\\') >= 0))
                throw new InvalidDataException("Invalid file in the Studio package or installation receipt.");
            var path = root;
            foreach (var part in parts)
            {
                path = Path.Combine(path, part);
                AssertNotLink(path);
            }
            return path;
        }

        static void AssertNotLink(string path)
        {
            try
            {
                if ((File.GetAttributes(path) & FileAttributes.ReparsePoint) != 0)
                    throw new IOException("Please move or remove the link at " + path + " before continuing.");
            }
            catch (FileNotFoundException) { }
            catch (DirectoryNotFoundException) { }
        }

        static HashSet<string> PreviousFiles(string folder)
        {
            string receipt = ManagedPath(folder, Receipt);
            if (!File.Exists(receipt))
                return new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var lines = File.ReadAllLines(receipt);
            System.Version old;
            if (lines.Length < 2 || !System.Version.TryParse(lines[0], out old))
                throw new InvalidDataException("The Studio installation receipt is invalid.");
            var paths = new HashSet<string>(lines.Skip(1), StringComparer.OrdinalIgnoreCase);
            if (!paths.Contains(Studio) || !paths.Contains(Tool) || !paths.Contains(Uninstaller) || paths.Contains(Receipt))
                throw new InvalidDataException("The Studio installation receipt is incomplete.");
            return paths;
        }

        static void CheckRunning(string folder)
        {
            foreach (string name in new[] { Studio, Tool })
            {
                string path = Path.Combine(folder, name);
                foreach (var process in Process.GetProcessesByName(Path.GetFileNameWithoutExtension(name)))
                {
                    using (process)
                    {
                        string running = null;
                        try { running = process.MainModule.FileName; }
                        catch (System.ComponentModel.Win32Exception) { }
                        catch (InvalidOperationException) { }
                        if (SamePath(running, path))
                            throw new IOException("Close " + name + " before updating or removing this installation.");
                    }
                }
            }
        }

        public static void Install(string folder, bool desktop, bool startMenu, bool register)
        {
            folder = Normalize(folder);
            AssertNotLink(folder);
            var registered = register ? RegisteredFolder() : null;
            if (registered != null && !SamePath(registered, folder))
                throw new InvalidOperationException("Studio is already installed in " + registered + ". Select that folder to update.");

            var previous = PreviousFiles(folder);
            bool portable = previous.Count == 0 && IsPortableCopy(folder);
            if (previous.Count == 0 && !portable && Directory.Exists(folder) && Directory.EnumerateFileSystemEntries(folder).Any())
                throw new InvalidOperationException("Choose an empty folder or the folder containing your portable copy of Studio.");
            if (previous.Count > 0 || portable)
            {
                var oldVersion = previous.Count > 0 ? File.ReadLines(Path.Combine(folder, Receipt)).First()
                    : FileVersionInfo.GetVersionInfo(Path.Combine(folder, Studio)).ProductVersion;
                System.Version old;
                if (System.Version.TryParse(oldVersion, out old) &&
                    old > Assembly.GetExecutingAssembly().GetName().Version)
                    throw new InvalidOperationException("This setup is older than the Studio already in this folder.");
            }
            CheckRunning(folder);
            Directory.CreateDirectory(folder);

            using (var transaction = new FilesTransaction(folder))
            {
                var files = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("StudioPayload"))
                {
                    if (stream == null)
                        throw new InvalidOperationException("Open DCoTEModStudio_Setup.exe to install or update Studio.");
                    using (var zip = new ZipArchive(stream, ZipArchiveMode.Read))
                    {
                        foreach (var entry in zip.Entries)
                        {
                            if (entry.Name.Length == 0)
                                continue;
                            if (SamePath(entry.FullName, Receipt) || !files.Add(entry.FullName))
                                throw new InvalidDataException("Duplicate file in the Studio package.");
                            string target = ManagedPath(transaction.NewFiles, entry.FullName);
                            Directory.CreateDirectory(Path.GetDirectoryName(target));
                            using (var input = entry.Open())
                            using (var output = File.Create(target))
                                input.CopyTo(output);
                        }
                    }
                }
                if (!files.Contains(Studio) || !files.Contains(Tool) || !files.Contains(Uninstaller))
                    throw new InvalidDataException("The Studio package is incomplete.");
                File.WriteAllLines(ManagedPath(transaction.NewFiles, Receipt), new[] { Version }.Concat(files.OrderBy(x => x)));

                // A portable copy has no receipt. Adopt the matching files from the new package and keep
                // any files the portable user added. An existing managed install owns only its receipt paths.
                var replaced = new HashSet<string>(files, StringComparer.OrdinalIgnoreCase) { Receipt };
                replaced.UnionWith(previous);
                foreach (var name in replaced)
                {
                    string target = ManagedPath(folder, name);
                    if (Directory.Exists(target))
                        throw new IOException("A folder is in the way of the Studio file at " + target + ".");
                    if (!portable && !previous.Contains(name) && name != Receipt && File.Exists(target))
                        throw new IOException("Move the existing file at " + target + " before updating Studio.");
                }
                transaction.Apply(replaced, files.Concat(new[] { Receipt }));
            }

            if (register)
            {
                using (var key = Registry.CurrentUser.CreateSubKey(RegistryKey))
                {
                    key.SetValue("DisplayName", Product);
                    key.SetValue("DisplayVersion", Version);
                    key.SetValue("Publisher", "DCoTE-mods");
                    key.SetValue("InstallLocation", folder);
                    key.SetValue("DisplayIcon", Quote(Path.Combine(folder, Studio)));
                    key.SetValue("UninstallString", Quote(Path.Combine(folder, Uninstaller)) + " /uninstall " + Quote("/dir=" + folder));
                    key.SetValue("NoModify", 1);
                    key.SetValue("NoRepair", 1);
                }
                SetShortcut(Environment.SpecialFolder.Programs, folder, startMenu);
                SetShortcut(Environment.SpecialFolder.DesktopDirectory, folder, desktop);
            }
        }

        public static void Uninstall(string folder, bool register)
        {
            folder = Normalize(folder);
            AssertNotLink(folder);
            var previous = PreviousFiles(folder);
            if (previous.Count == 0)
                throw new InvalidOperationException("No setup-managed Studio installation was found in this folder.");
            CheckRunning(folder);
            bool registered = register && SamePath(RegisteredFolder(), folder);

            var removed = previous.Concat(new[] { Receipt }).ToArray();
            using (var transaction = new FilesTransaction(folder))
                transaction.Apply(removed, new string[0]);

            if (registered)
            {
                SetShortcut(Environment.SpecialFolder.Programs, folder, false);
                SetShortcut(Environment.SpecialFolder.DesktopDirectory, folder, false);
                Registry.CurrentUser.DeleteSubKeyTree(RegistryKey, false);
            }
            // Remove empty package directories. Keep any containing projects or other user files.
            foreach (var name in removed.Select(n => Path.GetDirectoryName(ManagedPath(folder, n)))
                                        .Distinct(StringComparer.OrdinalIgnoreCase).OrderByDescending(n => n.Length))
            {
                string dir = name;
                while (!SamePath(dir, folder))
                {
                    RemoveIfEmpty(dir);
                    dir = Path.GetDirectoryName(dir);
                }
            }
            RemoveIfEmpty(folder);
        }

        static void RemoveIfEmpty(string dir)
        {
            if (Directory.Exists(dir) && !Directory.EnumerateFileSystemEntries(dir).Any())
                Directory.Delete(dir);
        }

        public static string Quote(string value) { return "\"" + value + "\""; }

        static void SetShortcut(Environment.SpecialFolder folder, string installFolder, bool on)
        {
            string path = Path.Combine(Environment.GetFolderPath(folder), Product + ".lnk");
            string studio = Path.Combine(installFolder, Studio);
            if (File.Exists(path) && !SamePath(ShortcutTarget(path), studio))
                return;
            if (!on)
            {
                File.Delete(path);
                return;
            }
            UseShortcut(path, shortcut =>
            {
                shortcut.TargetPath = studio;
                shortcut.WorkingDirectory = installFolder;
                shortcut.Description = Product;
                shortcut.Save();
            });
        }

        static string ShortcutTarget(string path)
        {
            string target = null;
            UseShortcut(path, shortcut => { target = shortcut.TargetPath; });
            return target;
        }

        static void UseShortcut(string path, Action<dynamic> action)
        {
            dynamic shell = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            dynamic shortcut = null;
            try
            {
                shortcut = shell.CreateShortcut(path);
                action(shortcut);
            }
            finally
            {
                if (shortcut != null) Marshal.FinalReleaseComObject(shortcut);
                Marshal.FinalReleaseComObject(shell);
            }
        }

        // Stage on the same volume so replacement and rollback use renames. Only files owned by the
        // receipt (or matched in a portable upgrade) enter the backup.
        sealed class FilesTransaction : IDisposable
        {
            readonly string folder, staging, backup;
            readonly List<string> moved = new List<string>(), installed = new List<string>();
            bool preserve;
            public string NewFiles { get; private set; }

            public FilesTransaction(string folder)
            {
                this.folder = folder;
                staging = Path.Combine(folder, ".studio-setup-" + Guid.NewGuid().ToString("N"));
                backup = Path.Combine(staging, "previous");
                NewFiles = Path.Combine(staging, "next");
                Directory.CreateDirectory(NewFiles);
            }

            public void Apply(IEnumerable<string> replace, IEnumerable<string> put)
            {
                try
                {
                    foreach (var name in replace)
                    {
                        string original = ManagedPath(folder, name);
                        if (!File.Exists(original))
                            continue;
                        string saved = ManagedPath(backup, name);
                        Directory.CreateDirectory(Path.GetDirectoryName(saved));
                        File.Move(original, saved);
                        moved.Add(name);
                    }
                    foreach (var name in put)
                    {
                        string target = ManagedPath(folder, name);
                        Directory.CreateDirectory(Path.GetDirectoryName(target));
                        File.Move(ManagedPath(NewFiles, name), target);
                        installed.Add(name);
                    }
                }
                catch (Exception changeError)
                {
                    var errors = new List<Exception> { changeError };
                    foreach (var name in installed.AsEnumerable().Reverse())
                        TryRollback(() => File.Delete(ManagedPath(folder, name)), errors);
                    foreach (var name in moved.AsEnumerable().Reverse())
                        TryRollback(() => File.Move(ManagedPath(backup, name), ManagedPath(folder, name)), errors);
                    preserve = errors.Count > 1;
                    if (preserve)
                        throw new AggregateException("Setup could not finish restoring the files. Backups are in " + backup, errors);
                    throw;
                }
            }

            static void TryRollback(Action action, List<Exception> errors)
            {
                try { action(); }
                catch (Exception ex) { errors.Add(ex); }
            }

            public void Dispose()
            {
                if (!preserve)
                    Directory.Delete(staging, true);
            }
        }
    }
}
