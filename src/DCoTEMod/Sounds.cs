// DCoTE-mods - replacing the game's sound files, with a backup of each original.
//   dcotemod sound replace <sound> <file.ogg>
//   dcotemod sound restore <sound> | --all
//   dcotemod sound list                         sounds currently replaced
//   dcotemod sound find <sound> [--work W]      scripts that play it
//   dcotemod sound info [<sound>] [--out F]     what is known about a sound: its subtitle, the scripts that play
//                                               it, the levels whose sound bank holds it, and your note
//   dcotemod sound note <sound> [text]          set (or, without text, clear) your note for a sound
// <sound> is an SFX number (e.g. 01234) or a path under "Pc Sound" (e.g. Voice\04_JAIL_BREAK\000123.ogg).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class Sounds
    {
        public const string BackupFolder = "_dcotemod_original";

        public static string SoundDir(string game) => Path.Combine(game, "Pc Sound");

        public static int Run(Options opts)
        {
            string sub = opts.Arg(0, "sound command (replace, restore, list, find, info, note)");
            switch (sub)
            {
                case "replace": return Replace(opts);
                case "restore": return Restore(opts);
                case "list": return List(opts);
                case "find": return Find(opts);
                case "info": return Info(opts);
                case "note": return Note(opts);
                default: throw new ToolException($"unknown sound command '{sub}' (replace, restore, list, find, info, note)");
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

        // ---- descriptions: subtitles, script uses, sound banks and notes -------------------------------------

        private const string NotesFile = "sound-notes.json";
        private const int MaxUses = 25;

        /// <summary>A sound path relative to Pc Sound with forward slashes, as the Studio lists it: SFX/07529.ogg.</summary>
        private static string Key(string rel) => rel.Replace('\\', '/');

        private static string NotesPath(Workspace w) => Path.Combine(w.Root, NotesFile);

        internal static Dictionary<string, string> ReadNotes(Workspace w)
        {
            var notes = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            string f = NotesPath(w);
            if (File.Exists(f) && JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                foreach (var kv in o)
                    if (kv.Value is JsonValue v && v.TryGetValue(out string text) && text.Trim() != "")
                        notes[kv.Key] = text;
            return notes;
        }

        private static int Note(Options opts)
        {
            var w = Workspace.From(opts, mustExist: false);
            string key = Key(Resolve(opts.Arg(1, "sound")));
            string text = string.Join(" ", opts.Positional.Skip(2)).Trim();
            var notes = ReadNotes(w);
            if (text == "")
                notes.Remove(key);
            else
                notes[key] = text;
            var o = new JsonObject();
            foreach (var kv in notes.OrderBy(kv => kv.Key, StringComparer.OrdinalIgnoreCase))
                o[kv.Key] = kv.Value;
            Directory.CreateDirectory(w.Root);
            File.WriteAllText(NotesPath(w), o.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
            Console.WriteLine(text == "" ? $"cleared the note for {key}" : $"noted {key}: {text}");
            return 0;
        }

        /// <summary>Voice lines are named by their text id: Voice\GLOBAL\005960.ogg is line 5960.</summary>
        private static int VoiceId(string key)
        {
            if (!key.StartsWith("Voice/", StringComparison.OrdinalIgnoreCase))
                return -1;
            string stem = Path.GetFileNameWithoutExtension(key);
            return int.TryParse(stem, out int id) ? id : -1;
        }

        /// <summary>The levels whose XACT project (Pc Sound\XACT\LEVEL\LEVEL.xap) puts a sound in its wave bank.</summary>
        private static Dictionary<string, SortedSet<string>> Banks(string game)
        {
            var banks = new Dictionary<string, SortedSet<string>>(StringComparer.OrdinalIgnoreCase);
            string xact = Path.Combine(SoundDir(game), "XACT");
            if (!Directory.Exists(xact))
                return banks;
            var rx = new Regex(@"^\s*File\s*=\s*(?:\.\.\\)*Sound\\(.+?)\.wav\s*;", RegexOptions.IgnoreCase);
            foreach (string xap in Directory.GetFiles(xact, "*.xap", SearchOption.AllDirectories))
            {
                string level = Path.GetFileName(Path.GetDirectoryName(xap));
                foreach (string line in File.ReadLines(xap))
                {
                    var m = rx.Match(line);
                    if (!m.Success)
                        continue;
                    string key = Key(m.Groups[1].Value) + ".ogg";
                    if (!banks.TryGetValue(key, out var set))
                        banks[key] = set = new SortedSet<string>(StringComparer.OrdinalIgnoreCase);
                    set.Add(level);
                }
            }
            return banks;
        }

        private sealed class Use
        {
            public string Script, Call;
            public int Line;
        }

        /// <summary>Every place a script names a sound (Sound/SFX/01234.wav), with the function it is passed to.</summary>
        private static Dictionary<string, List<Use>> Uses(Workspace w)
        {
            var uses = new Dictionary<string, List<Use>>(StringComparer.OrdinalIgnoreCase);
            var rx = new Regex(@"(?:(\w+)\s*\(\s*)?""Sound[/\\]+((?:SFX|Voice|Music)[/\\][^""]+?)\.wav""", RegexOptions.IgnoreCase);
            var latin = System.Text.Encoding.GetEncoding(1252);
            foreach (string f in w.SourceFiles())
            {
                int n = 0;
                foreach (string text in File.ReadLines(Path.Combine(w.Root, f), latin))
                {
                    n++;
                    foreach (Match m in rx.Matches(text))
                    {
                        string key = Key(m.Groups[2].Value) + ".ogg";
                        if (!uses.TryGetValue(key, out var list))
                            uses[key] = list = new List<Use>();
                        list.Add(new Use { Script = f.Replace('\\', '/'), Line = n, Call = m.Groups[1].Value });
                    }
                }
            }
            return uses;
        }

        /// <summary>dcotemod sound info [sound] [--out file]: with a sound, describes it; without, writes what is
        /// known about every sound as JSON (to --out, or the console) for DCoTE Mod Studio's Sounds screen.</summary>
        private static int Info(Options opts)
        {
            string game = Game.Locate(opts);
            var w = Workspace.From(opts, mustExist: false);
            bool extracted = File.Exists(w.HashFile);
            var lines = LanguageTable.ReadGame(game);
            var banks = Banks(game);
            var uses = extracted ? Uses(w) : new Dictionary<string, List<Use>>();
            var notes = ReadNotes(w);

            string one = opts.Positional.Count > 1 ? Key(Resolve(opts.Positional[1])) : null;
            var keys = new SortedSet<string>(StringComparer.OrdinalIgnoreCase);
            if (one != null)
                keys.Add(one);
            else
            {
                string root = SoundDir(game);
                foreach (string sub in new[] { "SFX", "Voice", "Music" })
                    if (Directory.Exists(Path.Combine(root, sub)))
                        foreach (string f in Directory.GetFiles(Path.Combine(root, sub), "*.ogg", SearchOption.AllDirectories))
                            keys.Add(Key(Path.GetRelativePath(root, f)));
            }

            var sounds = new JsonObject();
            foreach (string key in keys)
            {
                var o = new JsonObject();
                int id = VoiceId(key);
                if (id >= 0 && lines.TryGetValue(id, out var line))
                    o["text"] = line.Text;
                if (uses.TryGetValue(key, out var u))
                {
                    o["useCount"] = u.Count;
                    var arr = new JsonArray();
                    foreach (var x in u.Take(MaxUses))
                        arr.Add(new JsonArray(x.Script, x.Line, x.Call));
                    o["uses"] = arr;
                }
                if (banks.TryGetValue(key, out var b))
                    o["banks"] = new JsonArray(b.Select(s => (JsonNode)s).ToArray());
                if (notes.TryGetValue(key, out string note))
                    o["note"] = note;
                if (o.Count > 0 || one != null)
                    sounds[key] = o;
            }

            if (one != null && opts.Get("out") == null)
            {
                var o = (JsonObject)sounds[one];
                Console.WriteLine(one);
                Console.WriteLine("  subtitle: " + ((string)o["text"] ?? "(none; only voice lines have one)"));
                Console.WriteLine("  sound bank of: " + (o["banks"] is JsonArray ba ? string.Join(", ", ba) : "(no level)"));
                Console.WriteLine("  note: " + ((string)o["note"] ?? "(none)"));
                if (!extracted)
                    Console.WriteLine("  played by: (extract the scripts to search them)");
                else if (o["uses"] is JsonArray ua)
                {
                    Console.WriteLine($"  played by {(int)o["useCount"]} script line(s):");
                    foreach (var x in ua)
                        Console.WriteLine($"    {(string)x[0]}:{(int)x[1]} {(string)x[2]}");
                }
                else
                    Console.WriteLine("  played by: no script (the engine may play it itself)");
                return 0;
            }

            var doc = new JsonObject
            {
                ["version"] = 1,
                ["extracted"] = extracted,
                ["subtitles"] = lines.Count,
                ["sounds"] = sounds,
            };
            string json = doc.ToJsonString(new JsonSerializerOptions { Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping });
            string outFile = opts.Get("out");
            if (outFile == null)
                Console.WriteLine(json);
            else
            {
                Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(outFile)));
                File.WriteAllText(outFile, json);
                Console.WriteLine($"{sounds.Count} sounds described ({lines.Count} lines of text, {banks.Count} in sound banks" +
                                  (extracted ? $", {uses.Count} named in scripts" : ", scripts not extracted") + $") -> {outFile}");
            }
            return 0;
        }
    }
}
