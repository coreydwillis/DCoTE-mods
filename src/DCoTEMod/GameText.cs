// DCoTE-mods - editing the game's on-screen text (subtitles, item descriptions and other lines):
//   dcotemod text list [--filter F] [--spoken] [--changed] [--json]   every line: id, spoken, changed, archives, text
//   dcotemod text get <id>                                         one line's text (yours if changed)
//   dcotemod text set <id> <text> [--work W]                       change a line
//   dcotemod text reset <id> | --all [--work W]                    put the game's text back
// The text is in the LNGC chunk of Resources\Xbox\common.xbd and the LNGL chunk of each level's .xbd (see
// docs/formats/language-tables.md). An edit rewrites the first (English) table of every archive that has the line and
// saves the archive to <game>\mods\Resources\Xbox, which the Complete Launcher hook or DCoTEHook makes the game read instead.
// The game's own files are not changed. Edits are listed in <game>\mods\.dcotemod-text.json, and copied to the work
// folder's text.json when --work is given (so a project keeps them).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class GameText
    {
        private const string ListFile = ".dcotemod-text.json", WorkFile = "text.json";
        private static readonly Encoding Cp1252 = Encoding.GetEncoding(1252);

        public static int Run(Options opts)
        {
            string sub = opts.Arg(0, "text command (list, get, set, reset)");
            string game = Game.Locate(opts);
            switch (sub)
            {
                case "list": return List(game, opts);
                case "get":
                {
                    int id = Id(opts.Arg(1, "text id"));
                    var edits = Edits(game);
                    if (edits.TryGetValue(id, out string mine)) { Console.WriteLine(mine); return 0; }
                    var all = LanguageTable.ReadGame(game);
                    if (!all.TryGetValue(id, out var line)) throw new ToolException($"no text line {id}");
                    Console.WriteLine(line.Text);
                    return 0;
                }
                case "set":
                {
                    int id = Id(opts.Arg(1, "text id"));
                    string text = opts.Arg(2, "text");
                    if (text.Contains('\0')) throw new ToolException("the text can't contain a zero character");
                    if (Cp1252.GetString(Cp1252.GetBytes(text)) != text)
                        Console.WriteLine("Note: some characters are not in the game's character set (Windows-1252) and were changed to '?'.");
                    var edits = Edits(game);
                    var original = Original(game, id);
                    if (original == null) throw new ToolException($"no text line {id} in the game's archives");
                    if (text == original) edits.Remove(id); else edits[id] = text;
                    int files = Apply(game, edits);
                    Save(game, edits, opts.Get("work"));
                    Console.WriteLine(edits.ContainsKey(id) ? $"Changed line {id} ({files} archive(s) in the mods folder)." : $"Line {id} is the game's text again.");
                    if (!Game.HasModsHook(game))
                        Console.WriteLine("Note: neither the Complete Launcher nor DCoTEHook is installed, so the game won't read the mods folder yet.");
                    return 0;
                }
                case "reset":
                {
                    var edits = Edits(game);
                    if (opts.Flag("all")) edits.Clear();
                    else if (!edits.Remove(Id(opts.Arg(1, "text id, or --all")))) throw new ToolException("that line is not changed");
                    Apply(game, edits);
                    Save(game, edits, opts.Get("work"));
                    Console.WriteLine("Reset.");
                    return 0;
                }
                default: throw new ToolException($"unknown text command '{sub}' (list, get, set, reset)");
            }
        }

        private static int Id(string s) =>
            int.TryParse(s, out int id) && id > 0 && id < 65536 ? id : throw new ToolException($"'{s}' is not a text id");

        private static string Dir(string game) => Path.Combine(game, "Resources", "Xbox");

        /// <summary>The game's archives with a text table: (name, chunk signature).</summary>
        private static IEnumerable<(string File, string Sig)> Archives(string game)
        {
            if (!Directory.Exists(Dir(game))) yield break;
            foreach (string f in Directory.GetFiles(Dir(game), "*.xbd").OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                if (f.EndsWith(".pc.xbd", StringComparison.OrdinalIgnoreCase)) continue;
                if (LanguageTable.ReadChunk(f, "LNGC") != null) yield return (f, "LNGC");
                else if (LanguageTable.ReadChunk(f, "LNGL") != null) yield return (f, "LNGL");
            }
        }

        private static string Original(string game, int id) =>
            LanguageTable.ReadGame(game).TryGetValue(id, out var l) ? l.Text : null;

        private static int List(string game, Options opts)
        {
            var edits = Edits(game);
            string filter = opts.Get("filter");
            var where = new Dictionary<int, List<string>>();
            var lines = new Dictionary<int, LanguageTable.Line>();
            foreach (var (file, sig) in Archives(game))
                foreach (var l in LanguageTable.Parse(LanguageTable.ReadChunk(file, sig)))
                {
                    if (!lines.ContainsKey(l.Id)) lines[l.Id] = l;
                    if (!where.TryGetValue(l.Id, out var w)) where[l.Id] = w = new List<string>();
                    string name = Path.GetFileNameWithoutExtension(file);
                    if (!w.Contains(name)) w.Add(name);
                }
            var rows = lines.Values.OrderBy(l => l.Id).Where(l =>
                (!opts.Flag("spoken") || l.Spoken) && (!opts.Flag("changed") || edits.ContainsKey(l.Id)) &&
                (filter == null || l.Id.ToString() == filter || l.Text.Contains(filter, StringComparison.OrdinalIgnoreCase) ||
                 (edits.TryGetValue(l.Id, out var e) && e.Contains(filter, StringComparison.OrdinalIgnoreCase))));
            if (opts.Flag("json"))
            {
                var arr = new JsonArray();
                foreach (var l in rows)
                    arr.Add(new JsonObject
                    {
                        ["id"] = l.Id, ["spoken"] = l.Spoken, ["text"] = edits.TryGetValue(l.Id, out var t) ? t : l.Text,
                        ["original"] = l.Text, ["changed"] = edits.ContainsKey(l.Id),
                        ["archives"] = new JsonArray(where[l.Id].Select(w => (JsonNode)w).ToArray()),
                    });
                Console.WriteLine(arr.ToJsonString());
                return 0;
            }
            foreach (var l in rows)
                Console.WriteLine($"{l.Id}\t{(l.Spoken ? "spoken" : "")}\t{(edits.ContainsKey(l.Id) ? "changed" : "")}\t{string.Join(",", where[l.Id])}\t{(edits.TryGetValue(l.Id, out var t) ? t : l.Text).Replace("\n", "\\n")}");
            return 0;
        }

        /// <summary>Puts the changed lines over the game's (for showing what the game will say).</summary>
        public static void Overlay(string game, Dictionary<int, LanguageTable.Line> lines)
        {
            foreach (var kv in Edits(game))
                if (lines.TryGetValue(kv.Key, out var l))
                    lines[kv.Key] = new LanguageTable.Line(l.Id, l.Spoken, kv.Value);
        }

        // ---- the edits ---------------------------------------------------------------------------------------------

        private static Dictionary<int, string> Edits(string game)
        {
            var edits = new Dictionary<int, string>();
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return edits;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var kv in o)
                        if (int.TryParse(kv.Key, out int id) && kv.Value != null)
                            edits[id] = kv.Value.GetValue<string>();
            }
            catch (JsonException) { throw new ToolException(f + " is not valid JSON"); }
            return edits;
        }

        private static void Save(string game, Dictionary<int, string> edits, string work)
        {
            var o = new JsonObject();
            foreach (var kv in edits.OrderBy(k => k.Key)) o[kv.Key.ToString()] = kv.Value;
            string json = o.ToJsonString(new JsonSerializerOptions { WriteIndented = true, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping });
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (edits.Count == 0) { if (File.Exists(f)) File.Delete(f); }
            else { Directory.CreateDirectory(Path.GetDirectoryName(f)); File.WriteAllText(f, json); }
            if (work != null)
            {
                string w = Path.Combine(work, WorkFile);
                if (edits.Count == 0) { if (File.Exists(w)) File.Delete(w); }
                else { Directory.CreateDirectory(work); File.WriteAllText(w, json); }
            }
        }

        /// <summary>Writes the list of changed lines (for mod packs: ScriptBuilder.BuildLevels).</summary>
        public static void SaveList(string game, IDictionary<int, string> edits) => Save(game, new Dictionary<int, string>(edits), null);

        /// <summary>Writes every archive that has changed lines or moved props (Apply with the listed edits).</summary>
        public static int WriteAll(string game) => Apply(game, Edits(game));

        /// <summary>The changed lines (for mod packs).</summary>
        public static Dictionary<int, string> Listed(string game) => Edits(game);

        /// <summary>Writes every archive that has a changed line to the mods folder, from the game's own copy, and
        /// removes copies that no longer differ. Returns the number written.</summary>
        private static int Apply(string game, Dictionary<int, string> edits)
        {
            int written = 0;
            foreach (var (file, sig) in Archives(game))
            {
                string mod = Path.Combine(Game.ModsDir(game), Path.GetRelativePath(game, file));
                byte[] data = File.ReadAllBytes(file);
                byte[] changed = edits.Count > 0 ? Rewrite(data, sig, edits) : null;
                changed = PropMoves.Apply(game, file, changed ?? data) ?? changed;   // a level's moved props go in the same copy
                changed = Collision.Apply(game, file, changed ?? data) ?? changed;   // and its edited collision
                if (Path.GetExtension(file).Equals(".xbd", StringComparison.OrdinalIgnoreCase))   // and its added use points: DOBS grows, so last
                    changed = UseAdds.Apply(game, Path.GetFileNameWithoutExtension(file).ToUpperInvariant(), changed ?? data) ?? changed;
                changed = Tables.Apply(game, file, changed ?? data) ?? changed;   // common.xbd's changed tuning tables
                if (changed == null)
                {
                    if (File.Exists(mod)) File.Delete(mod);
                    continue;
                }
                Directory.CreateDirectory(Path.GetDirectoryName(mod));
                File.WriteAllBytes(mod, changed);
                written++;
            }
            return written;
        }

        /// <summary>A level archive with the text edits applied, or null when it has none (for PropMoves).</summary>
        public static byte[] Rewritten(string game, string file, byte[] data)
        {
            var edits = Edits(game);
            if (edits.Count == 0) return null;
            if (LanguageTable.ReadChunk(file, "LNGL") != null) return Rewrite(data, "LNGL", edits);
            if (LanguageTable.ReadChunk(file, "LNGC") != null) return Rewrite(data, "LNGC", edits);
            return null;
        }

        /// <summary>The archive with its text chunk's lines changed, or null when none of them is.</summary>
        private static byte[] Rewrite(byte[] d, string sig, Dictionary<int, string> edits)
        {
            if (d.Length < 12 || Encoding.ASCII.GetString(d, 0, 4) != "KNHC") return null;
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n && p + 8 <= d.Length; i++)
            {
                string s = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (s == sig)
                {
                    byte[] chunk = RewriteTable(d.AsSpan(p + 8, size).ToArray(), edits);
                    if (chunk == null) return null;
                    using var ms = new MemoryStream();
                    ms.Write(d, 0, p + 4);
                    ms.Write(BitConverter.GetBytes(chunk.Length));
                    ms.Write(chunk);
                    ms.Write(d, p + 8 + size, d.Length - (p + 8 + size));
                    return ms.ToArray();
                }
                p += 8 + size;
            }
            return null;
        }

        // The first table: header, line records (u16 voice, u16 id, u32 end), the text block; whatever follows the
        // text block is kept as it is.
        private static byte[] RewriteTable(byte[] c, Dictionary<int, string> edits)
        {
            // the layout LanguageTable.Parse reads; the older one left in a few unused level files (02_STREETS_ONE,
            // 05_STREETS_THREE, 06_REFINERY_EXPLOSION, 07_ESOTERIC_ORDER) is left as it is
            if (c.Length < 10 || BitConverter.ToUInt32(c, 0) != 2 || BitConverter.ToUInt16(c, 4) == 0) return null;
            int nameLen = BitConverter.ToInt32(c, 6);
            if (nameLen <= 0 || nameLen > 32 || 10 + nameLen + 6 > c.Length) return null;
            int p = 10 + nameLen;
            int count = BitConverter.ToInt32(c, p);
            int records = p + 6, textBase = records + 8 * count;
            if (count <= 0 || textBase > c.Length) return null;
            var text = new MemoryStream();
            byte[] head = (byte[])c.Clone();
            bool any = false;
            int start = 0;
            for (int i = 0; i < count; i++)
            {
                int rec = records + 8 * i;
                int id = BitConverter.ToUInt16(c, rec + 2), end = BitConverter.ToInt32(c, rec + 4);
                if (end <= start || textBase + end > c.Length) return null;
                if (edits.TryGetValue(id, out string mine))
                {
                    text.Write(Cp1252.GetBytes(mine));
                    text.WriteByte(0);
                    any = true;
                }
                else text.Write(c, textBase + start, end - start);
                BitConverter.GetBytes((int)text.Length).CopyTo(head, rec + 4);
                start = end;
            }
            if (!any) return null;
            using var ms = new MemoryStream();
            ms.Write(head, 0, textBase);
            text.Position = 0;
            text.CopyTo(ms);
            ms.Write(c, textBase + start, c.Length - (textBase + start));
            return ms.ToArray();
        }
    }
}
