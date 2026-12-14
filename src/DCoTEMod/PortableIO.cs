// DCoTE-mods - file access that works the same on Windows, macOS and Linux.
//
// The game, sucklead's tools and this tool all name files the Windows way: backslashes between folders, and any
// mix of upper and lower case ("Resources\PC\Shaders" for a folder named "Resources/PC/SHADERS"). On Windows that
// is fine. On macOS and Linux a backslash is an ordinary character in a file name, and Linux file names are case
// sensitive, so the same names would miss.
//
// The global aliases below make every "File." and "Directory." call in this program, sucklead's sources included,
// go through PortableIO.File and PortableIO.Directory. On Windows they hand the call straight to System.IO. On other
// systems they first turn backslashes into slashes and find each part of the path whatever its case, so sucklead's
// code builds unchanged and every platform reads and writes the same files.
global using File = DCoTEMods.PortableIO.File;
global using Directory = DCoTEMods.PortableIO.Directory;
// and every "Path." call: off Windows, System.IO's takes "Backgrounds\01_house\NifExport.pc.naf" for one long file name
global using Path = DCoTEMods.PortableIO.Path;

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using IOFile = System.IO.File;
using IODirectory = System.IO.Directory;
using IOPath = System.IO.Path;

namespace DCoTEMods.PortableIO
{
    internal static class Fs
    {
        public static readonly bool IsWindows = OperatingSystem.IsWindows();

        /// <summary>The path as this system names it: on Windows unchanged; elsewhere with slashes, and with each
        /// part that exists on disk spelled as it is there.</summary>
        public static string P(string path)
        {
            if (IsWindows || string.IsNullOrEmpty(path))
                return path;
            path = path.Replace('\\', '/');
            if (IOFile.Exists(path) || IODirectory.Exists(path))
                return path;
            return MatchCase(path);
        }

        /// <summary>Walks the path one part at a time, taking the spelling on disk for each part that exists in
        /// another case. The parts after the first one that does not exist are kept as given.</summary>
        private static string MatchCase(string path)
        {
            bool rooted = path.StartsWith("/");
            string[] parts = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
            string cur = rooted ? "/" : "";
            for (int i = 0; i < parts.Length; i++)
            {
                string part = parts[i];
                string next = cur.Length == 0 ? part : Path.Combine(cur, part);
                if (part == "." || part == ".." || IOFile.Exists(next) || IODirectory.Exists(next))
                {
                    cur = next;
                    continue;
                }
                string dir = cur.Length == 0 ? "." : cur;
                string found = null;
                if (IODirectory.Exists(dir))
                {
                    foreach (string e in IODirectory.EnumerateFileSystemEntries(dir))
                    {
                        string name = Path.GetFileName(e);
                        if (string.Equals(name, part, StringComparison.OrdinalIgnoreCase))
                        {
                            found = name;
                            break;
                        }
                    }
                }
                if (found == null)
                    return Join(cur, parts, i);
                cur = cur.Length == 0 ? found : Path.Combine(cur, found);
            }
            return cur;
        }

        private static string Join(string cur, string[] parts, int from)
        {
            string rest = string.Join("/", parts, from, parts.Length - from);
            return cur.Length == 0 ? rest : Path.Combine(cur, rest);
        }

        /// <summary>For writes: makes the file's folder first. sucklead's tools make the folder from the name before
        /// it is turned into this system's path, so off Windows that folder can be missing.</summary>
        public static string ForWrite(string path)
        {
            string p = P(path);
            if (!IsWindows)
            {
                string dir = Path.GetDirectoryName(p);
                if (!string.IsNullOrEmpty(dir))
                    IODirectory.CreateDirectory(dir);
            }
            return p;
        }
    }

    /// <summary>System.IO.Path for names with either kind of slash. The parts of a name are found in both; a path that
    /// is only joined keeps the slashes it had, and File and Directory read those.</summary>
    internal static class Path
    {
        private static string S(string path) => Fs.IsWindows ? path : path?.Replace('\\', '/');

