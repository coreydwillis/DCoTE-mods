// DCoTE-mods - the work folder that extract creates and build/install use.
//   bin\    compiled scripts (.bin) as unbatched from the game; build replaces the ones you change
//   src\    decompiled source (.hfs) - edit these
//   lists\  one .lst per bundle: which scripts go into which .bat, in order
//   bat\    rebuilt bundles (build)
//   isolated\<bundle>\bin, src
//           a bundle whose copy of a shared script differs from the other bundles' copy gets its own
//           tree (in the GOG release only 06_refinery_explosion, built with an older script compiler)
//   .dcotemod\src.sha256      hashes of the sources as extracted, to see what changed
//   .dcotemod\isolated.txt    bundles that have their own tree
//   .dcotemod\failures.txt    scripts that did not decompile (their .bin is used as is)
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Cryptography;

namespace DCoTEMods
{
    internal sealed class Workspace
    {
        public readonly string Root;

        public Workspace(string root) { Root = Path.GetFullPath(root); }

        public static Workspace From(Options opts, bool mustExist = true)
        {
            var w = new Workspace(opts.Get("work", "work"));
            if (mustExist && !File.Exists(w.HashFile))
                throw new ToolException($"'{w.Root}' is not a work folder - run 'dcotemod extract' first.");
            return w;
        }

        public string Bin => Path.Combine(Root, "bin");
        public string Lists => Path.Combine(Root, "lists");
        public string Src => Path.Combine(Root, "src");
        public string Bat => Path.Combine(Root, "bat");
        public string IsolatedRoot => Path.Combine(Root, "isolated");
        public string Meta => Path.Combine(Root, ".dcotemod");
        public string Scratch => Path.Combine(Meta, "scratch");
        public string HashFile => Path.Combine(Meta, "src.sha256");
        public string IsolatedFile => Path.Combine(Meta, "isolated.txt");
        public string FailureFile => Path.Combine(Meta, "failures.txt");

        public sealed class Tree
        {
            public string Bundle;   // null for the shared tree
            public string Bin, Src;
        }

        public List<string> IsolatedBundles() =>
            File.Exists(IsolatedFile) ? File.ReadAllLines(IsolatedFile).Where(l => l.Length > 0).ToList() : new List<string>();

        public IEnumerable<Tree> Trees()
        {
            yield return new Tree { Bin = Bin, Src = Src };
            foreach (string b in IsolatedBundles())
                yield return new Tree { Bundle = b, Bin = Path.Combine(IsolatedRoot, b, "bin"), Src = Path.Combine(IsolatedRoot, b, "src") };
        }

        public Tree TreeOfBundle(string bundle) =>
            Trees().FirstOrDefault(t => string.Equals(t.Bundle, bundle, StringComparison.OrdinalIgnoreCase)) ?? Trees().First();

        /// <summary>The tree a source file (relative to Root) belongs to, and its path inside that tree's src.</summary>
        public (Tree tree, string rel) Locate(string rootRel)
        {
            string full = Path.Combine(Root, rootRel);
            foreach (Tree t in Trees().Reverse())
            {
                string rel = Path.GetRelativePath(t.Src, full);
                if (!rel.StartsWith("..", StringComparison.Ordinal) && !Path.IsPathRooted(rel))
                    return (t, rel);
            }
            throw new ToolException("not in a src folder: " + rootRel);
        }

        /// <summary>All .hfs files, relative to Root (src\... or isolated\bundle\src\...).</summary>
        public IEnumerable<string> SourceFiles()
        {
            foreach (Tree t in Trees())
                if (Directory.Exists(t.Src))
                    foreach (string f in Directory.GetFiles(t.Src, "*.hfs", SearchOption.AllDirectories))
                        yield return Path.GetRelativePath(Root, f);
        }

