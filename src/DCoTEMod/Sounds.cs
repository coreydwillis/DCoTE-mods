// DCoTE-mods - replacing the game's sound files, with a backup of each original.
//   dcotemod sound replace <sound> <file> [--quality Q] [--gain dB] [--match-volume]
//                                               any common audio file; it is converted to the format of the
//                                               sound it replaces unless it already matches
//   dcotemod sound convert <input> <output.ogg> [--like <sound>] [--rate R] [--channels N] [--quality Q] ...
//   dcotemod sound restore <sound> | --all
//   dcotemod sound list                         sounds currently replaced
//   dcotemod sound find <sound> [--work W]      scripts that play it
//   dcotemod sound info [<sound>] [--out F]     what is known about a sound: its subtitle, the scripts that play
//                                               it, the levels whose sound bank holds it, and your note
//   dcotemod sound note <sound> [text]          set (or, without text, clear) your note for a sound
//   dcotemod sound catalog [--out DIR]          write the public sound catalog (docs/sound-catalog): facts about
//                                               every sound, without any of the game's text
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
            string sub = opts.Arg(0, "sound command (replace, convert, restore, list, find, info, note, catalog, bank)");
            switch (sub)
            {
                case "replace": return Replace(opts);
                case "convert": return Convert(opts);
                case "restore": return Restore(opts);
                case "list": return List(opts);
                case "find": return Find(opts);
                case "info": return Info(opts);
                case "note": return Note(opts);
                case "catalog": return Catalog(opts);
                case "bank": return SoundBanks.Run(opts);
                default: throw new ToolException($"unknown sound command '{sub}' (replace, convert, restore, list, find, info, note, catalog, bank)");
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
            if (s.StartsWith(BackupFolder, StringComparison.OrdinalIgnoreCase) || !Packs.ModPack.SafeRelative(s))
                throw new ToolException("not a sound path: " + sound);
            return s;
        }

        /// <summary>The conversion options shared by replace and convert.</summary>
        private static AudioConvert.Settings ConvertSettings(Options opts, AudioConvert.Format target)
        {
            var s = new AudioConvert.Settings { Target = target };
            if (opts.Get("quality") is string q)
            {
                if (!float.TryParse(q, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out s.Quality)
                    || s.Quality < 0 || s.Quality > 1)
                    throw new ToolException("--quality is a number from 0 (smallest) to 1 (best)");
            }
            if (opts.Get("gain") is string g &&
                !float.TryParse(g, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out s.GainDb))
                throw new ToolException("--gain is a number of decibels, e.g. -3 or 6");
            return s;
        }

        /// <summary>dcotemod sound convert: any common audio file to Ogg Vorbis, in the format of a game sound
        /// (--like) or the one given.</summary>
        private static int Convert(Options opts)
        {
            string input = Path.GetFullPath(opts.Arg(1, "audio file to convert"));
            string output = Path.GetFullPath(opts.Arg(2, "output .ogg file"));
            if (!output.EndsWith(".ogg", StringComparison.OrdinalIgnoreCase))
                throw new ToolException("the output is an Ogg Vorbis file; name it .ogg");
            var target = new AudioConvert.Format { Channels = 1, Rate = 44100 };
            string like = null;
            if (opts.Get("like") is string l)
            {
                string rel = Resolve(l);
                like = OriginalOf(Game.Locate(opts), rel);
                if (!File.Exists(like))
                    throw new ToolException("the game has no sound " + rel);
                target = AudioConvert.ReadOggFormat(like);
            }
            if (opts.Get("channels") is string c && !(int.TryParse(c, out target.Channels) && (target.Channels == 1 || target.Channels == 2)))
                throw new ToolException("--channels is 1 (mono) or 2 (stereo)");
            if (opts.Get("rate") is string r && !(int.TryParse(r, out target.Rate) && target.Rate >= 8000 && target.Rate <= 192000))
                throw new ToolException("--rate is a sample rate in Hz, e.g. 44100");
            var s = ConvertSettings(opts, target);
            if (opts.Flag("match-volume"))
                s.MatchVolumeOf = like ?? throw new ToolException("--match-volume needs --like <sound>");
            Console.WriteLine(AudioConvert.Convert(input, output, s));
            return 0;
        }

        /// <summary>The game's own file for a sound: the backup if it was replaced, else the file itself.</summary>
        private static string OriginalOf(string game, string rel)
        {
            string backup = Path.Combine(SoundDir(game), BackupFolder, rel);
            return File.Exists(backup) ? backup : Path.Combine(SoundDir(game), rel);
        }

        private static int Replace(Options opts)
        {
            string game = Game.Locate(opts);
            string rel = Resolve(opts.Arg(1, "sound (an SFX number or a path under Pc Sound)"));
            string source = Path.GetFullPath(opts.Arg(2, "replacement audio file"));
            if (!File.Exists(source))
                throw new ToolException("file not found: " + source);

            string target = Path.Combine(SoundDir(game), rel);
            if (!File.Exists(target))
                throw new ToolException($"the game has no sound {rel} (adding new sounds is not supported yet).");
            string original = OriginalOf(game, rel);
            var want = AudioConvert.ReadOggFormat(original);

            // an Ogg Vorbis file already in the right format is used as it is; anything else is converted
            var s = ConvertSettings(opts, want);
            if (opts.Flag("match-volume"))
                s.MatchVolumeOf = original;
            bool convert = s.MatchVolumeOf != null || s.GainDb != 0 || opts.Get("quality") != null || !AudioConvert.IsOgg(source);
            if (!convert)
            {
                AudioConvert.Format have;
                try { have = AudioConvert.ReadOggFormat(source); }
                catch (Exception e) { throw new ToolException($"cannot read {Path.GetFileName(source)}: {e.Message}"); }
                convert = have.Channels != want.Channels || have.Rate != want.Rate;
                if (convert)
                    Console.WriteLine($"{Path.GetFileName(source)} is {have}; the game's sound is {want}. Converting.");
            }
            string temp = null;
            try
            {
                if (convert)
                {
                    temp = Path.Combine(Path.GetTempPath(), "dcotemod-" + Guid.NewGuid().ToString("N") + ".ogg");
                    Console.WriteLine("converted " + AudioConvert.Convert(source, temp, s, "the game's format"));
                    source = temp;
                }
                string backup = Path.Combine(SoundDir(game), BackupFolder, rel);
                if (!File.Exists(backup))
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(backup));
                    File.Copy(target, backup, false);
                }
                File.Copy(source, target, true);
            }
            finally
            {
                if (temp != null && File.Exists(temp))
                    File.Delete(temp);
            }
            Console.WriteLine($"replaced {rel}  (original kept in Pc Sound\\{BackupFolder}\\{rel})");
            ModCommands.CheckPackFiles(game, Console.WriteLine);   // a turned-off pack's copy would be played instead
            if (File.Exists(Path.Combine(Game.ModsDir(game), "Pc Sound", rel)))
                Console.WriteLine($"warning: mods\\Pc Sound\\{rel} is in the game too (a mod pack's, or put there by hand): the game plays that file, not this one. Remove it to hear yours.");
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

        /// <summary>Descriptions written by the project, in its own words (data/sound-descriptions.json in the
        /// repository, sound-descriptions.json next to dcotemod.exe). Shown when you have no note of your own.</summary>
        public const string SharedDescriptionsFile = "sound-descriptions.json";

        internal static Dictionary<string, string> ReadSharedDescriptions()
        {
            var d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (string f in new[]
            {
                Path.Combine(AppContext.BaseDirectory, SharedDescriptionsFile),
                Path.Combine(AppContext.BaseDirectory, "data", SharedDescriptionsFile),
            })
            {
                if (!File.Exists(f))
                    continue;
                if (JsonNode.Parse(File.ReadAllText(f), documentOptions: new JsonDocumentOptions { CommentHandling = JsonCommentHandling.Skip, AllowTrailingCommas = true }) is JsonObject o
                    && o["sounds"] is JsonObject sounds)
                    foreach (var kv in sounds)
                        if (kv.Value is JsonValue v && v.TryGetValue(out string text) && text.Trim() != "")
                            d[Key(kv.Key)] = text.Trim();
                break;
            }
            return d;
        }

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
        private static Dictionary<string, SortedSet<string>> Banks(string game) => Banks(game, out _);

        /// <summary>The same, and loops: the sounds a bank plays over and over by itself (a Sound whose track has
        /// Loop Count = 65535, XACT's "forever"). The script call can't make a sound loop: its last argument does not.</summary>
        private static Dictionary<string, SortedSet<string>> Banks(string game, out HashSet<string> loops)
        {
            var banks = new Dictionary<string, SortedSet<string>>(StringComparer.OrdinalIgnoreCase);
            loops = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            string xact = Path.Combine(SoundDir(game), "XACT");
            if (!Directory.Exists(xact))
                return banks;
            var rx = new Regex(@"^\s*File\s*=\s*(?:\.\.\\)*Sound\\(.+?)\.wav\s*;", RegexOptions.IgnoreCase);
            var name = new Regex(@"^\s*Name\s*=\s*(.+?)\s*;");
            var looped = new Regex(@"^\s*Loop Count\s*=\s*65535\s*;");
            var wave = new Regex(@"^\s*Wave Entry\s*=\s*(.+?)\s*;");
            foreach (string xap in Directory.GetFiles(xact, "*.xap", SearchOption.AllDirectories))
            {
                string level = Path.GetFileName(Path.GetDirectoryName(xap));
                var keyOf = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);   // wave entry name -> key
                var loopEntries = new List<string>();
                string lastName = null;
                bool loopNext = false;
                foreach (string line in File.ReadLines(xap))
                {
                    var n = name.Match(line);
                    if (n.Success)
                    {
                        lastName = n.Groups[1].Value;
                        loopNext = false;
                        continue;
                    }
                    if (looped.IsMatch(line))
                    {
                        loopNext = true;
                        continue;
                    }
                    var w = wave.Match(line);
                    if (w.Success)
                    {
                        if (loopNext)
                            loopEntries.Add(w.Groups[1].Value);
                        loopNext = false;
                        continue;
                    }
                    var m = rx.Match(line);
                    if (!m.Success)
                        continue;
                    string key = Key(m.Groups[1].Value) + ".ogg";
                    if (lastName != null)
                        keyOf[lastName] = key;
                    if (!banks.TryGetValue(key, out var set))
                        banks[key] = set = new SortedSet<string>(StringComparer.OrdinalIgnoreCase);
                    set.Add(level);
                }
                foreach (string e in loopEntries)
                    if (keyOf.TryGetValue(e, out string k))
                        loops.Add(k);
            }
            return banks;
        }

        private sealed class Use
        {
            public string Script, Call;
            public int Line;
        }

        /// <summary>Every place a script names a sound (Sound/SFX/01234.wav), with the function it is passed to.</summary>
        private static Dictionary<string, List<Use>> Uses(Workspace w) => Uses(w, out _);

        /// <summary>The same, and who speaks each voice line (by text id), from the Say calls in the same scripts.</summary>
        private static Dictionary<string, List<Use>> Uses(Workspace w, out Dictionary<int, List<(string Name, bool Inferred)>> speakers) =>
            Uses(w, out speakers, out _);

        /// <summary>The same, and where each text id is first said (an OrderKey), for the play order of voice lines.</summary>
        private static Dictionary<string, List<Use>> Uses(Workspace w, out Dictionary<int, List<(string Name, bool Inferred)>> speakers,
                                                          out Dictionary<int, string> firstSaid)
        {
            var rx = new Regex(@"(?:(\w+)\s*\(\s*)?""Sound[/\\]+((?:SFX|Voice|Music)[/\\][^""]+?)\.wav""", RegexOptions.IgnoreCase | RegexOptions.Compiled);
            var latin = System.Text.Encoding.GetEncoding(1252);
            // about 5,000 scripts: read them in parallel, then merge in file order so the output stays the same
            var files = w.SourceFiles().ToList();
            var found = new List<(string Key, Use Use)>[files.Count];
            var said = new List<Speakers.Found>[files.Count];
            var sayAt = new Dictionary<int, string>[files.Count];
            System.Threading.Tasks.Parallel.For(0, files.Count, i =>
            {
                List<(string, Use)> list = null;
                string script = files[i].Replace('\\', '/');
                string[] lines = File.ReadAllLines(Path.Combine(w.Root, files[i]), latin);
                for (int n = 0; n < lines.Length; n++)
                {
                    string text = lines[n];
                    foreach (int id in Speakers.SaidIds(text))
                        (sayAt[i] ??= new Dictionary<int, string>()).TryAdd(id, OrderKey(script, n + 1));
                    if (text.IndexOf(".wav", StringComparison.OrdinalIgnoreCase) < 0)
                        continue;   // most lines name no sound: skip the pattern
                    foreach (Match m in rx.Matches(text))
                        (list ??= new List<(string, Use)>()).Add((Key(m.Groups[2].Value) + ".ogg",
                            new Use { Script = script, Line = n + 1, Call = m.Groups[1].Value }));
                }
                found[i] = list;
                said[i] = Speakers.Scan(script, lines);
            });
            speakers = Speakers.Merge(said.Where(s => s != null).SelectMany(s => s));
            firstSaid = new Dictionary<int, string>();
            foreach (var d in sayAt)
                if (d != null)
                    foreach (var kv in d)
                        if (!firstSaid.TryGetValue(kv.Key, out string k) || string.Compare(kv.Value, k, StringComparison.OrdinalIgnoreCase) < 0)
                            firstSaid[kv.Key] = kv.Value;
            var uses = new Dictionary<string, List<Use>>(StringComparer.OrdinalIgnoreCase);
            foreach (var list in found)
                if (list != null)
                    foreach (var (key, use) in list)
                    {
                        if (!uses.TryGetValue(key, out var l))
                            uses[key] = l = new List<Use>();
                        l.Add(use);
                    }
            return uses;
        }

        /// <summary>Sorts script uses in play order: by the level folder (src/gamescripts/01_house/... and
        /// src/scripts/01_house/... together), then the script's path in it, then the line.</summary>
        private static string OrderKey(string script, int line)
        {
            var parts = script.Split('/');
            string rest = parts.Length > 2 ? string.Join("/", parts.Skip(2)) : script;
            return rest + "" + line.ToString("D6");
        }

        /// <summary>The speakers of a line for display: "Brian", or "Police1, Police2".</summary>
        private static string SpeakerText(List<(string Name, bool Inferred)> sp) => string.Join(", ", sp.Select(x => x.Name));

        /// <summary>dcotemod sound info [sound] [--out file]: with a sound, describes it; without, writes what is
        /// known about every sound as JSON (to --out, or the console) for DCoTE Mod Studio's Sounds screen.</summary>
        private static int Info(Options opts)
        {
            string game = Game.Locate(opts);
            var w = Workspace.From(opts, mustExist: false);
            bool extracted = File.Exists(w.HashFile);
            var lines = LanguageTable.ReadGame(game);
            GameText.Overlay(game, lines);   // subtitles changed with dcotemod text set
            var banks = Banks(game, out var loops);
            var speakers = new Dictionary<int, List<(string Name, bool Inferred)>>();
            var firstSaid = new Dictionary<int, string>();
            var uses = extracted ? Uses(w, out speakers, out firstSaid) : new Dictionary<string, List<Use>>();
            var notes = ReadNotes(w);
            var shared = ReadSharedDescriptions();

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

            // order: where a sound is first named in the scripts, in level order (the script folders are
            // numbered 01_house, 02_streets...), then by line; 1 is the first
            var firstUse = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (string key in keys)
            {
                string first = null;
                if (uses.TryGetValue(key, out var ul))
                    first = ul.Select(x => OrderKey(x.Script, x.Line)).Min(StringComparer.OrdinalIgnoreCase);
                if (VoiceId(key) is int vid && vid >= 0 && firstSaid.TryGetValue(vid, out string sk)
                    && (first == null || string.Compare(sk, first, StringComparison.OrdinalIgnoreCase) < 0))
                    first = sk;
                if (first != null)
                    firstUse[key] = first;
            }
            var order = firstUse.OrderBy(kv => kv.Value, StringComparer.OrdinalIgnoreCase).ThenBy(kv => kv.Key, StringComparer.OrdinalIgnoreCase)
                .Select((kv, i) => (kv.Key, i + 1))
                .ToDictionary(x => x.Key, x => x.Item2, StringComparer.OrdinalIgnoreCase);

            var sounds = new JsonObject();
            foreach (string key in keys)
            {
                var o = new JsonObject();
                if (order.TryGetValue(key, out int rank))
                    o["order"] = rank;
                int id = VoiceId(key);
                if (id >= 0 && lines.TryGetValue(id, out var line))
                    o["text"] = line.Text;
                if (id >= 0 && speakers.TryGetValue(id, out var sp))
                {
                    o["speaker"] = SpeakerText(sp);
                    if (sp.All(x => x.Inferred))
                        o["speakerInferred"] = true;
                }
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
                if (loops.Contains(key))
                    o["loops"] = true;
                if (notes.TryGetValue(key, out string note))
                    o["note"] = note;
                if (shared.TryGetValue(key, out string desc))
                    o["description"] = desc;
                if (o.Count > 0 || one != null)
                    sounds[key] = o;
            }

            if (one != null && opts.Get("out") == null)
            {
                var o = (JsonObject)sounds[one];
                Console.WriteLine(one);
                Console.WriteLine("  subtitle: " + ((string)o["text"] ?? "(none; only voice lines have one)"));
                if (one.StartsWith("Voice/", StringComparison.OrdinalIgnoreCase))
                    Console.WriteLine("  speaker: " + ((string)o["speaker"] is string who
                        ? who + (o["speakerInferred"] != null ? " (inferred from the script's folder or the cutscene)" : "")
                        : extracted ? "(unknown; no script names it)" : "(extract the scripts to find it)"));
                Console.WriteLine("  sound bank of: " + (o["banks"] is JsonArray ba ? string.Join(", ", ba) : "(no level)"));
                Console.WriteLine("  description: " + ((string)o["description"] ?? "(none yet; see docs/sound-catalog)"));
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

        // ---- the public catalog ------------------------------------------------------------------------------

        private const int SfxPerPage = 1000;
        private const int MaxScriptsShown = 6;

        /// <summary>dcotemod sound catalog [--out DIR]: writes Markdown pages listing every sound with what is known
        /// about it: length, format, sound banks, the scripts that play it, whether a voice line has a subtitle, and
        /// the project's own description. It never writes the game's text (subtitles), only whether there is one.</summary>
        private static int Catalog(Options opts)
        {
            string game = Game.Locate(opts);
            var w = Workspace.From(opts, mustExist: false);
            bool extracted = File.Exists(w.HashFile);
            if (!extracted)
                Console.WriteLine("warning: the scripts are not extracted, so the catalog will not say which scripts play each sound.");
            string outDir = Path.GetFullPath(opts.Get("out", Path.Combine("docs", "sound-catalog")));
            var lines = LanguageTable.ReadGame(game);
            var banks = Banks(game);
            var speakers = new Dictionary<int, List<(string Name, bool Inferred)>>();
            var uses = extracted ? Uses(w, out speakers) : new Dictionary<string, List<Use>>();
            var shared = ReadSharedDescriptions();

            string root = SoundDir(game);
            var all = new List<string>();
            foreach (string sub in new[] { "SFX", "Voice", "Music" })
                if (Directory.Exists(Path.Combine(root, sub)))
                    foreach (string f in Directory.GetFiles(Path.Combine(root, sub), "*.ogg", SearchOption.AllDirectories))
                        all.Add(Key(Path.GetRelativePath(root, f)));
            all.Sort(StringComparer.OrdinalIgnoreCase);
            if (all.Count == 0)
                throw new ToolException("no sounds found under " + root);

            // pages: SFX by number range, Voice by folder, Music in one
            var pages = new SortedDictionary<string, (string Title, List<string> Keys)>(StringComparer.Ordinal);
            foreach (string key in all)
            {
                string file, title;
                string[] parts = key.Split('/');
                if (parts[0].Equals("SFX", StringComparison.OrdinalIgnoreCase))
                {
                    int.TryParse(Path.GetFileNameWithoutExtension(key), out int n);
                    int lo = n / SfxPerPage * SfxPerPage;
                    file = $"sfx-{lo:00000}.md";
                    title = $"SFX {lo:00000} to {lo + SfxPerPage - 1:00000}";
                }
                else if (parts[0].Equals("Voice", StringComparison.OrdinalIgnoreCase))
                {
                    string folder = parts.Length > 2 ? parts[1] : "";
                    file = "voice-" + folder.ToLowerInvariant().Replace('_', '-') + ".md";
                    title = "Voice: " + folder;
                }
                else
                {
                    file = "music.md";
                    title = "Music";
                }
                if (!pages.TryGetValue(file, out var page))
                    pages[file] = page = (title, new List<string>());
                page.Keys.Add(key);
            }

            Directory.CreateDirectory(outDir);
            foreach (string old in Directory.GetFiles(outDir, "*.md"))
                File.Delete(old);
            var index = new List<(string File, string Title, int Count, int Described, int Used)>();
            int withText = 0, voices = 0, withSpeaker = 0;
            foreach (var kv in pages)
            {
                var sb = new System.Text.StringBuilder();
                bool voice = kv.Value.Keys[0].StartsWith("Voice/", StringComparison.OrdinalIgnoreCase);
                sb.Append("# ").Append(kv.Value.Title).Append("\n\n");
                sb.Append("Part of the [sound catalog](README.md). Generated by `dcotemod sound catalog`; do not edit by hand. ")
                  .Append("To add a description, edit [data/sound-descriptions.json](../../data/sound-descriptions.json).\n\n");
                sb.Append(voice
                    ? "| Sound | Length | Format | Subtitle | Speaker | Sound banks | Played by | Description |\n|---|---|---|---|---|---|---|---|\n"
                    : "| Sound | Length | Format | Sound banks | Played by | Description |\n|---|---|---|---|---|---|\n");
                int described = 0, used = 0;
                foreach (string key in kv.Value.Keys)
                {
                    var info = OggInfo.Read(Path.Combine(root, key));
                    string length = info is OggInfo i1 ? $"{i1.Seconds:0.00} s" : "";
                    string format = info is OggInfo i2 ? $"{(i2.Channels == 1 ? "mono" : i2.Channels == 2 ? "stereo" : i2.Channels + " ch")}, {i2.Rate / 1000.0:0.##} kHz" : "not Ogg Vorbis";
                    string bank = banks.TryGetValue(key, out var b) ? string.Join(", ", b) : "";
                    string played = "";
                    if (uses.TryGetValue(key, out var u))
                    {
                        used++;
                        var scripts = u.GroupBy(x => ScriptName(x.Script), StringComparer.OrdinalIgnoreCase)
                            .Select(g =>
                            {
                                var calls = g.Select(x => x.Call).Where(c => c != "").Distinct().ToList();
                                return "`" + g.Key + "`" + (calls.Count > 0 ? " (" + string.Join(", ", calls) + ")" : "");
                            }).ToList();
                        played = string.Join(", ", scripts.Take(MaxScriptsShown)) +
                                 (scripts.Count > MaxScriptsShown ? $" and {scripts.Count - MaxScriptsShown} more" : "");
                    }
                    string desc = shared.TryGetValue(key, out string d) ? Cell(d) : "";
                    if (desc != "")
                        described++;
                    string name = voice ? Path.GetFileName(key) : key.Substring(key.IndexOf('/') + 1);
                    sb.Append("| ").Append(name).Append(" | ").Append(length).Append(" | ").Append(format).Append(" | ");
                    if (voice)
                    {
                        voices++;
                        int id = VoiceId(key);
                        bool has = id >= 0 && lines.ContainsKey(id);
                        if (has)
                            withText++;
                        sb.Append(has ? $"yes (text id {id})" : "no").Append(" | ");
                        if (id >= 0 && speakers.TryGetValue(id, out var sp))
                        {
                            withSpeaker++;
                            sb.Append(Cell(SpeakerText(sp))).Append(sp.All(x => x.Inferred) ? " (inferred)" : "");
                        }
                        sb.Append(" | ");
                    }
                    sb.Append(bank).Append(" | ").Append(played).Append(" | ").Append(desc).Append(" |\n");
                }
                File.WriteAllText(Path.Combine(outDir, kv.Key), sb.ToString());
                index.Add((kv.Key, kv.Value.Title, kv.Value.Keys.Count, described, used));
            }

            WriteCatalogIndex(outDir, index, all.Count, extracted, voices, withText, withSpeaker, banks.Count, uses.Count, shared.Count);
            Console.WriteLine($"{all.Count} sounds in {pages.Count} pages ({shared.Count} with a description) -> {outDir}");
            return 0;
        }

        /// <summary>A script's path in the work folder as the catalog shows it: 01_house/house_start.</summary>
        private static string ScriptName(string script)
        {
            string s = script.Replace('\\', '/');
            int i = s.IndexOf("scripts/", StringComparison.OrdinalIgnoreCase);
            if (i >= 0)
                s = s.Substring(i + 8);
            return Path.ChangeExtension(s, null);
        }

        private static string Cell(string text) => text.Replace("|", "\\|").Replace("\r", " ").Replace("\n", " ");

        private static void WriteCatalogIndex(string outDir, List<(string File, string Title, int Count, int Described, int Used)> index,
                                              int total, bool extracted, int voices, int withText, int withSpeaker, int inBanks, int inScripts, int described)
        {
            var sb = new System.Text.StringBuilder();
            sb.Append(@"# Sound catalog

Every sound file in the game's `Pc Sound` folder, with what DCoTE Mod Studio knows about it. Use it to find a sound to
replace (see [sounds.md](../sounds.md)), or to help describe the ones nobody has named yet.

These pages are generated by `dcotemod sound catalog` from the GOG build. Do not edit them by hand; see
[Adding descriptions](#adding-descriptions).

## What each page lists

| Column | What it is | Where it comes from |
|---|---|---|
| Sound | The file under `Pc Sound`. Scripts name it with `Sound/` in front and `.wav` at the end | The file name |
| Length | Its length in seconds | The Ogg file's last page |
| Format | Mono or stereo, and the sample rate. A replacement is converted to this | The Ogg file's first header |
| Subtitle | Voice lines only: whether the game's text tables have a line for it, and that line's id. The text itself is not listed | `Resources\Xbox\*.xbd`, see [language-tables.md](../formats/language-tables.md) |
| Speaker | Voice lines only: who says it, by the character's name in the scripts, or `Player (Jack)` for the player. ""(inferred)"" means it was worked out from the folder of the script that plays it, or from the head bone a cutscene animates, so it is less certain. Blank where no script plays the line by its number; the engine picks those, for example enemy barks | The decompiled scripts: `PlayerSay`, and `Say` with a character from `GetCharacterByName` |
| Sound banks | The levels whose XACT sound project includes it | `Pc Sound\XACT\<level>\<level>.xap` |
| Played by | The scripts that name it, and the function they pass it to | The decompiled scripts |
| Description | What the sound is, in this project's own words | [data/sound-descriptions.json](../../data/sound-descriptions.json) |

Sounds with nothing under Sound banks or Played by are played by the game engine itself.

## What is not here

The catalog holds facts about the files and descriptions written for this project. It never holds anything taken
from the game: no audio, no subtitles or other game text, and no script code. The subtitles stay on your own
computer: `dcotemod sound info` and DCoTE Mod Studio read them from your copy of the game.

## Totals

");
            sb.Append($"| | Count |\n|---|---|\n");
            sb.Append($"| Sounds | {total:N0} |\n");
            sb.Append($"| Voice lines with a subtitle | {withText:N0} of {voices:N0} |\n");
            sb.Append(extracted ? $"| Voice lines with a known speaker | {withSpeaker:N0} of {voices:N0} |\n" : "| Voice lines with a known speaker | (scripts not extracted) |\n");
            sb.Append($"| In a level's sound bank | {inBanks:N0} |\n");
            sb.Append(extracted ? $"| Named in a script | {inScripts:N0} |\n" : "| Named in a script | (scripts not extracted) |\n");
            sb.Append($"| With a description | {described:N0} |\n\n");
            sb.Append("## Pages\n\n| Page | Sounds | Played by a script | Described |\n|---|---|---|---|\n");
            foreach (var p in index)
                sb.Append($"| [{p.Title}]({p.File}) | {p.Count:N0} | {p.Used:N0} | {p.Described:N0} |\n");
            sb.Append(@"
## Adding descriptions

Descriptions live in [data/sound-descriptions.json](../../data/sound-descriptions.json), keyed by the sound's path
under `Pc Sound` with forward slashes:

```json
{
  ""sounds"": {
    ""SFX/07529.ogg"": ""A threat shouted at the player; a separate recording of the same words as Voice/GLOBAL/005960, played by the engine""
  }
}
```

Write what the sound is in your own words. Do not paste subtitles or other text from the game. DCoTE Mod Studio
and `dcotemod sound info` show these descriptions when you have no note of your own. Then regenerate the catalog:

```powershell
dcotemod sound catalog --game ""C:\...\Call of Cthulhu - DCotE"" --work work --out docs\sound-catalog
```

The scripts must be extracted (`dcotemod extract`) for the Played by column.
");
            File.WriteAllText(Path.Combine(outDir, "README.md"), sb.ToString());
        }
    }
}
