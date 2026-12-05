// DCoTE-mods - who speaks each voice line, worked out from the scripts that play it.
// The game's text tables hold no speaker, but scripts play a line by its text id and name the character:
//   PlayerSay(601, 0)                                   the player
//   cVar765 = GetCharacterByName("Police2"); Say(cVar765, 2925, 1)    Police2
//   Say(Me, 3010, 1)                                    the character the script belongs to: the deepest of its
//                                                       folders that is a character's name elsewhere in the scripts
//   SayCutsceneCharacter("...", "Bip01busdriver Head", 476, ...)      the character whose head bone is named
// The last two are inferred, and marked so.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class Speakers
    {
        public const string Player = "Player (Jack)";   // Jack Walters, the player character
        private const int NameOnly = -1;

        // the full names of the game's named characters (from the levels' character lists, dcotemod model list):
        // a script that names one by a single word ("Billingham", "Zadok") is shown with the full name
        private static readonly string[] FullNames =
        {
            "Andrew Martin", "Brian Burnham", "Charles Gilman", "Edgar Hoover", "Elliot Ropes", "Jacob Marsh",
            "Joe Sargent", "Josiah Bentley", "Lucas Mackey", "Nathan Birch", "Ramona Waites", "Rebecca Lawrence",
            "Robert Marsh", "Ruth Billingham", "Sebastian Marsh", "Zadok Allen",
        };

        /// <summary>The full name for a one-word character name that matches exactly one named character.</summary>
        public static string FullName(string name)
        {
            if (string.IsNullOrEmpty(name) || name.Contains(' ')) return name;
            // the scripts call Thomas Waites (the man in the Waites house) "waits"; Ramona is "Ramona"
            if (name.Equals("Waits", StringComparison.OrdinalIgnoreCase) || name.Equals("Waites", StringComparison.OrdinalIgnoreCase)) return "Thomas Waites";
            var hits = FullNames.Where(f => f.Split(' ').Any(w => w.Equals(name, StringComparison.OrdinalIgnoreCase))).ToList();
            return hits.Count == 1 ? hits[0] : name;
        }   // a character name seen in a script, not a line

        public readonly struct Found
        {
            public readonly int Id;
            public readonly string Name;
            public readonly bool Inferred;
            public Found(int id, string name, bool inferred) { Id = id; Name = name; Inferred = inferred; }
        }

        private static readonly Regex Assign = new Regex(
            @"(\w+)\s*=\s*(?:GetCharacterByName|AddCharacter)\s*\(\s*""([^""]+)""", RegexOptions.Compiled);
        private static readonly Regex PlayerSay = new Regex(@"\bPlayerSay\w*\s*\(\s*(\d+)\s*[,)]", RegexOptions.Compiled);
        private static readonly Regex CharacterSay = new Regex(
            @"\b(?:Say|SayWithoutSuspend|SayOverrideSubtitles|SayWithoutSuspendOverrideSubtitles|SayAmbient)\s*\(\s*(""[^""]*""|\w+)\s*,\s*(\d+)\s*[,)]",
            RegexOptions.Compiled);
        private static readonly Regex CutsceneSay = new Regex(
            @"\bSayCutsceneCharacter\w*\s*\(\s*""[^""]*""\s*,\s*""Bip01\s*([^""]*?)\s*Head""\s*,\s*(\d+)\s*[,)]", RegexOptions.Compiled);

        /// <summary>The text ids a script line says (PlayerSay, Say..., SayCutsceneCharacter...).</summary>
        public static IEnumerable<int> SaidIds(string line)
        {
            if (line.IndexOf("Say", StringComparison.Ordinal) < 0)
                yield break;
            foreach (Match m in PlayerSay.Matches(line)) yield return int.Parse(m.Groups[1].Value);
            foreach (Match m in CutsceneSay.Matches(line)) yield return int.Parse(m.Groups[2].Value);
            foreach (Match m in CharacterSay.Matches(line)) yield return int.Parse(m.Groups[2].Value);
        }

        /// <summary>The speakers a script names. <paramref name="script"/> is its path in the work folder.</summary>
        public static List<Found> Scan(string script, string[] lines)
        {
            List<Found> found = null;
            Dictionary<string, string> vars = null;
            foreach (string line in lines)
                if (line.IndexOf("Character", StringComparison.Ordinal) >= 0)
                    foreach (Match m in Assign.Matches(line))
                    {
                        (vars ??= new Dictionary<string, string>())[m.Groups[1].Value] = m.Groups[2].Value;
                        Add(ref found, NameOnly, m.Groups[2].Value, false);   // for the spelling of folder names
                    }

            string owner = null;   // the script's folders, for Say(Me, ...)
            foreach (string line in lines)
            {
                if (line.IndexOf("Say", StringComparison.Ordinal) < 0)
                    continue;
                foreach (Match m in PlayerSay.Matches(line))
                    Add(ref found, int.Parse(m.Groups[1].Value), Player, false);
                foreach (Match m in CutsceneSay.Matches(line))
                    if (m.Groups[1].Value != "")
                        Add(ref found, int.Parse(m.Groups[2].Value), m.Groups[1].Value, true);
                foreach (Match m in CharacterSay.Matches(line))
                {
                    string who = m.Groups[1].Value;
                    int id = int.Parse(m.Groups[2].Value);
                    if (who.StartsWith("\""))
                        Add(ref found, id, who.Trim('"'), false);
                    else if (vars != null && vars.TryGetValue(who, out string name))
                        Add(ref found, id, name, false);
                    else if (who == "Me")
                    {
                        owner ??= Folders(script);
                        if (owner != "")
                            Add(ref found, id, FoldersMark + owner, true);
                    }
                }
            }
            return found;
        }

        private const char FoldersMark = '\u0001';   // marks a list of folders, resolved in Merge

        /// <summary>The folders of a script below its level folder, deepest first: "brian" for
        /// scripts/04_jail_break/brian/x.hfs, "foundry/hoover/fbiagents" for .../fbiagents/hoover/foundry/x.hfs.</summary>
        private static string Folders(string script)
        {
            var parts = script.Replace('\\', '/').Split('/').ToList();
            parts.RemoveAt(parts.Count - 1);   // the file
            int s = parts.FindLastIndex(p => p.Equals("scripts", StringComparison.OrdinalIgnoreCase) || p.Equals("gamescripts", StringComparison.OrdinalIgnoreCase));
            parts = parts.Skip(s + 2).ToList();   // below the level folder
            parts.Reverse();
            return string.Join("/", parts);
        }

        private static void Add(ref List<Found> found, int id, string name, bool inferred) =>
            (found ??= new List<Found>()).Add(new Found(id, name, inferred));

        /// <summary>Merges what the scripts say about each line: one entry per name (ignoring case, preferring the
        /// spelling of a name that was not inferred), names that are certain first.</summary>
        public static Dictionary<int, List<(string Name, bool Inferred)>> Merge(IEnumerable<Found> all)
        {
            var byId = new Dictionary<int, List<(string Name, bool Inferred)>>();
            var list0 = all.ToList();
            // folder and bone names are lower case: spell them as the scripts name the character, e.g. brian -> Brian
            var spelling = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (var f in list0)
                if (!f.Inferred && !spelling.ContainsKey(f.Name))
                    spelling[f.Name] = f.Name;
            foreach (var f0 in list0)
            {
                if (f0.Id == NameOnly)
                    continue;
                var f = f0;
                if (f.Name[0] == FoldersMark)
                {
                    // Say(Me, ...): the deepest folder that is a character's name, e.g. hoover in hoover/foundry
                    string who = f.Name.Substring(1).Split('/').FirstOrDefault(p => spelling.ContainsKey(p));
                    if (who == null)
                        continue;
                    f = new Found(f.Id, spelling[who], true);
                }
                else if (f.Inferred)   // a cutscene head bone
                    f = new Found(f.Id, spelling.TryGetValue(f.Name, out string known) ? known
                        : char.ToUpperInvariant(f.Name[0]) + f.Name.Substring(1), true);
                if (f.Name != Player)
                    f = new Found(f.Id, FullName(f.Name), f.Inferred);
                if (!byId.TryGetValue(f.Id, out var list))
                    byId[f.Id] = list = new List<(string, bool)>();
                int i = list.FindIndex(x => x.Name.Equals(f.Name, StringComparison.OrdinalIgnoreCase));
                if (i < 0)
                    list.Add((f.Name, f.Inferred));
                else if (list[i].Inferred && !f.Inferred)
                    list[i] = (f.Name, false);
            }
            foreach (var list in byId.Values)
                list.Sort((a, b) => a.Inferred != b.Inferred ? (a.Inferred ? 1 : -1) : string.Compare(a.Name, b.Name, StringComparison.OrdinalIgnoreCase));
            return byId;
        }
    }
}
