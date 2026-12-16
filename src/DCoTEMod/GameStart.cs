// DCoTE-mods - starts the game on Windows the way the DCoTE Launcher's Play does (0.6.9, launcher #184): through the
// shell from its Engine folder, then checks that the launcher's fixes (CoCHD.asi) run in it, starts it once more when
// they don't, and writes what it saw to Engine\launcher-start.log, the file the launcher writes for its own starts.
using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;

namespace DCoTEMods
{
    internal static class GameStart
    {
        public enum Hook { Started, LoadedNotStarted, NotLoaded, Unknown }

        public static bool Missing(Hook hook) => hook == Hook.NotLoaded || hook == Hook.LoadedNotStarted;

        /// <summary>Starts exe from engine. With checkHook (the game itself, with CoCHD.asi in Engine\scripts), checks the
        /// fixes run once its window opens and starts it again once if they don't. Returns the running game, or null.</summary>
        public static Process Start(string exe, string engine, bool checkHook, out Hook hook, out bool shown)
        {
            var log = new StringBuilder();
            if (checkHook)
                Report(log, engine);
            // A compatibility layer passed down in __COMPAT_LAYER (for example from a launcher that its setup opened after
            // an update) can make Windows load System32's dinput8.dll before Engine's, so the fixes never load
            // (launcher #184). The game is started without it, as the launcher does from 0.6.10.
            Environment.SetEnvironmentVariable("__COMPAT_LAYER", null);
            var game = Launch(exe, engine, false, out string how);
            var clock = Stopwatch.StartNew();
            var modules = Array.Empty<string>();
            shown = WaitForWindow(game, ref modules);
            hook = shown && checkHook ? CheckHook(game, engine, ref modules) : Hook.Unknown;
            if (!checkHook)
                return game;
            Attempt(log, 1, how, game, clock, shown, hook, modules);
            // a game whose window opened without the fixes is still at its intro: close it and start it once more
            if (shown && Missing(hook))
            {
                Console.WriteLine("The game started without the DCoTE Launcher's fixes (CoCHD.asi), so it is starting again.");
                try
                {
                    game.Kill();
                    game.WaitForExit(10000);
                }
                catch (InvalidOperationException) { }
                catch (System.ComponentModel.Win32Exception) { }
                game.Dispose();
                // the second start goes through Explorer, which passes on nothing of the program that started dcotemod
                game = Launch(exe, engine, true, out how);
                clock = Stopwatch.StartNew();
                modules = Array.Empty<string>();
                shown = WaitForWindow(game, ref modules);
                hook = shown ? CheckHook(game, engine, ref modules) : Hook.Unknown;
                Attempt(log, 2, how, game, clock, shown, hook, modules);
            }
            string file = Path.Combine(engine, "launcher-start.log");
            try { System.IO.File.WriteAllText(file, log.ToString(), new UTF8Encoding(false)); }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { }
            if (shown && Missing(hook))
                Console.Error.WriteLine("WARNING: the game is running without the DCoTE Launcher's fixes (CoCHD.asi). " +
                                        "Close it and try again. Startup details are in " + file);
            return game;
        }

        /// <summary>Deletes a multiplayer session left from a Host or Join, as the launcher's Play does, so this start is a
        /// game on its own. Not while the game runs: it may be that session's game.</summary>
        public static void ClearSession(string engine)
        {
            if (Process.GetProcessesByName("CoCMainWin32").Length != 0)
                return;
            foreach (string name in new[] { "multiplayer-status.txt", "multiplayer-session.txt" })
            {
                try { System.IO.File.Delete(Path.Combine(engine, name)); }
                catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { }
            }
        }