        /// <summary>Unbatches every bundle in scriptsDir into bin\ and lists\ (no decompiling). A bundle whose copy
        /// of a shared script differs from the other bundles' gets its own tree under isolated\.</summary>
        public void Unpack(string scriptsDir, Action<string> log)
        {
            var isolated = new List<string>();
            var bats = Game.Bundles(scriptsDir).ToList();
            int done = 0;
            foreach (string bat in bats)
            {
                Progress.Report(done++, bats.Count, "Unpacking script bundles");
                string bundle = Path.GetFileNameWithoutExtension(bat);
                string tmpBin = Path.Combine(Scratch, "unbatch", bundle);
                Toolchain.Unbatch(bat, tmpBin, Lists);
                var files = Directory.GetFiles(tmpBin, "*.bin", SearchOption.AllDirectories);
                bool conflict = files.Any(f =>
                {
                    string shared = Path.Combine(Bin, Path.GetRelativePath(tmpBin, f));
                    return File.Exists(shared) && !Commands.FilesEqual(f, shared);
                });
                if (conflict)
                {
                    string dest = Path.Combine(IsolatedRoot, bundle, "bin");
                    Directory.CreateDirectory(Path.GetDirectoryName(dest));
                    Directory.Move(tmpBin, dest);
                    isolated.Add(bundle);
                    log($"  unbatch {Path.GetFileName(bat)} (own tree: its shared scripts differ from the other bundles')");
                }
                else
                {
                    foreach (string f in files)
                    {
                        string target = Path.Combine(Bin, Path.GetRelativePath(tmpBin, f));
                        Directory.CreateDirectory(Path.GetDirectoryName(target));
                        if (!File.Exists(target))
                            File.Copy(f, target);
                    }
                    log("  unbatch " + Path.GetFileName(bat));
                }
            }
            Directory.CreateDirectory(Meta);
            File.WriteAllLines(IsolatedFile, isolated);
            if (Directory.Exists(Scratch))
                Directory.Delete(Scratch, true);
        }

        public static string Hash(string file)
        {
            using var s = File.OpenRead(file);
            return Convert.ToHexString(SHA256.HashData(s));
        }

        public void SaveHashes()
        {
            Directory.CreateDirectory(Meta);
            File.WriteAllLines(HashFile, SourceFiles().OrderBy(f => f, StringComparer.OrdinalIgnoreCase)
                .Select(f => Hash(Path.Combine(Root, f)) + "  " + f));
        }

        public Dictionary<string, string> LoadHashes()
        {
            var d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (string line in File.ReadLines(HashFile))
            {
                int i = line.IndexOf("  ", StringComparison.Ordinal);
                if (i > 0)
                    d[line.Substring(i + 2)] = line.Substring(0, i);
            }
            return d;
        }

        /// <summary>Sources that differ from what extract wrote, and new ones (paths relative to Root).</summary>
        public List<string> ChangedSources(out List<string> added)
        {
            var known = LoadHashes();
            var changed = new List<string>();
            added = new List<string>();
            foreach (string f in SourceFiles().OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                if (!known.TryGetValue(f, out var h))
                    added.Add(f);
                else if (!string.Equals(h, Hash(Path.Combine(Root, f)), StringComparison.OrdinalIgnoreCase))
                    changed.Add(f);
            }
            return changed;
        }

        /// <summary>Bundles whose list holds this script (a source path relative to Root).</summary>
        public List<string> BundlesContaining(string rootRel)
        {
            var (tree, rel) = Locate(rootRel);
            string bin = Path.ChangeExtension(rel, ".bin");
            var isolated = IsolatedBundles();
            var hits = new List<string>();
            foreach (string lst in Directory.GetFiles(Lists, "*.lst"))
            {
                string bundle = Path.GetFileNameWithoutExtension(lst);
                bool inThisTree = tree.Bundle == null
                    ? !isolated.Contains(bundle, StringComparer.OrdinalIgnoreCase)
                    : string.Equals(tree.Bundle, bundle, StringComparison.OrdinalIgnoreCase);
                if (inThisTree && File.ReadLines(lst).Any(l => string.Equals(l.Trim(), bin, StringComparison.OrdinalIgnoreCase)))
                    hits.Add(bundle);
            }
            return hits;
        }
    }
}