        public static readonly char DirectorySeparatorChar = IOPath.DirectorySeparatorChar;
        public static string GetFileName(string path) => IOPath.GetFileName(S(path));
        public static string GetFileNameWithoutExtension(string path) => IOPath.GetFileNameWithoutExtension(S(path));
        public static string GetDirectoryName(string path) => IOPath.GetDirectoryName(S(path));
        public static string GetExtension(string path) => IOPath.GetExtension(S(path));
        public static string GetPathRoot(string path) => IOPath.GetPathRoot(S(path));
        public static bool IsPathRooted(string path) => IOPath.IsPathRooted(S(path));
        public static string GetFullPath(string path) => IOPath.GetFullPath(S(path));
        public static string GetRelativePath(string from, string path) => IOPath.GetRelativePath(S(from), S(path));
        public static string ChangeExtension(string path, string extension) => IOPath.ChangeExtension(path, extension);
        public static string TrimEndingDirectorySeparator(string path) => IOPath.TrimEndingDirectorySeparator(S(path));
        public static string Combine(params string[] parts) => IOPath.Combine(parts);
        public static string GetTempPath() => IOPath.GetTempPath();
        public static char[] GetInvalidFileNameChars() => IOPath.GetInvalidFileNameChars();
    }

    internal static class File
    {
        public static bool Exists(string path) => IOFile.Exists(Fs.P(path));
        public static byte[] ReadAllBytes(string path) => IOFile.ReadAllBytes(Fs.P(path));
        public static string ReadAllText(string path) => IOFile.ReadAllText(Fs.P(path));
        public static string ReadAllText(string path, Encoding encoding) => IOFile.ReadAllText(Fs.P(path), encoding);
        public static string[] ReadAllLines(string path) => IOFile.ReadAllLines(Fs.P(path));
        public static string[] ReadAllLines(string path, Encoding encoding) => IOFile.ReadAllLines(Fs.P(path), encoding);
        public static IEnumerable<string> ReadLines(string path) => IOFile.ReadLines(Fs.P(path));
        public static IEnumerable<string> ReadLines(string path, Encoding encoding) => IOFile.ReadLines(Fs.P(path), encoding);
        public static void WriteAllBytes(string path, byte[] bytes) => IOFile.WriteAllBytes(Fs.ForWrite(path), bytes);
        public static void WriteAllText(string path, string contents) => IOFile.WriteAllText(Fs.ForWrite(path), contents);
        public static void WriteAllText(string path, string contents, Encoding encoding) => IOFile.WriteAllText(Fs.ForWrite(path), contents, encoding);
        public static void WriteAllLines(string path, IEnumerable<string> contents) => IOFile.WriteAllLines(Fs.ForWrite(path), contents);
        public static void WriteAllLines(string path, IEnumerable<string> contents, Encoding encoding) => IOFile.WriteAllLines(Fs.ForWrite(path), contents, encoding);
        public static void WriteAllLines(string path, string[] contents) => IOFile.WriteAllLines(Fs.ForWrite(path), contents);
        public static void WriteAllLines(string path, string[] contents, Encoding encoding) => IOFile.WriteAllLines(Fs.ForWrite(path), contents, encoding);
        public static void AppendAllText(string path, string contents) => IOFile.AppendAllText(Fs.ForWrite(path), contents);
        public static void AppendAllLines(string path, IEnumerable<string> contents) => IOFile.AppendAllLines(Fs.ForWrite(path), contents);
        public static void Delete(string path) => IOFile.Delete(Fs.P(path));
        public static void Copy(string source, string dest) => IOFile.Copy(Fs.P(source), Fs.ForWrite(dest));
        public static void Copy(string source, string dest, bool overwrite) => IOFile.Copy(Fs.P(source), Fs.ForWrite(dest), overwrite);
        public static void Move(string source, string dest) => IOFile.Move(Fs.P(source), Fs.ForWrite(dest));
        public static void Move(string source, string dest, bool overwrite) => IOFile.Move(Fs.P(source), Fs.ForWrite(dest), overwrite);
        public static void Replace(string source, string dest, string backup) => IOFile.Replace(Fs.P(source), Fs.P(dest), Fs.P(backup));
        public static FileStream OpenRead(string path) => IOFile.OpenRead(Fs.P(path));
        public static FileStream OpenWrite(string path) => IOFile.OpenWrite(Fs.ForWrite(path));
        public static FileStream Open(string path, FileMode mode) => IOFile.Open(Fs.P(path), mode);
        public static FileStream Open(string path, FileMode mode, FileAccess access) => IOFile.Open(Fs.P(path), mode, access);
        public static FileStream Open(string path, FileMode mode, FileAccess access, FileShare share) => IOFile.Open(Fs.P(path), mode, access, share);
        public static FileStream Create(string path) => IOFile.Create(Fs.ForWrite(path));
        public static DateTime GetLastWriteTimeUtc(string path) => IOFile.GetLastWriteTimeUtc(Fs.P(path));
        public static void SetLastWriteTimeUtc(string path, DateTime time) => IOFile.SetLastWriteTimeUtc(Fs.P(path), time);
        public static FileAttributes GetAttributes(string path) => IOFile.GetAttributes(Fs.P(path));
        public static void SetAttributes(string path, FileAttributes attributes) => IOFile.SetAttributes(Fs.P(path), attributes);
    }

