// DCoTE-mods - the spots the player can use (look at, press, read), and moving them:
//   dcotemod level uses <LEVEL> [--moved]   one line per use point: x,y,z (centimetres, Z up, the game's place), a tab,
//                                           the script, its id (U0, U1, ...), its name, the item or room part it stands
//                                           on (n.k or Rr.k, as model places gives them; empty when none), which it
//                                           moves with, and "off" for one turned off. --moved gives the place it has
//                                           after the project's moves instead (a turned-off one: the game's place)
//   dcotemod model move <LEVEL> U<n> --set X,Y,Z,0 | --by X,Y,Z | --remove | --restore | --reset
//                                           move use point n by X,Y,Z metres, or turn it off (the player can no longer
//                                           use it) and on again. The list and the mods copy are the ones moved props use
// A use point is an object of its own in DOBS (kind 22), named for what it describes: its place, and the script that
// runs when the player presses use there. It is not tied to a prop, so a use point inside a moved item's or room
// part's box (give or take Margin, things up to Largest) moves with it, and a removed one's use points are turned off
// (PropMoves.Apply passes the boxes here). Layout: see Read.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Numerics;
using System.Text;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class UsePoints
    {
        public sealed class Use
        {
            public int Index;              // U<Index>
            public float X, Y, Z;          // centimetres, the game's axes (Z up)
            public string Script = "";
            public readonly List<int> At = new List<int>();   // where X is in DOBS, for each copy of the hook
            public string Kind = "", Name = "";   // its DOBS name, and kind when the record names one
            public int Node = -1;                  // its DYNL node id (key 101), or -1: use points have none
            public Vector3 Place => new Vector3(X, Y, Z);
        }

        /// <summary>Where a turned-off use point goes: far under the level, where the player never stands.</summary>
        public static readonly Vector3 Off = new Vector3(0, 0, -1000000f);

        private static readonly Regex ScriptPath = new Regex(@"(?:game)?scripts\\[A-Za-z0-9_\\/ .-]+\.hfs", RegexOptions.IgnoreCase | RegexOptions.Compiled);
        private static readonly Regex Dob = new Regex(@"DOB\(([A-Z_0-9]+)\)\{([^}\x00]*)\}", RegexOptions.Compiled);

        public static bool IsUse(string id, out int n)
        {
            n = -1;
            return id.Length > 1 && id[0] == 'U' && int.TryParse(id.AsSpan(1), NumberStyles.None, CultureInfo.InvariantCulture, out n);
        }

        /// <summary>The use points of a level. DOBS is a u32 version, a u32 count and that many names (260 bytes: the
        /// name, zero padded, and a u32 id), then a u32 size, a u16 count and a record per object: a u32 (not known),
        /// a u32 id (the name's), a u32 size, then that many bytes: a u16 property count and the properties, each a u32
        /// size, a u32 key, a u32 type and size - 8 bytes of value. Key 101 (type 4) is the object's DYNL node; key
        /// 100 (type 0, a u16 length and text) is DOB(KIND){NAME}. A script hook is a property whose key is its event
        /// (1: used; 3 and 6: entering and leaving a trigger volume; others not known), type 0, value a u16 length and
        /// the path. A use point is a hook of event 1 right after its place: a property of type 5 with three floats.
        /// Hooks without a place (a pickup's, a door's) are left out. The same spot and script listed twice is one use
        /// point with two places in the file, moved together.</summary>
        public static List<Use> Read(byte[] dobs)
        {
            var r = new List<Use>();
            var byKey = new Dictionary<string, Use>();
            if (dobs == null || dobs.Length < 8) return r;
            int names = BitConverter.ToInt32(dobs, 4);
            if (names < 0 || 8L + names * 260L + 6 > dobs.Length) return r;
            var nameOf = new Dictionary<int, string>();
            for (int k = 0; k < names; k++)
            {
                int o = 8 + k * 260, z = Array.IndexOf(dobs, (byte)0, o, 256);
                nameOf[BitConverter.ToInt32(dobs, o + 256)] = Encoding.Latin1.GetString(dobs, o, z >= 0 ? z - o : 256);
            }
            int q = 8 + names * 260 + 4;
            int count = BitConverter.ToUInt16(dobs, q);
            q += 2;
            for (int rec = 0; rec < count && q + 14 <= dobs.Length; rec++)
            {
                int id = BitConverter.ToInt32(dobs, q + 4), size = BitConverter.ToInt32(dobs, q + 8);
                int end = q + 12 + size;
                if (size < 2 || end > dobs.Length) break;
                string kind = "", name = nameOf.TryGetValue(id, out var nm) ? nm : "";
                int node = -1;
                var hooks = new List<(int PlaceAt, string Script)>();
                Walk(dobs, q + 12, end, 0, ref kind, ref name, ref node, hooks);
                foreach (var (at, script) in hooks)
                {
                    float x = BitConverter.ToSingle(dobs, at), y = BitConverter.ToSingle(dobs, at + 4), z = BitConverter.ToSingle(dobs, at + 8);
                    if (!float.IsFinite(x) || !float.IsFinite(y) || !float.IsFinite(z)) continue;
                    string k = FormattableString.Invariant($"{x:0} {y:0} {z:0} {script.ToLowerInvariant()}");
                    if (!byKey.TryGetValue(k, out var u))
                    {
                        u = new Use { Index = r.Count, X = x, Y = y, Z = z, Script = script, Kind = kind, Name = name, Node = node };
                        byKey[k] = u;
                        r.Add(u);
                    }
                    u.At.Add(at);
                }
                q = end;
            }
            return r;
        }

        /// <summary>A script hook of an object in DOBS: the object's name and kind, the event (the property's key: 1
        /// used, 3 and 6 entering and leaving a trigger volume, others not known) and the script's path.</summary>
        public sealed class Hook
        {
            public string Name = "", Kind = "", Script = "";
            public int Event;
            public bool HasPlace;
            public Vector3 Place;
        }

        /// <summary>Every script hook of a level's objects, with or without a place: what the level file itself
        /// starts (Read keeps only the use points). Same layout as Read.</summary>
        public static List<Hook> Hooks(byte[] dobs)
        {
            var r = new List<Hook>();
            if (dobs == null || dobs.Length < 8) return r;
            int names = BitConverter.ToInt32(dobs, 4);
            if (names < 0 || 8L + names * 260L + 6 > dobs.Length) return r;
            var nameOf = new Dictionary<int, string>();
            for (int k = 0; k < names; k++)
            {
                int o = 8 + k * 260, z = Array.IndexOf(dobs, (byte)0, o, 256);
                nameOf[BitConverter.ToInt32(dobs, o + 256)] = Encoding.Latin1.GetString(dobs, o, z >= 0 ? z - o : 256);
            }
            int q = 8 + names * 260 + 4;
            int count = BitConverter.ToUInt16(dobs, q);
            q += 2;
            var seen = new HashSet<string>();
            for (int rec = 0; rec < count && q + 14 <= dobs.Length; rec++)
            {
                int id = BitConverter.ToInt32(dobs, q + 4), size = BitConverter.ToInt32(dobs, q + 8);
                int end = q + 12 + size;
                if (size < 2 || end > dobs.Length) break;
                string kind = "", name = nameOf.TryGetValue(id, out var nm) ? nm : "";
                var found = new List<Hook>();
                WalkHooks(dobs, q + 12, end, 0, ref kind, ref name, found);
                foreach (var h in found)
                {
                    h.Name = name;
                    h.Kind = kind;
                    if (seen.Add($"{h.Name}\t{h.Event}\t{h.Script.ToLowerInvariant()}\t{h.Place}")) r.Add(h);
                }
                q = end;
            }
            return r;
        }

        private static bool WalkHooks(byte[] dobs, int p, int end, int depth, ref string kind, ref string name, List<Hook> hooks)
        {
            if (p + 2 > end) return false;
            int props = BitConverter.ToUInt16(dobs, p);
            p += 2;
            int lastPlace = -1;
            for (int i = 0; i < props; i++)
            {
                if (p + 12 > end) return false;
                int ps = BitConverter.ToInt32(dobs, p), key = BitConverter.ToInt32(dobs, p + 4), type = BitConverter.ToInt32(dobs, p + 8);
                if (ps < 8 || p + 4 + ps > end) return false;
                int place = -1, v = p + 12, vend = p + 4 + ps;
                if (type == 5 && ps == 20) place = v;
                else if (type == 0 && ps >= 10 && BitConverter.ToUInt16(dobs, v) == ps - 10)
                {
                    string t = Encoding.Latin1.GetString(dobs, v + 2, ps - 10);
                    var dm = Dob.Match(t);
                    var sm = ScriptPath.Match(t);
                    if (depth == 0 && key == 100 && dm.Success) { kind = dm.Groups[1].Value; if (name == "") name = dm.Groups[2].Value; }
                    else if (key > 0 && key < 100 && sm.Success)
                    {
                        var h = new Hook { Event = key, Script = sm.Value };
                        if (lastPlace >= 0)
                        {
                            h.Place = new Vector3(BitConverter.ToSingle(dobs, lastPlace), BitConverter.ToSingle(dobs, lastPlace + 4), BitConverter.ToSingle(dobs, lastPlace + 8));
                            h.HasPlace = float.IsFinite(h.Place.X) && float.IsFinite(h.Place.Y) && float.IsFinite(h.Place.Z);
                        }
                        hooks.Add(h);
                    }
                }
                else if (depth < 4 && ps >= 10)
                {
                    var inner = new List<Hook>();
                    string k2 = kind, n2 = name;
                    if (WalkHooks(dobs, v, vend, depth + 1, ref k2, ref n2, inner)) hooks.AddRange(inner);
                }
                lastPlace = place;
                p = vend;
            }
            return p == end;
        }

        /// <summary>The properties of one list (a u16 count, then the properties) from p to end. A property whose value
        /// is itself such a list, filling it exactly (the sounds, scripts and other groups of an object), is read too.
        /// Returns whether the list filled p to end.</summary>
        private static bool Walk(byte[] dobs, int p, int end, int depth, ref string kind, ref string name, ref int node, List<(int, string)> hooks)
        {
            if (p + 2 > end) return false;
            int props = BitConverter.ToUInt16(dobs, p);
            p += 2;
            int lastPlace = -1;
            for (int i = 0; i < props; i++)
            {
                if (p + 12 > end) return false;
                int ps = BitConverter.ToInt32(dobs, p), key = BitConverter.ToInt32(dobs, p + 4), type = BitConverter.ToInt32(dobs, p + 8);
                if (ps < 8 || p + 4 + ps > end) return false;
                int place = -1, v = p + 12, vend = p + 4 + ps;
                if (depth == 0 && key == 101 && type == 4 && ps == 12) node = BitConverter.ToInt32(dobs, v);
                else if (type == 5 && ps == 20) place = v;
                else if (type == 0 && ps >= 10 && BitConverter.ToUInt16(dobs, v) == ps - 10)
                {
                    string t = Encoding.Latin1.GetString(dobs, v + 2, ps - 10);
                    var dm = Dob.Match(t);
                    var sm = ScriptPath.Match(t);
                    if (depth == 0 && key == 100 && dm.Success) { kind = dm.Groups[1].Value; if (name == "") name = dm.Groups[2].Value; }
                    else if (key == 1 && lastPlace >= 0 && sm.Success) hooks.Add((lastPlace, sm.Value));
                }
                else if (depth < 4 && ps >= 10)
                {
                    // a list inside: read it into a scratch list first, so a value that only looks like one adds nothing
                    var inner = new List<(int, string)>();
                    string k2 = kind, n2 = name;
                    int nd = node;
                    if (Walk(dobs, v, vend, depth + 1, ref k2, ref n2, ref nd, inner)) hooks.AddRange(inner);
                }
                lastPlace = place;
                p = vend;
            }
            return p == end;
        }

        /// <summary>The box an item of a prop takes in the level (as the game places it), and what its move does to
        /// it (row vectors, p' = p * Delta), or Removed.</summary>
        public sealed class Box
        {
            public string Id = "";
            public Vector3 Min, Max;
            public Matrix4x4 Delta = Matrix4x4.Identity;
            public bool Moved, Removed;
            public float Volume => (Max.X - Min.X) * (Max.Y - Min.Y) * (Max.Z - Min.Z);
        }

        /// <summary>How far outside an item's box a use point still counts as on it (centimetres): a comment's spot is
        /// often just in front of the thing.</summary>
        public const float Margin = 30f;

        /// <summary>The largest item a use point goes with (centimetres, its longest side): anything bigger is part of
        /// the building (a whole wall of shelves, a floor's worth of props), and a use point on it stays put.</summary>
        public const float Largest = 500f;

        /// <summary>The item a use point stands on: the smallest box that holds its place, give or take Margin. Use
        /// points are objects of their own in DOBS, named for what they describe (STORE_ROOM_SHELVES_02) but not tied
        /// to a prop, so this is what links them.</summary>
        public static Box On(Use u, IEnumerable<Box> boxes)
        {
            Box best = null;
            var p = u.Place;
            foreach (var b in boxes)
            {
                var size = b.Max - b.Min;
                if (MathF.Max(size.X, MathF.Max(size.Y, size.Z)) > Largest) continue;
                if (p.X < b.Min.X - Margin || p.Y < b.Min.Y - Margin || p.Z < b.Min.Z - Margin) continue;
                if (p.X > b.Max.X + Margin || p.Y > b.Max.Y + Margin || p.Z > b.Max.Z + Margin) continue;
                if (best == null || b.Volume < best.Volume) best = b;
            }
            return best;
        }

        /// <summary>Where a use point is after the moves: the move of the item it stands on first (picked from every
        /// item's box, so one that stays keeps its use points even beside a moved one), then its own.</summary>
        public static Vector3 Placed(Use u, IDictionary<string, PropMoves.Move> mine, IEnumerable<Box> boxes)
        {
            var p = u.Place;
            bool off = false;
            if (boxes != null && On(u, boxes) is Box b && b.Moved)
            {
                if (b.Removed) off = true;
                else p = Vector3.Transform(p, b.Delta);
            }
            if (mine != null && mine.TryGetValue("U" + u.Index, out var m))
            {
                if (m.Removed) off = true;
                p += m.By;
            }
            return off ? Off : p;
        }

        /// <summary>Writes the moved use points into the archive d (the level's .xbd as it is being rebuilt). The places
        /// come from the game's own DOBS (orig), so applying twice gives the same result. Returns whether any changed.</summary>
        public static bool Apply(byte[] d, int dobsAt, byte[] orig, IDictionary<string, PropMoves.Move> mine, IEnumerable<Box> boxes)
        {
            if (dobsAt < 0 || orig == null) return false;
            bool any = false;
            var list = boxes?.ToList();
            foreach (var u in Read(orig))
            {
                var p = Placed(u, mine, list);
                if (p == u.Place) continue;
                foreach (int at in u.At)
                {
                    if (dobsAt + at + 12 > d.Length) continue;
                    BitConverter.GetBytes(p.X).CopyTo(d, dobsAt + at);
                    BitConverter.GetBytes(p.Y).CopyTo(d, dobsAt + at + 4);
                    BitConverter.GetBytes(p.Z).CopyTo(d, dobsAt + at + 8);
                }
                any = true;
            }
            return any;
        }
    }
}
