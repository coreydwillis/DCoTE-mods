// DCoTE-mods - reading the game's save files (read-only).
//
//   dcotemod save info <Progress.Data> [--json] [--all] [--globals]
//
// A save is Documents\Bethesda\Call of Cthulhu\<save name>\Progress.Data. It is one stream of the game's own
// serialisation, with a '*' byte before most items as a check mark, so it can only be read where its layout is known.
// What is read here (see docs/research.md#save-files):
//   - the header: the file's size, a magic number, and a level number;
//   - the model table: the names CreateModel registered, with their type and variant;
//   - each character added with AddCharacter: its name, its built-in statuses, its event responses (event name,
//     script path, priority) and the statuses its scripts made (PreferredWeapon and others);
//   - with --globals, the scripts' global floats, ints and points.
// Nothing is ever written. Values the game keeps in its own fixed layout (health, position) are not decoded yet.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace DCoTEMods
{
    internal static class SaveFiles
    {
        public const uint Magic = 0x87654321;

        public sealed class Status
        {
            public string Name;
            /// <summary>1 float, 2 int, 3 text, 4 not set.</summary>
            public int Type;
            public object Value;
            /// <summary>The 4 bytes after the value: an event response's priority, 0 for statuses.</summary>
            public float After;

            public string Shown => Type switch
            {
                1 => ((float)Value).ToString("0.###", System.Globalization.CultureInfo.InvariantCulture),
                2 => ((int)Value).ToString(System.Globalization.CultureInfo.InvariantCulture),
                3 => "\"" + (string)Value + "\"",
                4 => "(not set)",
                _ => "(type " + Type + ")",
            };
        }

        public sealed class Character
        {
            public string Name;
            public long Offset;
            /// <summary>The game's built-in statuses. Most are "not set": the live values are in the fixed layout.</summary>
            public List<Status> BuiltIn = new List<Status>();
            /// <summary>Event name, script path and priority, from SetEventResponse-style calls.</summary>
            public List<Status> Events = new List<Status>();
            /// <summary>Statuses made by scripts, such as PreferredWeapon.</summary>
            public List<Status> Custom = new List<Status>();
        }

        public sealed class Model
        {
            public string Name;
            public int Type;
            public int Variant;
        }

        public sealed class Global
        {
            public string Name;
            public string Kind;
            public string Value;
        }

        public sealed class Save
        {
            public long Size;
            public uint StatedSize;
            public int Level;
            public List<Model> Models = new List<Model>();
            public List<Character> Characters = new List<Character>();
            public List<Global> Globals = new List<Global>();
        }

        public static int Run(Options opts)
        {
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "";
            switch (sub)
            {
                case "info":
                {
                    string file = opts.Arg(1, "save file (Progress.Data)");
                    if (Directory.Exists(file)) file = Path.Combine(file, "Progress.Data");
                    if (!File.Exists(file)) throw new ToolException("no such save file: " + file);
                    var save = Read(File.ReadAllBytes(file));
                    if (opts.Flag("json")) Console.WriteLine(ToJson(save, opts.Flag("globals")).ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
                    else Print(save, opts.Flag("all"), opts.Flag("globals"));
                    return 0;
                }
                default:
                    throw new ToolException("usage: dcotemod save info <Progress.Data or save folder> [--json] [--all] [--globals]");
            }
        }

        // ---- reading -------------------------------------------------------------------------------------------

        public static Save Read(byte[] d)
        {
            if (d.Length < 0x20 || U32(d, 4) != Magic)
                throw new ToolException("not a Call of Cthulhu save (Progress.Data): the magic number is missing");
            var save = new Save { Size = d.Length, StatedSize = U32(d, 0), Level = (int)U32(d, 0x18) };
            if (save.StatedSize != d.Length)
                throw new ToolException($"the save says it is {save.StatedSize} bytes but the file is {d.Length}: it is cut short or changed");

            ReadModels(d, save);
            ReadCharacters(d, save);
            ReadGlobals(d, save);
            return save;
        }

        /// <summary>The model table: '*', two u32 (9 and 32, the name size), the slot count (50), a u32, then that
        /// many 40-byte slots: a 32-byte name, the type and the variant. Empty slots have no name. Found by its
        /// shape; the first character follows a few bytes after it.</summary>
        private static void ReadModels(byte[] d, Save save)
        {
            for (int o = 0; o + 20 < d.Length; o++)
            {
                if (d[o] != (byte)'*' || U32(d, o + 5) != 32) continue;
                uint slots = U32(d, o + 9);
                if (slots == 0 || slots > 512) continue;
                int p = o + 17;
                if (p + slots * 40L > d.Length) continue;
                var models = new List<Model>();
                bool ok = true;
                for (int i = 0; i < slots; i++, p += 40)
                {
                    string name = FixedString(d, p, 32);
                    if (name == null || !Printable(name)) { ok = false; break; }
                    if (name.Length == 0) continue;
                    models.Add(new Model { Name = name, Type = (int)U32(d, p + 32), Variant = (int)U32(d, p + 36) });
                }
                if (!ok || models.Count == 0 || !models.All(m => m.Name.Length >= 3)) continue;
                // the first character follows the table, after a few bytes
                if (IndexOf(d, CharacterMark, p, Math.Min(d.Length, p + 32)) < 0) continue;
                save.Models = models;
                return;
            }
        }

        /// <summary>A character starts with "**", 01, u32 64 and a 64-byte name. Its first status table ("*", u32
        /// 0x37, count) lists the built-in statuses and must hold Name = its name; then come the event responses
        /// and the scripts' own statuses, each a table of the same shape.</summary>
        private static void ReadCharacters(byte[] d, Save save)
        {
            byte[] mark = CharacterMark;
            int o = 0;
            while ((o = IndexOf(d, mark, o)) >= 0)
            {
                int start = o;
                o += mark.Length;
                string name = FixedString(d, o, 64);
                if (string.IsNullOrEmpty(name) || !Printable(name)) continue;
                int t = IndexOf(d, TableMark, o + 64, Math.Min(d.Length, o + 64 + 0x2000));
                if (t < 0) continue;
                var tables = new List<List<Status>>();
                int p = t;
                for (int k = 0; k < 3; k++)
                {
                    if (p + 9 > d.Length || d[p] != (byte)'*' || U32(d, p + 1) != 0x37) break;
                    var table = ReadTable(d, ref p);
                    if (table == null) break;
                    tables.Add(table);
                }
                if (tables.Count < 3) continue;
                var nameStatus = tables[0].FirstOrDefault(s => s.Name == "Name");
                if (nameStatus == null || nameStatus.Type != 3 || (string)nameStatus.Value != name) continue;
                save.Characters.Add(new Character { Name = name, Offset = start, BuiltIn = tables[0], Events = tables[1], Custom = tables[2] });
                o = p;
            }
        }

        private static readonly byte[] CharacterMark = { (byte)'*', (byte)'*', 1, 64, 0, 0, 0 };
        private static readonly byte[] TableMark = { (byte)'*', 0x37, 0, 0, 0 };

        private static List<Status> ReadTable(byte[] d, ref int p)
        {
            uint n = U32(d, p + 5);
            if (n > 4096) return null;
            int q = p + 9;
            var list = new List<Status>();
            for (int i = 0; i < n; i++)
            {
                if (q + 5 > d.Length || d[q] != (byte)'*') return null;
                uint len = U32(d, q + 1);
                if (len == 0 || len > 256 || q + 5 + len + 4 > d.Length) return null;
                string name = Encoding.Latin1.GetString(d, q + 5, (int)len);
                q += 5 + (int)len;
                int type = (int)U32(d, q);
                q += 4;
                var s = new Status { Name = name, Type = type };
                switch (type)
                {
                    case 1: s.Value = F32(d, q); q += 4; break;
                    case 2: s.Value = (int)U32(d, q); q += 4; break;
                    case 3:
                    {
                        uint sl = U32(d, q);
                        if (sl > 4096 || q + 4 + sl + 4 > d.Length) return null;
                        s.Value = Encoding.Latin1.GetString(d, q + 4, (int)sl);
                        q += 4 + (int)sl;
                        break;
                    }
                    case 4: break;
                    default: return null;
                }
                if (q + 4 > d.Length) return null;
                s.After = F32(d, q);
                q += 4;
                list.Add(s);
            }
            p = q;
            return list;
        }

        /// <summary>Global script variables: "****", then a count and (length, name, float) entries; then "*", a
        /// count and (length, name, int); then "*", a count and (length, name, x, y, z). Later groups (arrays, text)
        /// are not read yet.</summary>
        private static void ReadGlobals(byte[] d, Save save)
        {
            byte[] mark = { (byte)'*', (byte)'*', (byte)'*', (byte)'*' };
            int o = 0;
            while ((o = IndexOf(d, mark, o)) >= 0)
            {
                int p = o + 4;
                o++;
                var found = new List<Global>();
                if (!Group(d, ref p, 4, "float", found)) continue;
                if (p >= d.Length || d[p] != (byte)'*') continue;
                p++;
                if (!Group(d, ref p, 4, "int", found)) continue;
                if (p >= d.Length || d[p] != (byte)'*') continue;
                p++;
                if (!Group(d, ref p, 12, "point", found)) continue;
                if (found.Count < 4) continue;
                save.Globals = found;
                return;
            }
        }

        private static bool Group(byte[] d, ref int p, int size, string kind, List<Global> into)
        {
            if (p + 4 > d.Length) return false;
            uint n = U32(d, p);
            if (n > 20000) return false;
            int q = p + 4;
            var inv = System.Globalization.CultureInfo.InvariantCulture;
            var list = new List<Global>();
            for (int i = 0; i < n; i++)
            {
                if (q + 4 > d.Length) return false;
                uint len = U32(d, q);
                if (len == 0 || len > 128 || q + 4 + len + size > d.Length) return false;
                string name = Encoding.Latin1.GetString(d, q + 4, (int)len);
                if (!Identifier(name)) return false;
                q += 4 + (int)len;
                string value = kind switch
                {
                    "float" => F32(d, q).ToString("0.###", inv),
                    "int" => ((int)U32(d, q)).ToString(inv),
                    _ => string.Join(", ", new[] { F32(d, q), F32(d, q + 4), F32(d, q + 8) }.Select(f => f.ToString("0.##", inv))),
                };
                q += size;
                list.Add(new Global { Name = name, Kind = kind, Value = value });
            }
            into.AddRange(list);
            p = q;
            return true;
        }

        // ---- output --------------------------------------------------------------------------------------------

        private static void Print(Save s, bool all, bool globals)
        {
            Console.WriteLine($"Size: {s.Size} bytes (as the header says)");
            Console.WriteLine($"Level number: {s.Level}");
            Console.WriteLine($"Models: {s.Models.Count}");
            foreach (var m in s.Models) Console.WriteLine($"  {m.Name}  type {m.Type}, variant {m.Variant}");
            Console.WriteLine($"Characters: {s.Characters.Count}");
            foreach (var c in s.Characters)
            {
                Console.WriteLine($"  {c.Name}");
                var weapon = c.Custom.FirstOrDefault(x => x.Name == "PreferredWeapon");
                if (weapon != null) Console.WriteLine($"    PreferredWeapon: {(weapon.Type == 3 && ((string)weapon.Value).Length == 0 ? "(none)" : weapon.Shown)}");
                var set = c.BuiltIn.Where(x => all || (x.Type != 4 && x.Name != "Name")).ToList();
                if (set.Count > 0)
                {
                    Console.WriteLine("    Built-in statuses" + (all ? ":" : " set by scripts:"));
                    foreach (var x in set) Console.WriteLine($"      {x.Name} = {x.Shown}");
                }
                if (c.Events.Count > 0)
                {
                    Console.WriteLine("    Event responses:");
                    foreach (var e in c.Events)
                        Console.WriteLine($"      {e.Name} -> {e.Value} (priority {e.After.ToString("0.##", System.Globalization.CultureInfo.InvariantCulture)})");
                }
                var custom = c.Custom.Where(x => x.Name != "PreferredWeapon").ToList();
                if (custom.Count > 0)
                {
                    Console.WriteLine("    Script statuses:");
                    foreach (var x in custom) Console.WriteLine($"      {x.Name} = {x.Shown}");
                }
            }
            if (globals)
            {
                Console.WriteLine($"Globals: {s.Globals.Count}");
                foreach (var g in s.Globals) Console.WriteLine($"  {g.Kind} {g.Name} = {g.Value}");
            }
        }

        private static JsonObject ToJson(Save s, bool globals)
        {
            JsonArray Statuses(IEnumerable<Status> list) => new JsonArray(list.Select(x =>
            {
                var o = new JsonObject { ["name"] = x.Name, ["type"] = x.Type switch { 1 => "float", 2 => "int", 3 => "text", 4 => "unset", _ => "unknown" } };
                if (x.Value is float f) o["value"] = f;
                else if (x.Value is int i) o["value"] = i;
                else if (x.Value is string t) o["value"] = t;
                return (JsonNode)o;
            }).ToArray());
            var root = new JsonObject
            {
                ["size"] = s.Size,
                ["level"] = s.Level,
                ["models"] = new JsonArray(s.Models.Select(m => (JsonNode)new JsonObject { ["name"] = m.Name, ["type"] = m.Type, ["variant"] = m.Variant }).ToArray()),
                ["characters"] = new JsonArray(s.Characters.Select(c => (JsonNode)new JsonObject
                {
                    ["name"] = c.Name,
                    ["offset"] = c.Offset,
                    ["builtIn"] = Statuses(c.BuiltIn),
                    ["events"] = new JsonArray(c.Events.Select(e => (JsonNode)new JsonObject { ["event"] = e.Name, ["script"] = e.Value as string, ["priority"] = e.After }).ToArray()),
                    ["statuses"] = Statuses(c.Custom),
                }).ToArray()),
            };
            if (globals)
                root["globals"] = new JsonArray(s.Globals.Select(g => (JsonNode)new JsonObject { ["name"] = g.Name, ["kind"] = g.Kind, ["value"] = g.Value }).ToArray());
            return root;
        }

        // ---- helpers -------------------------------------------------------------------------------------------

        private static uint U32(byte[] d, int o) => BitConverter.ToUInt32(d, o);
        private static float F32(byte[] d, int o) => BitConverter.ToSingle(d, o);

        /// <summary>A nul-terminated string in a fixed buffer, or null when the buffer has no nul.</summary>
        private static string FixedString(byte[] d, int o, int size)
        {
            if (o + size > d.Length) return null;
            int end = Array.IndexOf(d, (byte)0, o, size);
            if (end < 0) return null;
            return Encoding.Latin1.GetString(d, o, end - o);
        }

        private static bool Printable(string s) => s.All(ch => ch >= 0x20 && ch < 0x7f);

        private static bool Identifier(string s) => s.Length > 0 && s.All(ch => ch > 0x20 && ch < 0x7f);

        private static int IndexOf(byte[] d, byte[] what, int from, int to = -1)
        {
            if (to < 0) to = d.Length;
            var span = new ReadOnlySpan<byte>(d, from, Math.Max(0, to - from));
            int i = span.IndexOf(what);
            return i < 0 ? -1 : from + i;
        }
    }
}
