// DCoTE-mods - how the game's own scripts call each function: what the script editor checks calls against.
//
//   dcotemod functions --signatures [--work W]    JSON: each function's argument counts, the kinds of value passed
//                                                  at each place, the kind its result is put in, and how often
//
// The function table names the functions but says nothing of their arguments, and the compiler takes a call with
// too few or too many without a word. The game's scripts (the extracted work\src) are the reference: a call that
// passes a count the game never does, or a kind of value no game script passes there, is worth a look. Kinds: i
// int, f Float, s String, c Character, p Point, q Quaternion. Nothing from the scripts is copied but the counts.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class ScriptSignatures
    {
        private sealed class Sig
        {
            public int Uses;
            public readonly SortedSet<int> Counts = new SortedSet<int>();
            public readonly List<SortedSet<string>> Kinds = new List<SortedSet<string>>();
            public readonly SortedSet<string> Returns = new SortedSet<string>();
            public readonly List<(int Place, string Call)> Pending = new List<(int, string)>();
        }

        internal static readonly Dictionary<string, string> TypeKind = new Dictionary<string, string>
        {
            { "int", "i" }, { "Float", "f" }, { "String", "s" }, { "Character", "c" }, { "Point", "p" }, { "Quaternion", "q" },
        };

        private static readonly Regex Decl = new Regex(@"^\s*(int|Float|String|Character|Point|Quaternion)\s+(\w+)\s*;");
        private static readonly Regex AssignCall = new Regex(@"^\s*(\w+)\s*=\s*([A-Za-z_]\w*)\s*\(");

        public static int Run(Options opts)
        {
            var w = Workspace.From(opts);
            var sigs = new Dictionary<string, Sig>(StringComparer.Ordinal);
            foreach (string f in Directory.EnumerateFiles(w.Src, "*.hfs", SearchOption.AllDirectories))
                Scan(File.ReadAllLines(f, Encoding.Latin1), sigs);
            // results of calls passed straight to other calls: the kind the inner function's result is put in
            foreach (var s in sigs.Values)
                foreach (var (place, call) in s.Pending)
                    if (sigs.TryGetValue(call, out var inner) && inner.Returns.Count == 1)
                        s.Kinds[place].Add(inner.Returns.First());
            var json = new Dictionary<string, object>();
            foreach (var (name, s) in sigs.OrderBy(kv => kv.Key, StringComparer.Ordinal))
                json[name] = new Dictionary<string, object>
                {
                    ["uses"] = s.Uses,
                    ["counts"] = s.Counts.ToArray(),
                    ["kinds"] = s.Kinds.Select(k => string.Concat(k)).ToArray(),
                    ["returns"] = string.Concat(s.Returns),
                };
            Console.WriteLine(JsonSerializer.Serialize(json));
            return 0;
        }

        private static void Scan(string[] lines, Dictionary<string, Sig> sigs)
        {
            var vars = new Dictionary<string, string>(StringComparer.Ordinal) { { "Me", "c" }, { "Player", "c" } };
            foreach (string l in lines)
            {
                var d = Decl.Match(l);
                if (d.Success)
                    vars[d.Groups[2].Value] = TypeKind[d.Groups[1].Value];
            }
            foreach (string raw in lines)
            {
                string l = StripComment(raw);
                var a = AssignCall.Match(l);
                if (a.Success && vars.TryGetValue(a.Groups[1].Value, out string into))
                    Get(sigs, a.Groups[2].Value).Returns.Add(into);
                foreach (var (name, args) in Calls(l))
                {
                    var s = Get(sigs, name);
                    s.Uses++;
                    s.Counts.Add(args.Count);
                    for (int k = 0; k < args.Count; k++)
                    {
                        while (s.Kinds.Count <= k)
                            s.Kinds.Add(new SortedSet<string>());
                        string kind = KindOf(args[k], vars, out string call);
                        if (kind != null)
                            s.Kinds[k].Add(kind);
                        else if (call != null)
                            s.Pending.Add((k, call));
                    }
                }
            }
        }

        private static Sig Get(Dictionary<string, Sig> sigs, string name)
        {
            if (!sigs.TryGetValue(name, out var s))
                sigs[name] = s = new Sig();
            return s;
        }

        internal static string StripComment(string l)
        {
            bool inStr = false;
            for (int i = 0; i < l.Length - 1; i++)
            {
                if (l[i] == '"' && (i == 0 || l[i - 1] != '\\')) inStr = !inStr;
                else if (!inStr && l[i] == '/' && l[i + 1] == '/') return l.Substring(0, i);
            }
            return l;
        }

        private static readonly Regex CallHead = new Regex(@"\b([A-Za-z_]\w*)\s*\(");
        private static readonly HashSet<string> Keywords = new HashSet<string> { "if", "while", "for", "switch", "return" };

        /// <summary>Every call on the line, inner ones too: its name and its top-level arguments.</summary>
        internal static IEnumerable<(string Name, List<string> Args)> Calls(string l)
        {
            foreach (Match m in CallHead.Matches(l))
            {
                if (Keywords.Contains(m.Groups[1].Value) || InString(l, m.Index))
                    continue;
                int open = m.Index + m.Length - 1;
                var args = new List<string>();
                int depth = 0, start = open + 1;
                bool inStr = false, closed = false;
                for (int i = open; i < l.Length; i++)
                {
                    char c = l[i];
                    if (c == '"' && l[i - 1] != '\\') inStr = !inStr;
                    if (inStr) continue;
                    if (c == '(') depth++;
                    else if (c == ')')
                    {
                        depth--;
                        if (depth == 0)
                        {
                            string last = l.Substring(start, i - start).Trim();
                            if (last.Length > 0 || args.Count > 0) args.Add(last);
                            closed = true;
                            break;
                        }
                    }
                    else if (c == ',' && depth == 1)
                    {
                        args.Add(l.Substring(start, i - start).Trim());
                        start = i + 1;
                    }
                }
                if (closed)
                    yield return (m.Groups[1].Value, args);
            }
        }

        private static bool InString(string l, int at)
        {
            bool inStr = false;
            for (int i = 0; i < at; i++)
                if (l[i] == '"' && (i == 0 || l[i - 1] != '\\')) inStr = !inStr;
            return inStr;
        }

        private static readonly Regex Ident = new Regex(@"^[A-Za-z_]\w*$");
        private static readonly Regex CallOnly = new Regex(@"^([A-Za-z_]\w*)\s*\(.*\)$");

        /// <summary>The kind of value an argument is, when it can be told: a literal, a variable, or (call) a
        /// function's result to look up later. Null for anything else.</summary>
        internal static string KindOf(string e, Dictionary<string, string> vars, out string call)
        {
            call = null;
            e = e.Trim();
            while (e.StartsWith("(") && e.EndsWith(")") && Balanced(e.Substring(1, e.Length - 2)))
                e = e.Substring(1, e.Length - 2).Trim();
            if (e.Length == 0) return null;
            if (e.StartsWith("\"")) return "s";
            if (Regex.IsMatch(e, @"^-?\d+(\.\d+)?F$")) return "f";
            if (Regex.IsMatch(e, @"^-?\d+$")) return "i";
            if (Ident.IsMatch(e)) return vars.TryGetValue(e, out string k) ? k : null;
            var c = CallOnly.Match(e);
            if (c.Success && Balanced(e.Substring(e.IndexOf('(') + 1, e.Length - e.IndexOf('(') - 2)))
            {
                call = c.Groups[1].Value;
                return null;
            }
            return null;
        }

        private static bool Balanced(string s)
        {
            int d = 0;
            bool inStr = false;
            for (int i = 0; i < s.Length; i++)
            {
                if (s[i] == '"' && (i == 0 || s[i - 1] != '\\')) inStr = !inStr;
                if (inStr) continue;
                if (s[i] == '(') d++;
                else if (s[i] == ')' && --d < 0) return false;
            }
            return d == 0;
        }
    }
}
