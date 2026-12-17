// DCoTE-mods - the dcotemod commands.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class Commands
    {
        public static int Game(Options opts)
        {
            string game = DCoTEMods.Game.Locate(opts);
            Console.WriteLine(game);
            string backup = Path.Combine(DCoTEMods.Game.ScriptsDir(game), DCoTEMods.Game.BackupFolder);
            Console.WriteLine(Directory.Exists(backup)
                ? "Original scripts are backed up in Scripts\\" + DCoTEMods.Game.BackupFolder + " (modded scripts may be installed)."
                : "No dcotemod backup: the scripts are the game's own.");
            return 0;
        }

        /// <summary>Starts the game as the DCoTE Launcher's Play does: from its Engine folder, through the shell, and
        /// lets it take the foreground, which it needs at startup (started through "cmd /c start", it closed after a
        /// few seconds). Then checks the launcher's fixes run in it (GameStart.cs).</summary>
        public static int Run(Options opts)
        {
            string game = DCoTEMods.Game.Locate(opts);
            string engine = Path.Combine(game, "Engine");
            string exe = Path.Combine(engine, "CoCMainWin32.exe");
            if (!File.Exists(exe))
                throw new FileNotFoundException("Game program not found: " + exe);
            string level = opts.Get("start-level");
            using var runLock = LevelRun.Lock(game);
            try { return RunGame(opts, game, engine, exe, level); }
            finally { runLock.ReleaseMutex(); }
        }

        private static int RunGame(Options opts, string game, string engine, string exe, string level)
        {
            if (!OperatingSystem.IsWindows())
                return RunRecomp(opts, game, exe, level);
            if (level != null && Process.GetProcessesByName("CoCMainWin32").Length != 0)
                throw new ToolException("Close the running game before testing another start level.");
            // an older game hook first: the hook is what reads the mods folder, and its fixes come with dcotemod
            if (Hook.Update(game, false) is string updated) Console.WriteLine(updated);
            if (level != null && !File.Exists(Path.Combine(engine, "scripts", "CoCHD.asi")))
                throw new ToolException("Run from This Level requires the DCoTE Launcher game hook.");
            if (opts.Get("work") is string work)
                ModCommands.ApplySettings(Path.GetFullPath(work), game, Console.WriteLine);
            if (level != null)
                return LevelRun.WithOverride(game, exe, level, () => StartGame(exe, engine, false, true));
            // without the DCoTE Launcher, sucklead's DCoTEHook (as Vortex sets it up) is what makes the game read the mods folder
            string hook = Path.Combine(DCoTEMods.Game.ModsDir(game), "Engine", "DCoTEHook.exe");
            if (!File.Exists(Path.Combine(engine, "scripts", "CoCHD.asi")) && File.Exists(hook))
            {
                exe = hook;
                engine = Path.GetDirectoryName(hook);
            }
            return StartGame(exe, engine, exe == hook, false);
        }

        /// <summary>macOS and Linux: DCoTE Recomp runs the game, and reads the mods folder without a hook.</summary>
        private static int RunRecomp(Options opts, string game, string exe, string level)
        {
            var recomp = Recomp.Need(opts);
            if (Recomp.IsRunning())
                throw new ToolException("Close the running game first.");
            Recomp.Prepare(recomp, game);
            if (opts.Get("work") is string work)
                ModCommands.ApplySettings(Path.GetFullPath(work), game, Console.WriteLine);
            return level == null
                ? Recomp.Start(recomp, game, false)
                : LevelRun.WithOverride(game, exe, level, () => Recomp.Start(recomp, game, true));
        }

        /// <summary>Starts the game, or DCoTEHook (launcher), as the DCoTE Launcher's Play does (GameStart.cs). The game
        /// itself, with the launcher's CoCHD.asi in place, is checked for the fixes and started once more without them.</summary>
        private static int StartGame(string exe, string engine, bool launcher, bool waitForExit)
        {
            GameStart.ClearSession(engine);
            bool checkHook = !launcher && File.Exists(Path.Combine(engine, "scripts", "CoCHD.asi"));
            using var p = GameStart.Start(exe, engine, checkHook, out _, out _);
            if ((p == null || p.HasExited) && !launcher)   // the hook starts the game and may then exit
            {
                Console.Error.WriteLine("The game closed right after starting.");
                return 1;
            }
            Console.WriteLine("Started " + exe);
            if (waitForExit)
            {
                Console.WriteLine("Game process ID: " + p.Id);
                p.WaitForExit();
            }
            return 0;
        }

        // ---- workflow ------------------------------------------------------------------------

        public static int Extract(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string game = DCoTEMods.Game.Locate(opts);
            var w = Workspace.From(opts, mustExist: false);
            if (Directory.Exists(w.Src) && !opts.Flag("force"))
                throw new ToolException($"'{w.Root}' already has extracted scripts. Use another --work folder, or --force to overwrite (your edits in src would be lost).");

            string scripts = DCoTEMods.Game.OriginalScriptsDir(game);
            Console.WriteLine($"Game:   {game}");
            Console.WriteLine($"Source: {scripts}");
            Console.WriteLine($"Work:   {w.Root}");
            foreach (string d in new[] { w.Bin, w.Lists, w.Src, w.Bat, w.IsolatedRoot, w.Meta })
                if (Directory.Exists(d))
                    Directory.Delete(d, true);
            if (opts.Get("cache") is string cache)
                return ExtractShared(w, scripts, cache, opts.Flag("rebuild-cache"));
            return ExtractInto(w, scripts);
        }

        // what a project gets from an extraction: its folders, and the lists of the game's own scripts in .dcotemod
        private static readonly string[] ExtractedDirs = { "bin", "lists", "src", "bat", "isolated" };
        private static readonly string[] ExtractedMeta = { "src.sha256", "isolated.txt", "failures.txt" };

        /// <summary>How the shared extraction is made. Raise it only when what extract writes changes (the decompiler,
        /// the lists): the shared extraction is then made again. It is not dcotemod's version, so a new build of the
        /// Studio keeps using the extraction it already has.</summary>
        private const string ExtractFormat = "1";

        /// <summary>extract --cache DIR: the game's scripts are decompiled once per game version into DIR\&lt;key&gt;
        /// (made read-only, so nothing edits it), and each project gets its own copy, which it changes freely. Another
        /// project, or extracting again, only copies. --rebuild-cache makes the shared one again first.</summary>
        private static int ExtractShared(Workspace w, string scripts, string cache, bool rebuild)
        {
            var sw = Stopwatch.StartNew();
            string shared = EnsureShared(scripts, cache, rebuild, out bool made);
            if (!made)
                Console.WriteLine($"Copying the shared extraction of the game's scripts from {shared}.");
            var dirs = ExtractedDirs.Where(d => Directory.Exists(Path.Combine(shared, d))).ToList();
            long total = dirs.Sum(d => (long)Directory.GetFiles(Path.Combine(shared, d), "*", SearchOption.AllDirectories).Length);
            long copied = 0;
            foreach (string d in dirs)
                CopyTree(Path.Combine(shared, d), Path.Combine(w.Root, d),
                         () => Progress.Report(++copied, total, "Copying the game's scripts"));
            Directory.CreateDirectory(w.Meta);
            foreach (string m in ExtractedMeta)
                if (File.Exists(Path.Combine(shared, ".dcotemod", m)))
                    CopyWritable(Path.Combine(shared, ".dcotemod", m), Path.Combine(w.Meta, m));
            int failed = File.Exists(w.FailureFile) ? File.ReadAllLines(w.FailureFile).Count(l => l.Trim().Length > 0) : 0;
            Console.WriteLine($"Done in {sw.Elapsed.TotalSeconds:0}s: {w.SourceFiles().Count()} scripts in {w.Src}" +
                              (failed > 0 ? $" ({failed} did not decompile; their compiled .bin is used unchanged)" : ""));
            Console.WriteLine(WorldExplorer.Enabled ? "World Explorer's script cache is ready." :
                "Edit the .hfs files under src, then run: dcotemod build");
            return 0;
        }

        /// <summary>The shared extraction's folder, made first if it is not there (or rebuild).</summary>
        private static string EnsureShared(string scripts, string cache, bool rebuild, out bool made)
        {
            string shared = Path.Combine(Path.GetFullPath(cache), SharedKey(scripts));
            made = false;
            if (!rebuild && File.Exists(Path.Combine(shared, ".dcotemod", "complete")))
                return shared;
            Console.WriteLine(WorldExplorer.Enabled ? $"Indexing the game's scripts in {shared}." :
                $"Extracting the game's scripts once into the shared folder {shared}; every project copies them from there.");
            string temp = shared + ".tmp-" + Guid.NewGuid().ToString("N").Substring(0, 8);
            int code = ExtractInto(new Workspace(temp), scripts);
            if (code != 0) { DeleteTree(temp); throw new ToolException("The shared extraction failed."); }
            DeleteTree(Path.Combine(temp, ".dcotemod", "scratch"));
            File.WriteAllText(Path.Combine(temp, ".dcotemod", "complete"), Program.Version + Environment.NewLine);
            foreach (string f in Directory.GetFiles(temp, "*", SearchOption.AllDirectories))
                File.SetAttributes(f, File.GetAttributes(f) | FileAttributes.ReadOnly);
            if (Directory.Exists(shared)) DeleteTree(shared);   // the one being made again, or a half-made one
            Directory.Move(temp, shared);
            // other game versions or extraction formats are not used again
            foreach (string old in Directory.GetDirectories(Path.GetFullPath(cache)))
                if (!string.Equals(Path.GetFullPath(old), Path.GetFullPath(shared), StringComparison.OrdinalIgnoreCase))
                    DeleteTree(old);
            made = true;
            return shared;
        }

        /// <summary>dcotemod shared --cache C [--make | --rebuild] [--json]: whether the shared extraction is there
        /// (for this game), and makes it, or makes it again, without a project.</summary>
        public static int Shared(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string cache = opts.Get("cache") ?? throw new ToolException("shared needs --cache <folder>.");
            string game = DCoTEMods.Game.Locate(opts);
            string scripts = DCoTEMods.Game.OriginalScriptsDir(game);
            bool rebuild = opts.Flag("rebuild");
            if (rebuild || opts.Flag("make"))
                EnsureShared(scripts, cache, rebuild, out _);
            string shared = Path.Combine(Path.GetFullPath(cache), SharedKey(scripts));
            string done = Path.Combine(shared, ".dcotemod", "complete");
            bool ready = File.Exists(done);
            int count = ready && Directory.Exists(Path.Combine(shared, "src"))
                ? Directory.GetFiles(Path.Combine(shared, "src"), "*.hfs", SearchOption.AllDirectories).Length : 0;
            string when = ready ? System.IO.File.GetLastWriteTime(done).ToString("yyyy-MM-dd HH:mm") : "";
            Console.WriteLine(ready ? $"The shared extraction is ready: {count} scripts, made {when}, in {shared}"
                                    : $"No shared extraction for this game yet (it goes in {shared}).");
            if (opts.Flag("json"))
                Console.WriteLine("{\"ready\":" + (ready ? "true" : "false") + ",\"scripts\":" + count +
                                  ",\"made\":\"" + when + "\",\"path\":\"" + shared.Replace("\\", "\\\\") + "\"}");
            return 0;
        }

        /// <summary>What the shared extraction is of: the game's script bundles (names, sizes, times) and the extraction format.</summary>
        private static string SharedKey(string scripts)
        {
            var sb = new System.Text.StringBuilder("format " + ExtractFormat);
            foreach (string f in Directory.GetFiles(scripts).OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                var fi = new FileInfo(f);
                sb.Append('\n').Append(fi.Name.ToLowerInvariant()).Append(' ').Append(fi.Length).Append(' ').Append(fi.LastWriteTimeUtc.Ticks);
            }
            byte[] h = System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(sb.ToString()));
            return Convert.ToHexString(h, 0, 8).ToLowerInvariant();
        }

        private static void CopyTree(string from, string to, Action each = null)
        {
            Directory.CreateDirectory(to);
            foreach (string d in Directory.GetDirectories(from, "*", SearchOption.AllDirectories))
                Directory.CreateDirectory(Path.Combine(to, Path.GetRelativePath(from, d)));
            foreach (string f in Directory.GetFiles(from, "*", SearchOption.AllDirectories))
            {
                CopyWritable(f, Path.Combine(to, Path.GetRelativePath(from, f)));
                each?.Invoke();
            }
        }

        // the project's copy is its own: not read-only like the shared one
        private static void CopyWritable(string from, string to)
        {
            if (File.Exists(to)) File.SetAttributes(to, FileAttributes.Normal);
            File.Copy(from, to, true);
            File.SetAttributes(to, File.GetAttributes(to) & ~FileAttributes.ReadOnly);
        }

        private static void DeleteTree(string dir)
        {
            if (!Directory.Exists(dir)) return;
            foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories))
                File.SetAttributes(f, FileAttributes.Normal);
            Directory.Delete(dir, true);
        }

        private static int ExtractInto(Workspace w, string scripts)
        {
            var sw = Stopwatch.StartNew();
            Progress.Step("Unpacking the game's script bundles");
            w.Unpack(scripts, Console.WriteLine);

            var failures = new List<string>();
            var trees = w.Trees().Select(t => (Tree: t, Bins: Directory.GetFiles(t.Bin, "*.bin", SearchOption.AllDirectories)
                .Select(f => Path.GetRelativePath(t.Bin, f)).OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList())).ToList();
            var items = new List<string[]>();
            foreach (var (tree, bins) in trees)
            {
                Console.WriteLine($"  decompiling {bins.Count} scripts" + (tree.Bundle != null ? $" of {tree.Bundle}" : "") + "...");
                items.AddRange(bins.Select(rel => new[] { tree.Bin, tree.Src, rel }));
            }
            // several worker processes at once
            foreach (var r in Workers.Run(Workers.Decompile, items, Path.Combine(w.Scratch, "workers"), "Decompiling scripts")
                         .Where(r => r.Status != "ok").OrderBy(r => r.Index))
                failures.Add(Path.GetRelativePath(w.Root, Path.Combine(items[r.Index][0], items[r.Index][2])) + "\t" +
                             (r.Error ?? "").Replace('\n', ' ').Replace('\r', ' '));
            w.SaveHashes();
            File.WriteAllLines(w.FailureFile, failures);
            Console.WriteLine($"Done in {sw.Elapsed.TotalSeconds:0}s: {w.SourceFiles().Count()} scripts decompiled to {w.Src}");
            if (failures.Count > 0)
                Console.WriteLine($"{failures.Count} did not decompile (listed in {w.FailureFile}); their compiled .bin is used unchanged.");
            if (!WorldExplorer.Enabled)
                Console.WriteLine("Edit the .hfs files under src, then run: dcotemod build");
            return 0;
        }

        /// <summary>Scripts that were added (by the Mod Studio or by hand) and later deleted: their bundle list still names
        /// them and their compiled .bin is still there, so they would keep being bundled and run in the game. A list
        /// line goes when its source is gone and it was never one of the game's own scripts (extract decompiled those,
        /// or listed them as failed); its .bin is deleted with it.</summary>
        internal static void PruneRemoved(Workspace w)
        {
            var known = w.LoadHashes();
            var failed = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            if (File.Exists(w.FailureFile))
                foreach (string l in File.ReadLines(w.FailureFile))
                    failed.Add(l.Split('\t')[0]);
            foreach (string lst in Directory.GetFiles(w.Lists, "*.lst"))
            {
                string bundle = Path.GetFileNameWithoutExtension(lst);
                var tree = w.TreeOfBundle(bundle);
                string binRoot = Path.GetFullPath(tree.Bin).TrimEnd('\\', '/') + Path.DirectorySeparatorChar;
                var lines = File.ReadAllLines(lst).ToList();
                int before = lines.Count;
                lines.RemoveAll(line =>
                {
                    string t = line.Trim();
                    if (t.Length == 0 || !t.EndsWith(".bin", StringComparison.OrdinalIgnoreCase)) return false;
                    string binFull = Path.GetFullPath(Path.Combine(tree.Bin, t));
                    if (!binFull.StartsWith(binRoot, StringComparison.OrdinalIgnoreCase)) return false;
                    string src = Path.Combine(tree.Src, Path.ChangeExtension(t, ".hfs"));
                    if (File.Exists(src)) return false;
                    if (known.ContainsKey(Path.GetRelativePath(w.Root, src)) || failed.Contains(Path.GetRelativePath(w.Root, binFull)))
                        return false;
                    if (File.Exists(binFull)) File.Delete(binFull);
                    Console.WriteLine($"Removed script {Path.GetRelativePath(w.Root, src)} leaves bundle {bundle}.");
                    return true;
                });
                if (lines.Count != before)
                    File.WriteAllLines(lst, lines);
            }
        }

        /// <summary>Puts a new script's line in a bundle list where the game's own lists would have it: right after the
        /// scripts of the nearest folder (its siblings, else its parent's), in the level's block, never after the shared
        /// general scripts at the end. A line already there but elsewhere (an older build appended it) is moved.
        /// Returns whether the list changed.</summary>
        internal static bool PlaceInList(List<string> lines, string bin)
        {
            var rest = lines.Where(l => !string.Equals(l, bin, StringComparison.OrdinalIgnoreCase)).ToList();
            var x = (Path.GetDirectoryName(bin) ?? "").Split('\\');
            int best = -1, bestScore = 0;
            for (int i = 0; i < rest.Count; i++)
            {
                var y = (Path.GetDirectoryName(rest[i]) ?? "").Split('\\');
                int score = 0;
                while (score < x.Length && score < y.Length && string.Equals(x[score], y[score], StringComparison.OrdinalIgnoreCase)) score++;
                if (score > 0 && score >= bestScore) { bestScore = score; best = i; }
            }
            rest.Insert(best < 0 ? rest.Count : best + 1, bin);
            if (rest.SequenceEqual(lines)) return false;
            lines.Clear();
            lines.AddRange(rest);
            return true;
        }

        /// <summary>The game finds a script in a bundle by its name in lower case: every name in its own bundles is
        /// lower case, and a script whose name has a capital letter is never found (RunScript and AddCharacter then
        /// crash the game). So a new script's file, and any new folder it is in, is renamed to lower case before it is
        /// compiled, and the bundle lists and compiled files of earlier builds follow. Scripts name scripts in any case,
        /// so nothing that runs it needs changing. Returns the new list of added scripts (paths relative to Root).</summary>
        internal static List<string> LowerCaseNewScripts(Workspace w, List<string> added)
        {
            var known = new HashSet<string>(w.LoadHashes().Keys, StringComparer.OrdinalIgnoreCase);
            var result = new List<string>();
            foreach (string a in added)
            {
                var (t, rel) = w.Locate(a);
                string lower = rel.ToLowerInvariant();
                if (lower == rel) { result.Add(a); continue; }
                // rename from the top: a folder only when nothing of the game's own is in it
                string srcRoot = System.IO.Path.GetFullPath(t.Src);
                var parts = rel.Replace('/', '\\').Split('\\');
                string at = srcRoot;
                bool ok = true;
                for (int i = 0; i < parts.Length; i++)
                {
                    string want = parts[i].ToLowerInvariant();
                    string from = System.IO.Path.Combine(at, parts[i]);
                    string to = System.IO.Path.Combine(at, want);
                    if (parts[i] != want)
                    {
                        bool isFile = i == parts.Length - 1;
                        if (!isFile)
                        {
                            string folderRel = System.IO.Path.GetRelativePath(w.Root, from);
                            bool gameOwn = known.Any(k => k.StartsWith(folderRel + "\\", StringComparison.OrdinalIgnoreCase)
                                                          || k.StartsWith(folderRel + "/", StringComparison.OrdinalIgnoreCase));
                            if (gameOwn) { ok = false; break; }
                        }
                        // a rename that changes only the case goes through a temporary name (Windows and macOS)
                        string temp = to + ".case-" + Guid.NewGuid().ToString("N").Substring(0, 8);
                        if (isFile) { System.IO.File.Move(from, temp); System.IO.File.Move(temp, to); }
                        else { System.IO.Directory.Move(from, temp); System.IO.Directory.Move(temp, to); }
                    }
                    at = to;
                }
                if (!ok)
                {
                    Console.WriteLine($"warning: {a} is in a folder of the game's own scripts whose name has capital letters; the game may not find it. Use lower-case names.");
                    result.Add(a);
                    continue;
                }
                string newA = System.IO.Path.GetRelativePath(w.Root, System.IO.Path.Combine(srcRoot, lower));
                Console.WriteLine($"New script {a} renamed to {newA}: the game finds scripts by lower-case names.");
                // what an earlier build made under the old name
                string oldBin = System.IO.Path.Combine(t.Bin, System.IO.Path.ChangeExtension(rel, ".bin"));
                if (System.IO.File.Exists(oldBin)) System.IO.File.Delete(oldBin);
                string binLine = System.IO.Path.ChangeExtension(lower, ".bin");
                foreach (string lst in Directory.GetFiles(w.Lists, "*.lst"))
                {
                    var lines = File.ReadAllLines(lst);
                    bool touched = false;
                    for (int i = 0; i < lines.Length; i++)
                        if (string.Equals(lines[i].Trim(), binLine, StringComparison.OrdinalIgnoreCase) && lines[i].Trim() != binLine)
                        {
                            lines[i] = binLine;
                            touched = true;
                        }
                    if (touched) File.WriteAllLines(lst, lines);
                }
                result.Add(newA);
            }
            return result;
        }

        public static int Build(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            var w = Workspace.From(opts);
            var changed = w.ChangedSources(out var added);
            added = LowerCaseNewScripts(w, added);

            string addTo = opts.Get("add-to");
            if (added.Count > 0)
            {
                // placed again each build, from scratch, so ones an older build appended at the end of a list move to
                // their folder's place (PlaceInList), and new scripts in one folder keep their order
                var newBins = new HashSet<string>(added.Select(a => Path.ChangeExtension(w.Locate(a).rel, ".bin")), StringComparer.OrdinalIgnoreCase);
                foreach (string lst in Directory.GetFiles(w.Lists, "*.lst"))
                {
                    var all = File.ReadAllLines(lst).ToList();
                    if (all.RemoveAll(l => newBins.Contains(l.Trim())) > 0)
                        File.WriteAllLines(lst, all);
                }
                if (addTo == null)
                {
                    // each new script goes into the bundle that has the most scripts in its own folder (or the
                    // nearest folder above it), so scripts the Mod Studio adds to a level are built with that level
                    var lost = new List<string>();
                    foreach (string a in added)
                    {
                        var (t, rel) = w.Locate(a);
                        string dir = (Path.GetDirectoryName(Path.ChangeExtension(rel, ".bin")) ?? "").Replace('/', '\\');
                        string best = null, bestLst = null;
                        int bestScore = 0;
                        foreach (string lst in Directory.GetFiles(w.Lists, "*.lst"))
                        {
                            string bundle = Path.GetFileNameWithoutExtension(lst);
                            if (!string.Equals(w.TreeOfBundle(bundle).Src, t.Src, StringComparison.OrdinalIgnoreCase)) continue;
                            foreach (string line in File.ReadLines(lst))
                            {
                                string ld = (Path.GetDirectoryName(line) ?? "").Replace('/', '\\');
                                int score = 0;
                                var x = dir.Split('\\');
                                var y = ld.Split('\\');
                                while (score < x.Length && score < y.Length && string.Equals(x[score], y[score], StringComparison.OrdinalIgnoreCase) && x[score] != "") score++;
                                if (score > bestScore) { bestScore = score; best = bundle; bestLst = lst; }
                            }
                        }
                        if (best == null) { lost.Add(a); continue; }
                        var lines = File.ReadAllLines(bestLst).ToList();
                        string bin = Path.ChangeExtension(rel, ".bin");
                        bool had = lines.Any(l => string.Equals(l, bin, StringComparison.OrdinalIgnoreCase));
                        if (PlaceInList(lines, bin))
                        {
                            File.WriteAllLines(bestLst, lines);
                            if (!had)
                                Console.WriteLine($"New script {a} goes into bundle {best}.");
                        }
                    }
                    if (lost.Count > 0)
                        Console.WriteLine($"{lost.Count} new script(s) are in no bundle yet (use --add-to <bundle>, e.g. --add-to 08_boat): " + string.Join(", ", lost));
                }
                else
                {
                    string lst = Path.Combine(w.Lists, addTo + ".lst");
                    if (!File.Exists(lst))
                        throw new ToolException($"no bundle '{addTo}' (see {w.Lists})");
                    var tree = w.TreeOfBundle(addTo);
                    var lines = File.ReadAllLines(lst).ToList();
                    foreach (string a in added)
                    {
                        var (t, rel) = w.Locate(a);
                        if (!string.Equals(t.Src, tree.Src, StringComparison.OrdinalIgnoreCase))
                            throw new ToolException($"{a} is not in the source tree of bundle {addTo} ({tree.Src})");
                        PlaceInList(lines, Path.ChangeExtension(rel, ".bin"));
                    }
                    File.WriteAllLines(lst, lines);
                }
            }

            PruneRemoved(w);

            var toCompile = changed.Concat(added).ToList();
            int errors = 0;
            int compiled = 0;
            foreach (string rel in toCompile)
            {
                Progress.Report(compiled++, toCompile.Count, "Compiling changed scripts");
                var (tree, treeRel) = w.Locate(rel);
                string err = Toolchain.Compile(tree.Src, tree.Bin, treeRel, w.Scratch);
                string where = string.Join(", ", w.BundlesContaining(rel));
                if (err == null)
                    Console.WriteLine($"  compiled {rel}" + (where.Length > 0 ? $"  [{where}]" : ""));
                else
                {
                    errors++;
                    Console.WriteLine($"  FAILED   {rel}\n{Indent(err)}");
                }
            }
            if (errors > 0)
                throw new ToolException($"{errors} script(s) failed to compile; bundles not rebuilt.");
            if (toCompile.Count == 0)
                Console.WriteLine("No changed scripts; rebuilding bundles from the extracted ones.");

            Directory.CreateDirectory(w.Bat);
            var lists = Directory.GetFiles(w.Lists, "*.lst").OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList();
            for (int i = 0; i < lists.Count; i++)
            {
                Progress.Report(i, lists.Count, "Building script bundles");
                Toolchain.Batch(w.TreeOfBundle(Path.GetFileNameWithoutExtension(lists[i])).Bin, lists[i],
                                Path.Combine(w.Bat, Path.GetFileNameWithoutExtension(lists[i]) + ".bat"));
            }
            Console.WriteLine($"Bundles written to {w.Bat}. Next: dcotemod install");
            return 0;
        }

        /// <summary>With a hook that reads the mods folder (the DCoTE Launcher, or DCoTEHook): copies the changed bundles to
        /// mods\Scripts, where Vortex and other tools look too, and leaves the game's own files alone. Without one: the
        /// old way, backing up Scripts once and copying the bundles over it.</summary>
        public static int Install(Options opts)
        {
            var w = Workspace.From(opts);
            string game = DCoTEMods.Game.Locate(opts);
            var built = Directory.Exists(w.Bat) ? Directory.GetFiles(w.Bat, "*.bat") : Array.Empty<string>();
            // the Settings screen's values (settings.json) go in with the scripts, so the game uses them
            if (!opts.Flag("no-settings"))
                ModCommands.ApplySettings(w.Root, game, Console.WriteLine);
            if (built.Length == 0)
                throw new ToolException("nothing built - run 'dcotemod build' first.");
            if (!DCoTEMods.Game.HasModsHook(game))
                return InstallIntoScripts(game, built);
            ModCommands.CheckPackFiles(game, Console.WriteLine);   // a turned-off pack's files would hide the project's

            // a game folder from an older install: put its own bundles back first
            string scripts = DCoTEMods.Game.ScriptsDir(game);
            string backup = Path.Combine(scripts, DCoTEMods.Game.BackupFolder);
            if (Directory.Exists(backup))
            {
                foreach (string bat in DCoTEMods.Game.Bundles(backup))
                    File.Copy(bat, Path.Combine(scripts, Path.GetFileName(bat)), true);
                Directory.Delete(backup, true);
                Console.WriteLine("Put the game's own bundles back in Scripts (modded ones now go in the mods folder).");
            }
            RemoveInstalled(game);

            string modsScripts = Path.Combine(DCoTEMods.Game.ModsDir(game), "Scripts");
            var installed = new List<string>();
            int copied = 0;
            foreach (string bat in built.OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                Progress.Report(copied++, built.Length, "Installing script bundles");
                string name = Path.GetFileName(bat);
                if (FilesEqual(bat, Path.Combine(scripts, name)))
                    continue;   // unchanged: the game's own is used
                Directory.CreateDirectory(modsScripts);
                File.Copy(bat, Path.Combine(modsScripts, name), true);
                installed.Add(@"Scripts\" + name);
                Console.WriteLine("  installed (modded) mods\\Scripts\\" + name);
            }
            if (installed.Count > 0)
                File.WriteAllLines(DCoTEMods.Game.InstalledList(game), installed);
            Console.WriteLine(installed.Count == 0
                ? "Installed: all bundles match the originals."
                : $"Installed {installed.Count} modded bundle(s) in {modsScripts}. Undo with: dcotemod restore");
            return 0;
        }

        private static int InstallIntoScripts(string game, string[] built)
        {
            string scripts = DCoTEMods.Game.ScriptsDir(game);
            string backup = Path.Combine(scripts, DCoTEMods.Game.BackupFolder);
            if (!Directory.Exists(backup) || Directory.GetFiles(backup, "*.bat").Length == 0)
            {
                Directory.CreateDirectory(backup);
                Progress.Step("Backing up the original bundles");
                foreach (string bat in DCoTEMods.Game.Bundles(scripts))
                    File.Copy(bat, Path.Combine(backup, Path.GetFileName(bat)), false);
                Console.WriteLine($"Backed up the original bundles to {backup}");
            }
            int modded = 0, copied = 0;
            foreach (string bat in built.OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                Progress.Report(copied++, built.Length, "Installing script bundles");
                string name = Path.GetFileName(bat);
                string original = Path.Combine(backup, name);
                bool differs = !File.Exists(original) || !FilesEqual(bat, original);
                File.Copy(bat, Path.Combine(scripts, name), true);
                if (differs)
                {
                    modded++;
                    Console.WriteLine("  installed (modded) " + name);
                }
            }
            Console.WriteLine("No hook reads the mods folder (install the DCoTE Launcher or DCoTEHook), so the bundles were copied over Scripts.");
            Console.WriteLine(modded == 0
                ? "Installed: all bundles match the originals."
                : $"Installed {modded} modded bundle(s). Undo with: dcotemod restore");
            return 0;
        }

        /// <summary>Deletes the bundles the last install put in the mods folder.</summary>
        private static int RemoveInstalled(string game)
        {
            string list = DCoTEMods.Game.InstalledList(game);
            if (!File.Exists(list))
                return 0;
            int n = 0;
            foreach (string rel in File.ReadAllLines(list).Where(l => l.Trim().Length > 0))
            {
                string f = Path.Combine(DCoTEMods.Game.ModsDir(game), rel.Trim());
                if (File.Exists(f)) { File.Delete(f); n++; }
            }
            File.Delete(list);
            return n;
        }

        public static int Restore(Options opts)
        {
            string game = DCoTEMods.Game.Locate(opts);
            int removed = RemoveInstalled(game);
            if (removed > 0)
                Console.WriteLine($"Removed {removed} modded bundle(s) from the mods folder.");
            string scripts = DCoTEMods.Game.ScriptsDir(game);
            string backup = Path.Combine(scripts, DCoTEMods.Game.BackupFolder);
            if (Directory.Exists(backup))
            {
                foreach (string bat in DCoTEMods.Game.Bundles(backup))
                    File.Copy(bat, Path.Combine(scripts, Path.GetFileName(bat)), true);
                Console.WriteLine("Original scripts restored. (The backup stays in Scripts\\" + DCoTEMods.Game.BackupFolder + ".)");
            }
            else if (removed == 0)
                throw new ToolException("nothing to restore: no modded scripts are installed.");
            return 0;
        }

        public static int Status(Options opts)
        {
            var w = Workspace.From(opts);
            var changed = w.ChangedSources(out var added);
            foreach (string c in changed)
                Console.WriteLine($"  modified  {c}  [{string.Join(", ", w.BundlesContaining(c))}]");
            foreach (string a in added)
                Console.WriteLine($"  new       {a}  [{string.Join(", ", w.BundlesContaining(a))}]");
            if (changed.Count + added.Count == 0)
                Console.WriteLine("No changes.");
            return 0;
        }

        /// <summary>dcotemod originals --out DIR [--work W]: the game's own text of each script you changed, written
        /// to DIR at the same path (src\...), so a tool can compare it with yours. New scripts are listed as "new".
        /// The originals come from the mod packs' cache of the game's scripts (unpacked the first time).</summary>
        public static int Originals(Options opts)
        {
            var w = Workspace.From(opts);
            string game = DCoTEMods.Game.Locate(opts);
            string outDir = Path.GetFullPath(opts.Get("out") ?? throw new ToolException("--out is required"));
            var changed = w.ChangedSources(out var added);
            foreach (string a in added)
                Console.WriteLine("new\t" + a);
            if (changed.Count == 0)
                return 0;
            var builder = new ScriptBuilder(game, new ModLibrary(game).CacheDir, Console.WriteLine);
            var ansi = System.Text.Encoding.GetEncoding(1252);
            foreach (string c in changed)
            {
                var (tree, rel) = w.Locate(c);
                if (tree.Bundle != null)
                    continue;   // a bundle's own copy: compared with nothing
                if (!builder.Sources(rel.Replace(Path.DirectorySeparatorChar, '/')).TryGetValue("", out string original))
                    continue;
                string dest = Path.Combine(outDir, c);
                Directory.CreateDirectory(Path.GetDirectoryName(dest));
                File.WriteAllText(dest, original, ansi);
                Console.WriteLine("changed\t" + c);
            }
            return 0;
        }

        /// <summary>Round trip on the game's own scripts: unbatch+batch must give identical bundles,
        /// and decompile+compile is counted per script (identical, same size, failed). Each script that isn't
        /// identical is listed with what happened. --bundles FILE_OR_DIR checks those bundles instead of the game's.</summary>
        public static int Verify(Options opts)
        {
            string only = opts.Get("bundles");
            string scripts = only != null ? null : DCoTEMods.Game.OriginalScriptsDir(DCoTEMods.Game.Locate(opts));
            if (only != null && !File.Exists(only) && !Directory.Exists(only)) throw new ToolException($"no file or folder '{only}'");
            string tmp = Path.Combine(Path.GetTempPath(), "dcotemod-verify-" + Guid.NewGuid().ToString("N").Substring(0, 8));
            try
            {
                var w = new Workspace(tmp);
                int same = 0, diff = 0, bundlesDone = 0;
                var bats = (only == null ? DCoTEMods.Game.Bundles(scripts) : File.Exists(only) ? new[] { only } : DCoTEMods.Game.Bundles(only)).ToList();
                foreach (string bat in bats)
                {
                    Progress.Report(bundlesDone++, bats.Count, "Checking script bundles");
                    Toolchain.Unbatch(bat, w.Bin, w.Lists);
                    string lst = Path.Combine(w.Lists, Path.GetFileNameWithoutExtension(bat) + ".lst");
                    string rebuilt = Path.Combine(w.Bat, Path.GetFileName(bat));
                    Toolchain.Batch(w.Bin, lst, rebuilt);
                    bool eq = FilesEqual(bat, rebuilt);
                    if (eq) same++; else diff++;
                    Console.WriteLine($"  {(eq ? "identical" : "DIFFERS  ")}  {Path.GetFileName(bat)}");
                }
                Console.WriteLine($"Bundles: {same} identical, {diff} different after unbatch+batch.");

                var bins = Directory.GetFiles(w.Bin, "*.bin", SearchOption.AllDirectories).Select(f => Path.GetRelativePath(w.Bin, f)).ToList();
                string rebin = Path.Combine(tmp, "rebin");
                // several worker processes at once
                var items = bins.Select(rel => new[] { w.Bin, w.Src, rebin, rel }).ToList();
                var results = Workers.Run(Workers.RoundTrip, items, Path.Combine(tmp, "workers"), "Decompiling and recompiling scripts");
                var counts = results.GroupBy(r => r.Status).ToDictionary(g => g.Key, g => g.Count());
                foreach (var r in results.Where(r => r.Status != "identical" && r.Status != "today").OrderBy(r => bins[r.Index], StringComparer.OrdinalIgnoreCase))
                {
                    string what = r.Status switch
                    {
                        "size" => "recompiles to the same size, different bytes",
                        "different" => "recompiles to a different size",
                        "decompile" => "does not decompile: " + r.Error,
                        "compile" => "does not recompile: " + FirstError(r.Error),
                        _ => r.Status,
                    };
                    Console.WriteLine($"  {bins[r.Index].Replace('\\', '/')}: {what}");
                }
                int Count(string status) => counts.TryGetValue(status, out int n) ? n : 0;
                int ident = Count("identical"), size = Count("size"), other = Count("different"),
                    decFail = Count("decompile"), compFail = Count("compile"), today = Count("today");
                Console.WriteLine($"Scripts: {bins.Count} - {ident} recompile identical, {size} same size, {other} different, " +
                                  $"{decFail} did not decompile, {compFail} did not recompile" +
                                  (today > 0 ? $", {today} of the older function table recompile for today's game" : "") + ".");
                Console.WriteLine(diff == 0
                    ? "Tool chain OK: every bundle rebuilds byte for byte. A few scripts recompile differently or do not " +
                      "decompile; that is normal, and the build uses their original compiled code."
                    : "Tool chain problem: some bundles do not rebuild byte for byte (marked DIFFERS above).");
                return diff == 0 ? 0 : 1;
            }
            finally
            {
                try { Directory.Delete(tmp, true); } catch { /* temp */ }
            }
        }

        /// <summary>The compiler's first ERROR line, without the file it names, or the whole message if it has none.</summary>
        // The worker's log arrives on one line, so cut the first ERROR message at the next one, or at the compiler's own
        // progress lines that follow it.
        private static string FirstError(string log)
        {
            log ??= "";
            int at = log.IndexOf("ERROR:");
            if (at < 0) return log.Trim();
            string text = log.Substring(at + 6);
            foreach (string stop in new[] { "ERROR:", " Couldn't location ", " Script " })
            {
                int end = text.IndexOf(stop);
                if (end >= 0) text = text.Substring(0, end);
            }
            return text.Trim();
        }

        // ---- low level -----------------------------------------------------------------------

        public static int Unbatch(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string input = opts.Arg(0, "bat file or folder"), output = opts.Arg(1, "bin folder");
            string lists = opts.Get("lists", output);
            var bats = Directory.Exists(input) ? DCoTEMods.Game.Bundles(input) : new[] { input };
            foreach (string bat in bats)
            {
                Toolchain.Unbatch(bat, output, lists);
                Console.WriteLine("unbatched " + Path.GetFileName(bat));
            }
            return 0;
        }

        public static int Batch(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string bin = opts.Arg(0, "bin folder"), lst = opts.Arg(1, "lst file or folder"), output = opts.Arg(2, "output folder");
            var lists = Directory.Exists(lst) ? Directory.GetFiles(lst, "*.lst") : new[] { lst };
            foreach (string l in lists)
            {
                string bat = Path.Combine(output, Path.GetFileNameWithoutExtension(l) + ".bat");
                Toolchain.Batch(bin, l, bat);
                Console.WriteLine("wrote " + bat);
            }
            return 0;
        }

        public static int Decompile(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string bin = opts.Arg(0, "bin folder"), src = opts.Arg(1, "src folder");
            var files = opts.Positional.Skip(2).ToList();
            if (files.Count == 0)
                files = Directory.GetFiles(bin, "*.bin", SearchOption.AllDirectories).Select(f => Path.GetRelativePath(bin, f)).ToList();
            int failed = 0;
            foreach (string f in files)
            {
                string rel = Path.IsPathRooted(f) ? Path.GetRelativePath(bin, f) : f;
                string err = Toolchain.Decompile(bin, src, rel);
                if (err != null) { failed++; Console.WriteLine($"FAILED {rel}: {err}"); }
            }
            Console.WriteLine($"{files.Count - failed} decompiled, {failed} failed.");
            return failed == 0 ? 0 : 1;
        }

        public static int Compile(Options opts)
        {
            Toolchain.Verbose = opts.Flag("verbose");
            string src = opts.Arg(0, "src folder"), bin = opts.Arg(1, "bin folder");
            var files = opts.Positional.Skip(2).ToList();
            if (files.Count == 0)
                files = Directory.GetFiles(src, "*.hfs", SearchOption.AllDirectories).Select(f => Path.GetRelativePath(src, f)).ToList();
            string scratch = Path.Combine(Path.GetTempPath(), "dcotemod-compile");
            int failed = 0;
            foreach (string f in files)
            {
                string rel = Path.IsPathRooted(f) ? Path.GetRelativePath(src, f) : f;
                string err = Toolchain.Compile(src, bin, rel, scratch);
                if (err != null) { failed++; Console.WriteLine($"FAILED {rel}\n{Indent(err)}"); }
            }
            Console.WriteLine($"{files.Count - failed} compiled, {failed} failed.");
            return failed == 0 ? 0 : 1;
        }

        public static int Disasm(Options opts)
        {
            Console.Write(Disassembler.Disassemble(opts.Arg(0, ".bin file")));
            return 0;
        }

        public static int Functions(Options opts)
        {
            if (opts.Flag("signatures"))
                return ScriptSignatures.Run(opts);
            string filter = opts.Positional.FirstOrDefault();
            string csv = Path.Combine(Toolchain.ToolDir, "functiontable.csv");
            foreach (string line in File.ReadLines(csv))
            {
                string[] p = line.Split(',');
                if (p.Length < 2 || p[0].StartsWith("//"))
                    continue;
                if (filter == null || p[0].Contains(filter, StringComparison.OrdinalIgnoreCase))
                    Console.WriteLine($"{p[1],5}  {p[0]}");
            }
            return 0;
        }

        // ---- helpers -------------------------------------------------------------------------

        internal static bool FilesEqual(string a, string b)
        {
            var fa = new FileInfo(PortableIO.Fs.P(a));
            var fb = new FileInfo(PortableIO.Fs.P(b));
            if (!fa.Exists || !fb.Exists || fa.Length != fb.Length)
                return false;
            return File.ReadAllBytes(a).AsSpan().SequenceEqual(File.ReadAllBytes(b));
        }

        private static string Indent(string s) => string.Join("\n", s.Split('\n').Select(l => "      " + l.TrimEnd('\r')));
    }
}
