// DCoTE-mods - the game's shaders: Resources\PC\SHADERS\*.vso and *.pso, Direct3D 9 shader bytecode (vs_1_1, ps_1_1,
// ps_1_4) that the exe loads by file name, so a copy in <game>\mods\Resources\PC\SHADERS replaces one.
//   dcotemod shader list [--json]                    each shader: name, model, instructions, constants, changed
//   dcotemod shader show <name>                      its instructions, disassembled (for reading on your own PC)
//   dcotemod shader def <name> c<N> X,Y,Z,W [--work W]   change one of its built-in constants (def cN)
//   dcotemod shader replace <name> <file> [--work W] put your own compiled shader in its place (same kind: vs or ps)
//   dcotemod shader reset <name> | --all             the game's shader again
// Changed constants are kept as numbers in <game>\mods\.dcotemod-shaders.json and written into a copy of the shader
// in the mods folder (same size); replaced shaders are the user's own files, listed there too. The bytecode reader
// follows the public Direct3D 9 token format: an instruction token (bit 31 clear) followed by its parameter tokens
// (bit 31 set), except def, whose four values are raw floats; comments (0xFFFE) carry their length; 0x0000FFFF ends.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.IO.Compression;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace DCoTEMods
{
    internal static class Shaders
    {
        public const string ListFile = ".dcotemod-shaders.json";
        private const string WorkFile = "shaders.json";
        public static string Dir(string game) => Path.Combine(game, "Resources", "PC", "SHADERS");
        public static string ModDir(string game) => Path.Combine(Game.ModsDir(game), "Resources", "PC", "SHADERS");

        public sealed class Def
        {
            public int Reg, At;   // At: byte offset of its four floats
            public float[] Values = new float[4];
        }

        public sealed class Info
        {
            public string Name = "", Model = "";
            public bool Pixel;
            public int Major, Minor, Instructions;
            public List<Def> Defs = new List<Def>();
        }

        // ---- reading the bytecode -----------------------------------------------------------------------------

        public static Info Read(string name, byte[] b)
        {
            if (b.Length < 8) throw new ToolException(name + " is too short to be a shader");
            uint ver = BitConverter.ToUInt32(b, 0);
            uint kind = ver >> 16;
            if (kind != 0xFFFE && kind != 0xFFFF) throw new ToolException(name + " is not a Direct3D 9 shader");
            var info = new Info { Name = name, Pixel = kind == 0xFFFF, Major = (int)(ver >> 8 & 0xFF), Minor = (int)(ver & 0xFF) };
            info.Model = (info.Pixel ? "ps" : "vs") + "_" + info.Major + "_" + info.Minor;
            foreach (var ins in Walk(b))
            {
                if (ins.Op == 0x51 && ins.Raw != null)
                {
                    var d = new Def { Reg = (int)(ins.Params[0] & 0x7FF), At = ins.RawAt };
                    for (int k = 0; k < 4; k++) d.Values[k] = BitConverter.ToSingle(b, ins.RawAt + 4 * k);
                    info.Defs.Add(d);
                }
                else if (ins.Op != 0xFFFE) info.Instructions++;
            }
            return info;
        }

        private sealed class Ins
        {
            public uint Token, Op;
            public List<uint> Params = new List<uint>();
            public uint[] Raw;      // def's values
            public int RawAt;
            public string Comment;
        }

        private static IEnumerable<Ins> Walk(byte[] b)
        {
            int n = b.Length / 4, i = 1;
            uint W(int k) => BitConverter.ToUInt32(b, 4 * k);
            while (i < n)
            {
                uint t = W(i);
                if (t == 0x0000FFFF) yield break;
                uint op = t & 0xFFFF;
                if (op == 0xFFFE)
                {
                    int len = (int)(t >> 16 & 0x7FFF);
                    string text = Encoding.ASCII.GetString(b, 4 * (i + 1), Math.Min(4 * len, b.Length - 4 * (i + 1)));
                    yield return new Ins { Token = t, Op = op, Comment = text };
                    i += 1 + len;
                    continue;
                }
                var ins = new Ins { Token = t, Op = op };
                i++;
                if (op == 0x51)   // def cN, x, y, z, w: a register and four raw floats
                {
                    if (i + 5 > n) yield break;
                    ins.Params.Add(W(i));
                    ins.RawAt = 4 * (i + 1);
                    ins.Raw = new[] { W(i + 1), W(i + 2), W(i + 3), W(i + 4) };
                    i += 5;
                    yield return ins;
                    continue;
                }
                while (i < n && (W(i) & 0x80000000) != 0) ins.Params.Add(W(i++));
                yield return ins;
            }
        }

        // ---- disassembly (Direct3D 9 shader model 1 and 2 names) ---------------------------------------------------

        private static readonly Dictionary<uint, string> Names = new Dictionary<uint, string>
        {
            [0x00] = "nop", [0x01] = "mov", [0x02] = "add", [0x03] = "sub", [0x04] = "mad", [0x05] = "mul", [0x06] = "rcp",
            [0x07] = "rsq", [0x08] = "dp3", [0x09] = "dp4", [0x0A] = "min", [0x0B] = "max", [0x0C] = "slt", [0x0D] = "sge",
            [0x0E] = "exp", [0x0F] = "log", [0x10] = "lit", [0x11] = "dst", [0x12] = "lrp", [0x13] = "frc", [0x14] = "m4x4",
            [0x15] = "m4x3", [0x16] = "m3x4", [0x17] = "m3x3", [0x18] = "m3x2", [0x1F] = "dcl", [0x20] = "pow", [0x21] = "crs",
            [0x22] = "sgn", [0x23] = "abs", [0x24] = "nrm", [0x25] = "sincos", [0x2E] = "mova", [0x40] = "texcoord",
            [0x41] = "texkill", [0x42] = "tex", [0x43] = "texbem", [0x44] = "texbeml", [0x45] = "texreg2ar", [0x46] = "texreg2gb",
            [0x47] = "texm3x2pad", [0x48] = "texm3x2tex", [0x49] = "texm3x3pad", [0x4A] = "texm3x3tex", [0x4C] = "texm3x3spec",
            [0x4D] = "texm3x3vspec", [0x4E] = "expp", [0x4F] = "logp", [0x50] = "cnd", [0x51] = "def", [0x52] = "texreg2rgb",
            [0x53] = "texdp3tex", [0x54] = "texm3x2depth", [0x55] = "texdp3", [0x56] = "texm3x3", [0x57] = "texdepth",
            [0x58] = "cmp", [0x59] = "bem", [0x5A] = "dp2add", [0xFFFD] = "phase",
        };

        private static string Reg(uint p, bool pixel, int major)
        {
            uint type = (p >> 28 & 7) | (p >> 8 & 0x18);
            uint num = p & 0x7FF;
            switch (type)
            {
                case 0: return "r" + num;
                case 1: return "v" + num;
                case 2: return "c" + num;
                case 3: return pixel ? "t" + num : "a" + num;
                case 4: return num == 0 ? "oPos" : num == 1 ? "oFog" : "oPts";
                case 5: return "oD" + num;
                case 6: return pixel && major >= 3 ? "o" + num : "oT" + num;
                case 8: return "oC" + num;
                case 9: return "oDepth";
                case 10: return "s" + num;
                default: return "?" + type + "_" + num;
            }
        }

        private static string Dst(uint p, bool pixel, int major)
        {
            string s = Reg(p, pixel, major);
            uint mask = p >> 16 & 0xF;
            if (mask != 0xF) s += "." + (((mask & 1) != 0) ? "x" : "") + (((mask & 2) != 0) ? "y" : "") + (((mask & 4) != 0) ? "z" : "") + (((mask & 8) != 0) ? "w" : "");
            return s;
        }

        private static string DstModifiers(uint p)
        {
            string s = "";
            uint mod = p >> 20 & 0xF, shift = p >> 24 & 0xF;
            if ((mod & 1) != 0) s += "_sat";
            if ((mod & 2) != 0) s += "_pp";
            if (shift == 1) s += "_x2";
            else if (shift == 2) s += "_x4";
            else if (shift == 3) s += "_x8";
            else if (shift == 15) s += "_d2";
            else if (shift == 14) s += "_d4";
            else if (shift == 13) s += "_d8";
            return s;
        }

        private static string Src(uint p, bool pixel, int major)
        {
            string r = Reg(p, pixel, major), sws = "";
            uint sw = p >> 16 & 0xFF;
            if (sw != 0xE4)
            {
                const string xyzw = "xyzw";
                var c = new[] { xyzw[(int)(sw & 3)], xyzw[(int)(sw >> 2 & 3)], xyzw[(int)(sw >> 4 & 3)], xyzw[(int)(sw >> 6 & 3)] };
                sws = "." + (c.All(x => x == c[0]) ? c[0].ToString() : new string(c));
            }
            switch (p >> 24 & 0xF)   // the modifier goes before the swizzle, as D3DX writes it (t1_dw.xyww)
            {
                case 1: return "-" + r + sws;
                case 2: return r + "_bias" + sws;
                case 3: return "-" + r + "_bias" + sws;
                case 4: return r + "_bx2" + sws;
                case 5: return "-" + r + "_bx2" + sws;
                case 6: return "1-" + r + sws;
                case 7: return r + "_x2" + sws;
                case 8: return "-" + r + "_x2" + sws;
                case 9: return r + "_dz" + sws;
                case 10: return r + "_dw" + sws;
                case 11: return r + "_abs" + sws;
                case 12: return "-" + r + "_abs" + sws;
                case 13: return "!" + r + sws;
                default: return r + sws;
            }
        }

        private static readonly string[] Usages = { "position", "blendweight", "blendindices", "normal", "psize", "texcoord",
            "tangent", "binormal", "tessfactor", "positiont", "color", "fog", "depth", "sample" };

        public static List<string> Disassemble(byte[] b)
        {
            var info = Read("shader", b);
            var lines = new List<string> { info.Model };
            foreach (var ins in Walk(b))
            {
                if (ins.Op == 0xFFFE) continue;   // comments: debug info, not code
                Names.TryGetValue(ins.Op, out string name);
                name ??= "op" + ins.Op.ToString("x");
                if (info.Pixel && info.Major == 1 && info.Minor == 4)   // ps_1_4 names these differently
                    name = name == "tex" ? "texld" : name == "texcoord" ? "texcrd" : name;
                string co = (ins.Token & 0x40000000) != 0 ? "+" : "";
                if (ins.Op == 0x51)
                {
                    var v = ins.Raw.Select(x => BitConverter.ToSingle(BitConverter.GetBytes(x), 0).ToString("R", CultureInfo.InvariantCulture));
                    lines.Add($"def {Reg(ins.Params[0], info.Pixel, info.Major)}, {string.Join(", ", v)}");
                    continue;
                }
                if (ins.Op == 0x1F && ins.Params.Count == 2)
                {
                    uint u = ins.Params[0] & 0x1F, idx = ins.Params[0] >> 16 & 0xF;
                    string usage = info.Pixel ? "" : "_" + (u < Usages.Length ? Usages[(int)u] : "u" + u) + (idx > 0 ? idx.ToString() : "");
                    lines.Add($"dcl{usage} {Dst(ins.Params[1], info.Pixel, info.Major)}");
                    continue;
                }
                if (ins.Params.Count == 0) { lines.Add(co + name); continue; }
                var ps = new List<string> { Dst(ins.Params[0], info.Pixel, info.Major) };
                for (int k = 1; k < ins.Params.Count; k++) ps.Add(Src(ins.Params[k], info.Pixel, info.Major));
                lines.Add($"{co}{name}{DstModifiers(ins.Params[0])} {string.Join(", ", ps)}");
            }
            return lines;
        }

        // ---- the changes --------------------------------------------------------------------------------------

        public sealed class Change
        {
            public Dictionary<int, float[]> Defs = new Dictionary<int, float[]>();
            public bool Replaced;   // the mods folder's file is the user's own
        }

        public static Dictionary<string, Change> Changes(string game)
        {
            var r = new Dictionary<string, Change>(StringComparer.OrdinalIgnoreCase);
            string f = Path.Combine(Game.ModsDir(game), ListFile);
            if (!File.Exists(f)) return r;
            try
            {
                if (JsonNode.Parse(File.ReadAllText(f)) is JsonObject o)
                    foreach (var kv in o)
                    {
                        if (kv.Value is not JsonObject c || !SafeName(kv.Key)) continue;
                        var ch = new Change { Replaced = (bool?)c["replaced"] ?? false };
                        if (c["defs"] is JsonObject defs)
                            foreach (var d in defs)
                                if (d.Key.StartsWith("c") && int.TryParse(d.Key.Substring(1), out int reg) && d.Value is JsonArray a && a.Count == 4)
                                    ch.Defs[reg] = a.Select(x => (float)(double)x).ToArray();
                        if (ch.Replaced || ch.Defs.Count > 0) r[kv.Key] = ch;
                    }
            }
            catch (Exception e) when (e is JsonException || e is InvalidOperationException || e is FormatException)
            {
                throw new ToolException(f + " is not valid: " + e.Message);
            }
            return r;
        }

        private static void Save(string game, Dictionary<string, Change> all, string work)
        {
            var o = new JsonObject();
            foreach (var kv in all.Where(k => k.Value.Replaced || k.Value.Defs.Count > 0).OrderBy(k => k.Key, StringComparer.OrdinalIgnoreCase))
            {
                var c = new JsonObject();
                if (kv.Value.Replaced) c["replaced"] = true;
                if (kv.Value.Defs.Count > 0)
                {
                    var d = new JsonObject();
                    foreach (var def in kv.Value.Defs.OrderBy(x => x.Key)) d["c" + def.Key] = new JsonArray(def.Value.Select(v => (JsonNode)D(v)).ToArray());
                    c["defs"] = d;
                }
                o[kv.Key] = c;
            }
            string json = o.ToJsonString(new JsonSerializerOptions { WriteIndented = true });
            foreach (string f in new[] { Path.Combine(Game.ModsDir(game), ListFile), work == null ? null : Path.Combine(work, WorkFile) })
            {
                if (f == null) continue;
                if (o.Count == 0) { if (File.Exists(f)) File.Delete(f); }
                else { Directory.CreateDirectory(Path.GetDirectoryName(f)); File.WriteAllText(f, json); }
            }
        }

        private static bool SafeName(string n) => n.Length > 0 && n.Length < 100 && n.All(ch => char.IsLetterOrDigit(ch) && ch < 128 || ch == '_' || ch == '.') && !n.Contains("..");

        /// <summary>The game's shader file for a name (with or without .vso/.pso), case as on disk.</summary>
        internal static string Find(string game, string name)
        {
            if (!Directory.Exists(Dir(game))) throw new ToolException("no shaders folder at " + Dir(game));
            var files = Directory.GetFiles(Dir(game)).Where(f => f.EndsWith(".vso", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".pso", StringComparison.OrdinalIgnoreCase)).ToList();
            var m = files.Where(f => Path.GetFileName(f).Equals(name, StringComparison.OrdinalIgnoreCase)).ToList();
            if (m.Count == 0) m = files.Where(f => Path.GetFileNameWithoutExtension(f).Equals(name, StringComparison.OrdinalIgnoreCase)).ToList();
            if (m.Count == 1) return m[0];
            if (m.Count > 1) throw new ToolException($"{name} is both a vertex and a pixel shader: add .vso or .pso");
            throw new ToolException($"no shader {name} (dcotemod shader list)");
        }

        /// <summary>Writes the mods folder's copy of a shader with its changed constants, or removes it when it has none
        /// (a replaced one is the user's file and stays).</summary>
        private static void Write(string game, string file, Change c)
        {
            string mod = Path.Combine(ModDir(game), Path.GetFileName(file));
            if (c != null && c.Replaced) return;
            if (c == null || c.Defs.Count == 0) { if (File.Exists(mod)) File.Delete(mod); return; }
            byte[] b = File.ReadAllBytes(file);
            var info = Read(Path.GetFileName(file), b);
            foreach (var kv in c.Defs)
            {
                var d = info.Defs.FirstOrDefault(x => x.Reg == kv.Key);
                if (d == null) continue;
                for (int k = 0; k < 4; k++) BitConverter.GetBytes(kv.Value[k]).CopyTo(b, d.At + 4 * k);
            }
            Directory.CreateDirectory(ModDir(game));
            File.WriteAllBytes(mod, b);
        }

        /// <summary>Copies of the game's shaders with mod packs' constants (ScriptBuilder.BuildLevels, which points the mods
        /// folder at its output). Returns a line for each, or why it was left out.</summary>
        public static List<string> WriteDefs(string game, IDictionary<string, IDictionary<int, double[]>> defs)
        {
            var notes = new List<string>();
            if (defs == null) return notes;
            foreach (var kv in defs)
            {
                string file;
                try { file = Find(game, kv.Key); }
                catch (ToolException) { notes.Add($"shader {kv.Key}: the game has none of that name; left out"); continue; }
                var c = new Change();
                foreach (var d in kv.Value) c.Defs[d.Key] = d.Value.Select(v => (float)v).ToArray();
                var info = Read(Path.GetFileName(file), File.ReadAllBytes(file));
                var missing = c.Defs.Keys.Where(r => !info.Defs.Any(x => x.Reg == r)).ToList();
                if (missing.Count > 0) notes.Add($"shader {kv.Key}: has no built-in {string.Join(", ", missing.Select(r => "c" + r))}; those left out");
                Write(game, file, c);
                notes.Add($"shader {Path.GetFileName(file)}: {c.Defs.Count - missing.Count} constant(s)");
            }
            return notes;
        }

        /// <summary>Changed constants as mod packs keep them, and the replaced shaders' files (ModCommands export).</summary>
        public static Dictionary<string, Dictionary<int, double[]>> PlainDefs(string game) =>
            Changes(game).Where(kv => !kv.Value.Replaced && kv.Value.Defs.Count > 0)
                .ToDictionary(kv => kv.Key, kv => kv.Value.Defs.ToDictionary(d => d.Key, d => d.Value.Select(D).ToArray()), StringComparer.OrdinalIgnoreCase);

        public static IEnumerable<string> ReplacedFiles(string game) =>
            Changes(game).Where(kv => kv.Value.Replaced).Select(kv => Path.Combine(ModDir(game), kv.Key)).Where(File.Exists);

        /// <summary>The shader files dcotemod wrote in the mods folder (relative to it), for GameState.</summary>
        public static IEnumerable<string> OwnedFiles(string game)
        {
            foreach (var kv in Changes(game))
            {
                string f = Path.Combine("Resources", "PC", "SHADERS", kv.Key);
                if (File.Exists(Path.Combine(Game.ModsDir(game), f))) yield return f;
            }
        }

        // ---- commands -----------------------------------------------------------------------------------------

        /// <summary>A float as the double it reads as (0.4, not 0.4000000059604645).</summary>
        private static double D(float v) => double.Parse(v.ToString("R", CultureInfo.InvariantCulture), CultureInfo.InvariantCulture);

        private static string F(float v) => v.ToString("R", CultureInfo.InvariantCulture);

        internal static Info CheckReplacement(string target, byte[] data)
        {
            if (data.Length < 8 || data.Length > 1024 * 1024 || data.Length % 4 != 0 ||
                BitConverter.ToUInt32(data, data.Length - 4) != 0x0000FFFF)
                throw new ToolException("The replacement must be a compiled Direct3D 9 shader with an end token.");
            string name = Path.GetFileName(target);
            var info = Read(name, data);
            var stock = Read(name, File.ReadAllBytes(target));
            if (info.Pixel != stock.Pixel || info.Major < 1 || info.Major > 3)
                throw new ToolException($"{name} requires a Direct3D 9 {(stock.Pixel ? "pixel" : "vertex")} shader.");
            return info;
        }

        private static void Replace(string game, string work, string target, byte[] data, Dictionary<string, Change> changes)
        {
            var info = CheckReplacement(target, data);
            string name = Path.GetFileName(target);
            string dest = Path.Combine(ModDir(game), name);
            Directory.CreateDirectory(ModDir(game));
            File.WriteAllBytes(dest, data);
            changes[name] = new Change { Replaced = true };
            Save(game, changes, work);
            Console.WriteLine($"{name}: {info.Model} replacement written to the mods folder.");
        }

        internal static void AddToPack(string game, Packs.ModPack pack)
        {
            foreach (var kv in PlainDefs(game))
                pack.Shaders[kv.Key] = kv.Value;
            foreach (string f in ReplacedFiles(game)) {
                string name = Path.GetFileName(f);
                byte[] bytes = File.ReadAllBytes(f);
                CheckReplacement(Find(game, name), bytes);
                WritePackShader(pack, name, bytes);
            }
        }

        internal static void WritePackShader(Packs.ModPack pack, string name, byte[] bytes)
        {
            string dest = Path.Combine(pack.FilesDir, "Resources", "PC", "SHADERS", name);
            Directory.CreateDirectory(Path.GetDirectoryName(dest));
            File.WriteAllBytes(dest, bytes);
        }

        internal static void LoadPack(string game, string work, Packs.ModPack pack, bool dry)
        {
            var files = pack.OverrideFiles().Where(Packs.ModPack.IsShaderFile).ToList();
            if (files.Count == 0 && !pack.HasShaders) return;
            var changes = Changes(game);
            var compiled = new Dictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
            var constants = new Dictionary<string, Change>(StringComparer.OrdinalIgnoreCase);
            foreach (string rel in files)
            {
                string target = Find(game, rel.Split('\\').Last());
                byte[] bytes = File.ReadAllBytes(Path.Combine(pack.FilesDir, rel));
                CheckReplacement(target, bytes);
                compiled[Path.GetFileName(target)] = bytes;
            }
            foreach (var kv in pack.Shaders)
            {
                string target = Find(game, kv.Key);
                string name = Path.GetFileName(target);
                if (compiled.ContainsKey(name)) continue;
                var current = Read(name, File.ReadAllBytes(target));
                var change = new Change();
                if (changes.TryGetValue(name, out var old) && !old.Replaced)
                    foreach (var def in old.Defs) change.Defs[def.Key] = def.Value;
                foreach (var def in kv.Value)
                {
                    float[] values = def.Value.Select(v => (float)v).ToArray();
                    if (!current.Defs.Any(d => d.Reg == def.Key) || !values.All(float.IsFinite))
                        throw new ToolException($"Cannot load c{def.Key} for {name} on this game build.");
                    change.Defs[def.Key] = values;
                }
                constants[target] = change;
            }
            Console.WriteLine($"  shaders: {compiled.Count} replacement(s), {constants.Count} shader(s) with constant edits");
            if (dry) return;
            foreach (var kv in compiled)
            {
                Directory.CreateDirectory(ModDir(game));
                File.WriteAllBytes(Path.Combine(ModDir(game), kv.Key), kv.Value);
                changes[kv.Key] = new Change { Replaced = true };
            }
            foreach (var kv in constants)
            {
                Write(game, kv.Key, kv.Value);
                changes[Path.GetFileName(kv.Key)] = kv.Value;
            }
            Save(game, changes, work);
        }

        private static void ExportZip(string game, Options opts)
        {
            string name = opts.Get("name") ?? throw new ToolException("--name is required");
            string dest = Path.GetFullPath(opts.Arg(1, "destination .zip"));
            if (!dest.EndsWith(".zip", StringComparison.OrdinalIgnoreCase) || File.Exists(dest))
                throw new ToolException("Choose a new .zip filename.");
            string tmp = System.IO.Directory.CreateTempSubdirectory("dcote-shaders-").FullName;
            string archive = Path.Combine(Path.GetDirectoryName(dest), ".dcote-shaders-" + Guid.NewGuid().ToString("N") + ".tmp");
            try
            {
                var pack = new Packs.ModPack {
                    Folder = tmp, Name = name, Id = Packs.ModPack.MakeId(opts.Get("id", name)),
                    Author = opts.Get("author", ""), Version = opts.Get("version", "1.0")
                };
                AddToPack(game, pack);
                if (pack.Shaders.Count + pack.OverrideFiles().Count == 0)
                    throw new ToolException("There are no shader changes to export.");
                pack.Save();
                // Write the archive to a private staging directory before publishing it.
                ZipFile.CreateFromDirectory(tmp, archive);
                File.Move(archive, dest);
                Console.WriteLine("Exported shader pack: " + dest);
            }
            finally
            {
                if (File.Exists(archive)) File.Delete(archive);
                if (Path.GetFullPath(Path.GetDirectoryName(tmp)) == Path.TrimEndingDirectorySeparator(Path.GetFullPath(Path.GetTempPath())) &&
                    (File.GetAttributes(tmp) & FileAttributes.ReparsePoint) == 0)
                    Directory.Delete(tmp, true);
            }
        }

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "list";
            var changes = Changes(game);
            switch (sub)
            {
                case "list":
                {
                    if (!Directory.Exists(Dir(game))) throw new ToolException("no shaders folder at " + Dir(game));
                    var a = new JsonArray();
                    foreach (string f in Directory.GetFiles(Dir(game)).Where(f => f.EndsWith(".vso", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".pso", StringComparison.OrdinalIgnoreCase))
                                 .OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
                    {
                        string name = Path.GetFileName(f);
                        Info info;
                        try { info = Read(name, File.ReadAllBytes(f)); }
                        catch (ToolException) { continue; }
                        changes.TryGetValue(name, out var c);
                        if (opts.Flag("json"))
                            a.Add(new JsonObject
                            {
                                ["name"] = name, ["model"] = info.Model, ["instructions"] = info.Instructions,
                                ["defs"] = new JsonArray(info.Defs.Select(d => (JsonNode)new JsonObject
                                {
                                    ["reg"] = "c" + d.Reg,
                                    ["game"] = new JsonArray(d.Values.Select(v => (JsonNode)D(v)).ToArray()),
                                    ["value"] = new JsonArray((c != null && c.Defs.TryGetValue(d.Reg, out var mine) ? mine : d.Values).Select(v => (JsonNode)D(v)).ToArray()),
                                }).ToArray()),
                                ["changed"] = c != null, ["replaced"] = c?.Replaced ?? false,
                            });
                        else
                            Console.WriteLine($"{(c != null ? "*" : "")}{name}\t{info.Model}\t{info.Instructions} instructions\t" +
                                (c != null && c.Replaced ? "replaced" : string.Join(" ", info.Defs.Select(d => "c" + d.Reg + "=" + string.Join(",", (c != null && c.Defs.TryGetValue(d.Reg, out var mine2) ? mine2 : d.Values).Select(F))))));
                    }
                    if (opts.Flag("json")) Console.WriteLine(a.ToJsonString());
                    return 0;
                }
                case "show":
                {
                    string file = Find(game, opts.Arg(1, "shader"));
                    string mod = Path.Combine(ModDir(game), Path.GetFileName(file));
                    bool mine = changes.ContainsKey(Path.GetFileName(file)) && File.Exists(mod);
                    if (mine) Console.WriteLine("; changed: this is the mods folder's copy");
                    foreach (string l in Disassemble(File.ReadAllBytes(mine ? mod : file))) Console.WriteLine(l);
                    return 0;
                }
                case "def":
                {
                    string file = Find(game, opts.Arg(1, "shader"));
                    string name = Path.GetFileName(file);
                    string reg = opts.Arg(2, "constant (c0, c1, ...)");
                    if (!reg.StartsWith("c", StringComparison.OrdinalIgnoreCase) || !int.TryParse(reg.Substring(1), out int r))
                        throw new ToolException("the constant is c and its number, such as c0");
                    var info = Read(name, File.ReadAllBytes(file));
                    var d = info.Defs.FirstOrDefault(x => x.Reg == r)
                            ?? throw new ToolException($"{name} has no built-in c{r}; it has {(info.Defs.Count == 0 ? "none" : string.Join(", ", info.Defs.Select(x => "c" + x.Reg)))}");
                    var parts = opts.Arg(3, "X,Y,Z,W").Split(',');
                    if (parts.Length != 4 || !parts.All(p => float.TryParse(p, NumberStyles.Float, CultureInfo.InvariantCulture, out float v) && float.IsFinite(v)))
                        throw new ToolException("the value is four numbers, X,Y,Z,W, such as 0.3,0.59,0.11,1");
                    var vals = parts.Select(p => float.Parse(p, CultureInfo.InvariantCulture)).ToArray();
                    if (!changes.TryGetValue(name, out var c)) changes[name] = c = new Change();
                    if (c.Replaced) throw new ToolException($"{name} is replaced by your own file: reset it first");
                    if (vals.SequenceEqual(d.Values)) c.Defs.Remove(r); else c.Defs[r] = vals;
                    Save(game, changes, opts.Get("work"));
                    Write(game, file, c);
                    Console.WriteLine($"{name} c{r} = {string.Join(", ", vals.Select(F))} (the game's {string.Join(", ", d.Values.Select(F))}).");
                    return 0;
                }
                case "replace":
                case "compile":
                {
                    string file = Find(game, opts.Arg(1, "shader"));
                    string src = opts.Arg(2, "your shader file");
                    if (!File.Exists(src)) throw new ToolException("no file " + src);
                    bool pixel = file.EndsWith(".pso", StringComparison.OrdinalIgnoreCase);
                    byte[] b = sub == "compile" ? ShaderCompiler.Compile(src, ShaderCompiler.ReadSource(src), pixel,
                        opts.Get("profile"), opts.Get("entry", "main")) : File.ReadAllBytes(src);
                    Replace(game, opts.Get("work"), file, b, changes);
                    return 0;
                }
                case "export":
                    ExportZip(game, opts);
                    return 0;
                case "export-file":
                {
                    string target = Find(game, opts.Arg(1, "shader"));
                    string name = Path.GetFileName(target);
                    if (!changes.TryGetValue(name, out var change) || !change.Replaced)
                        throw new ToolException("Only your own compiled replacements can be exported as loose files. Export a shader pack for constant edits.");
                    string dest = Path.GetFullPath(opts.Arg(2, "destination file"));
                    if (!Path.GetExtension(dest).Equals(Path.GetExtension(name), StringComparison.OrdinalIgnoreCase))
                        throw new ToolException("Use the same shader extension as " + name + ".");
                    File.Copy(Path.Combine(ModDir(game), name), dest, overwrite: false);
                    Console.WriteLine("Exported compiled replacement: " + dest);
                    return 0;
                }
                case "example":
                    ShaderExamples.InstallPack(game, opts.Arg(1, "example variant"));
                    return 0;
                case "reset":
                case "restore":
                {
                    var names = opts.Flag("all") ? changes.Keys.ToList() : new List<string> { Path.GetFileName(Find(game, opts.Arg(1, "shader"))) };
                    foreach (string n in names)
                    {
                        changes.Remove(n);
                        string mod = Path.Combine(ModDir(game), n);
                        if (File.Exists(mod)) File.Delete(mod);
                    }
                    Save(game, changes, opts.Get("work"));
                    foreach (string dir in new[] { ModDir(game), Path.GetDirectoryName(ModDir(game)) })   // SHADERS, then PC, when empty
                        if (Directory.Exists(dir) && !Directory.EnumerateFileSystemEntries(dir).Any()) Directory.Delete(dir);
                    Console.WriteLine($"{changes.Count} shader(s) changed.");
                    return 0;
                }
                default:
                    throw new ToolException("shader takes list, show, def, replace, compile, export, export-file, example or reset");
            }
        }
    }
}
