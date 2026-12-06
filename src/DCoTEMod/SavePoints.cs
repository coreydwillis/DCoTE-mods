// DCoTE-mods - new save points: a copy of an Elder Sign (dcotemod model move <LEVEL> C<n>.<i>-<k>, or Levels > Add >
// Object from This Level Here) is a save point too. A save point is an ELDERSIGN object in DOBS naming the DYNL node
// above the symbol (docs/formats/levels-and-objects.md); a copy's nodes get new ids (PropMoves.AddCopies), so each copy
// that keeps such a node gets a new ELDERSIGN record: the original's, named <NAME>_C<k>, pointing at the copy's node,
// with the same reach and place name. The save list then names it like the one it was copied from.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class SavePoints
    {
        private static readonly Regex Dob = new Regex(@"^(\*?)DOB\(ELDERSIGN\)\{([^}]*)\}$", RegexOptions.Compiled);

        /// <summary>The level's Elder Sign records in the game's own DOBS (orig): its node, its name and where the record is.</summary>
        public static List<(int Node, string Name, int At, int End, int Kind)> Signs(byte[] orig)
        {
            var r = new List<(int, string, int, int, int)>();
            foreach (var rec in DobsAppend.Records(orig))
            {
                string name = null;
                int node = -1;
                foreach (var (p, ps, key, type) in DobsAppend.Props(orig, rec.At, rec.End))
                {
                    if (key == 101 && type == 4 && ps == 12) node = BitConverter.ToInt32(orig, p + 12);
                    else if (key == 100 && type == 0 && ps >= 10)
                    {
                        var m = Dob.Match(Encoding.Latin1.GetString(orig, p + 14, ps - 10));
                        if (m.Success) name = m.Groups[2].Value;
                    }
                }
                if (name != null && node >= 0) r.Add((node, name, rec.At, rec.End, rec.Kind));
            }
            return r;
        }

        /// <summary>The archive d with a save point for each copy that keeps an Elder Sign's node (copyIds: copy id ->
        /// original node id -> the copy's), or d itself when none does.</summary>
        public static byte[] AddForCopies(byte[] d, byte[] orig, Dictionary<string, Dictionary<int, int>> copyIds)
        {
            if (copyIds == null || copyIds.Count == 0 || orig == null) return d;
            var signs = Signs(orig);
            if (signs.Count == 0) return d;
            var names = DobsAppend.Names(orig);
            var objects = new List<DobsAppend.NewObject>();
            foreach (var (copy, ids) in copyIds.OrderBy(kv => kv.Key, StringComparer.Ordinal))
            {
                PropMoves.IsCopy(copy, out _, out int k);
                foreach (var s in signs)
                {
                    if (!ids.TryGetValue(s.Node, out int newNode)) continue;
                    string name = s.Name + "_C" + k;
                    for (int n = 2; names.Contains(name) || objects.Any(o => o.Name == name); n++) name = s.Name + "_C" + k + "_" + n;
                    var o = new DobsAppend.NewObject { Name = name, Kind = s.Kind };
                    foreach (var (p, ps, key, type) in DobsAppend.Props(orig, s.At, s.End))
                    {
                        if (key == 101 && type == 4 && ps == 12)
                        {
                            var v = orig.AsSpan(p, 16).ToArray();
                            BitConverter.GetBytes(newNode).CopyTo(v, 12);
                            o.Props.Add(v);
                        }
                        else if (key == 100 && type == 0 && ps >= 10)
                        {
                            var m = Dob.Match(Encoding.Latin1.GetString(orig, p + 14, ps - 10));
                            o.Props.Add(DobsAppend.Text(100, (m.Success ? m.Groups[1].Value : "*") + "DOB(ELDERSIGN){" + name + "}"));
                        }
                        else o.Props.Add(orig.AsSpan(p, 4 + ps).ToArray());
                    }
                    objects.Add(o);
                }
            }
            return DobsAppend.Append(d, objects);
        }
    }
}
