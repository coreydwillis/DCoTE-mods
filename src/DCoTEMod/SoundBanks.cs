// DCoTE-mods - adding a sound to a level's sound bank (an experiment).
//   dcotemod sound bank add <sound> --level LEVEL [--from LEVEL]
//                                     copy the sound's wave entry, sound and cue from a level whose bank has it
//   dcotemod sound bank restore --level LEVEL | --all
//   dcotemod sound bank list           levels whose sound bank was changed
// A level plays only the sound effects in its own XACT project, Pc Sound\XACT\<LEVEL>\<LEVEL>.xap, and in
// XACT\COMMON\CommonSounds.xap. The game reads the .xap itself, so a sound added to it may play in that level.
// The original .xap is kept in Pc Sound\_dcotemod_original\XACT\<LEVEL>\.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class SoundBanks
    {
        public static int Run(Options opts)
        {
            string sub = opts.Arg(1, "sound bank command (add, restore, list)");
            switch (sub)
            {
                case "add": return Add(opts);
                case "restore": return Restore(opts);
                case "list": return List(opts);
                default: throw new ToolException($"unknown sound bank command '{sub}' (add, restore, list)");
            }
        }

        private static string XactDir(string game) => Path.Combine(Sounds.SoundDir(game), "XACT");
        private static string BackupDir(string game) => Path.Combine(Sounds.SoundDir(game), Sounds.BackupFolder, "XACT");

        /// <summary>The level's .xap: XACT\01_HOUSE\01_HOUSE.xap.</summary>
        private static string XapOf(string game, string level)
        {
            string dir = Path.Combine(XactDir(game), level);
            if (!Packs.ModPack.SafeRelative(level) || !Directory.Exists(dir))
                throw new ToolException($"no sound bank for level '{level}' (looked in Pc Sound\\XACT\\{level})");
            string xap = Directory.GetFiles(dir, "*.xap").FirstOrDefault()
                         ?? throw new ToolException($"Pc Sound\\XACT\\{level} has no .xap file");
            return xap;
        }

        // ---- a minimal reader for XACT project files ----------------------------------------------------------

        /// <summary>A block: a keyword line, "{", its lines, and the matching "}" at the same indent.</summary>
        private sealed class Block
        {
            public string Kind;
            public int Begin, End;   // the keyword line and the closing brace line, inclusive
            public int Indent;
        }

        private sealed class Xap
        {
            public List<string> Lines;
            public string NewLine;

            public static Xap Read(string path)
            {
                string text = File.ReadAllText(path, Encoding.Latin1);
                var x = new Xap { NewLine = text.Contains("\r\n") ? "\r\n" : "\n" };
                x.Lines = text.Replace("\r\n", "\n").Split('\n').ToList();
                return x;
            }

            public void Write(string path) =>
                File.WriteAllText(path, string.Join(NewLine, Lines), Encoding.Latin1);

            /// <summary>The blocks directly inside lines [from, to) at the given indent.</summary>
            public List<Block> Children(int from, int to, int indent)
            {
                var list = new List<Block>();
                string pad = new string(' ', indent);
                for (int i = from; i < to - 1; i++)
                {
                    string l = Lines[i];
                    if (!l.StartsWith(pad) || l.Length <= indent || l[indent] == ' ' || l.TrimEnd().EndsWith(";")
                        || Lines[i + 1] != pad + "{")
                        continue;
                    int end = i + 2;
                    while (end < to && Lines[end] != pad + "}")
                        end++;
                    if (end >= to)
                        throw new ToolException($"the sound bank is not in the expected form (no closing brace for line {i + 1})");
                    list.Add(new Block { Kind = l.Trim(), Begin = i, End = end, Indent = indent });
                    i = end;
                }
                return list;
            }

            public List<Block> Children(Block b) => Children(b.Begin + 2, b.End, b.Indent + 4);

            /// <summary>The value of "Key = value;" directly inside a block.</summary>
            public string Value(Block b, string key)
            {
                string want = new string(' ', b.Indent + 4) + key + " = ";
                for (int i = b.Begin + 2; i < b.End; i++)
                    if (Lines[i].StartsWith(want) && Lines[i].EndsWith(";"))
                        return Lines[i].Substring(want.Length, Lines[i].Length - want.Length - 1);
                return null;
            }

            public string Name(Block b) => Value(b, "Name");

            public List<Block> Top() => Children(0, Lines.Count, 0);

            public List<Block> WaveBanks() => Top().Where(b => b.Kind == "Wave Bank").ToList();

            public Block SoundBank() => Top().FirstOrDefault(b => b.Kind == "Sound Bank")
                                        ?? throw new ToolException("the .xap has no Sound Bank");

            public List<string> Categories() => Top().Where(b => b.Kind == "Sound Category").Select(Name).ToList();

            public List<string> Copy(Block b) => Lines.GetRange(b.Begin, b.End - b.Begin + 1);
        }

        /// <summary>A Registered Wave inside a sound: its bank and entry names.</summary>
        private static IEnumerable<(string Bank, string Entry, int IndexLine)> Waves(Xap x, Block sound)
        {
            var rxBank = new Regex(@"^\s*Wave Bank = (.+);$");
            var rxEntry = new Regex(@"^\s*Wave Entry = (.+);$");
            var rxIndex = new Regex(@"^\s*Wave Entry Index = \d+;$");
            string bank = null, entry = null;
            for (int i = sound.Begin; i <= sound.End; i++)
            {
                string l = x.Lines[i];
                Match m;
                if ((m = rxBank.Match(l)).Success) bank = m.Groups[1].Value;
                else if ((m = rxEntry.Match(l)).Success) entry = m.Groups[1].Value;
                else if (rxIndex.IsMatch(l))
                {
                    yield return (bank, entry, i);
                    bank = entry = null;
                }
            }
        }

        /// <summary>The wave entry for a sound file (SFX\04790.ogg), in any wave bank: (bank, entry block).</summary>
        private static (Block Bank, Block Entry)? FindEntry(Xap x, string rel)
        {
            string file = Path.ChangeExtension(rel, ".wav");
            foreach (var bank in x.WaveBanks())
                foreach (var e in x.Children(bank))
                    if (e.Kind == "Entry" && x.Value(e, "File") is string f
                        && f.Replace('/', '\\').EndsWith(@"Sound\" + file, StringComparison.OrdinalIgnoreCase))
                        return (bank, e);
            return null;
        }

        // ---- commands ------------------------------------------------------------------------------------------

        private static int Add(Options opts)
        {
            string game = Game.Locate(opts);
            string rel = Sounds.Resolve(opts.Arg(2, "sound to add (an SFX number)"));
            string level = opts.Get("level") ?? throw new ToolException("--level LEVEL names the level, e.g. --level 01_HOUSE");
            string targetPath = XapOf(game, level);
            var target = Xap.Read(targetPath);
            if (FindEntry(target, rel) != null)
                throw new ToolException($"{rel} is already in the {level} sound bank.");

            // a level whose bank has the sound, with a Sound that plays it
            var sources = opts.Get("from") is string from
                ? new List<string> { XapOf(game, from) }
                : Directory.GetFiles(XactDir(game), "*.xap", SearchOption.AllDirectories)
                    .Where(f => !f.Equals(targetPath, StringComparison.OrdinalIgnoreCase))
                    .OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList();
            Xap src = null;
            string srcLevel = null;
            List<Block> srcSounds = null;
            foreach (string s in sources)
            {
                var x = Xap.Read(s);
                if (FindEntry(x, rel) is not (Block bank, Block entry))
                    continue;
                string bankName = x.Name(bank), entryName = x.Name(entry);
                var sounds = x.Children(x.SoundBank()).Where(b => b.Kind == "Sound"
                    && Waves(x, b).Any(w => w.Bank == bankName && w.Entry == entryName)).ToList();
                if (sounds.Count == 0)
                    continue;
                (src, srcLevel, srcSounds) = (x, Path.GetFileName(Path.GetDirectoryName(s)), sounds);
                break;
            }
            if (src == null)
                throw new ToolException($"no level's sound bank has {rel}, so there is nothing to copy.");

            var tBank = target.SoundBank();
            var tChildren = target.Children(tBank);
            var tSounds = tChildren.Where(b => b.Kind == "Sound").ToList();
            var tCues = tChildren.Where(b => b.Kind == "Cue").ToList();
            if (tSounds.Count == 0 || tCues.Count == 0)
                throw new ToolException("the level's sound bank has no sounds or cues to add after");
            var tSoundNames = new HashSet<string>(tSounds.Select(target.Name));
            var tCueNames = new HashSet<string>(tCues.Select(target.Name));
            var categories = target.Categories();

            // the sounds, their waves, and the cues that play them
            var srcCues = src.Children(src.SoundBank()).Where(b => b.Kind == "Cue").ToList();
            var soundIndex = new Dictionary<string, int>();
            var newSounds = new List<string>();
            var newEntries = new Dictionary<string, List<string>>();   // target wave bank name -> lines to append
            var entryIndex = new Dictionary<(string, string), int>();
            var tBanks = target.WaveBanks().ToDictionary(target.Name);
            foreach (var s in srcSounds)
            {
                string name = src.Name(s);
                if (tSoundNames.Contains(name))
                    throw new ToolException($"the {level} sound bank already has a sound named {name}");
                if (src.Value(s, "Category") is string cat && !categories.Contains(cat))
                    throw new ToolException($"the sound's category '{cat}' is not in the {level} sound bank");
                var lines = src.Copy(s);
                foreach (var w in Waves(src, s))
                {
                    if (w.Bank == null || w.Entry == null || !tBanks.TryGetValue(w.Bank, out var tb))
                        throw new ToolException($"the {level} sound bank has no wave bank '{w.Bank}'");
                    if (!entryIndex.TryGetValue((w.Bank, w.Entry), out int idx))
                    {
                        var tEntries = target.Children(tb).Where(b => b.Kind == "Entry").ToList();
                        int at = tEntries.FindIndex(e => target.Name(e) == w.Entry);
                        if (at < 0)
                        {
                            var sb = src.WaveBanks().First(b => src.Name(b) == w.Bank);
                            var se = src.Children(sb).First(b => b.Kind == "Entry" && src.Name(b) == w.Entry);
                            if (!newEntries.TryGetValue(w.Bank, out var add))
                                newEntries[w.Bank] = add = new List<string>();
                            at = tEntries.Count + add.Count(l => l == "    Entry");
                            add.Add("");
                            add.AddRange(src.Copy(se));
                        }
                        entryIndex[(w.Bank, w.Entry)] = idx = at;
                    }
                    string old = lines[w.IndexLine - s.Begin];
                    lines[w.IndexLine - s.Begin] = Regex.Replace(old, @"\d+;$", idx + ";");
                }
                soundIndex[name] = tSounds.Count + newSounds.Count(l => l == "    Sound");
                newSounds.Add("");
                newSounds.AddRange(lines);
            }
            var newCues = new List<string>();
            int cues = 0;
            foreach (var c in srcCues)
            {
                var refs = src.Children(c).Where(b => b.Kind == "Sound").ToList();
                if (refs.Count == 0 || !refs.All(r => soundIndex.ContainsKey(src.Value(r, "Sound") ?? "")))
                    continue;
                string name = src.Name(c);
                if (tCueNames.Contains(name))
                    throw new ToolException($"the {level} sound bank already has a cue named {name}");
                var lines = src.Copy(c);
                foreach (var r in refs)
                {
                    int li = Enumerable.Range(r.Begin, r.End - r.Begin + 1).First(i => Regex.IsMatch(src.Lines[i], @"^\s*Sound Index = \d+;$"));
                    lines[li - c.Begin] = Regex.Replace(lines[li - c.Begin], @"\d+;$", soundIndex[src.Value(r, "Sound")] + ";");
                }
                newCues.Add("");
                newCues.AddRange(lines);
                cues++;
            }
            if (cues == 0)
                throw new ToolException($"no cue plays {rel} in the {srcLevel} sound bank");

            // insert from the bottom up so the line numbers above stay right
            target.Lines.InsertRange(tCues.Last().End + 1, newCues);
            target.Lines.InsertRange(tSounds.Last().End + 1, newSounds);
            foreach (var tb in tBanks.Values.OrderByDescending(b => b.Begin))
            {
                string bn = target.Name(tb);
                if (!newEntries.TryGetValue(bn, out var add))
                    continue;
                var last = target.Children(tb).Where(b => b.Kind == "Entry").LastOrDefault();
                target.Lines.InsertRange(last != null ? last.End + 1 : tb.End, last != null ? add : add.Skip(1));
            }

            string backup = Path.Combine(BackupDir(game), Path.GetRelativePath(XactDir(game), targetPath));
            if (!File.Exists(backup))
            {
                Directory.CreateDirectory(Path.GetDirectoryName(backup));
                File.Copy(targetPath, backup, false);
            }
            target.Write(targetPath);
            Console.WriteLine($"added {rel} to the {level} sound bank (copied from {srcLevel}: " +
                              $"{entryIndex.Count} wave entr{(entryIndex.Count == 1 ? "y" : "ies")}, {srcSounds.Count} sound(s), {cues} cue(s))");
            Console.WriteLine($"  original kept in Pc Sound\\{Sounds.BackupFolder}\\XACT\\{Path.GetRelativePath(XactDir(game), targetPath)}");
            Console.WriteLine($"  undo with: dcotemod sound bank restore --level {level}");
            return 0;
        }

        internal static IEnumerable<string> Changed(string game)
        {
            string root = BackupDir(game);
            if (!Directory.Exists(root))
                return Array.Empty<string>();
            return Directory.GetFiles(root, "*.xap", SearchOption.AllDirectories)
                .Select(f => Path.GetRelativePath(root, f)).OrderBy(f => f, StringComparer.OrdinalIgnoreCase);
        }

        private static int Restore(Options opts)
        {
            string game = Game.Locate(opts);
            List<string> which;
            if (opts.Flag("all"))
                which = Changed(game).ToList();
            else
            {
                string level = opts.Get("level") ?? throw new ToolException("give --level LEVEL or --all");
                which = new List<string> { Path.GetRelativePath(XactDir(game), XapOf(game, level)) };
            }
            int n = 0;
            foreach (string rel in which)
            {
                string backup = Path.Combine(BackupDir(game), rel);
                if (!File.Exists(backup))
                {
                    Console.WriteLine($"  {rel} was not changed");
                    continue;
                }
                File.Copy(backup, Path.Combine(XactDir(game), rel), true);
                File.Delete(backup);
                Console.WriteLine($"  restored {rel}");
                n++;
            }
            Console.WriteLine($"{n} sound bank(s) restored.");
            return 0;
        }

        private static int List(Options opts)
        {
            string game = Game.Locate(opts);
            var all = Changed(game).ToList();
            foreach (string rel in all)
                Console.WriteLine("  changed " + rel);
            Console.WriteLine(all.Count == 0 ? "No sound banks changed." : $"{all.Count} sound bank(s) changed.");
            return 0;
        }
    }
}
