// DCoTE-mods - replacing the game's sound files, with a backup of each original.
//   dcotemod sound replace <sound> <file.ogg>
//   dcotemod sound restore <sound> | --all
//   dcotemod sound list                         sounds currently replaced
//   dcotemod sound find <sound> [--work W]      scripts that play it
// <sound> is an SFX number (e.g. 01234) or a path under "Pc Sound" (e.g. Voice\04_JAIL_BREAK\000123.ogg).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class Sounds
    {
        public const string BackupFolder = "_dcotemod_original";

        public static string SoundDir(string game) => Path.Combine(game, "Pc Sound");

        public static int Run(Options opts)
        {
            string sub = opts.Arg(0, "sound command (replace, restore, list, find)");
            switch (sub)
            {
                case "replace": return Replace(opts);
                case "restore": return Restore(opts);
                case "list": return List(opts);
                case "find": return Find(opts);
                default: throw new ToolException($"unknown sound command '{sub}' (replace, restore, list, find)");
            }
        }

        /// <summary>Path of the sound relative to "Pc Sound", e.g. SFX\01234.ogg.</summary>
        public static string Resolve(string sound)
        {
            string s = sound.Trim().Replace('/', '\\');
            if (Regex.IsMatch(s, @"^\d+$"))
                return Path.Combine("SFX", s + ".ogg");
            // a script-style name: Sound/SFX/01234.wav
            if (s.StartsWith(@"Sound\", StringComparison.OrdinalIgnoreCase))
                s = s.Substring(6);
            if (s.EndsWith(".wav", StringComparison.OrdinalIgnoreCase))
                s = s.Substring(0, s.Length - 4);
            if (!s.EndsWith(".ogg", StringComparison.OrdinalIgnoreCase))
                s += ".ogg";
            if (s.StartsWith(BackupFolder, StringComparison.OrdinalIgnoreCase) || s.Contains(".."))
                throw new ToolException("not a sound path: " + sound);
            return s;
        }

        private static bool IsOgg(string file)
        {
            using var f = File.OpenRead(file);
            var head = new byte[4];
            return f.Read(head, 0, 4) == 4 && head[0] == 'O' && head[1] == 'g' && head[2] == 'g' && head[3] == 'S';
        }

        private static int Replace(Options opts)
        {
            string game = Game.Locate(opts);
            string rel = Resolve(opts.Arg(1, "sound (an SFX number or a path under Pc Sound)"));
            string source = Path.GetFullPath(opts.Arg(2, "replacement .ogg file"));
            if (!File.Exists(source))
                throw new ToolException("file not found: " + source);
            if (!IsOgg(source))
                throw new ToolException($"{source} is not an Ogg Vorbis file. Convert it first (for example in Audacity: File > Export > Ogg Vorbis).");

            string target = Path.Combine(SoundDir(game), rel);
            if (!File.Exists(target))
                throw new ToolException($"the game has no sound {rel} (adding new sounds is not supported yet).");
            string backup = Path.Combine(SoundDir(game), BackupFolder, rel);
            if (!File.Exists(backup))
            {
                Directory.CreateDirectory(Path.GetDirectoryName(backup));
                File.Copy(target, backup, false);
            }
            File.Copy(source, target, true);
            Console.WriteLine($"replaced {rel}  (original kept in Pc Sound\\{BackupFolder}\\{rel})");
            return 0;
        }

        internal static IEnumerable<string> Replaced(string game)
        {
            string root = Path.Combine(SoundDir(game), BackupFolder);
            if (!Directory.Exists(root))
                return Array.Empty<string>();
            return Directory.GetFiles(root, "*.ogg", SearchOption.AllDirectories)
                .Select(f => Path.GetRelativePath(root, f))
                .OrderBy(f => f, StringComparer.OrdinalIgnoreCase);
        }

        private static int Restore(Options opts)
        {
            string game = Game.Locate(opts);
            string root = Path.Combine(SoundDir(game), BackupFolder);
            var which = opts.Flag("all")
                ? Replaced(game).ToList()
                : new List<string> { Resolve(opts.Arg(1, "sound to restore, or --all")) };
            int n = 0;
            foreach (string rel in which)
            {
                string backup = Path.Combine(root, rel);
                if (!File.Exists(backup))
                {
                    Console.WriteLine($"  {rel} was not replaced");
                    continue;
                }
                File.Copy(backup, Path.Combine(SoundDir(game), rel), true);
                File.Delete(backup);
                Console.WriteLine($"  restored {rel}");
                n++;
            }
            Console.WriteLine($"{n} sound(s) restored.");
            return 0;
        }

        private static int List(Options opts)
        {
            string game = Game.Locate(opts);
            int n = 0;
            foreach (string rel in Replaced(game))
            {
                Console.WriteLine("  replaced " + rel);
                n++;
            }
            Console.WriteLine(n == 0 ? "No sounds replaced." : $"{n} sound(s) replaced.");
            return 0;
        }

        /// <summary>Scripts in the work folder that name this sound.</summary>
        private static int Find(Options opts)
        {
            var w = Workspace.From(opts);
            string rel = Resolve(opts.Arg(1, "sound"));
            // scripts write Sound/SFX/01234.wav (any case, either slash)
            string stem = Path.ChangeExtension(rel, null).Replace('\\', '/');
            var rx = new Regex("Sound[/\\\\]+" + Regex.Escape(stem).Replace("/", "[/\\\\]+") + @"\.wav", RegexOptions.IgnoreCase);
            int n = 0;
            foreach (string f in w.SourceFiles())
            {
                int line = 0;
                foreach (string text in File.ReadLines(Path.Combine(w.Root, f)))
                {
                    line++;
                    if (rx.IsMatch(text))
                    {
                        Console.WriteLine($"{f}:{line}: {text.Trim()}");
                        n++;
                    }
                }
            }
            Console.WriteLine(n == 0 ? "Not used by any script." : $"{n} use(s).");
            return 0;
        }
    }
}
