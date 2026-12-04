// DCoTE-mods - the game's text tables: subtitles, object descriptions and other on-screen text.
// They are the LNGC chunk of Resources\Xbox\common.xbd and the LNGL chunk of each level's .xbd.
// See docs/formats/language-tables.md.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

namespace DCoTEMods.Formats
{
    internal static class LanguageTable
    {
        /// <summary>One line of text: its id and whether a recorded voice line goes with it
        /// (Pc Sound\Voice\&lt;folder&gt;\&lt;id as 6 digits&gt;.ogg).</summary>
        public readonly struct Line
        {
            public readonly int Id;
            public readonly bool Spoken;
            public readonly string Text;
            public Line(int id, bool spoken, string text) { Id = id; Spoken = spoken; Text = text; }
        }

        /// <summary>The text of every .xbd in Resources\Xbox (common.xbd first, then the levels), by id.
        /// A level repeats some of common's ids with the same text; the first one read is kept.</summary>
        public static Dictionary<int, Line> ReadGame(string game)
        {
            var all = new Dictionary<int, Line>();
            string dir = Path.Combine(game, "Resources", "Xbox");
            if (!Directory.Exists(dir))
                return all;
            var files = new List<string>(Directory.GetFiles(dir, "*.xbd"));
            files.RemoveAll(f => f.EndsWith(".pc.xbd", StringComparison.OrdinalIgnoreCase));
            files.Sort((a, b) =>
            {
                bool ca = Path.GetFileName(a).Equals("common.xbd", StringComparison.OrdinalIgnoreCase);
                bool cb = Path.GetFileName(b).Equals("common.xbd", StringComparison.OrdinalIgnoreCase);
                return ca != cb ? (ca ? -1 : 1) : string.Compare(a, b, StringComparison.OrdinalIgnoreCase);
            });
            foreach (string f in files)
            {
                byte[] chunk = ReadChunk(f, "LNGC") ?? ReadChunk(f, "LNGL");
                if (chunk == null)
                    continue;
                foreach (var line in Parse(chunk))
                    if (!all.ContainsKey(line.Id))
                        all[line.Id] = line;
            }
            return all;
        }

        /// <summary>The data of the first chunk with this signature, without reading the rest of the file.</summary>
        public static byte[] ReadChunk(string xbd, string signature)
        {
            using var fs = File.OpenRead(xbd);
            using var r = new BinaryReader(fs);
            if (fs.Length < 12 || Encoding.ASCII.GetString(r.ReadBytes(4)) != "KNHC")
                return null;
            r.ReadUInt32();   // version
            uint chunks = r.ReadUInt32();
            for (uint i = 0; i < chunks && fs.Position + 8 <= fs.Length; i++)
            {
                byte[] sig = r.ReadBytes(4);
                Array.Reverse(sig);
                uint size = r.ReadUInt32();
                if (Encoding.ASCII.GetString(sig) == signature)
                    return size <= fs.Length - fs.Position ? r.ReadBytes((int)size) : null;
                fs.Seek(size, SeekOrigin.Current);
            }
            return null;
        }

        /// <summary>The first (English) table of a language chunk. Older chunks in a different layout, left over
        /// in a few unused level files, give nothing.</summary>
        public static List<Line> Parse(byte[] d)
        {
            var lines = new List<Line>();
            // u32 version (2), u16 section count (3), u32 name length, name ("ENGLISH"), u32 line count, u16 0,
            // then per line: u16 voice id (0: no voice line), u16 text id, u32 end offset of its text
            if (d.Length < 10 || BitConverter.ToUInt32(d, 0) != 2 || BitConverter.ToUInt16(d, 4) == 0)
                return lines;
            int p = 6;
            int nameLen = BitConverter.ToInt32(d, p);
            p += 4;
            if (nameLen <= 0 || nameLen > 32 || p + nameLen + 6 > d.Length)
                return lines;
            p += nameLen;
            int count = BitConverter.ToInt32(d, p);
            p += 6;
            int textBase = p + 8 * count;
            if (count <= 0 || textBase > d.Length)
                return lines;
            var cp1252 = Encoding.GetEncoding(1252);
            int start = 0;
            for (int i = 0; i < count; i++)
            {
                int rec = p + 8 * i;
                int voice = BitConverter.ToUInt16(d, rec);
                int id = BitConverter.ToUInt16(d, rec + 2);
                int end = BitConverter.ToInt32(d, rec + 4);
                if (end <= start || textBase + end > d.Length)
                    break;
                string text = cp1252.GetString(d, textBase + start, end - start - 1);   // without the closing 0
                lines.Add(new Line(id, voice != 0, text));
                start = end;
            }
            return lines;
        }
    }
}
