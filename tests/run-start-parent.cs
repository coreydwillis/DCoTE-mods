// For tests/run-start.ps1 (launcher #184): starts a program the way a program with a changed DLL search starts it, so
// the test can see whether that change reaches the game that dcotemod run starts.
//   run-start-parent.exe <how> <program> [arguments...]
// how: none, prefer-system32 (the program is created with the image load policy that prefers Windows' own DLLs),
// self-prefer-system32 (this program takes that policy, then starts it), dll-folder (SetDllDirectory to System32),
// default-folders (SetDefaultDllDirectories to System32 only).
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

static class RunStartParent
{
    static int Main(string[] args)
    {
        string how = args[0], program = args[1];
        var line = new StringBuilder("\"" + program + "\"");
        for (int i = 2; i < args.Length; i++)
            line.Append(" \"").Append(args[i].Replace("\"", "\\\"")).Append("\"");
        if (how == "self-prefer-system32")
        {
            int flags = 4;   // PreferSystem32Images
            if (!SetProcessMitigationPolicy(10, ref flags, new UIntPtr(4)))
                throw new Win32Exception();
        }
        else if (how == "dll-folder")
        {
            if (!SetDllDirectoryW(Environment.SystemDirectory))
                throw new Win32Exception();
        }
        else if (how == "default-folders")
        {
            if (!SetDefaultDllDirectories(0x800))   // LOAD_LIBRARY_SEARCH_SYSTEM32
                throw new Win32Exception();
        }
        else if (how != "none" && how != "prefer-system32")
            throw new ArgumentException("unknown: " + how);
        return Start(line.ToString(), how == "prefer-system32");
    }

    static int Start(string commandLine, bool preferSystem32)
    {
        var si = new STARTUPINFOEX();
        si.cb = Marshal.SizeOf(typeof(STARTUPINFOEX));
        IntPtr list = IntPtr.Zero, value = IntPtr.Zero;
        int creation = 0;
        if (preferSystem32)
        {
            IntPtr size = IntPtr.Zero;
            InitializeProcThreadAttributeList(IntPtr.Zero, 1, 0, ref size);
            list = Marshal.AllocHGlobal(size);
            if (!InitializeProcThreadAttributeList(list, 1, 0, ref size))
                throw new Win32Exception();
            value = Marshal.AllocHGlobal(8);
            Marshal.WriteInt64(value, 1L << 60);   // PROCESS_CREATION_MITIGATION_POLICY_IMAGE_LOAD_PREFER_SYSTEM32_ALWAYS_ON
            if (!UpdateProcThreadAttribute(list, 0, new IntPtr(0x20007) /* MITIGATION_POLICY */, value, new IntPtr(8), IntPtr.Zero, IntPtr.Zero))
                throw new Win32Exception();
            si.lpAttributeList = list;
            creation = 0x80000;   // EXTENDED_STARTUPINFO_PRESENT
        }
        PROCESS_INFORMATION pi;
        if (!CreateProcessW(null, new StringBuilder(commandLine), IntPtr.Zero, IntPtr.Zero, false, creation, IntPtr.Zero, null, ref si, out pi))
            throw new Win32Exception();
        WaitForSingleObject(pi.hProcess, 0xFFFFFFFF);
        int code;
        GetExitCodeProcess(pi.hProcess, out code);
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
        return code;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct STARTUPINFOEX
    {
        public int cb;
        public string lpReserved, lpDesktop, lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2;
        public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError, lpAttributeList;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool CreateProcessW(string app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, int flags, IntPtr env, string dir, ref STARTUPINFOEX si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool InitializeProcThreadAttributeList(IntPtr list, int count, int flags, ref IntPtr size);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool UpdateProcThreadAttribute(IntPtr list, int flags, IntPtr attribute, IntPtr value, IntPtr size, IntPtr previous, IntPtr returned);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetProcessMitigationPolicy(int policy, ref int flags, UIntPtr size);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool SetDllDirectoryW(string folder);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetDefaultDllDirectories(int flags);
    [DllImport("kernel32.dll")]
    static extern uint WaitForSingleObject(IntPtr handle, uint ms);
    [DllImport("kernel32.dll")]
    static extern bool GetExitCodeProcess(IntPtr handle, out int code);
    [DllImport("kernel32.dll")]
    static extern bool CloseHandle(IntPtr handle);
}
