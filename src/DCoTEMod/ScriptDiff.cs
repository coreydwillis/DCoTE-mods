// DCoTE-mods - turns an edited level script into small find/replace edits against the original, so a
// mod pack carries only the changed lines (plus a little context to find them), never whole game scripts.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class ScriptDiff
    {
        private const int MaxContext = 12;
        private const int MergeGap = 2;
        private const int MaxD = 4000;

        /// <summary>Edits that turn original into edited (both compared with \n line ends).</summary>
        public static List<TextEdit> Edits(string original, string edited)
        {
            original = original.Replace("\r\n", "\n");
            edited = edited.Replace("\r\n", "\n");
            if (original == edited)
                return new List<TextEdit>();
            string[] a = Lines(original), b = Lines(edited);
            var hunks = Hunks(a, b);
            if (hunks != null)
            {
                var edits = hunks.Select(h => Edit(a, b, h, original)).ToList();
                if (Check(edits, original, edited))
                    return edits;
            }
            // fallback: one edit from the first to the last changed line
            int pre = 0, suf = 0;
            while (pre < a.Length && pre < b.Length && a[pre] == b[pre]) pre++;
            while (suf < a.Length - pre && suf < b.Length - pre && a[a.Length - 1 - suf] == b[b.Length - 1 - suf]) suf++;
            var one = new List<TextEdit> { Edit(a, b, new[] { pre, a.Length - suf, pre, b.Length - suf }, original) };
            if (!Check(one, original, edited))
                throw new ToolException("could not express the change as edits");
            return one;
        }

        private static bool Check(List<TextEdit> edits, string original, string edited)
        {
            try
            {
                string s = original;
                foreach (var e in edits) s = e.Apply(s);
                return s == edited;
            }
            catch (ModPackException)
            {
                return false;
            }
        }

        /// <summary>Lines with their "\n" kept, so joining them gives the text back exactly.</summary>
        private static string[] Lines(string s)
        {
            var list = new List<string>();
            int start = 0;
            for (int i = 0; i < s.Length; i++)
                if (s[i] == '\n') { list.Add(s.Substring(start, i - start + 1)); start = i + 1; }
            if (start < s.Length) list.Add(s.Substring(start));
            return list.ToArray();
        }

        /// <summary>A replace edit for hunk {a0, a1, b0, b1}, with context lines added until the text is unique.</summary>
        private static TextEdit Edit(string[] a, string[] b, int[] h, string original)
        {
            int s = h[0], e = h[1];
            for (int ctx = 0; ; ctx++)
            {
                string find = Join(a, s, e);
                if (find.Length > 0 && Count(original, find) == 1)
                    break;
                if (ctx >= MaxContext || (s == 0 && e == a.Length))
                    break;
                if (s > 0) s--;
                if (e < a.Length && (ctx % 2 == 1 || s == 0)) e++;
            }
            return new TextEdit
            {
                Op = "replace",
                Find = Join(a, s, e),
                Text = Join(a, s, h[0]) + Join(b, h[2], h[3]) + Join(a, h[1], e),
                Count = 1,
            };
        }

        private static string Join(string[] lines, int from, int to)
        {
            var sb = new StringBuilder();
            for (int i = from; i < to; i++) sb.Append(lines[i]);
            return sb.ToString();
        }

        private static int Count(string s, string find)
        {
            int n = 0;
            for (int i = s.IndexOf(find, StringComparison.Ordinal); i >= 0 && n < 2; i = s.IndexOf(find, i + 1, StringComparison.Ordinal))
                n++;
            return n;
        }

        /// <summary>Changed ranges {a0, a1, b0, b1} by Myers' diff, close ones merged; null if too different.</summary>
        private static List<int[]> Hunks(string[] a, string[] b)
        {
            int n = a.Length, m = b.Length, max = n + m, off = max + 1;
            var v = new int[2 * max + 3];
            var trace = new List<int[]>();
            bool done = false;
            for (int d = 0; d <= max && !done; d++)
            {
                if (d > MaxD) return null;
                for (int k = -d; k <= d; k += 2)
                {
                    int x = k == -d || (k != d && v[off + k - 1] < v[off + k + 1]) ? v[off + k + 1] : v[off + k - 1] + 1;
                    int y = x - k;
                    while (x < n && y < m && a[x] == b[y]) { x++; y++; }
                    v[off + k] = x;
                    if (x >= n && y >= m) done = true;
                }
                var snap = new int[2 * d + 1];
                for (int k = -d; k <= d; k++) snap[k + d] = v[off + k];
                trace.Add(snap);
            }

            var deleted = new bool[n];
            var inserted = new bool[m];
            int cx = n, cy = m;
            for (int d = trace.Count - 1; d > 0; d--)
            {
                int[] prev = trace[d - 1];
                int k = cx - cy;
                int prevK = k == -d || (k != d && prev[k - 1 + d - 1] < prev[k + 1 + d - 1]) ? k + 1 : k - 1;
                int prevX = prev[prevK + d - 1], prevY = prevX - prevK;
                while (cx > prevX && cy > prevY) { cx--; cy--; }
                if (prevK == k + 1) inserted[prevY] = true;
                else deleted[prevX] = true;
                cx = prevX;
                cy = prevY;
            }

            var hunks = new List<int[]>();
            int i = 0, j = 0;
            while (i < n || j < m)
            {
                if (i < n && j < m && !deleted[i] && !inserted[j]) { i++; j++; continue; }
                int i0 = i, j0 = j;
                while (i < n && deleted[i]) i++;
                while (j < m && inserted[j]) j++;
                if (i == i0 && j == j0) { i++; j++; continue; } // should not happen
                var last = hunks.Count > 0 ? hunks[hunks.Count - 1] : null;
                if (last != null && i0 - last[1] <= MergeGap && j0 - last[3] == i0 - last[1])
                {
                    last[1] = i;
                    last[3] = j;
                }
                else
                    hunks.Add(new[] { i0, i, j0, j });
            }
            return hunks;
        }
    }
}
