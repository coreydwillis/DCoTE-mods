using System;
using System.IO;
using System.Linq;

namespace DCoTEMods
{
    internal static class WorldExplorer
    {
#if WORLD_EXPLORER
        public static readonly bool Enabled = true;
#else
        public static readonly bool Enabled = false;
#endif

        // The Explorer binary has its own command allowlist. Hiding Studio controls is
        // not enough because someone can call the reader directly from a terminal.
        public static void CheckCommand(string command, Options opts)
        {
            string action = opts.Positional.FirstOrDefault()?.ToLowerInvariant() ?? "";
            bool allowed = command switch
            {
                "game" or "version" or "status" => true,
                "extract" => opts.Get("work") != null && opts.Get("cache") != null,
                "shared" => !HasAny(opts, "make", "rebuild"),
                "state" => action == "unknown",
                "level" => action is "list" or "info" or "names" ||
                    action == "export" && opts.Get("out") != null ||
                    action == "uses" && !HasAny(opts, "add", "set", "drop"),
                "model" => action is "list" or "items" or "places" or "moves" or "tree" ||
                    action == "export" && opts.Get("out") != null,
                "texture" => action is "list" or "info" or "index" or "changed" or "users" ||
                    action is "export" or "scan" && opts.Get("out") != null,
                "sound" => action is "list" or "find" or "info" || action == "bank" && opts.Positional.Count > 1 && opts.Positional[1] == "list",
                "text" => action is "list" or "get",
                "shader" => action is "list" or "show",
                _ => false
            };
            if (!allowed)
                throw new ToolException("This command is not available in World Explorer.");

            if (opts.Get("out") is string output)
                CheckDestination(output, Game.Locate(opts));
            if (command == "extract")
            {
                string game = Game.Locate(opts);
                CheckDestination(opts.Get("work"), game);
                CheckDestination(opts.Get("cache"), game);
            }
        }

        private static bool HasAny(Options opts, params string[] names) => names.Any(opts.Flag);

        private static void CheckDestination(string output, string game)
        {
            string path = ResolveLinks(output);
            string root = ResolveLinks(game);
            if (Contains(root, path) || Contains(path, root))
                throw new ToolException("Choose a preview or cache location outside the game folder.");
        }

        private static string ResolveLinks(string path)
        {
            string full = Path.GetFullPath(path);
            string root = Path.GetPathRoot(full);
            foreach (string part in full[root.Length..].Split(Path.DirectorySeparatorChar, StringSplitOptions.RemoveEmptyEntries))
            {
                root = Path.Combine(root, part);
                FileSystemInfo info = Directory.Exists(root) ? new DirectoryInfo(root) : new FileInfo(root);
                if (info.LinkTarget != null)
                    root = info.ResolveLinkTarget(true).FullName;
            }
            return root;
        }

        private static bool Contains(string dir, string path)
        {
            string relative = Path.GetRelativePath(dir, path);
            return !Path.IsPathRooted(relative) && relative != ".." && !relative.StartsWith(".." + Path.DirectorySeparatorChar);
        }
    }
}