    internal static class Directory
    {
        public static bool Exists(string path) => IODirectory.Exists(Fs.P(path));
        public static DirectoryInfo CreateDirectory(string path) => IODirectory.CreateDirectory(Fs.P(path));
        public static void Delete(string path) => IODirectory.Delete(Fs.P(path));
        public static void Delete(string path, bool recursive) => IODirectory.Delete(Fs.P(path), recursive);
        public static void Move(string source, string dest) => IODirectory.Move(Fs.P(source), Fs.P(dest));
        public static string[] GetFiles(string path) => IODirectory.GetFiles(Fs.P(path));
        public static string[] GetFiles(string path, string pattern) => IODirectory.GetFiles(Fs.P(path), pattern, Options(SearchOption.TopDirectoryOnly));
        public static string[] GetFiles(string path, string pattern, SearchOption option) => IODirectory.GetFiles(Fs.P(path), pattern, Options(option));
        public static string[] GetDirectories(string path) => IODirectory.GetDirectories(Fs.P(path));
        public static string[] GetDirectories(string path, string pattern) => IODirectory.GetDirectories(Fs.P(path), pattern, Options(SearchOption.TopDirectoryOnly));
        public static string[] GetDirectories(string path, string pattern, SearchOption option) => IODirectory.GetDirectories(Fs.P(path), pattern, Options(option));
        public static string[] GetFileSystemEntries(string path) => IODirectory.GetFileSystemEntries(Fs.P(path));
        public static string[] GetFileSystemEntries(string path, string pattern) => IODirectory.GetFileSystemEntries(Fs.P(path), pattern, Options(SearchOption.TopDirectoryOnly));
        public static string[] GetFileSystemEntries(string path, string pattern, SearchOption option) => IODirectory.GetFileSystemEntries(Fs.P(path), pattern, Options(option));
        public static IEnumerable<string> EnumerateFiles(string path) => IODirectory.EnumerateFiles(Fs.P(path));
        public static IEnumerable<string> EnumerateFiles(string path, string pattern) => IODirectory.EnumerateFiles(Fs.P(path), pattern, Options(SearchOption.TopDirectoryOnly));
        public static IEnumerable<string> EnumerateFiles(string path, string pattern, SearchOption option) => IODirectory.EnumerateFiles(Fs.P(path), pattern, Options(option));
        public static IEnumerable<string> EnumerateDirectories(string path) => IODirectory.EnumerateDirectories(Fs.P(path));
        public static IEnumerable<string> EnumerateFileSystemEntries(string path) => IODirectory.EnumerateFileSystemEntries(Fs.P(path));
        public static IEnumerable<string> EnumerateFileSystemEntries(string path, string pattern) => IODirectory.EnumerateFileSystemEntries(Fs.P(path), pattern, Options(SearchOption.TopDirectoryOnly));
        public static IEnumerable<string> EnumerateFileSystemEntries(string path, string pattern, SearchOption option) => IODirectory.EnumerateFileSystemEntries(Fs.P(path), pattern, Options(option));
        public static DateTime GetLastWriteTimeUtc(string path) => IODirectory.GetLastWriteTimeUtc(Fs.P(path));
        public static string GetCurrentDirectory() => IODirectory.GetCurrentDirectory();
        public static void SetCurrentDirectory(string path) => IODirectory.SetCurrentDirectory(Fs.P(path));

        // "*.BAT" finds "01_house.bat" on Windows; match patterns without case everywhere, as the code expects
        private static EnumerationOptions Options(SearchOption option) => new EnumerationOptions
        {
            RecurseSubdirectories = option == SearchOption.AllDirectories,
            MatchType = MatchType.Win32,
            MatchCasing = MatchCasing.CaseInsensitive,
            IgnoreInaccessible = false,
            AttributesToSkip = 0,
        };
    }
}
