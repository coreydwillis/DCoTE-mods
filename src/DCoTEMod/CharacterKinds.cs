// DCoTE-mods - which bodies move alike, so one can lend its animations to another (issue #118).
//
// The game gives every character class an AI model type in Anim_Settings' AI_Model_Mapping (inside
// CoCMainWin32.exe, or the mods folder's Settings\AnimSettings.xml when a mod changes it): 0 humanoid, 1 hybrid,
// 2 Deep One, 3 flying polyp, 4 Father Dagon, 5 Deep One sorcerer, 6 Josiah Bentley (AI_Character_Type's own names).
//
// Every body has the same 70 bone names, so the names can't tell a Deep One's skeleton from a man's. The levels'
// own animations can. Checked on December 16, 2026 with 01_HOUSE, 02_STREETS_ONE_PT1, 04_JAIL_BREAK,
// 05_STREETS_THREE_PT1 and 08_BOAT: humans (type 0) and hybrids (type 1) share pool animations in every level (61 of
// 61 pairs of bodies of the two types share some, up to 66 actions), but the Deep Ones of 08_BOAT (type 2) share
// none with that level's humans (0 of 47 common actions). A Deep One copied into 01_HOUSE with a cultist's
// animations was not drawn in the game. So types 0 and 1 are one kind, and every other type is a kind of its own.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text.RegularExpressions;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class CharacterKinds
    {
        private static readonly string[] TypeNames =
            { "human", "hybrid", "Deep One", "flying polyp", "Father Dagon", "Deep One sorcerer", "Josiah Bentley" };

        /// <summary>Class -> AI model type, from the game's AI_Model_Mapping; null when the exe can't be read.</summary>
        public static Dictionary<int, int> Load(string game)
        {
            try
            {
                string overlay = Path.Combine(Game.ModsDir(game), SettingsXml.OverlayPath("AnimSettings"));
                string xml = File.Exists(overlay)
                    ? SettingsXml.Encoding.GetString(File.ReadAllBytes(overlay))
                    : SettingsXml.ReadFromExe(Path.Combine(game, "Engine", "CoCMainWin32.exe"), "AnimSettings");
                return Parse(xml);
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is ModPackException)
            {
                return null;
            }
        }

        public static Dictionary<int, int> Parse(string xml)
        {
            var m = Regex.Match(xml ?? "", @"<AI_Model_Mapping>(.*?)</AI_Model_Mapping>", RegexOptions.Singleline);
            if (!m.Success) return null;
            string body = Regex.Replace(m.Groups[1].Value, @"<!--.*?-->", "", RegexOptions.Singleline);
            var r = new Dictionary<int, int>();
            foreach (Match e in Regex.Matches(body, @"<ModelID_(\d+)>\s*(\d+)\s*</ModelID_\1>"))
                r[int.Parse(e.Groups[1].Value)] = int.Parse(e.Groups[2].Value);
            return r.Count > 0 ? r : null;
        }

        /// <summary>The class's AI model type, or -1 when the mapping doesn't list it.</summary>
        public static int Type(Dictionary<int, int> map, int cls)
        {
            return map != null && map.TryGetValue(cls, out int t) ? t : -1;
        }

        /// <summary>Humans and hybrids move alike; every other type only like itself.</summary>
        public static int Kind(int type) { return type == 1 ? 0 : type; }

        public static string Name(int type)
        {
            return type >= 0 && type < TypeNames.Length ? TypeNames[type] : type < 0 ? "unlisted" : "type " + type;
        }

        /// <summary>Whether a body of one class can take the animations of a body of another. True when the mapping
        /// can't be read or doesn't list a class, so nothing is refused on a guess.</summary>
        public static bool MoveAlike(Dictionary<int, int> map, int cls, int otherCls)
        {
            int a = Type(map, cls), b = Type(map, otherCls);
            return a < 0 || b < 0 || Kind(a) == Kind(b);
        }

        /// <summary>Why a body can't take a donor's animations, or null when it can.</summary>
        public static string Mismatch(Dictionary<int, int> map, string body, int bodyCls, string donor, int donorCls, string level)
        {
            if (MoveAlike(map, bodyCls, donorCls)) return null;
            string bk = Name(Type(map, bodyCls)), dk = Name(Type(map, donorCls));
            return $"{body} is a {bk} and {donor} in {level} a {dk}: a {dk}'s animations don't fit a {bk}'s skeleton, " +
                   "and the game doesn't draw it. A level needs a body of the same kind to lend it animations";
        }
    }
}
