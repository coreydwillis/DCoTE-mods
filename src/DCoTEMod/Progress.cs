// DCoTE-mods - progress for Mod Studio's progress bar.
// When DCOTEMOD_PROGRESS=1 (Mod Studio sets it), long commands print lines like
//   ##progress 1200 5382 Decompiling scripts
// which Mod Studio shows as a progress bar and keeps out of its Output panel. A total of 0 means the step's length
// is not known. Without the variable nothing is printed, so the command line looks as before.
using System;

namespace DCoTEMods
{
    internal static class Progress
    {
        private static readonly bool On = Environment.GetEnvironmentVariable("DCOTEMOD_PROGRESS") == "1";
        private static readonly object Gate = new object();
        private static int lastPermille = -1;
        private static string lastLabel;

        /// <summary>Reports that <paramref name="done"/> of <paramref name="total"/> items of a step are done.
        /// Printed only when the step or its tenth of a percent changes.</summary>
        public static void Report(long done, long total, string label)
        {
            if (!On)
                return;
            int permille = total > 0 ? (int)(Math.Clamp(done, 0, total) * 1000 / total) : -1;
            lock (Gate)
            {
                if (permille == lastPermille && label == lastLabel)
                    return;
                lastPermille = permille;
                lastLabel = label;
                Console.WriteLine($"##progress {done} {total} {label}");
            }
        }

        /// <summary>Starts a step whose length is not known.</summary>
        public static void Step(string label) => Report(0, 0, label);
    }
}
