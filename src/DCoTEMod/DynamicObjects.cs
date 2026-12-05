// DCoTE-mods - the names of a level's dynamic objects (the DOBS chunk of Resources\Xbox\<LEVEL>.xbd):
//   dcotemod level names <LEVEL>   one line per named object the level draws: its prop or item id (n or n.k, as
//                                  dcotemod model places gives them), its kind (DOOR, MAXPICKUP, STATICPHYSICS, ...)
//                                  and its name, tab separated. --all also lists the ones on other nodes of a prop
//                                  (glows, helpers, the save symbols), as prop:node
//   dcotemod level uses <LEVEL>    the spots the player can use, "x,y,z<TAB>script" in centimetres (see Uses)
// Layout (docs/formats/levels-and-objects.md, "Dynamic objects"): a u32 version (2) and a count, then that many
// entries of 260 bytes (a name of up to 256 bytes, zero padded, and a u32 number), then a u32 size and the count
// again, and a record per object: among its bytes the text DOB(KIND){NAME}, followed by properties of 16 bytes each
// (u32 12, u32 key, u32 type, u32 value). Key 101 (type 4) is the id of the DYNL node the object is drawn with; the
// rest (sounds, scripts, positions) is not read here.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class DynamicObjects
    {
        public sealed class Entry
        {
            public string Kind = "", Name = "";
            public int Node = -1;   // DYNL node id (key 101), or -1
        }

        private static readonly Regex Dob = new Regex(@"DOB\(([A-Z_0-9]+)\)\{([^}\x00]*)\}", RegexOptions.Compiled);

        public static List<Entry> Read(byte[] dobs)
        {
            var r = new List<Entry>();
            string text = Encoding.Latin1.GetString(dobs);
            var ms = Dob.Matches(text);
            for (int i = 0; i < ms.Count; i++)
            {
                var m = ms[i];
                var e = new Entry { Kind = m.Groups[1].Value, Name = m.Groups[2].Value };
                int end = i + 1 < ms.Count ? ms[i + 1].Index : dobs.Length;
                for (int p = m.Index + m.Length; p + 16 <= end; p += 16)
                {
                    if (BitConverter.ToInt32(dobs, p) != 12) break;
                    int key = BitConverter.ToInt32(dobs, p + 4), type = BitConverter.ToInt32(dobs, p + 8);
                    if (key == 101 && type == 4) { e.Node = BitConverter.ToInt32(dobs, p + 12); break; }
                }
                r.Add(e);
            }
            return r;
        }

        /// <summary>The named objects of a level, by the id the Studio and dcotemod model move use for what they draw:
        /// "n" for a whole prop, "n.k" for one of its items. A name on a node inside an item names the item; several
        /// names on one item are kept in order. Names on nodes that draw nothing pickable (glows, helpers) are left out.</summary>
        public static List<(string Id, Entry Entry)> Named(string game, string level, bool all = false)
        {
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            byte[] d = File.ReadAllBytes(file);
            byte[] dobs = Chunk(d, "DOBS"), dynl = Chunk(d, "DYNL");
            var r = new List<(string, Entry)>();
            if (dobs == null || dynl == null) return r;
            var props = XbdLevel.ParseObjects(dynl, level);
            var where = new Dictionary<int, (XbdObject, XbdNode)>();
            foreach (var o in props)
                foreach (var n in o.Nodes)
                    where.TryAdd(n.Id, (o, n));
            var items = new Dictionary<XbdObject, HashSet<int>>();
            foreach (var e in Read(dobs))
            {
                if (!where.TryGetValue(e.Node, out var at)) continue;
                var (o, node) = at;
                if (!items.TryGetValue(o, out var its)) items[o] = its = PropMoves.Items(o).Select(n => n.Index).ToHashSet();
                // up from the node to the item that holds it, or to the prop's root
                var byIndex = o.Nodes.ToDictionary(n => n.Index);
                var n = node;
                while (n.Parent >= 0 && !its.Contains(n.Index) && byIndex.ContainsKey(n.Parent)) n = byIndex[n.Parent];
                if (its.Contains(n.Index)) r.Add(($"{o.Index}.{n.Index}", e));
                else if (node.Parent < 0) r.Add((o.Index.ToString(), e));
                else if (e.Kind == "ELDERSIGN" && ItemBelow(o, node, its, byIndex) is int below) r.Add(($"{o.Index}.{below}", e));   // the item is the shape under the named node (the save symbols)
                else if (all) r.Add(($"{o.Index}:{e.Node}", e));   // --all: the prop and the node (a glow, a helper, a save symbol)
                // else: a node that draws nothing the Studio picks (a light's glow, a trigger's helper)
            }
            return r;
        }

        /// <summary>The one item under a node, if exactly one is: a named node that only places a shape (an Elder Sign's
        /// symbol) has its item below it rather than above.</summary>
        private static int? ItemBelow(XbdObject o, XbdNode node, HashSet<int> items, Dictionary<int, XbdNode> byIndex)
        {
            int? found = null;
            foreach (int i in items)
            {
                for (var n = byIndex[i]; n.Parent >= 0 && byIndex.TryGetValue(n.Parent, out var up); n = up)
                    if (up.Index == node.Index)
                    {
                        if (found != null) return null;
                        found = i;
                        break;
                    }
            }
            return found;
        }

        private static byte[] Chunk(byte[] d, string sig)
        {
            if (d.Length < 12 || Encoding.ASCII.GetString(d, 0, 4) != "KNHC") return null;
            int n = BitConverter.ToInt32(d, 8), p = 12;
            for (int i = 0; i < n && p + 8 <= d.Length; i++)
            {
                string s = new string(new[] { (char)d[p + 3], (char)d[p + 2], (char)d[p + 1], (char)d[p] });
                int size = BitConverter.ToInt32(d, p + 4);
                if (s == sig) return d.AsSpan(p + 8, size).ToArray();
                p += 8 + size;
            }
            return null;
        }

        /// <summary>A spot the player can use: where it is (centimetres, Z up, the game's own axes) and the script that
        /// runs when they press use there.</summary>
        public sealed class Use
        {
            public float X, Y, Z;
            public string Script = "";
        }

        private static readonly Regex ScriptPath = new Regex(@"(?:game)?scripts\\[A-Za-z0-9_\\/ .-]+\.hfs", RegexOptions.IgnoreCase | RegexOptions.Compiled);

        /// <summary>The use points of a level. After the objects, DOBS holds the level's script hooks: each a u32 size
        /// (10 + the path's length), a u32 event (1: used; 3 and 6: entering and leaving a trigger volume; others not
        /// known), a u32 0, a u16 length and the path. A use point has its place just before: a property of 20 bytes
        /// (u32 20, u32 key, u32 type 5, three floats). The ones without a place belong to an object (a pickup, a
        /// door) and are left out. The same spot and script listed twice is shown once.</summary>
        public static List<Use> Uses(byte[] dobs)
        {
            var r = new List<Use>();
            var seen = new HashSet<string>();
            string text = Encoding.Latin1.GetString(dobs);
            foreach (Match m in ScriptPath.Matches(text))
            {
                int at = m.Index, len = m.Length;
                if (at < 38 || BitConverter.ToUInt16(dobs, at - 2) != len) continue;
                if (BitConverter.ToInt32(dobs, at - 14) != len + 10 || BitConverter.ToInt32(dobs, at - 10) != 1) continue;
                if (BitConverter.ToInt32(dobs, at - 38) != 20 || BitConverter.ToInt32(dobs, at - 30) != 5) continue;
                var u = new Use { X = BitConverter.ToSingle(dobs, at - 26), Y = BitConverter.ToSingle(dobs, at - 22),
                    Z = BitConverter.ToSingle(dobs, at - 18), Script = m.Value };
                if (!float.IsFinite(u.X) || !float.IsFinite(u.Y) || !float.IsFinite(u.Z)) continue;
                if (seen.Add(FormattableString.Invariant($"{u.X:0} {u.Y:0} {u.Z:0} {u.Script.ToLowerInvariant()}"))) r.Add(u);
            }
            return r;
        }

        public static int RunUses(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            string file = Path.Combine(game, "Resources", "Xbox", level + ".xbd");
            if (!File.Exists(file)) throw new ToolException($"no level {level} (dcotemod model list)");
            byte[] dobs = Chunk(File.ReadAllBytes(file), "DOBS");
            if (dobs == null) return 0;
            foreach (var u in Uses(dobs))
                Console.WriteLine(FormattableString.Invariant($"{u.X:0.#},{u.Y:0.#},{u.Z:0.#}\t{u.Script}"));
            return 0;
        }

        public static int Run(Options opts)
        {
            string game = Game.Locate(opts);
            string level = opts.Arg(1, "level").ToUpperInvariant();
            foreach (var (id, e) in Named(game, level, opts.Flag("all")))
                Console.WriteLine($"{id}\t{e.Kind}\t{e.Name}");
            return 0;
        }
    }
}
