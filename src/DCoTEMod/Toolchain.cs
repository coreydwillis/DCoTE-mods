// DCoTE-mods - thin wrapper over sucklead's DCoTETools classes (MIT, compiled in unchanged).
// Their tools print progress to the console and read functiontable.csv from the current folder;
// this keeps their output quiet unless asked, and runs them from the tool folder.
using System;
using System.IO;
using System.Text;

namespace DCoTEMods
{
    internal static class Toolchain
    {
        public static bool Verbose;

        private static SucDecompiler.DeCompiler decompiler;
        private static bool compilerTableLoaded;

        public static string ToolDir => AppContext.BaseDirectory;

        /// <summary>Runs one sucklead call from the tool folder with its console output captured.</summary>
        private static string Run(Action action)
        {
            var oldOut = Console.Out;
            var oldCwd = Directory.GetCurrentDirectory();
            var log = new StringWriter();
            Console.SetOut(Verbose ? (TextWriter)new TeeWriter(oldOut, log) : log);
            Directory.SetCurrentDirectory(ToolDir);
            try
            {
                action();
            }
            finally
            {
                Directory.SetCurrentDirectory(oldCwd);
                Console.SetOut(oldOut);
            }
            return log.ToString();
        }

        /// <summary>Win32 style path: sucklead's code joins and trims with backslashes.</summary>
        public static string Win(string path) => Path.GetFullPath(path).TrimEnd('\\', '/');

        public static string Rel(string path) => path.Replace('/', '\\').TrimStart('\\');

        public static void Unbatch(string batFile, string binDir, string listDir)
        {
            Directory.CreateDirectory(binDir);
            Directory.CreateDirectory(listDir);
            var cutter = new UnBatch.Cutter
            {
                BatFilename = Win(batFile),
                OutputDirectory = Win(binDir),
                FileListDirectory = Win(listDir),
            };
            Run(cutter.Cut);
        }

        public static void Batch(string binDir, string listFile, string outBat)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(Win(outBat)));
            var batcher = new SucBatch.Batcher
            {
                BinFileDirectory = Win(binDir),
                InputFilename = Win(listFile),
                OutputFilename = Win(outBat),
            };
            bool ok = false;
            string log = Run(() => ok = batcher.CreateBatch());
            if (!ok)
                throw new ToolException($"batching {Path.GetFileName(listFile)} failed:\n{Tail(log)}");
        }

        /// <summary>Decompiles bin\rel.bin to src\rel.hfs. Returns null on success, else the error.</summary>
        public static string Decompile(string binDir, string srcDir, string rel)
        {
            rel = Path.ChangeExtension(Rel(rel), ".bin");
            // full paths now: Run switches to the tool folder, so a relative folder would point there
            binDir = Win(binDir);
            srcDir = Win(srcDir);
            string error = null;
            string log = Run(() =>
            {
                if (decompiler == null)
                {
                    SucDecompiler.FixTable.LoadFixTable(Path.Combine(ToolDir, "fixtable.csv"));
                    decompiler = new SucDecompiler.DeCompiler();
                }
                decompiler.SourceDirectory = binDir;
                decompiler.TargetDirectory = srcDir;
                try
                {
                    decompiler.DeCompileFile(rel);
                }
                catch (Exception ex)
                {
                    error = ex.GetType().Name + ": " + ex.Message;
                }
            });
            string target = Path.Combine(srcDir, Path.ChangeExtension(rel, ".hfs"));
            if (error == null && !File.Exists(target))
                error = "no output: " + Tail(log);
            return error;
        }

        /// <summary>Compiles src\rel.hfs to bin\rel.bin (via a scratch folder, so a failed compile leaves
        /// the previous .bin in place). Returns null on success, else the compiler's messages.</summary>
        public static string Compile(string srcDir, string binDir, string rel, string scratchDir)
        {
            rel = Path.ChangeExtension(Rel(rel), ".hfs");
            srcDir = Win(srcDir);
            binDir = Win(binDir);
            scratchDir = Win(scratchDir);
            string binRel = Path.ChangeExtension(rel, ".bin");
            string scratchBin = Path.Combine(scratchDir, binRel);
            if (File.Exists(scratchBin))
                File.Delete(scratchBin);
            string error = null;
            string log = Run(() =>
            {
                if (!compilerTableLoaded)
                {
                    CocCompiler.FunctionTable.LoadData();
                    compilerTableLoaded = true;
                }
                var compiler = new CocCompiler.Compiler
                {
                    SourceDirectory = srcDir,
                    TargetDirectory = scratchDir,
                };
                try
                {
                    compiler.CompileFile(rel);
                }
                catch (Exception ex)
                {
                    error = ex.GetType().Name + ": " + ex.Message;
                }
            });
            if (error == null && (!File.Exists(scratchBin) || log.Contains("ERROR")))
                error = Tail(log);
            if (error != null)
                return error;
            string target = Path.Combine(binDir, binRel);
            Directory.CreateDirectory(Path.GetDirectoryName(target));
            File.Copy(scratchBin, target, true);
            return null;
        }

        private static string Tail(string log)
        {
            log = log.Trim();
            return log.Length > 1500 ? "..." + log.Substring(log.Length - 1500) : log;
        }

        private sealed class TeeWriter : TextWriter
        {
            private readonly TextWriter a, b;
            public TeeWriter(TextWriter a, TextWriter b) { this.a = a; this.b = b; }
            public override Encoding Encoding => a.Encoding;
            public override void Write(char value) { a.Write(value); b.Write(value); }
            public override void Write(string value) { a.Write(value); b.Write(value); }
            public override void WriteLine(string value) { a.WriteLine(value); b.WriteLine(value); }
        }
    }
}
