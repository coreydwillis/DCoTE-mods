// DCoTE-mods - adding objects to a level's DOBS chunk (see UsePoints.Read for the layout): a name in the table and a
// record, each new object getting the next free id. Used for added use points (UseAdds) and the save points of
// copied Elder Signs (SavePoints). DOBS grows, so this runs after every same-size edit of the level's copy; nothing
// else in the archive points into it.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace DCoTEMods
{
    internal static class DobsAppend
    {
        /// <summary>A new object: its name, its record's kind number and its properties, each the whole property
        /// (u32 size, u32 key, u32 type, value).</summary>
        public sealed class NewObject
        {
            public string Name = "";
            public int Kind;
            public List<byte[]> Props = new List<byte[]>();
        }

        /// <summary>The records after the name table: where each starts, its kind and where it ends.</summary>
        public static IEnumerable<(int At, int Kind, int Id, int End)> Records(byte[] dobs)
        {
            if (dobs == null || dobs.Length < 8) yield break;
            int names = BitConverter.ToInt32(dobs, 4);
            if (names < 0 || 8L + names * 260L + 6 > dobs.Length) yield break;
            int q = 8 + names * 260 + 4;
            int count = BitConverter.ToUInt16(dobs, q);
            q += 2;
            for (int i = 0; i < count && q + 14 <= dobs.Length; i++)
            {
                int end = q + 12 + BitConverter.ToInt32(dobs, q + 8);
                if (end > dobs.Length || end < q + 14) yield break;
                yield return (q, BitConverter.ToInt32(dobs, q), BitConverter.ToInt32(dobs, q + 4), end);
                q = end;
            }
        }

        /// <summary>A record's top-level properties: where each starts, its size (after the size field), key and type.</summary>
        public static List<(int At, int Size, int Key, int Type)> Props(byte[] dobs, int rec, int end)
        {
            var r = new List<(int, int, int, int)>();
            int n = BitConverter.ToUInt16(dobs, rec + 12), p = rec + 14;
            for (int i = 0; i < n && p + 12 <= end; i++)
            {
                int ps = BitConverter.ToInt32(dobs, p);
                if (ps < 8 || p + 4 + ps > end) break;
                r.Add((p, ps, BitConverter.ToInt32(dobs, p + 4), BitConverter.ToInt32(dobs, p + 8)));
                p += 4 + ps;
            }
            return r;
        }

        /// <summary>The names in the table.</summary>
        public static HashSet<string> Names(byte[] dobs)
        {
            var r = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            int n = BitConverter.ToInt32(dobs, 4);
            for (int k = 0; k < n; k++)
            {
                int o = 8 + k * 260, z = Array.IndexOf(dobs, (byte)0, o, 256);
                r.Add(Encoding.Latin1.GetString(dobs, o, z >= 0 ? z - o : 256));
            }
            return r;
        }

        /// <summary>A text property (type 0): u16 length and the characters.</summary>
        public static byte[] Text(int key, string text)
        {
            byte[] t = Encoding.ASCII.GetBytes(text);
            var r = new byte[14 + t.Length];
            BitConverter.GetBytes(10 + t.Length).CopyTo(r, 0);
            BitConverter.GetBytes(key).CopyTo(r, 4);
            BitConverter.GetBytes((ushort)t.Length).CopyTo(r, 12);
            t.CopyTo(r, 14);
            return r;
        }

        /// <summary>The archive d with the objects added to its DOBS, or d itself when there are none.</summary>
        public static byte[] Append(byte[] d, IList<NewObject> objects)
        {
            if (objects == null || objects.Count == 0) return d;
            int at = PropMoves.ChunkAt(d, "DOBS");
            if (at < 0) return d;
            int size = BitConverter.ToInt32(d, at - 4);
            byte[] dobs = d.AsSpan(at, size).ToArray();
            int names = BitConverter.ToInt32(dobs, 4), table = 8 + names * 260;
            int nextId = 0;
            for (int k = 0; k < names; k++) nextId = Math.Max(nextId, BitConverter.ToInt32(dobs, 8 + k * 260 + 256) + 1);
            foreach (var r in Records(dobs)) nextId = Math.Max(nextId, r.Id + 1);
            var newNames = new List<byte>();
            var newRecs = new List<byte>();
            foreach (var o in objects)
            {
                int id = nextId++;
                var entry = new byte[260];
                Encoding.ASCII.GetBytes(o.Name).AsSpan(0, Math.Min(o.Name.Length, 255)).CopyTo(entry);
                BitConverter.GetBytes(id).CopyTo(entry, 256);
                newNames.AddRange(entry);
                int body = 2 + o.Props.Sum(p => p.Length);
                newRecs.AddRange(BitConverter.GetBytes(o.Kind));
                newRecs.AddRange(BitConverter.GetBytes(id));
                newRecs.AddRange(BitConverter.GetBytes(body));
                newRecs.AddRange(BitConverter.GetBytes((ushort)o.Props.Count));
                foreach (var p in o.Props) newRecs.AddRange(p);
            }
            // version, count, table + new names, record size, record count, records + new records
            var g = new List<byte>(dobs.Length + newNames.Count + newRecs.Count);
            g.AddRange(dobs.AsSpan(0, 4).ToArray());
            g.AddRange(BitConverter.GetBytes(names + objects.Count));
            g.AddRange(dobs.AsSpan(8, table - 8).ToArray());
            g.AddRange(newNames);
            g.AddRange(BitConverter.GetBytes(BitConverter.ToInt32(dobs, table) + newRecs.Count));
            g.AddRange(BitConverter.GetBytes((ushort)(BitConverter.ToUInt16(dobs, table + 4) + objects.Count)));
            g.AddRange(dobs.AsSpan(table + 6).ToArray());
            g.AddRange(newRecs);
            byte[] grown = g.ToArray();
            var res = new byte[d.Length - size + grown.Length];
            Array.Copy(d, 0, res, 0, at);
            BitConverter.GetBytes(grown.Length).CopyTo(res, at - 4);
            grown.CopyTo(res, at);
            Array.Copy(d, at + size, res, at + grown.Length, d.Length - at - size);
            return res;
        }
    }
}
