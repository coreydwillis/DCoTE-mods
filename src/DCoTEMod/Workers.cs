// DCoTE-mods - decompiles (and recompiles) many scripts at once, in worker processes.
// sucklead's decompiler and compiler keep state between calls and the tool chain swaps the console and the working
// folder around each call, so they cannot run on several threads. Several processes can: each runs
// "dcotemod worker <job file>" on its share of the scripts and prints one line per script, which the parent counts
// for the progress bar. Small jobs run in this process.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace DCoTEMods
{
    internal static class Workers
    {
        public const string Decompile = "decompile";   // item: bin dir, src dir, rel
        public const string RoundTrip = "roundtrip";   // item: bin dir, src dir, rebin dir, rel
        private const string ItemPrefix = "##item\t";
        private const int MinParallel = 200;   // fewer scripts than this run in this process

        public readonly struct Result
        {
            public readonly int Index;   // of the item
            public readonly string Status, Error;
            public Result(int index, string status, string error) { Index = index; Status = status; Error = error; }
        }

        /// <summary>Runs every item; reports progress under <paramref name="label"/>. <paramref name="scratch"/> is
        /// a folder of its own, deleted afterwards. Results come in no particular
        /// order. Status: decompile gives "ok" or "fail"; roundtrip gives "identical", "size", "different",
        /// "decompile", "compile" (the last two: that step failed), or "today" (a script of the older
        /// function table, recompiled with today's numbers).</summary>
        public static List<Result> Run(string mode, IReadOnlyList<string[]> items, string scratch, string label)
        {
            try
            {
                return RunIn(mode, items, scratch, label);
            }
            finally
            {
                try { Directory.Delete(scratch, true); } catch { /* job files and scratch only */ }
            }
        }

        private static List<Result> RunIn(string mode, IReadOnlyList<string[]> items, string scratch, string label)
        {
            var results = new List<Result>(items.Count);
            // Explorer does not expose the general-purpose worker job entry point.
            int workers = WorldExplorer.Enabled ? 1 : Math.Clamp(Environment.ProcessorCount - 1, 1, 12);
            Directory.CreateDirectory(scratch);
            if (items.Count < MinParallel || workers == 1)
            {
                for (int i = 0; i < items.Count; i++)
                {
                    Progress.Report(i, items.Count, label);
                    results.Add(Do(mode, i, items[i], scratch));
                }
                return results;
            }

            var procs = new List<Process>();
            var gate = new object();
            int done = 0;
            var errors = new List<string>();
            for (int w = 0; w < workers; w++)
            {
                // every n-th item, so each worker gets a mix of the bundles
                var share = new List<string>();
                for (int i = w; i < items.Count; i += workers)
                    share.Add(i + "\t" + string.Join("\t", items[i]));
                if (share.Count == 0)
                    continue;
                string job = Path.Combine(scratch, $"job{w}.txt");
                File.WriteAllLines(job, new[] { mode, Path.Combine(scratch, "w" + w) }.Concat(share));
                var psi = new ProcessStartInfo(Environment.ProcessPath, $"worker \"{job}\"")
                {
                    UseShellExecute = false,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    CreateNoWindow = true,
                };
                psi.Environment.Remove("DCOTEMOD_PROGRESS");
                var p = new Process { StartInfo = psi };
                p.OutputDataReceived += (_, e) =>
                {
                    if (e.Data == null || !e.Data.StartsWith(ItemPrefix, StringComparison.Ordinal))
                        return;
                    var f = e.Data.Substring(ItemPrefix.Length).Split('\t', 3);
                    lock (gate)
                    {
                        results.Add(new Result(int.Parse(f[0]), f.Length > 1 ? f[1] : "", f.Length > 2 && f[2] != "" ? f[2] : null));
                        Progress.Report(++done, items.Count, label);
                    }
                };
                p.ErrorDataReceived += (_, e) => { if (!string.IsNullOrWhiteSpace(e.Data)) lock (gate) errors.Add(e.Data); };
                p.Start();
                p.BeginOutputReadLine();
                p.BeginErrorReadLine();
                procs.Add(p);
            }
            foreach (var p in procs)
            {
                p.WaitForExit();   // also waits for the last output lines
                p.Dispose();
            }
            if (results.Count != items.Count)
                throw new ToolException($"a worker stopped early: {results.Count} of {items.Count} scripts done. " +
                                        string.Join(" ", errors.Take(3)));
            return results;
        }

        /// <summary>dcotemod worker &lt;job file&gt;: the worker side of <see cref="Run"/>.</summary>
        public static int Worker(string jobFile)
        {
            var lines = File.ReadAllLines(jobFile);
            string mode = lines[0], scratch = lines[1];
            Directory.CreateDirectory(scratch);
            var stdout = Console.Out;
            foreach (string line in lines.Skip(2))
            {
                var f = line.Split('\t');
                var r = Do(mode, int.Parse(f[0]), f.Skip(1).ToArray(), scratch);
                stdout.WriteLine(ItemPrefix + r.Index + "\t" + r.Status + "\t" + Clean(r.Error));
            }
            stdout.Flush();
            return 0;
        }

        private static Result Do(string mode, int index, string[] f, string scratch)
        {
            if (mode == Decompile)
            {
                string err = Toolchain.Decompile(f[0], f[1], f[2]);
                return new Result(index, err == null ? "ok" : "fail", err);
            }
            if (mode == RoundTrip)
            {
                string rel = f[3];
                string err = Toolchain.Decompile(f[0], f[1], rel);
                if (err != null)
                    return new Result(index, "decompile", err);
                err = Toolchain.Compile(f[1], f[2], rel, scratch);
                if (err != null)
                    return new Result(index, "compile", err);
                string a = Path.Combine(f[0], rel), b = Path.Combine(f[2], rel);
                // a script of the older function table recompiles with today's numbers, so it can't be the same bytes
                if (Toolchain.BaseAddress(a) == banallib.FunctionTable.OlderBase)
                    return new Result(index, "today", null);
                string status = Commands.FilesEqual(a, b) ? "identical"
                    : new FileInfo(PortableIO.Fs.P(a)).Length == new FileInfo(PortableIO.Fs.P(b)).Length ? "size" : "different";
                return new Result(index, status, null);
            }
            throw new ToolException("unknown worker job: " + mode);
        }

        private static string Clean(string s) => s == null ? "" : s.Replace('\t', ' ').Replace('\r', ' ').Replace('\n', ' ');
    }
}
