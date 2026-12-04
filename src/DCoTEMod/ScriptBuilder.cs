// DCoTE-mods - builds level script bundles for mod packs on the player's own machine.
// The game's original bundles are unbatched once into <game>\ModPacks\.cache\base (no game content is
// ever shipped in a pack); a script is decompiled only when a pack edits it, and the bundles built for a
// given set of edits are kept in .cache\built\<hash>, so pressing Play again with the same packs is instant.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal sealed class ScriptBuilder : IScriptBuilder
    {
        private static readonly Encoding Ansi = Encoding.GetEncoding(1252);
        private const int KeepBuilds = 4;

        private readonly string cacheDir;
        private readonly Workspace w;
        private readonly string baseKey;
        private readonly Action<string> log;

        public ScriptBuilder(string game, string cacheDir, Action<string> log)
        {
            this.cacheDir = cacheDir;
            this.log = log;
            w = new Workspace(Path.Combine(cacheDir, "base"));
            string scripts = Game.OriginalScriptsDir(game);
            baseKey = string.Join("|", Game.Bundles(scripts).Select(b =>
                Path.GetFileName(b) + ":" + new FileInfo(b).Length + ":" + File.GetLastWriteTimeUtc(b).Ticks));
            string keyFile = Path.Combine(w.Meta, "source.txt");
            if (File.Exists(keyFile) && File.ReadAllText(keyFile) == baseKey)
                return;
            log("Unpacking the game's level scripts (first time only)...");
            if (Directory.Exists(w.Root))
                Directory.Delete(w.Root, true);
            w.Unpack(scripts, _ => { });
            File.WriteAllText(keyFile, baseKey);
        }

        private static string TreeName(Workspace.Tree t) => t.Bundle ?? "";

        public IDictionary<string, string> Sources(string script)
        {
            var result = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            string rel = Toolchain.Rel(script);
            string binRel = Path.ChangeExtension(rel, ".bin");
            foreach (var t in w.Trees())
            {
                if (!File.Exists(Path.Combine(t.Bin, binRel)))
                    continue;
                string src = Path.Combine(t.Src, Path.ChangeExtension(rel, ".hfs"));
                if (!File.Exists(src))
                {
                    string err = Toolchain.Decompile(t.Bin, t.Src, binRel);
                    if (err != null)
                    {
                        if (t.Bundle == null)
                            throw new ModPackException(script + " could not be decompiled: " + err);
                        // a bundle with its own copy, made by an older script compiler: it keeps the original
                        log($"  note: {t.Bundle} has its own copy of {script} that can't be decompiled; that level keeps the original");
                        continue;
                    }
                }
                result[TreeName(t)] = File.ReadAllText(src, Ansi);
            }
            return result;
        }

        public IList<string> Build(IDictionary<string, IDictionary<string, string>> changed, string outDir, Action<string> log)
        {
            var parts = new List<string> { baseKey };
            foreach (var t in changed.OrderBy(k => k.Key, StringComparer.OrdinalIgnoreCase))
                foreach (var f in t.Value.OrderBy(k => k.Key, StringComparer.OrdinalIgnoreCase))
                    parts.Add(t.Key + "|" + f.Key + "|" + f.Value.Replace("\r\n", "\n"));
            string key = Paths.Sha256(parts).Substring(0, 16);
            string built = Path.Combine(cacheDir, "built", key);
            if (!File.Exists(Path.Combine(built, "done")))
            {
                if (Directory.Exists(built))
                    Directory.Delete(built, true);
                Directory.CreateDirectory(built);
                foreach (var t in changed)
                    BuildTree(w.Trees().First(x => string.Equals(TreeName(x), t.Key, StringComparison.OrdinalIgnoreCase)), t.Value, built, log);
                File.WriteAllText(Path.Combine(built, "done"), "");
                Prune(Path.Combine(cacheDir, "built"), key);
            }
            else
                log("Level scripts: using the bundles built last time for these edits.");
            Directory.CreateDirectory(outDir);
            var written = new List<string>();
            foreach (string bat in Directory.GetFiles(built, "*.bat"))
            {
                string dest = Path.Combine(outDir, Path.GetFileName(bat));
                File.Copy(bat, dest, true);
                written.Add(dest);
            }
            return written;
        }

        private void BuildTree(Workspace.Tree tree, IDictionary<string, string> files, string outDir, Action<string> log)
        {
            string name = TreeName(tree);
            string editBin = Path.Combine(cacheDir, "edit", name.Length == 0 ? "_shared" : name);
            if (Directory.Exists(editBin))
                Directory.Delete(editBin, true);
            var binRels = new List<string>();
            foreach (var f in files)
            {
                string rel = Path.ChangeExtension(Toolchain.Rel(f.Key), ".hfs");
                string src = Path.Combine(tree.Src, rel);
                string original = File.ReadAllText(src, Ansi);
                try
                {
                    File.WriteAllText(src, f.Value, Ansi);
                    string err = Toolchain.Compile(tree.Src, editBin, rel, Path.Combine(cacheDir, "scratch"));
                    if (err != null)
                        throw new ModPackException(f.Key + " did not compile after the edits:\n" + err);
                }
                finally
                {
                    File.WriteAllText(src, original, Ansi);
                }
                log("  compiled " + f.Key + (name.Length > 0 ? " (" + name + ")" : ""));
                binRels.Add(Path.ChangeExtension(rel, ".bin"));
            }

            // the bundles of this tree that hold one of the scripts
            var isolated = w.IsolatedBundles();
            var bundles = Directory.GetFiles(w.Lists, "*.lst").Where(lst =>
            {
                string b = Path.GetFileNameWithoutExtension(lst);
                bool inTree = tree.Bundle == null ? !isolated.Contains(b, StringComparer.OrdinalIgnoreCase)
                                                  : string.Equals(b, tree.Bundle, StringComparison.OrdinalIgnoreCase);
                return inTree && File.ReadLines(lst).Any(l => binRels.Contains(l.Trim(), StringComparer.OrdinalIgnoreCase));
            }).OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList();

            // batch with the edited .bin files swapped into the tree, then put the originals back
            string aside = Path.Combine(cacheDir, "aside");
            if (Directory.Exists(aside))
                Directory.Delete(aside, true);
            try
            {
                foreach (string rel in binRels)
                {
                    string orig = Path.Combine(tree.Bin, rel), keep = Path.Combine(aside, rel);
                    Directory.CreateDirectory(Path.GetDirectoryName(keep));
                    File.Copy(orig, keep, true);
                    File.Copy(Path.Combine(editBin, rel), orig, true);
                }
                foreach (string lst in bundles)
                {
                    string bundle = Path.GetFileNameWithoutExtension(lst);
                    Toolchain.Batch(tree.Bin, lst, Path.Combine(outDir, bundle + ".bat"));
                    log("  bundle " + bundle);
                }
            }
            finally
            {
                foreach (string rel in binRels)
                {
                    string keep = Path.Combine(aside, rel);
                    if (File.Exists(keep))
                        File.Copy(keep, Path.Combine(tree.Bin, rel), true);
                }
                if (Directory.Exists(aside))
                    Directory.Delete(aside, true);
            }
        }

        private static void Prune(string builtRoot, string keep)
        {
            var old = new DirectoryInfo(builtRoot).GetDirectories()
                .Where(d => d.Name != keep).OrderByDescending(d => d.LastWriteTimeUtc).Skip(KeepBuilds - 1);
            foreach (var d in old)
            {
                try { d.Delete(true); } catch (IOException) { /* in use: next time */ }
            }
        }
    }
}
