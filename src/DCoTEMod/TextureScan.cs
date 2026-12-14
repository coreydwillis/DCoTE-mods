// DCoTE-mods - what each texture looks like, and any writing on it.
//
//   dcotemod texture scan --out FILE [--files A,B] [--no-ocr] [--rescan]
//
// Reads every texture of every file 'texture list' names and writes FILE (JSON): for each "<file>|<id>", its size and
// format, how its alpha is used, its average colour, the kind of texture it looks like (normal map, effect, decal,
// font, menu, flat colour, mask or surface) and, on Windows, the words and numbers Windows' own text recognition
// (Windows.Media.Ocr, offline) finds on it. FILE is kept between runs: a file whose size and date have not changed
// is not read again (--rescan reads them all). The text comes from the game's pictures, so FILE stays on this PC.
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class TextureScan
    {
        public const int Version = 3;

        public static int Run(string game, Options opts)
        {
            string outFile = Path.GetFullPath(opts.Get("out") ?? throw new ToolException("--out FILE is needed"));
            bool ocr = !opts.Flag("no-ocr") && Ocr.Available;
            if (!opts.Flag("no-ocr") && !Ocr.Available)
                Console.WriteLine("Text recognition is not available here (it needs Windows 10 or later with a recognition language); scanning without it.");
            var only = opts.Get("files") is string fl
                ? new HashSet<string>(fl.Split(',', StringSplitOptions.RemoveEmptyEntries).Select(f => f.Replace('/', '\\').Trim('\\')), StringComparer.OrdinalIgnoreCase)
                : null;

            // what an earlier scan found, by file
            var old = new Dictionary<string, JsonObject>(StringComparer.OrdinalIgnoreCase);
            if (!opts.Flag("rescan") && File.Exists(outFile))
            {
                try
                {
                    if (JsonNode.Parse(File.ReadAllText(outFile)) is JsonObject doc && (int?)doc["version"] == Version
                        && doc["files"] is JsonObject fs)
                        foreach (var kv in fs)
                            if (kv.Value is JsonObject o && ((bool?)o["ocr"] ?? false) == ocr)
                                old[kv.Key] = o;
                }
                catch (JsonException) { }
            }

            var files = new JsonObject();
            var todo = new List<(string Kind, string Rel, string Stamp)>();
            foreach (var (kind, rel) in Textures.Containers(game))
            {
                if (Textures.IsBmp(rel) || (only != null && !only.Contains(rel)))
                    continue;
                string eff = Textures.Effective(game, rel);
                var fi = new FileInfo(PortableIO.Fs.P(eff));
                string bigger = Textures.BigDir(game, rel);
                string stamp = $"{fi.Length}:{fi.LastWriteTimeUtc.Ticks}:{(Directory.Exists(bigger) ? Directory.GetLastWriteTimeUtc(bigger).Ticks : 0)}";
                if (old.TryGetValue(rel, out var prev) && (string)prev["stamp"] == stamp)
                    files[rel] = prev.DeepClone();
                else
                    todo.Add((kind, rel, stamp));
            }
            // keep what was scanned of files not asked for this time
            if (only != null)
                foreach (var kv in old)
                    if (!files.ContainsKey(kv.Key) && !only.Contains(kv.Key))
                        files[kv.Key] = kv.Value.DeepClone();

            // count the textures first, for the progress bar
            var work = new List<(string Kind, string Rel, string Stamp, int Id, int Offset, int Size)>();
            foreach (var (kind, rel, stamp) in todo)
            {
                Dictionary<int, (int Offset, int Size)> layout;
                try { layout = Textures.Layout(game, rel); }
                catch (ToolException e) { Console.WriteLine($"warning: {rel}: {e.Message}"); continue; }
                foreach (var kv in layout.OrderBy(k => k.Key))
                    work.Add((kind, rel, stamp, kv.Key, kv.Value.Offset, kv.Value.Size));
            }

            var results = new ConcurrentDictionary<(string, int), JsonObject>();
            var data = new ConcurrentDictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
            int done = 0;
            string label = ocr ? "Reading the writing on the game's textures" : "Looking at the game's textures";
            Progress.Report(0, work.Count, label);
            System.Threading.Tasks.Parallel.ForEach(work, new System.Threading.Tasks.ParallelOptions { MaxDegreeOfParallelism = Math.Max(1, Environment.ProcessorCount / 2) }, w =>
            {
                try
                {
                    byte[] bytes = data.GetOrAdd(w.Rel, r => File.ReadAllBytes(Textures.Effective(game, r)));
                    byte[] bigger = Textures.Bigger(game, w.Rel, w.Id);
                    var span = bigger != null ? new ReadOnlySpan<byte>(bigger) : new ReadOnlySpan<byte>(bytes, w.Offset, w.Size);
                    string format = Textures.IsTga(w.Rel) ? "TGA" : DdsInfo.Read(span).Format;
                    var img = Textures.IsTga(w.Rel) ? Tga.Decode(span) : Dds.Decode(span);
                    var o = Describe(img, w.Kind);
                    o["format"] = format;
                    string look = (string)o["kind"];
                    if (ocr && look != "normal map" && look != "flat colour" && look != "swatch" && img.Width >= 16 && img.Height >= 16)
                    {
                        var lines = Ocr.Read(img);
                        if (lines.Count > 0)
                        {
                            o["text"] = string.Join("\n", lines);
                            if (look != "font" && look != "menu" && Alphabet.IsMatch((string)o["text"]))
                                o["kind"] = "lettering";   // a sheet of letters or numbers, cut up for signs and dials
                        }
                    }
                    results[(w.Rel, w.Id)] = o;
                }
                catch (Exception e) when (e is ToolException || e is ArgumentException || e is IndexOutOfRangeException || e is InvalidDataException)
                {
                    results[(w.Rel, w.Id)] = new JsonObject { ["error"] = e.Message };
                }
                Progress.Report(System.Threading.Interlocked.Increment(ref done), work.Count, label);
            });

            foreach (var g in work.GroupBy(w => (w.Rel, w.Stamp)))
            {
                var tex = new JsonObject();
                foreach (var w in g.OrderBy(w => w.Id))
                    if (results.TryGetValue((w.Rel, w.Id), out var o))
                        tex[w.Id.ToString()] = o;
                files[g.Key.Rel] = new JsonObject { ["stamp"] = g.Key.Stamp, ["ocr"] = ocr, ["textures"] = tex };
            }

            var sorted = new JsonObject();
            foreach (var kv in files.OrderBy(k => k.Key, StringComparer.OrdinalIgnoreCase).ToList())
            {
                files.Remove(kv.Key);
                sorted[kv.Key] = kv.Value;
            }
            Tidy.All(sorted);
            var outDoc = new JsonObject { ["version"] = Version, ["ocr"] = ocr, ["files"] = sorted };
            Directory.CreateDirectory(Path.GetDirectoryName(outFile));
            File.WriteAllText(outFile, outDoc.ToJsonString(new JsonSerializerOptions { Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping }));
            int withText = sorted.Sum(f => (f.Value?["textures"] as JsonObject)?.Count(t => t.Value?["text"] != null) ?? 0);
            int total = sorted.Sum(f => (f.Value?["textures"] as JsonObject)?.Count ?? 0);
            Console.WriteLine($"{total} textures in {sorted.Count} files ({work.Count} read now), {withText} with writing -> {outFile}");
            return 0;
        }

        /// <summary>A short fingerprint of the picture (FNV-1a of its size and pixels): the same picture copied into
        /// several levels' files has the same one, so a note about it (data/texture-notes.json) applies to every copy.</summary>
        internal static string Hash(RgbaImage img)
        {
            ulong h = 14695981039346656037UL;
            void Add(byte b) { h ^= b; h *= 1099511628211UL; }
            foreach (byte b in BitConverter.GetBytes(img.Width)) Add(b);
            foreach (byte b in BitConverter.GetBytes(img.Height)) Add(b);
            foreach (byte b in img.Pixels) Add(b);
            return h.ToString("x16");
        }

        /// <summary>Tidies what text recognition read. It often reads a sign's decorations as letters ("F" for a
        /// bullet), runs words together, or mixes in symbols. Each texture keeps what was read as "raw"; "text" is
        /// rebuilt from it on every run, using the words found cleanly anywhere in the game plus common sign words:
        /// a run-together word is split into known words (dropping up to two stray letters at each end), and the
        /// known words are kept out of a word full of symbols.</summary>
        internal static class Tidy
        {
            private static readonly string[] Common = (
                "the and for with from this that are not all any you your our out off into upon over under "
                + "notice board police station hotel store shop general purpose office bank church post house hall "
                + "street road town city market fish company keep entry danger private public closed open sale wanted "
                + "reward missing found dead alive news paper daily courier gazette report reported report case file "
                + "room rooms door exit stairs floor first second third north south east west main lane avenue square "
                + "grocery barber barbers garage repairs repair motor gasoline petrol drug drugs doctor medical "
                + "national federal bureau agent detective captain manager director directors guard jail prison cell "
                + "warning admission reception storage refinery bridge harbor harbour dock docks boat ship train bus "
                + "ticket tickets price prices cents dollar dollars only every week day night tonight today order "
                + "tonic stomach bandage bitters cure remedy pills health water fresh fine best good new old great "
                + "marsh gilman waite innsmouth arkham dunwich kingsport massachusetts boston esoteric order dagon"
                ).Split(' ', StringSplitOptions.RemoveEmptyEntries);

            private static readonly Regex Letters = new Regex("[A-Za-z]{2,}");

            public static void All(JsonObject files)
            {
                var vocab = new HashSet<string>(Common, StringComparer.OrdinalIgnoreCase);
                var all = new List<JsonObject>();
                foreach (var f in files)
                    if (f.Value?["textures"] is JsonObject tex)
                        foreach (var t in tex)
                            if (t.Value is JsonObject o && (o["raw"] ?? o["text"]) is JsonNode r)
                            {
                                o["raw"] = (string)r;
                                all.Add(o);
                            }
                // a word read cleanly somewhere (letters only, with a vowel) is a word of the game
                foreach (var o in all)
                    foreach (string w in ((string)o["raw"]).Split((char[])null, StringSplitOptions.RemoveEmptyEntries))
                    {
                        string t = w.Trim('.', ',', ';', ':', '!', '?', '"', '\'', '(', ')', '-', '*');
                        if (t.Length >= 4 && t.All(char.IsAsciiLetter) && Ocr.Legible(t))
                            vocab.Add(t);
                    }
                foreach (var o in all)
                {
                    var lines = new List<string>();
                    foreach (string line in ((string)o["raw"]).Split('\n'))
                    {
                        var words = new List<string>();
                        foreach (string w in line.Split((char[])null, StringSplitOptions.RemoveEmptyEntries))
                            words.AddRange(Word(w, vocab));
                        if (words.Count > 0)
                            lines.Add(string.Join(" ", words));
                    }
                    if (lines.Count > 0)
                        o["text"] = string.Join("\n", lines);
                    else
                        o.Remove("text");
                }
            }

            internal static IEnumerable<string> Word(string w, HashSet<string> vocab)
            {
                string t = w.Trim('.', ',', ';', ':', '!', '?', '"', '\'', '(', ')', '-', '*', '{', '}');
                if (t.Length == 0)
                    return Array.Empty<string>();
                bool clean = t.All(c => char.IsAsciiLetterOrDigit(c) || ".,'&$%-".IndexOf(c) >= 0);
                if (clean && t.All(char.IsAsciiLetter) && t.Length >= 7)
                {
                    // run together, or with a stray letter at an end: split it if it is all known words
                    var vs = new HashSet<string>(vocab, StringComparer.OrdinalIgnoreCase);
                    vs.Remove(t);
                    if (Split(t, vs) is List<string> parts && parts.Count > 1)
                        return parts;
                }
                if (clean)
                    return Ocr.Legible(t) ? new[] { t } : Array.Empty<string>();
                // symbols mixed in: keep only the known words found in it
                var kept = new List<string>();
                foreach (Match m in Letters.Matches(t))
                {
                    if (vocab.Contains(m.Value))
                        kept.Add(m.Value);
                    else if (m.Value.Length >= 5 && Split(m.Value, vocab) is List<string> parts && parts.Sum(x => x.Length) >= m.Value.Length - 2)
                        kept.AddRange(parts);
                }
                return kept;
            }

            /// <summary>The known words s is made of, allowing up to two stray letters at each end (fewest strays,
            /// then fewest words); null if none.
            /// Words of three letters or fewer count only from the common list.</summary>
            internal static List<string> Split(string s, HashSet<string> vocab)
            {
                List<string> best = null;
                int bestScore = 0;
                for (int a = 0; a <= Math.Min(2, s.Length); a++)
                    for (int b = 0; b <= 2 && a + b < s.Length; b++)
                    {
                        var parts = Segment(s.Substring(a, s.Length - a - b), vocab);
                        if (parts != null && (best == null || (a + b) * 4 + parts.Count < bestScore))
                        {
                            best = parts;
                            bestScore = (a + b) * 4 + parts.Count;
                        }
                    }
                return best;
            }

            private static List<string> Segment(string s, HashSet<string> vocab)
            {
                // fewest pieces, by dynamic programming over the end positions
                var best = new List<string>[s.Length + 1];
                best[0] = new List<string>();
                for (int i = 1; i <= s.Length; i++)
                    for (int j = Math.Max(0, i - 20); j <= i - 2; j++)
                    {
                        if (best[j] == null) continue;
                        string p = s.Substring(j, i - j);
                        if (!vocab.Contains(p) || (p.Length <= 3 && !Common.Contains(p, StringComparer.OrdinalIgnoreCase)))
                            continue;
                        if (best[i] == null || best[j].Count + 1 < best[i].Count)
                            best[i] = new List<string>(best[j]) { p };
                    }
                return best[s.Length];
            }
        }

        private static readonly Regex Alphabet =new Regex(@"(ABCDEF|abcdef|KLMNOP|klmnop|PQRSTU|pqrstu|123456|234567)");

        /// <summary>Size, alpha, average colour and the kind of texture a picture looks like.</summary>
        internal static JsonObject Describe(RgbaImage img, string fileKind)
        {
            int w = img.Width, h = img.Height;
            byte[] p = img.Pixels;
            int alpha = img.AlphaKind();
            long sr = 0, sg = 0, sb = 0, n = 0;
            double sumL = 0, sumL2 = 0, sat = 0, sumA = 0, sumA2 = 0;
            double borderL = 0, borderA = 0, centerL = 0, centerA = 0;
            int borderN = 0, centerN = 0;
            int edge = Math.Max(1, Math.Min(w, h) / 16);
            int step = Math.Max(1, (w * h) / 65536);   // about 65,000 samples at most
            for (int i = 0; i < w * h; i += step)
            {
                int x = i % w, y = i / w;
                int r = p[i * 4], g = p[i * 4 + 1], b = p[i * 4 + 2], a = p[i * 4 + 3];
                sr += r; sg += g; sb += b; n++;
                double l = 0.299 * r + 0.587 * g + 0.114 * b;
                sumL += l; sumL2 += l * l; sumA += a; sumA2 += a * a;
                int mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b));
                sat += mx == 0 ? 0 : (mx - mn) / (double)mx;
                bool border = x < edge || y < edge || x >= w - edge || y >= h - edge;
                bool center = x > w * 3 / 8 && x < w * 5 / 8 && y > h * 3 / 8 && y < h * 5 / 8;
                if (border) { borderL += l; borderA += a; borderN++; }
                if (center) { centerL += l; centerA += a; centerN++; }
            }
            double mr = sr / (double)n, mg = sg / (double)n, mb = sb / (double)n;
            double meanL = sumL / n, sd = Math.Sqrt(Math.Max(0, sumL2 / n - meanL * meanL));
            double meanSat = sat / n;
            double meanA = sumA / n, sdA = Math.Sqrt(Math.Max(0, sumA2 / n - meanA * meanA));
            if (borderN > 0) { borderL /= borderN; borderA /= borderN; }
            if (centerN > 0) { centerL /= centerN; centerA /= centerN; } else { centerL = meanL; centerA = 255; }

            string kind;
            if (fileKind == "font") kind = "font";
            else if (fileKind == "menu") kind = "menu";
            else if (mb > 170 && Math.Abs(mr - 128) < 35 && Math.Abs(mg - 128) < 35 && mb > mr + 40) kind = "normal map";
            else if (Math.Max(w, h) <= 8) kind = "swatch";
            else if (sd < 4 && sdA < 8) kind = "flat colour";
            else if (alpha == 2 && borderA < 24 && centerA > borderA + 48 && Math.Max(w, h) <= 512) kind = "effect";
            else if (alpha == 0 && borderL < 16 && centerL > borderL + 48 && Math.Max(w, h) <= 512 && meanSat < 0.45) kind = "effect";
            else if (alpha != 0 && meanSat < 0.25 && meanA < 70 && Math.Max(w, h) <= 256) kind = "effect";
            else if (alpha != 0 && borderA < 32) kind = "decal";
            else if (meanSat < 0.06 && alpha == 0) kind = "mask";
            else kind = "surface";

            return new JsonObject
            {
                ["w"] = w,
                ["h"] = h,
                ["alpha"] = alpha == 0 ? "none" : alpha == 1 ? "cut-out" : "blended",
                ["color"] = $"#{(int)mr:x2}{(int)mg:x2}{(int)mb:x2}",
                ["kind"] = kind,
                ["hash"] = Hash(img),
            };
        }
    }

    /// <summary>Windows' text recognition. Pictures are enlarged first (game textures are small), and the alpha of
    /// cut-out and blended ones is laid over black and over white, since writing may be either colour. Words that
    /// look like noise (one or two letters, no vowel, mostly symbols) are dropped.</summary>
    internal static class Ocr
    {
#if WINDOWS
        private static readonly Lazy<bool> available = new Lazy<bool>(() =>
        {
            try { return Engine() != null; }
            catch (Exception) { return false; }
        });
        public static bool Available => available.Value;

        [ThreadStatic] private static Windows.Media.Ocr.OcrEngine engine;

        private static Windows.Media.Ocr.OcrEngine Engine() =>
            engine ??= Windows.Media.Ocr.OcrEngine.TryCreateFromLanguage(new Windows.Globalization.Language("en-US"))
                       ?? Windows.Media.Ocr.OcrEngine.TryCreateFromUserProfileLanguages();

        public static List<string> Read(RgbaImage img)
        {
            var found = new List<string>();
            int alpha = img.AlphaKind();
            // writing turned on its side (a label down a door, a name on a tag) is read with the picture turned
            // a quarter each way; what reads only that way is kept if it has a word of four letters or a number
            foreach (int turn in new[] { 0, 1, 3 })
                foreach (int back in alpha == 0 ? new[] { -1 } : new[] { 0, 255 })
                    foreach (string l in ReadOnce(img, back, turn))
                        if (!found.Contains(l, StringComparer.OrdinalIgnoreCase)
                            && (turn == 0 || l.Split(' ').Any(x => x.Count(char.IsLetter) >= 4 || x.Count(char.IsDigit) >= 2)))
                            found.Add(l);
            return found;
        }

        private static List<string> ReadOnce(RgbaImage img, int back, int turn)
        {
            int scale = Math.Max(img.Width, img.Height) <= 256 ? 4 : Math.Max(img.Width, img.Height) <= 1024 ? 2 : 1;
            int max = (int)Windows.Media.Ocr.OcrEngine.MaxImageDimension;
            while (scale > 1 && Math.Max(img.Width, img.Height) * scale > max) scale--;
            int w = img.Width * scale, h = img.Height * scale;
            if (Math.Max(w, h) > max)
                return new List<string>();
            var bgra = new byte[w * h * 4];
            byte[] p = img.Pixels;
            for (int y = 0; y < h; y++)
            {
                // bilinear, so enlarged letters keep smooth edges
                double sy = Math.Max(0, (y + 0.5) / scale - 0.5);
                int y0 = Math.Min((int)sy, img.Height - 1), y1 = Math.Min(y0 + 1, img.Height - 1);
                double fy = sy - y0;
                for (int x = 0; x < w; x++)
                {
                    double sx = Math.Max(0, (x + 0.5) / scale - 0.5);
                    int x0 = Math.Min((int)sx, img.Width - 1), x1 = Math.Min(x0 + 1, img.Width - 1);
                    double fx = sx - x0;
                    int o = (y * w + x) * 4;
                    for (int c = 0; c < 3; c++)
                    {
                        double v = Mix(p, img.Width, x0, x1, y0, y1, fx, fy, c, back);
                        bgra[o + 2 - c] = (byte)Math.Clamp((int)(v + 0.5), 0, 255);
                    }
                    bgra[o + 3] = 255;
                }
            }
            if (turn != 0)
            {
                // a quarter turn clockwise (1) or anticlockwise (3)
                var r = new byte[bgra.Length];
                for (int y = 0; y < h; y++)
                    for (int x = 0; x < w; x++)
                    {
                        int nx = turn == 1 ? h - 1 - y : y, ny = turn == 1 ? x : w - 1 - x;
                        Buffer.BlockCopy(bgra, (y * w + x) * 4, r, (ny * h + nx) * 4, 4);
                    }
                bgra = r;
                (w, h) = (h, w);
            }
            using var bmp = new Windows.Graphics.Imaging.SoftwareBitmap(Windows.Graphics.Imaging.BitmapPixelFormat.Bgra8, w, h,
                                                                         Windows.Graphics.Imaging.BitmapAlphaMode.Premultiplied);
            bmp.CopyFromBuffer(System.Runtime.InteropServices.WindowsRuntime.WindowsRuntimeBufferExtensions.AsBuffer(bgra));
            var result = Engine().RecognizeAsync(bmp).AsTask().GetAwaiter().GetResult();
            var lines = new List<string>();
            foreach (var line in result.Lines)
            {
                var words = line.Words.Select(x => x.Text).Where(Legible).ToList();
                if (words.Count > 0)
                    lines.Add(string.Join(" ", words));
            }
            return lines;
        }

        private static double Mix(byte[] p, int width, int x0, int x1, int y0, int y1, double fx, double fy, int c, int back)
        {
            double V(int x, int y)
            {
                int i = (y * width + x) * 4;
                if (back < 0) return p[i + c];
                double a = p[i + 3] / 255.0;
                return p[i + c] * a + back * (1 - a);
            }
            return (V(x0, y0) * (1 - fx) + V(x1, y0) * fx) * (1 - fy) + (V(x0, y1) * (1 - fx) + V(x1, y1) * fx) * fy;
        }
#else
        public static bool Available => false;
        public static List<string> Read(RgbaImage img) => new List<string>();
#endif

        private static readonly Regex Vowel = new Regex("[aeiouyAEIOUY]");

        /// <summary>A word worth keeping: three or more letters with a vowel, mostly letters; or a number of two or
        /// more digits.</summary>
        internal static bool Legible(string word)
        {
            string t = word.Trim('.', ',', ';', ':', '!', '?', '"', '\'', '(', ')', '-');
            if (t.Length == 0) return false;
            int letters = t.Count(char.IsLetter), digits = t.Count(char.IsDigit);
            if (digits >= 2 && digits + t.Count(ch => ch == '.' || ch == ',' || ch == '$' || ch == '%') == t.Length) return true;
            return letters >= 3 && letters >= t.Length * 0.8 && Vowel.IsMatch(t);
        }
    }
}
