// dcotemod safety: adds character checks to the extracted level scripts, so a script that acts on a
// character who is dead or gone skips that step and carries on, instead of crashing or waiting forever.
//
// For each statement that names a character (a Character variable set from GetCharacterByName("X"), or
// "X" given to a function that runs a script or a watch on that character), it inserts the game's own
// tests in front:
//     nSafe = 0 (gone), 1 (there, alive or not yet activated) or 2 (dead)
// and runs the statement only when nSafe allows it: things a body still takes (stop, deactivate, delete,
// status, position, being shot at) need 1 or 2; everything else (talking, moving, animations, aiming,
// events, running scripts on them) needs 1. A skipped assignment gets a value that keeps the script
// going: IsCharacterDead gives 1, and inside "while (v == K)" style loops v gets a value that ends the
// loop, so a scene that waits for a character to arrive or finish moves on.
//
// Statements on Me and Player are left alone (a character's own scripts end with it). The edits are
// written into the work folder's .hfs files; build and pack export as usual. A script that already has the
// checks (it sets nSafe) is skipped, so running it again changes nothing.

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class Safety
    {
        // things a dead body (or a character no longer active) still takes; anything else needs a living one
        private static readonly HashSet<string> BodyOk = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "StopAllScripts", "StopScriptEx", "DeactivateCharacter", "DeleteCharacter", "ClearViewMemory",
            "RemoveEventResponseEx", "ClearZones", "CullCharacter", "TerminateMotion", "StopAllAnimations",
            "SetStatus", "SetStatusInt", "SetStatusString", "GetStatus", "SetExperience", "SetExperienceInt",
            "SetExperienceString", "GetExperience", "GetExperienceInt", "GetExperienceString", "IsCharacterDead",
            "GetPositionOfCharacter", "GetPositionOfCharacterHead", "GetDistanceFromCharacterToCharacter",
            "GetRoomWithin", "Kill", "Damage", "ApplyDamageTexture", "StartDeathFade", "ChooseDeathAnimation",
            "FireWeaponAtCharacter", "ActivateCharacter", "ReportRunningScriptsEx", "GetMode",
        };

        // tests the scripts already make; never guarded
        private static readonly HashSet<string> Tests = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "GetCharacterByName", "AddCharacter", "DoesCharacterExist", "DoesCharacterExistEx",
            "DoesCharacterExistIncInactiveEx", "IsCharacterAliveAndActive", "Print",
        };

        // functions given a character's name: (function, index of the quoted argument)
        private static readonly Dictionary<string, int> ByName = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase)
        {
            { "D_PlayerWatchNpc", 0 }, { "RunGameScriptEx", 1 }, { "RunScript", 1 },
        };

        private const string Flag = "nSafe", Temp = "nSafeT", Char = "cSafe";

        private static readonly Regex Assign = new Regex(@"^\s*(\w+)\s*=\s*GetCharacterByName\s*\(\s*""([^""]+)""\s*\)\s*;");
        private static readonly Regex Decl = new Regex(@"^\s*Character\s+(\w+)\s*;");
        private static readonly Regex Call = new Regex(@"\b([A-Za-z_]\w*)\s*\(");
        private static readonly Regex Quoted = new Regex(@"""([^""]*)""");
        private static readonly Regex LoopHead = new Regex(@"^\s*while\s*\(\s*(\w+)\s*(==|!=|<=|>=|<|>)\s*(-?\d+(?:\.\d+)?)(F?)\s*\)\s*$");
        private static readonly Regex LoopTruth = new Regex(@"^\s*while\s*\(\s*(!?)\s*(\w+)\s*\)\s*$");
        private static readonly Regex Target = new Regex(@"^\s*(\w+)\s*=\s*(.+);\s*$");

        public sealed class Stats { public int Files, Guards, Escapes, LoopsLeft; public readonly List<string> Left = new List<string>(); }

        public static int Run(Options opts)
        {
            var w = Workspace.From(opts);
            var only = opts.Get("levels")?.Split(',').Select(s => s.Trim()).Where(s => s != "").ToList();
            bool dry = opts.Flag("dry-run");
            var skip = (opts.Get("skip") ?? "").Split(',').Select(s => s.Trim()).Where(s => s != "").ToList();
            var latin = Encoding.GetEncoding(1252);
            var files = w.SourceFiles().Where(f => only == null || only.Any(l => f.Replace('\\', '/').Split('/').Contains(l, StringComparer.OrdinalIgnoreCase)))
                .Where(f => !skip.Any(k => f.Replace('\\', '/').EndsWith(k.Replace('\\', '/'), StringComparison.OrdinalIgnoreCase))).ToList();

            // every character name the scripts create or look up
            var names = new HashSet<string>(StringComparer.Ordinal);
            foreach (string f in w.SourceFiles())
                foreach (Match m in Regex.Matches(File.ReadAllText(Path.Combine(w.Root, f), latin), @"(?:GetCharacterByName|AddCharacter)\s*\(\s*""([^""]+)"""))
                    names.Add(m.Groups[1].Value);

            var st = new Stats();
            foreach (string f in files)
            {
                string path = Path.Combine(w.Root, f);
                string text = File.ReadAllText(path, latin);
                if (text.Contains(Flag + " = 0;"))
                    continue;   // done before
                string done = Guard(text, names, f, st);
                if (done == null)
                    continue;
                st.Files++;
                if (!dry)
                    File.WriteAllText(path, done, latin);
            }
            Console.WriteLine($"{(dry ? "Would add" : "Added")} {st.Guards} character check(s) in {st.Files} script(s); {st.Escapes} waiting loop(s) given a way out.");
            if (st.LoopsLeft > 0)
            {
                Console.WriteLine($"{st.LoopsLeft} loop(s) wait on a guarded call in a way this can't end; check them by hand:");
                foreach (string l in st.Left.Take(opts.Flag("verbose") ? int.MaxValue : 30))
                    Console.WriteLine("  " + l);
            }
            if (!dry && st.Files > 0)
                Console.WriteLine("Next: dcotemod build, then dcotemod pack export.");
            return 0;
        }

        /// <summary>The script with checks added, or null when it names no character.</summary>
        public static string Guard(string text, HashSet<string> names, string file, Stats st)
        {
            string nl = text.Contains("\r\n") ? "\r\n" : "\n";
            var lines = text.Replace("\r\n", "\n").Split('\n').ToList();
            var charVars = new HashSet<string>();   // Character variables declared so far: one used before its
                                                    // declaration (the decompiler puts some late) is left alone
            var nameOf = new Dictionary<string, string>();   // Character variable -> name it was last given
            var loops = new List<(string Var, string Op, string K, int Depth)>();   // the while loops we are in
            int depth = 0, added = 0;
            var output = new List<string>();
            (string, string, string)? head = null;

            foreach (string raw in lines)
            {
                string line = raw;
                string t = line.Trim();
                if (t == "{")
                {
                    depth++;
                    if (head != null) { loops.Add((head.Value.Item1, head.Value.Item2, head.Value.Item3, depth)); head = null; }
                    output.Add(line);
                    continue;
                }
                if (t == "}")
                {
                    loops.RemoveAll(l => l.Depth == depth);
                    depth--;
                    output.Add(line);
                    continue;
                }
                head = null;
                var dm = Decl.Match(line);
                if (dm.Success)
                    charVars.Add(dm.Groups[1].Value);
                var lh = LoopHead.Match(line);
                if (lh.Success)
                    head = (lh.Groups[1].Value, lh.Groups[2].Value, lh.Groups[3].Value + "|" + lh.Groups[4].Value);
                else if (LoopTruth.Match(line) is var lt && lt.Success && !Regex.IsMatch(lt.Groups[2].Value, @"^\d+$"))
                    head = (lt.Groups[2].Value, lt.Groups[1].Value == "!" ? "!" : "truth", "");
                else if (t.StartsWith("while", StringComparison.Ordinal))
                    head = ("", "", "");   // a loop we can't give a way out: still track it

                var am = Assign.Match(line);
                if (am.Success)
                    nameOf[am.Groups[1].Value] = am.Groups[2].Value;
                if (am.Success && !charVars.Contains(am.Groups[1].Value))
                    am = Match.Empty;

                if (!t.EndsWith(";") || t.StartsWith("if ") || t.StartsWith("if(") || t.StartsWith("while"))
                {
                    output.Add(line);
                    continue;
                }

                // which characters this statement acts on, and what it needs of them
                var who = new List<string>();
                bool needsAlive = false, any = false;
                foreach (Match m in Call.Matches(line))
                {
                    string fn = m.Groups[1].Value;
                    if (Tests.Contains(fn)) continue;
                    var args = Args(line, m.Index + m.Length);
                    var found = new List<string>();
                    foreach (string a in args)
                        if (charVars.Contains(a) && nameOf.TryGetValue(a, out string n)) found.Add(n);
                    if (ByName.TryGetValue(fn, out int qi) && qi < args.Count)
                    {
                        var q = Quoted.Match(args[qi]);
                        if (q.Success && args[qi].Trim() == q.Value && names.Contains(q.Groups[1].Value)) found.Add(q.Groups[1].Value);
                    }
                    if (found.Count == 0) continue;
                    any = true;
                    if (!BodyOk.Contains(fn)) needsAlive = true;
                    foreach (string n in found) if (!who.Contains(n)) who.Add(n);
                }
                if (!any && am.Success)
                {
                    // the lookup itself: only when the character is there
                    who.Add(am.Groups[2].Value);
                    any = true;
                }
                if (!any)
                {
                    output.Add(line);
                    continue;
                }

                // what a skipped statement leaves behind: IsCharacterDead reads as dead, and every loop it is
                // in that can be ended is ended, so a scene waiting on this character moves on
                var elseLines = new List<string>();
                var tm = Target.Match(line);
                if (tm.Success && !am.Success && Regex.IsMatch(tm.Groups[2].Value, @"^\s*IsCharacterDead\s*\("))
                    elseLines.Add($"{tm.Groups[1].Value} = 1;");
                else
                {
                    bool stuck = false;
                    foreach (var loop in loops)
                    {
                        if (loop.Var == "") { stuck = true; continue; }
                        string e = loop.Op == "truth" ? "0" : loop.Op == "!" ? "1" : Escape(loop.Op, loop.K);
                        string set = $"{loop.Var} = {e};";
                        if (!elseLines.Contains(set)) elseLines.Add(set);
                    }
                    if (elseLines.Count > 0) st.Escapes++;
                    else if (stuck)
                    {
                        st.LoopsLeft++;
                        st.Left.Add($"{file}: {t}");
                    }
                }

                string ind = line.Substring(0, line.Length - line.TrimStart().Length);
                output.AddRange(Check(who, ind, needsAlive));
                output.Add($"{ind}if ({Flag} {(needsAlive ? "== 1" : ">= 1")})");
                output.Add(ind + "{");
                output.Add("    " + line);
                output.Add(ind + "}");
                if (elseLines.Count > 0)
                {
                    output.Add(ind + "else");
                    output.Add(ind + "{");
                    foreach (string e in elseLines)
                        output.Add(ind + "    " + e);
                    output.Add(ind + "}");
                }
                added++;
            }
            if (added == 0)
                return null;
            st.Guards += added;

            // the check variables, after the script's first line (its Print) or at the top
            int at = output.Count > 0 && output[0].TrimStart().StartsWith("Print(") ? 1 : 0;
            output.InsertRange(at, new[] { $"int {Flag};", $"int {Temp};", $"Character {Char};" });
            return string.Join(nl, output);
        }

        /// <summary>A value that makes "while (v op K)" false. K is "number|F" (F for a float literal).</summary>
        private static string Escape(string op, string k)
        {
            var ci = System.Globalization.CultureInfo.InvariantCulture;
            string[] p = k.Split('|');
            double d = double.Parse(p[0], ci);
            double e = op switch { "==" => d + 1, "<=" => d + 1, ">=" => d - 1, _ => d };   // !=, <, > end at K
            string text = e.ToString(p[0].Contains('.') ? "0.0###" : "0", ci);
            return text + p[1];
        }

        /// <summary>Sets nSafe for the characters (the lowest of them): 0 gone, 1 there, 2 dead.</summary>
        private static IEnumerable<string> Check(List<string> who, string ind, bool needsAlive)
        {
            yield return $"{ind}{Flag} = 0;";
            // one character: the full test. Several: each must pass (nested), the flag ends as the worst
            string i = ind;
            var close = new List<string>();
            for (int k = 0; k < who.Count; k++)
            {
                string n = who[k];
                yield return $"{i}{Temp} = DoesCharacterExistIncInactiveEx(\"{n}\");";
                yield return $"{i}if ({Temp} == 1)";
                yield return i + "{";
                string j = i + "    ";
                yield return $"{j}{Temp} = DoesCharacterExist(\"{n}\");";
                yield return $"{j}if ({Temp} == 1)";
                yield return j + "{";
                yield return $"{j}    {Char} = GetCharacterByName(\"{n}\");";
                yield return $"{j}    {Temp} = IsCharacterDead({Char});";
                yield return $"{j}}}";
                if (k == who.Count - 1)
                {
                    // last one: 1 when not dead (or not active), 2 when dead; a dead earlier one already gave 2
                    yield return $"{j}if ({Flag} == 0)";
                    yield return j + "{";
                    yield return $"{j}    {Flag} = 1;";
                    yield return j + "}";
                    yield return $"{j}if ({Temp} == 1)";
                    yield return j + "{";
                    yield return $"{j}    {Flag} = 2;";
                    yield return j + "}";
                }
                else
                {
                    yield return $"{j}if ({Temp} == 1)";
                    yield return j + "{";
                    yield return $"{j}    {Flag} = 2;";
                    yield return j + "}";
                }
                close.Add(i + "}");
                i = j;
            }
            for (int k = close.Count - 1; k >= 0; k--)
                yield return close[k];
        }

        /// <summary>The top-level arguments of a call whose '(' ends just before start.</summary>
        private static List<string> Args(string line, int start)
        {
            var args = new List<string>();
            int level = 0, from = start;
            bool quote = false;
            for (int p = start; p < line.Length; p++)
            {
                char c = line[p];
                if (c == '"') quote = !quote;
                if (quote) continue;
                if (c == '(') level++;
                else if (c == ')')
                {
                    if (level == 0) { args.Add(line.Substring(from, p - from).Trim()); return args; }
                    level--;
                }
                else if (c == ',' && level == 0) { args.Add(line.Substring(from, p - from).Trim()); from = p + 1; }
            }
            return args;
        }
    }
}
