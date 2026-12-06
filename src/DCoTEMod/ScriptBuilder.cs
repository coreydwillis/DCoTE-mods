// DCoTE-mods - builds level script bundles for mod packs on the player's own machine.
// The game's original bundles are unbatched once into <game>\ModPacks\.cache\base (no game content is
// ever shipped in a pack); a script is decompiled only when a pack edits it, and the bundles built for a
// given set of edits are kept in .cache\built\<hash>, so pressing Play again with the same packs is instant.
// A new script (one the game doesn't have) goes into the bundle whose scripts share the most of its folder, as
// dcotemod build does. It also builds the level archives of packs that move props or change text (ILevelBuilder).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal sealed class ScriptBuilder : IScriptBuilder, ILevelBuilder
    {
        private static readonly Encoding Ansi = Encoding.GetEncoding(1252);
        private const int KeepBuilds = 4;

        private readonly string cacheDir;
        private readonly Workspace w;
        private readonly string baseKey;
        private readonly Action<string> log;
        private readonly string game;

        public ScriptBuilder(string game, string cacheDir, Action<string> log, bool withScripts = true)
        {
            this.game = game;
            this.cacheDir = cacheDir;
            if (!withScripts) return;   // levels only: no need to unpack the scripts
            this.log = log;
            w = new Workspace(Path.Combine(cacheDir, "base"));
            string scripts = Game.OriginalScriptsDir(game);
            baseKey = string.Join("|", Game.Bundles(scripts).Select(b =>
                Path.GetFileName(b) + ":" + new FileInfo(PortableIO.Fs.P(b)).Length + ":" + File.GetLastWriteTimeUtc(b).Ticks));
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
            var newBins = new List<string>();
            foreach (var f in files)
            {
                string rel = Path.ChangeExtension(Toolchain.Rel(f.Key), ".hfs");
                string src = Path.Combine(tree.Src, rel);
                bool isNew = !File.Exists(Path.Combine(tree.Bin, Path.ChangeExtension(rel, ".bin")));
                string original = File.Exists(src) ? File.ReadAllText(src, Ansi) : null;
                try
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(src));
                    File.WriteAllText(src, f.Value, Ansi);
                    string err = Toolchain.Compile(tree.Src, editBin, rel, Path.Combine(cacheDir, "scratch"));
                    if (err != null)
                        throw new ModPackException(f.Key + " did not compile after the edits:\n" + err);
                }
                finally
                {
                    if (original != null) File.WriteAllText(src, original, Ansi);
                    else File.Delete(src);
                }
                log("  compiled " + f.Key + (name.Length > 0 ? " (" + name + ")" : "") + (isNew ? " (new)" : ""));
                binRels.Add(Path.ChangeExtension(rel, ".bin"));
                if (isNew) newBins.Add(Path.ChangeExtension(rel, ".bin"));
            }

            // new scripts: listed for this build only in the bundle whose scripts share the most of their folder
            var listed = new Dictionary<string, string[]>(StringComparer.OrdinalIgnoreCase);   // bundle list -> its lines before
            var isolatedNow = w.IsolatedBundles();
            foreach (string bin in newBins)
            {
                string lst = BestBundle(tree, bin, isolatedNow);
                if (lst == null)
                    throw new ModPackException(bin + " is a new script in a folder no level bundle uses");
                if (!listed.ContainsKey(lst)) listed[lst] = File.ReadAllLines(lst);
                File.AppendAllLines(lst, new[] { bin });
                log("  new script " + bin + " goes into bundle " + Path.GetFileNameWithoutExtension(lst));
            }
            try
            {
                BatchTree(tree, name, binRels, editBin, outDir, log);
            }
            finally
            {
                foreach (var kv in listed) File.WriteAllLines(kv.Key, kv.Value);
            }
        }

        /// <summary>The bundle list of this tree that has the most scripts in the new script's folder (or the nearest
        /// folder above it), or null.</summary>
        private string BestBundle(Workspace.Tree tree, string bin, ICollection<string> isolated)
        {
            var dir = (Path.GetDirectoryName(bin) ?? "").Replace('/', '\\').Split('\\');
            string best = null;
            int bestScore = 0, bestCount = 0;
            foreach (string lst in Directory.GetFiles(w.Lists, "*.lst").OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                string b = Path.GetFileNameWithoutExtension(lst);
                bool inTree = tree.Bundle == null ? !isolated.Contains(b, StringComparer.OrdinalIgnoreCase)
                                                  : string.Equals(b, tree.Bundle, StringComparison.OrdinalIgnoreCase);
                if (!inTree) continue;
                int score = 0, count = 0;
                foreach (string line in File.ReadLines(lst))
                {
                    var ld = (Path.GetDirectoryName(line.Trim()) ?? "").Replace('/', '\\').Split('\\');
                    int k = 0;
                    while (k < dir.Length && k < ld.Length && dir[k] != "" && string.Equals(dir[k], ld[k], StringComparison.OrdinalIgnoreCase)) k++;
                    if (k > score) { score = k; count = 0; }
                    if (k == score) count++;
                }
                if (score > bestScore || (score == bestScore && count > bestCount)) { bestScore = score; bestCount = count; best = lst; }
            }
            return bestScore > 0 ? best : null;
        }

        private void BatchTree(Workspace.Tree tree, string name, List<string> binRels, string editBin, string outDir, Action<string> log)
        {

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
                    if (File.Exists(orig))
                    {
                        Directory.CreateDirectory(Path.GetDirectoryName(keep));
                        File.Copy(orig, keep, true);
                    }
                    Directory.CreateDirectory(Path.GetDirectoryName(orig));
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
                    else
                        File.Delete(Path.Combine(tree.Bin, rel));   // a new script: not part of the game's tree
                }
                if (Directory.Exists(aside))
                    Directory.Delete(aside, true);
            }
        }

        /// <summary>The level archives with the packs' moved props and changed text: dcotemod model move and text set
        /// write them from lists in the mods folder, so here they read lists in outDir instead and write there.</summary>
        public IList<string> BuildLevels(IDictionary<string, IDictionary<string, double[]>> moves, IDictionary<int, string> text,
                                         IList<TextureReplace> textures, IDictionary<string, CollisionEdit> collision,
                                         IDictionary<string, IList<UseAdd>> uses, IList<TableChange> tables,
                                         IDictionary<string, IDictionary<int, double[]>> shaders, string outDir, Action<string> log)
        {
            Directory.CreateDirectory(outDir);
            string before = Game.ModsOverride;
            Game.ModsOverride = outDir;
            try
            {
                // pictures first: moved pieces and room parts are written over the copies they make, keeping them
                foreach (var t in textures)
                {
                    Textures.ReplaceOne(game, t.File, t.Id, t.Image, keepSize: false);   // the pack's picture is the size it wants
                    log($"  texture {t.Id} of {t.File}");
                }
                PropMoves.SaveList(game, moves);
                GameText.SaveList(game, text);
                UseAdds.SaveList(game, uses ?? new Dictionary<string, IList<UseAdd>>());   // read when each level's copy is written
                Tables.SaveList(game, (tables ?? new List<TableChange>()).ToDictionary(t => t.Index, Tables.FromPack));   // read when common.xbd's copy is written
                int n = GameText.WriteAll(game);
                if (tables != null && tables.Count > 0)
                {
                    Tables.Write(game);   // and the loose copies of named tables
                    foreach (var t in tables) log($"  tuning table {t.Index} {t.Name}");
                }
                foreach (string level in moves.Keys)
                {
                    var mine = PropMoves.Load(game).TryGetValue(level, out var m) ? m : null;
                    foreach (string note in RoomParts.Write(game, level, mine).Concat(PropPieces.Write(game, level, mine)))
                        log("  note: " + note);
                    string xbd = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
                    if (File.Exists(xbd)) PropMoves.Write(game, xbd);   // with its collision following the moves
                }
                // changed collision: kept as the packs' changes, never the game's collision; the level's copy is
                // written again with its text, moves and collision
                foreach (var kv in collision)
                {
                    Collision.SaveEdit(game, kv.Key, kv.Value);
                    PropMoves.Write(game, Collision.LevelFile(game, kv.Key));
                    log($"  collision of {kv.Key}: {kv.Value.Removed.Count} triangle(s) removed, {kv.Value.Added.Count} added");
                }
                // changed shader constants: copies of the player's own shaders with the packs' numbers
                foreach (string note in Shaders.WriteDefs(game, shaders))
                    log("  " + note);
                // added use points: the levels nothing above wrote yet
                foreach (var kv in uses ?? new Dictionary<string, IList<UseAdd>>())
                {
                    string xbd = Path.Combine(game, "Resources", "Xbox", kv.Key + ".xbd");
                    if (!moves.ContainsKey(kv.Key) && !collision.ContainsKey(kv.Key) && File.Exists(xbd)) PropMoves.Write(game, xbd);
                    log($"  {kv.Key}: {kv.Value.Count} use point(s) added");
                }
                Collision.ClearEdits(game);
                UseAdds.SaveList(game, new Dictionary<string, IList<UseAdd>>());
                Tables.SaveList(game, new Dictionary<int, Tables.Change>());
                PropMoves.SaveList(game, new Dictionary<string, IDictionary<string, double[]>>());
                GameText.SaveList(game, new Dictionary<int, string>());
                var r = Directory.GetFiles(outDir, "*", SearchOption.AllDirectories)
                    .Select(f => Paths.Relative(outDir, f)).Where(f => !Path.GetFileName(f).StartsWith(".")).ToList();
                log($"Levels: {moves.Count} with moved props, {text.Count} text line(s), {textures.Count} texture(s), {collision.Count} with collision, {r.Count} file(s).");
                return r;
            }
            finally
            {
                Game.ModsOverride = before;
            }
        }

        private static void Prune(string builtRoot, string keep)
        {
            var old = new DirectoryInfo(PortableIO.Fs.P(builtRoot)).GetDirectories()
                .Where(d => d.Name != keep).OrderByDescending(d => d.LastWriteTimeUtc).Skip(KeepBuilds - 1);
            foreach (var d in old)
            {
                try { d.Delete(true); } catch (IOException) { /* in use: next time */ }
            }
        }
    }
}