        /// <summary>Starts the game. A program that prefers Windows' own DLLs (the image load policy PreferSystem32Images)
        /// passes that on to all it starts, and then the game loads System32's dinput8.dll and never its own, which loads
        /// the fixes (launcher #184). Windows keeps that policy even when the game is created with it off
        /// (tests/run-start.ps1 shows both), so then Explorer, which doesn't have it, starts the game. Otherwise dcotemod
        /// creates it, with the policy off. With fromExplorer (a second start), Explorer starts it too. When neither
        /// works, the Windows shell does. how: the way it was started.</summary>
        private static Process Launch(string exe, string engine, bool fromExplorer, out string how)
        {
            AllowSetForegroundWindow(-1);   // ASFW_ANY: the game needs the foreground at startup
            if (fromExplorer || PrefersSystem32(Environment.ProcessId))
            {
                var started = FromExplorer(exe);
                if (started != null)
                {
                    how = fromExplorer ? "through Explorer" : "through Explorer, as dcotemod prefers Windows' own DLLs";
                    return started;
                }
                how = "through the Windows shell (Explorer started no game in 15 seconds)";
                return Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = engine, UseShellExecute = true });
            }
            var created = WithOwnDlls(exe, engine, out int error);
            if (created != null)
            {
                how = "by dcotemod, with Windows' own DLLs not preferred";
                return created;
            }
            how = "through the Windows shell (dcotemod could not start it itself: error " + error + ")";
            return Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = engine, UseShellExecute = true });
        }

        /// <summary>Whether a process has the image load policy that prefers System32's DLLs.</summary>
        private static bool PrefersSystem32(int pid)
        {
            IntPtr handle = OpenProcess(0x1000 /* PROCESS_QUERY_LIMITED_INFORMATION */, false, pid);
            if (handle == IntPtr.Zero)
                return false;
            try { return GetProcessMitigationPolicy(handle, 10, out int flags, new UIntPtr(4)) && (flags & 4) != 0; }
            finally { CloseHandle(handle); }
        }

        /// <summary>Creates the game with the image load policy that prefers System32's DLLs turned off
        /// (PROCESS_CREATION_MITIGATION_POLICY_IMAGE_LOAD_PREFER_SYSTEM32_ALWAYS_OFF). Null, with Windows' error, when it
        /// can't: a game that asks to run as administrator, say.</summary>
        private static Process WithOwnDlls(string exe, string engine, out int error)
        {
            error = 0;
            IntPtr list = IntPtr.Zero, value = IntPtr.Zero;
            try
            {
                IntPtr size = IntPtr.Zero;
                InitializeProcThreadAttributeList(IntPtr.Zero, 1, 0, ref size);
                list = Marshal.AllocHGlobal(size);
                if (!InitializeProcThreadAttributeList(list, 1, 0, ref size))
                {
                    error = Marshal.GetLastWin32Error();
                    Marshal.FreeHGlobal(list);
                    list = IntPtr.Zero;
                    return null;
                }
                value = Marshal.AllocHGlobal(8);
                Marshal.WriteInt64(value, 2L << 60);
                if (!UpdateProcThreadAttribute(list, 0, new IntPtr(0x20007) /* PROC_THREAD_ATTRIBUTE_MITIGATION_POLICY */,
                        value, new IntPtr(8), IntPtr.Zero, IntPtr.Zero))
                {
                    error = Marshal.GetLastWin32Error();
                    return null;
                }
                var si = new STARTUPINFOEX { cb = Marshal.SizeOf<STARTUPINFOEX>(), lpAttributeList = list };
                if (!CreateProcessW(exe, new StringBuilder("\"" + exe + "\""), IntPtr.Zero, IntPtr.Zero, false,
                        0x80000 /* EXTENDED_STARTUPINFO_PRESENT */, IntPtr.Zero, engine, ref si, out PROCESS_INFORMATION pi))
                {
                    error = Marshal.GetLastWin32Error();
                    return null;
                }
                CloseHandle(pi.hThread);
                try
                {
                    var game = Process.GetProcessById(pi.dwProcessId);
                    _ = game.Handle;   // held, so its exit code can be read once it has exited
                    return game;
                }
                catch (Exception e) when (e is ArgumentException || e is InvalidOperationException || e is System.ComponentModel.Win32Exception)
                {
                    return null;   // it has exited already
                }
                finally { CloseHandle(pi.hProcess); }
            }
            finally
            {
                if (list != IntPtr.Zero)
                {
                    DeleteProcThreadAttributeList(list);
                    Marshal.FreeHGlobal(list);
                }
                if (value != IntPtr.Zero)
                    Marshal.FreeHGlobal(value);
            }
        }

        /// <summary>Has Explorer start the game, as a double-click there does, and finds it: a game process that wasn't
        /// running before, within 15 seconds. Null when none comes.</summary>
        private static Process FromExplorer(string exe)
        {
            string name = Path.GetFileNameWithoutExtension(exe);
            var before = new System.Collections.Generic.HashSet<int>(Process.GetProcessesByName(name).Select(p => p.Id));
            try
            {
                using var explorer = Process.Start(new ProcessStartInfo(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe"))
                    { Arguments = "\"" + exe + "\"", UseShellExecute = false });
            }
            catch (System.ComponentModel.Win32Exception) { return null; }
            var until = DateTime.Now.AddSeconds(15);
            while (DateTime.Now < until)
            {
                foreach (var p in Process.GetProcessesByName(name))
                {
                    if (!before.Contains(p.Id))
                        return p;
                    p.Dispose();
                }
                System.Threading.Thread.Sleep(200);
            }
            return null;
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        private struct STARTUPINFOEX
        {
            public int cb;
            public string lpReserved, lpDesktop, lpTitle;
            public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
            public short wShowWindow, cbReserved2;
            public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError, lpAttributeList;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }

        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern bool CreateProcessW(string app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, int flags,
            IntPtr env, string dir, ref STARTUPINFOEX si, out PROCESS_INFORMATION pi);
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool InitializeProcThreadAttributeList(IntPtr list, int count, int flags, ref IntPtr size);
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool UpdateProcThreadAttribute(IntPtr list, int flags, IntPtr attribute, IntPtr value, IntPtr size,
            IntPtr previous, IntPtr returned);
        [DllImport("kernel32.dll")]
        private static extern void DeleteProcThreadAttributeList(IntPtr list);

        /// <summary>Waits up to 20 seconds for the game's window and brings it to the front. Notes the game's DLLs on the way.</summary>
        private static bool WaitForWindow(Process game, ref string[] modules)
        {
            var until = DateTime.Now.AddSeconds(20);
            while (game != null && !game.HasExited && DateTime.Now < until)
            {
                if (modules.Length == 0)
                    modules = ModulesOf(game);
                game.Refresh();
                if (game.MainWindowHandle != IntPtr.Zero)
                {
                    SetForegroundWindow(game.MainWindowHandle);
                    return true;
                }
                System.Threading.Thread.Sleep(100);
            }
            return false;
        }

        /// <summary>Whether CoCHD.asi runs in the game, whose window has opened. From the launcher's 0.6.9 the hook makes
        /// the events Local\CoCHD.loaded.&lt;pid&gt; and Local\CoCHD.started.&lt;pid&gt;; an older one makes none, and then the game's
        /// DLL list, read for 3 seconds, has to hold it.</summary>
        private static Hook CheckHook(Process game, string engine, ref string[] modules)
        {
            bool listed = false, read = false;
            var until = DateTime.Now.AddSeconds(3);
            while (!game.HasExited)
            {
                if (Marked(game.Id, "started"))
                    return Hook.Started;
                var now = ModulesOf(game);
                if (now.Length > 0)
                {
                    modules = now;
                    read = true;
                    listed |= now.Any(IsHook);
                }
                if (DateTime.Now >= until)
                    break;
                System.Threading.Thread.Sleep(200);
            }
            if (game.HasExited)
                return Hook.Unknown;
            if (Marked(game.Id, "loaded"))   // Steam's copy starts the fixes later
                return System.IO.File.Exists(Path.Combine(engine, "steam_api.dll")) ? Hook.Unknown : Hook.LoadedNotStarted;
            if (listed)
                return Hook.Started;
            return read ? Hook.NotLoaded : Hook.Unknown;
        }

        private static bool IsHook(string module) => module.EndsWith(@"\CoCHD.asi", StringComparison.OrdinalIgnoreCase);

        // ---- Engine\launcher-start.log, in the launcher's words --------------------------------------------------

        private static string Stamp(DateTime t) => t.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);

        private static string Describe(string path)
        {
            if (!System.IO.File.Exists(path))
                return "missing";
            string text = new FileInfo(path).Length + " bytes, " + Stamp(System.IO.File.GetLastWriteTime(path));
            try
            {
                string version = FileVersionInfo.GetVersionInfo(path).FileVersion;
                if (!string.IsNullOrEmpty(version))
                    text += ", version " + version;
            }
            catch (Exception) { }
            return text;
        }

        private static void Report(StringBuilder log, string engine)
        {
            log.Append("Game start from Mod Studio (dcotemod run), ").Append(Stamp(DateTime.Now)).Append("\r\n");
            log.Append("dcotemod ").Append(Assembly.GetExecutingAssembly().GetName().Version?.ToString(3))
               .Append(", game ").Append(Path.Combine(engine, "CoCMainWin32.exe")).Append("\r\n");
            log.Append("dcotemod command line: ").Append(Environment.CommandLine).Append("\r\n");
            string layer = Environment.GetEnvironmentVariable("__COMPAT_LAYER");
            if (!string.IsNullOrEmpty(layer))
                log.Append("__COMPAT_LAYER: ").Append(layer).Append(" (cleared for the game)\r\n");
            log.Append("dcotemod started by: ").Append(Parents(Environment.ProcessId)).Append("\r\n");
            string folder = DllDirectory();
            log.Append("dcotemod's DLL folder (SetDllDirectory): ").Append(folder.Length > 0 ? folder : "none").Append("\r\n");
            log.Append("dcotemod's DLL policy: ").Append(ImageLoadPolicy(Environment.ProcessId)).Append("\r\n");
            foreach (string rel in new[] { "dinput8.dll", @"scripts\CoCHD.asi", @"scripts\CoCHD.ini", "multiplayer-session.txt" })
                log.Append(rel).Append(": ").Append(Describe(Path.Combine(engine, rel))).Append("\r\n");
        }

        private static void Attempt(StringBuilder log, int attempt, string how, Process game, Stopwatch clock, bool shown, Hook hook, string[] modules)
        {
            log.Append("\r\nStart ").Append(attempt).Append(", ").Append(how).Append(": ");
            if (game == null)
            {
                log.Append("Windows started no game process\r\n");
                return;
            }
            log.Append("game process ").Append(game.Id).Append(", ");
            if (!shown)
                log.Append(game.HasExited ? "exited before its window opened" : "its window didn't open in 20 seconds");
            else
                log.Append("window open after ").Append(clock.Elapsed.TotalSeconds.ToString("0.0", CultureInfo.InvariantCulture)).Append(" seconds");
            log.Append("\r\nFixes (CoCHD.asi): ").Append(
                hook == Hook.Started ? "running" :
                hook == Hook.LoadedNotStarted ? "loaded, but they did not start" :
                hook == Hook.NotLoaded ? "NOT loaded" : "could not be checked").Append("\r\n");
            if (game.HasExited)
            {
                try { log.Append("Exit code: ").Append(game.ExitCode).Append("\r\n"); }
                catch (InvalidOperationException) { log.Append("Exit code: unknown\r\n"); }
            }
            else
                log.Append("Game's DLL policy: ").Append(ImageLoadPolicy(game.Id)).Append("\r\n");
            // the game's own dinput8.dll loads the fixes, and d3dx9_28.dll is the game's too: from System32, the game
            // looked in Windows' folder before its own (launcher #184)
            if (modules.Length > 0)
                foreach (string dll in new[] { @"\dinput8.dll", @"\d3dx9_28.dll" })
                {
                    var found = modules.Where(m => m.EndsWith(dll, StringComparison.OrdinalIgnoreCase)).ToArray();
                    log.Append(dll.Substring(1)).Append(": ").Append(found.Length == 0 ? "not loaded" : string.Join(", ", found))
                       .Append(found.Any(m => IsOwn(m, game)) ? " (the game's own)" : found.Length > 0 ? " (NOT the game's own)" : "")
                       .Append("\r\n");
                }
            log.Append("Game modules:\r\n");
            if (modules.Length == 0)
                log.Append("  none could be read\r\n");
            foreach (string module in modules)
                log.Append("  ").Append(module).Append("\r\n");
        }

        /// <summary>Whether a DLL of the game is in the game's own folder.</summary>
        private static bool IsOwn(string module, Process game)
        {
            try
            {
                string folder = Path.GetDirectoryName(game.MainModule?.FileName ?? "") ?? "";
                return folder.Length > 0 && string.Equals(Path.GetDirectoryName(module), folder, StringComparison.OrdinalIgnoreCase);
            }
            catch (Exception) { return !module.StartsWith(Environment.GetFolderPath(Environment.SpecialFolder.Windows), StringComparison.OrdinalIgnoreCase); }
        }

        // ---- Windows ----------------------------------------------------------------------------------------------

        /// <summary>The programs that started this one, nearest first, as "name (id) < name (id)", up to four.</summary>
        private static string Parents(int pid)
        {
            var parent = new System.Collections.Generic.Dictionary<int, int>();
            var name = new System.Collections.Generic.Dictionary<int, string>();
            IntPtr snapshot = CreateToolhelp32Snapshot(2 /* TH32CS_SNAPPROCESS */, 0);
            if (snapshot == IntPtr.Zero || snapshot == new IntPtr(-1))
                return "unknown";
            try
            {
                var e = new PROCESSENTRY32W { dwSize = Marshal.SizeOf<PROCESSENTRY32W>() };
                for (bool ok = Process32FirstW(snapshot, ref e); ok; ok = Process32NextW(snapshot, ref e))
                {
                    parent[e.th32ProcessID] = e.th32ParentProcessID;
                    name[e.th32ProcessID] = e.szExeFile;
                }
            }
            finally { CloseHandle(snapshot); }
            var chain = new System.Collections.Generic.List<string>();
            for (int id = pid; chain.Count < 4 && parent.TryGetValue(id, out int up) && up != 0 && up != id; id = up)
            {
                if (!name.TryGetValue(up, out string exe))
                {
                    chain.Add("a program that has exited (" + up + ")");
                    break;
                }
                chain.Add(exe + " (" + up + ")");
            }
            return chain.Count == 0 ? "unknown" : string.Join(" < ", chain);
        }

        /// <summary>The DLL folder this process set (SetDllDirectory), "" for none.</summary>
        private static string DllDirectory()
        {
            var buffer = new StringBuilder(1024);
            return GetDllDirectoryW(buffer.Capacity, buffer) > 0 ? buffer.ToString() : "";
        }

        /// <summary>How Windows picks the DLLs of a process (its image load policy). "prefers Windows' own DLLs" makes the
        /// game load System32's dinput8.dll instead of its own, and then the fixes don't load (launcher #184).</summary>
        public static string ImageLoadPolicy(int pid)
        {
            IntPtr handle = OpenProcess(0x1000 /* PROCESS_QUERY_LIMITED_INFORMATION */, false, pid);
            if (handle == IntPtr.Zero)
                return "could not be read (error " + Marshal.GetLastWin32Error() + ")";
            try
            {
                if (!GetProcessMitigationPolicy(handle, 10 /* ProcessImageLoadPolicy */, out int flags, new UIntPtr(4)))
                    return "could not be read (error " + Marshal.GetLastWin32Error() + ")";
                if (flags == 0)
                    return "normal";
                var parts = new System.Collections.Generic.List<string>();
                if ((flags & 1) != 0) parts.Add("no DLLs from other computers");
                if ((flags & 2) != 0) parts.Add("no low-integrity DLLs");
                if ((flags & 4) != 0) parts.Add("prefers Windows' own DLLs");
                return string.Join(", ", parts) + " (0x" + flags.ToString("X", CultureInfo.InvariantCulture) + ")";
            }
            finally { CloseHandle(handle); }
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        private struct PROCESSENTRY32W
        {
            public int dwSize, cntUsage, th32ProcessID;
            public IntPtr th32DefaultHeapID;
            public int th32ModuleID, cntThreads, th32ParentProcessID, pcPriClassBase, dwFlags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szExeFile;
        }

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr CreateToolhelp32Snapshot(int flags, int pid);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        private static extern bool Process32FirstW(IntPtr snapshot, ref PROCESSENTRY32W entry);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        private static extern bool Process32NextW(IntPtr snapshot, ref PROCESSENTRY32W entry);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetDllDirectoryW(int length, StringBuilder buffer);
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr OpenProcess(int access, bool inherit, int pid);
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool GetProcessMitigationPolicy(IntPtr process, int policy, out int flags, UIntPtr size);

        /// <summary>Whether the hook made its event Local\CoCHD.&lt;what&gt;.&lt;pid&gt; (access denied: it exists).</summary>
        private static bool Marked(int pid, string what)
        {
            IntPtr handle = OpenEventW(0x00100000 /* SYNCHRONIZE */, false, @"Local\CoCHD." + what + "." + pid);
            if (handle != IntPtr.Zero)
            {
                CloseHandle(handle);
                return true;
            }
            return Marshal.GetLastWin32Error() == 5;      // ERROR_ACCESS_DENIED
        }

        /// <summary>The game's DLLs, 32-bit ones included (LIST_MODULES_ALL), or none when they can't be read.</summary>
        private static string[] ModulesOf(Process process)
        {
            var names = new System.Collections.Generic.List<string>();
            try
            {
                var modules = new IntPtr[1024];
                if (EnumProcessModulesEx(process.Handle, modules, modules.Length * IntPtr.Size, out int needed, 3))
                {
                    var name = new StringBuilder(1024);
                    for (int i = 0; i < Math.Min(needed / IntPtr.Size, modules.Length); i++)
                        if (GetModuleFileNameExW(process.Handle, modules[i], name, name.Capacity) > 0)
                            names.Add(name.ToString());
                }
            }
            catch (Exception) { }
            return names.ToArray();
        }

        [DllImport("user32.dll")]
        private static extern bool AllowSetForegroundWindow(int processId);
        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr hWnd);
        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern IntPtr OpenEventW(int access, bool inherit, string name);
        [DllImport("kernel32.dll")]
        private static extern bool CloseHandle(IntPtr handle);
        [DllImport("psapi.dll", SetLastError = true)]
        private static extern bool EnumProcessModulesEx(IntPtr process, [Out] IntPtr[] modules, int size, out int needed, int filter);
        [DllImport("psapi.dll", CharSet = CharSet.Unicode)]
        private static extern int GetModuleFileNameExW(IntPtr process, IntPtr module, StringBuilder name, int size);
    }
}
