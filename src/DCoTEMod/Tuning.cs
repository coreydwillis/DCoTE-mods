// DCoTE-mods - difficulty and enemy tuning: named numbers in the extracted scripts that are safe to change.
//   dcotemod tune [list] [--json] | set <id> <value> [<id> <value>...] | reset <id>...|--all | presets | preset <name>
// The values live in two shared scripts (docs/difficulty.md):
//   scripts/general/generalprelevelsetup.hfs  the player's damage multiplier for each difficulty
//   scripts/general/aisetup.hfs               enemy base stats, how much each difficulty changes them, AI senses
// Edits go into the work folder's source like any hand edit, so build, install and pack export treat them the same.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using RegexGroup = System.Text.RegularExpressions.Group;

namespace DCoTEMods
{
    internal static class Tuning
    {
        private const string PreLevel = "scripts/general/generalprelevelsetup.hfs";
        private const string AiSetup = "scripts/general/aisetup.hfs";
        private static readonly Encoding Latin = Encoding.GetEncoding(1252);

        /// <summary>A number in a script: where it is, what it means and whether it is a whole number.</summary>
        internal sealed class Tunable
        {
            public string Id, Group, Label, Description, File;
            /// <summary>How the difficulty changes it, or null where that does not apply (the player's damage, AI senses).</summary>
            public string Difficulty;
            public bool Integer;
            public double Min, Max;
            /// <summary>Finds the number's text in the script, or returns null.</summary>
            public Func<string, RegexGroup> Locate;
        }

        private static readonly (string Key, string Name)[] Classes =
        {
            ("S1Hybrid", "Stage 1 Hybrid"), ("S2Hybrid", "Stage 2 Hybrid"), ("S3Hybrid", "Stage 3 Hybrid"),
            ("DeepOneFemale", "Deep One (Female)"), ("DeepOneMale", "Deep One (Male)"), ("DeepOneAlpha", "Deep One (Alpha)"),
            ("Sorcerer", "Sorcerer"),
        };

        private static readonly (string Key, string Name, string Description, double Min, double Max)[] Stats =
        {
            ("Health", "Health", "Hit points.", 1, 10000),
            ("DodgeTime", "Dodge Time", "Seconds between dodges. Lower dodges more often.", 0.05, 30),
            ("Accuracy", "Accuracy", "Base aim, 0 to 1.", 0, 1),
            ("AccuracyRate", "Accuracy Gain", "How fast aim improves while firing.", 0, 10),
            ("AccuracyLossRate", "Accuracy Loss", "How fast aim falls off. Lower keeps them accurate.", 0.01, 10),
            ("Courage", "Courage", "How readily it holds its ground instead of taking cover, 0 to 1.", 0, 1),
        };

        // fighters whose stats are written in their own setup script, not read from aisetup.hfs: the difficulty steps
        // leave them alone (docs/difficulty.md)
        private static readonly (string File, string Key, string Name)[] FixedClasses =
        {
            ("scripts/general/defaultstatussettings/fbiagents.hfs", "fbiagents", "FBI Agents (Allies)"),
            ("scripts/08_boat/sailors/defaultsailorsetup.hfs", "sailors", "Urania Sailors (Allies)"),
            ("scripts/01_house/stage1hybrids.hfs", "raid1915", "1915 Raid: Cultists and Police"),
        };

        private static readonly string[] FixedStats = { "Health", "Accuracy", "Courage", "DodgeTime" };

        // the steps that each difficulty adds to the base stats, in the order the Mythos block applies them
        private static readonly (string Key, string Name, string Description)[] Steps =
        {
            ("health", "Health Step", "Added to every enemy's health on Hard, twice on Mythos, taken away on Easy."),
            ("dodge", "Dodge Time Step", "Taken from the dodge time on Hard (twice on Mythos), added on Easy."),
            ("accuracy", "Accuracy Step", "Added to the base aim on Hard (twice on Mythos), taken away on Easy."),
            ("accuracyrate", "Accuracy Gain Step", "Added to the accuracy gain on Hard, twice on Mythos."),
            ("accuracyloss", "Accuracy Loss Step", "Taken from the accuracy loss on Hard, twice on Mythos."),
        };

        private static readonly (string Global, string Label, string Description, bool Integer, double Min, double Max)[] Senses =
        {
            ("GS_nMaxNumCharactersActiveAtOnce", "Characters Checked for Calls", "How many active characters the game goes through to find one that calls out. Raise it for large groups. It doesn't limit how many are active.", true, 1, 32),
            ("GS_fCharacterVisionRange", "Vision Range", "How far characters see, in centimetres.", false, 0, 50000),
            ("GS_fCharacterViewConeDot", "View Cone", "Width of the view cone as a dot product: lower is wider (0.5 is about 120 degrees).", false, -1, 1),
            ("GS_fCharacterSoundSensitivity", "Hearing", "How readily characters hear noise.", false, 0, 10),
            ("GS_fCharacterVoiceRange", "Call Range", "How far characters' calls carry, in centimetres.", false, 0, 50000),
            ("GS_fCharacterLosingTrackTime", "Losing Track Time", "Seconds before a character loses track of the player.", false, 0, 300),
            ("GS_fCharacterInvestigateTime", "Investigate Time", "Seconds a character searches after a disturbance.", false, 0, 300),
            ("GS_fMaxTimeGivenToLeaveView", "Time to Leave View", "Seconds the player can be glimpsed before a character reacts.", false, 0, 30),
            ("GS_fMaxTimeTakenToForgetSeenSomething", "Forget Sightings After", "Seconds before a character forgets what it saw.", false, 0, 300),
            ("GS_fMaxTimeTakenToForgetHeardSomething", "Forget Noises After", "Seconds before a character forgets what it heard.", false, 0, 300),
            ("GS_fTimeTillPlayerForgottenAbout", "Forget the Player After", "Seconds before the player is forgotten about entirely.", false, 0, 3600),
            ("GS_fRangeToCallToFriendlies", "Call to Friends Range", "How far a character calls others for help, in centimetres.", false, 0, 50000),
            ("GS_fRangeToSendAlertCalls", "Alert Range", "How far an alert spreads, in centimetres.", false, 0, 50000),
            ("GS_fCharacterCourageVariance", "Courage Variance", "Random spread added to each character's courage.", false, 0, 1),
            ("GS_fPercentageHealthWounded", "Wounded Below (%)", "Health percentage below which a character counts as wounded.", false, 0, 100),
        };

        private static readonly string[] Difficulties = { "Easy", "Normal", "Hard", "Mythos" };

        public static readonly List<Tunable> All = Build();

        private static List<Tunable> Build()
        {
            var list = new List<Tunable>();
            foreach (string d in Difficulties)
                list.Add(new Tunable
                {
                    Id = "player.damage." + d.ToLowerInvariant(), Group = "Player", Label = $"Damage Taken ({d})",
                    Description = $"Multiplies all damage the player takes on {d}. The game uses 0.3, 0.5, 0.7 and 1 from Easy to Mythos.",
                    File = PreLevel, Min = 0, Max = 10,
                    Locate = s => After(s, $"DIFFICULTY {d.ToUpperInvariant()} ", @"D_SetPlayerHealthLossMultiplier\((-?[0-9.]+)F?\)"),
                });
            for (int i = 0; i < Steps.Length; i++)
            {
                int index = i;
                list.Add(new Tunable
                {
                    Id = "difficulty." + Steps[i].Key, Group = "Difficulty Steps", Label = Steps[i].Name, Description = Steps[i].Description,
                    File = AiSetup, Min = 0, Max = Steps[i].Key == "health" ? 10000 : 10,
                    Locate = s => StepLiteral(s, index),
                });
            }
            foreach (var st in Stats)
                foreach (var c in Classes)
                {
                    string global = $"GS_f{st.Key}_{c.Key}";
                    list.Add(new Tunable
                    {
                        Id = $"enemy.{c.Key.ToLowerInvariant()}.{st.Key.ToLowerInvariant()}", Group = c.Name,
                        Label = st.Name, Description = st.Description, Difficulty = "The value on Normal. The difficulty steps change it on Easy, Hard and Mythos.",
                        File = AiSetup, Min = st.Min, Max = st.Max,
                        Locate = s => ViaVariable(s, global),
                    });
                }
            foreach (var c in FixedClasses)
                foreach (string status in FixedStats)
                {
                    var st = Stats.First(x => x.Key == status);
                    list.Add(new Tunable
                    {
                        Id = $"fixed.{c.Key}.{status.ToLowerInvariant()}", Group = c.Name, Label = st.Name,
                        Description = st.Description, Difficulty = "The same on every difficulty: the difficulty steps leave these fighters alone.",
                        File = c.File, Min = st.Min, Max = st.Max,
                        Locate = s => FirstStatus(s, status),
                    });
                }
            foreach (var g in Senses)
                list.Add(new Tunable
                {
                    Id = "ai." + Regex.Replace(g.Global, "^GS_[nfb](Character)?", "").ToLowerInvariant(), Group = "AI Senses", Label = g.Label,
                    Description = g.Description, File = AiSetup, Integer = g.Integer, Min = g.Min, Max = g.Max,
                    Locate = s => Literal(s, g.Global),
                });
            return list;
        }

        // ---- locating numbers in the decompiled source ----------------------------------------------------------

        private static RegexGroup After(string s, string anchor, string pattern)
        {
            int a = s.IndexOf(anchor, StringComparison.Ordinal);
            if (a < 0) return null;
            var m = new Regex(pattern).Match(s, a);
            return m.Success ? m.Groups[1] : null;
        }

        /// <summary>D_SetGlobalFloat("NAME", 12F);</summary>
        private static RegexGroup Literal(string s, string global)
        {
            var m = Regex.Match(s, @"D_SetGlobal(?:Float|Int)\(""" + Regex.Escape(global) + @""", (-?[0-9.]+)F?\);");
            return m.Success ? m.Groups[1] : null;
        }

        /// <summary>SetStatus(Me, "Health", 100F); the first one in the script.</summary>
        private static RegexGroup FirstStatus(string s, string status)
        {
            var m = Regex.Match(s, @"SetStatus\(Me, """ + Regex.Escape(status) + @""", (-?[0-9.]+)F?\);");
            return m.Success ? m.Groups[1] : null;
        }

        /// <summary>D_SetGlobalFloat("NAME", fVar12); with fVar12 = 70F; earlier: the first literal assignment.</summary>
        private static RegexGroup ViaVariable(string s, string global)
        {
            var m = Regex.Match(s, @"D_SetGlobalFloat\(""" + Regex.Escape(global) + @""", (fVar\d+)\);");
            if (!m.Success) return null;
            var lit = new Regex(@"^\s*" + m.Groups[1].Value + @" = (-?[0-9.]+)F;", RegexOptions.Multiline).Match(s);
            return lit.Success && lit.Index < m.Index ? lit.Groups[1] : null;
        }

        /// <summary>The Mythos block reads "fVarA = 2F * fVarS;" (or "-(2F * fVarS)") once for each step S, in order.</summary>
        private static RegexGroup StepLiteral(string s, int index)
        {
            var block = Regex.Match(s, @"if \(nVar\d+ == 4\)\s*\{(?<body>[^}]*)");
            if (!block.Success) return null;
            var refs = Regex.Matches(block.Groups["body"].Value, @"2F \* (fVar\d+)");
            if (index >= refs.Count) return null;
            var lit = new Regex(@"^\s*" + refs[index].Groups[1].Value + @" = (-?[0-9.]+)F;", RegexOptions.Multiline).Match(s);
            return lit.Success ? lit.Groups[1] : null;
        }

        private static string Format(Tunable t, double v) =>
            t.Integer ? ((long)Math.Round(v)).ToString(CultureInfo.InvariantCulture)
                      : v.ToString("0.######", CultureInfo.InvariantCulture);

        // ---- state -------------------------------------------------------------------------------------------------

        private sealed class Sources
        {
            public readonly Workspace W;
            public readonly Dictionary<string, string> Current = new Dictionary<string, string>();
            public readonly Dictionary<string, string> Original = new Dictionary<string, string>();
            public readonly HashSet<string> Dirty = new HashSet<string>();

            public Sources(Options opts, bool originals)
            {
                W = Workspace.From(opts);
                foreach (string f in All.Select(t => t.File).Distinct())
                {
                    string path = PathOf(f);
                    if (!File.Exists(path))
                        throw new ToolException($"{path} is missing. Run 'dcotemod extract' first.");
                    Current[f] = File.ReadAllText(path, Latin);
                }
                if (!originals) return;
                try
                {
                    var lib = new Packs.ModLibrary(Game.Locate(opts));
                    var builder = new ScriptBuilder(Game.Locate(opts), lib.CacheDir, _ => { });
                    foreach (string f in Current.Keys)
                        if (builder.Sources(f).TryGetValue("", out string o))
                            Original[f] = o;
                }
                catch (ToolException)
                {
                    // no game folder: the original values are unknown, which only hides them
                }
            }

            public string PathOf(string file) => Path.Combine(W.Src, file.Replace('/', Path.DirectorySeparatorChar));

            public double? Value(Tunable t, bool original = false)
            {
                var src = original ? Original : Current;
                if (!src.TryGetValue(t.File, out string s)) return null;
                var g = t.Locate(s);
                return g != null && double.TryParse(g.Value, NumberStyles.Float, CultureInfo.InvariantCulture, out double v) ? v : null;
            }

            public void Set(Tunable t, double v)
            {
                if (v < t.Min || v > t.Max)
                    throw new ToolException($"{t.Id} must be between {Format(t, t.Min)} and {Format(t, t.Max)}");
                string s = Current[t.File];
                var g = t.Locate(s) ?? throw new ToolException($"{t.Id}: the number was not found in {t.File}. Was the script edited by hand?");
                string text = Format(t, v);
                if (g.Value == text) return;
                Current[t.File] = s.Substring(0, g.Index) + text + s.Substring(g.Index + g.Length);
                Dirty.Add(t.File);
            }

            public void Save()
            {
                foreach (string f in Dirty)
                    File.WriteAllText(PathOf(f), Current[f], Latin);
            }
        }

        private static Tunable Find(string id) =>
            All.FirstOrDefault(t => string.Equals(t.Id, id, StringComparison.OrdinalIgnoreCase))
            ?? throw new ToolException($"no tunable '{id}'. Run 'dcotemod tune list'.");

        // ---- presets -----------------------------------------------------------------------------------------------

        internal sealed class Preset
        {
            public string Id, Name, Description;
            public Func<Tunable, double, double?> Apply; // (tunable, original value) -> new value, or null to keep it
        }

        private static double Scale(Tunable t, double v, double k) => Math.Clamp(v * k, t.Min, t.Max);

        // the hybrids, Deep Ones and sorcerers; not the allies, nor the 1915 raid's file, which sets the police too
        private static bool Enemy(Tunable t) => t.Id.StartsWith("enemy.");

        public static readonly Preset[] Presets =
        {
            new Preset
            {
                Id = "default", Name = "Default", Description = "The game's own values.",
                Apply = (t, v) => v,
            },
            new Preset
            {
                Id = "story", Name = "Story", Description = "Half the damage, enemies with 25% less health that aim worse.",
                Apply = (t, v) => t.Id.StartsWith("player.damage.") ? Scale(t, v, 0.5)
                    : Enemy(t) && t.Id.EndsWith(".health") ? Scale(t, v, 0.75)
                    : Enemy(t) && t.Id.EndsWith(".accuracy") ? Scale(t, v, 0.8) : null,
            },
            new Preset
            {
                Id = "mythos-plus", Name = "Mythos+", Description = "Twice the damage on Mythos, and twice the difficulty steps.",
                Apply = (t, v) => t.Id == "player.damage.mythos" ? Scale(t, v, 2) : t.Group == "Difficulty Steps" ? Scale(t, v, 2) : null,
            },
            new Preset
            {
                Id = "glass-cannon", Name = "Glass Cannon", Description = "Everyone dies fast: three times the damage, half the enemy health.",
                Apply = (t, v) => t.Id.StartsWith("player.damage.") ? Scale(t, v, 3) : Enemy(t) && t.Id.EndsWith(".health") ? Scale(t, v, 0.5) : null,
            },
            new Preset
            {
                Id = "sharp-senses", Name = "Sharp Senses", Description = "Enemies see and hear further, search longer and alert more of their friends.",
                Apply = (t, v) => t.Id switch
                {
                    "ai.visionrange" or "ai.soundsensitivity" or "ai.rangetosendalertcalls" or "ai.rangetocalltofriendlies" => Scale(t, v, 1.5),
                    "ai.losingtracktime" or "ai.investigatetime" => Scale(t, v, 2),
                    "ai.maxtimegiventoleaveview" => Scale(t, v, 0.5),
                    _ => null,
                },
            },
        };

        // ---- commands ----------------------------------------------------------------------------------------------

        public static int Run(Options opts)
        {
            string sub = opts.Positional.Count > 0 ? opts.Positional[0] : "list";
            switch (sub)
            {
                case "list": return List(opts);
                case "set": return Set(opts);
                case "reset": return Reset(opts);
                case "presets": return ListPresets(opts);
                case "preset": return ApplyPreset(opts);
                default: throw new ToolException("unknown 'tune' command: " + sub);
            }
        }

        private static int List(Options opts)
        {
            var src = new Sources(opts, originals: true);
            if (opts.Flag("json"))
            {
                var arr = new JsonArray();
                foreach (var t in All)
                    arr.Add(new JsonObject
                    {
                        ["id"] = t.Id, ["group"] = t.Group, ["label"] = t.Label, ["description"] = t.Description,
                        ["integer"] = t.Integer, ["min"] = t.Min, ["max"] = t.Max, ["difficulty"] = t.Difficulty,
                        ["value"] = src.Value(t) is double v ? JsonValue.Create(v) : null,
                        ["original"] = src.Value(t, true) is double o ? JsonValue.Create(o) : null,
                    });
                var presets = new JsonArray();
                foreach (var p in Presets)
                    presets.Add(new JsonObject { ["id"] = p.Id, ["name"] = p.Name, ["description"] = p.Description });
                Console.WriteLine(new JsonObject { ["tunables"] = arr, ["presets"] = presets }.ToJsonString());
                return 0;
            }
            foreach (var g in All.GroupBy(t => t.Group))
            {
                Console.WriteLine(g.Key);
                foreach (var t in g)
                {
                    double? v = src.Value(t), o = src.Value(t, true);
                    string value = v is double x ? Format(t, x) : "(not found)";
                    string changed = v != null && o != null && v != o ? $"   (game: {Format(t, o.Value)})" : "";
                    Console.WriteLine($"  {t.Id,-38} {value,10}{changed}");
                }
            }
            return 0;
        }

        private static int Set(Options opts)
        {
            if (opts.Positional.Count < 3 || opts.Positional.Count % 2 != 1)
                throw new ToolException("usage: dcotemod tune set <id> <value> [<id> <value>...]");
            var src = new Sources(opts, originals: false);
            for (int i = 1; i + 1 < opts.Positional.Count; i += 2)
            {
                var t = Find(opts.Positional[i]);
                if (!double.TryParse(opts.Positional[i + 1], NumberStyles.Float, CultureInfo.InvariantCulture, out double v))
                    throw new ToolException($"{t.Id}: '{opts.Positional[i + 1]}' is not a number");
                src.Set(t, v);
                Console.WriteLine($"{t.Id} = {Format(t, v)}");
            }
            src.Save();
            Done(src);
            return 0;
        }

        private static int Reset(Options opts)
        {
            var src = new Sources(opts, originals: true);
            if (src.Original.Count == 0)
                throw new ToolException("the game folder is needed to read the original values (pass --game)");
            var which = opts.Flag("all") ? All : opts.Positional.Skip(1).Select(Find).ToList();
            if (which.Count == 0)
                throw new ToolException("usage: dcotemod tune reset <id>... | --all");
            foreach (var t in which)
                if (src.Value(t, true) is double o)
                    src.Set(t, o);
            src.Save();
            Console.WriteLine($"Reset {which.Count} value(s).");
            Done(src);
            return 0;
        }

        private static int ListPresets(Options opts)
        {
            foreach (var p in Presets)
                Console.WriteLine($"  {p.Id,-14} {p.Name}: {p.Description}");
            return 0;
        }

        private static int ApplyPreset(Options opts)
        {
            string id = opts.Arg(1, "preset name");
            var p = Presets.FirstOrDefault(x => string.Equals(x.Id, id, StringComparison.OrdinalIgnoreCase))
                    ?? throw new ToolException($"no preset '{id}'. Run 'dcotemod tune presets'.");
            var src = new Sources(opts, originals: true);
            if (src.Original.Count == 0)
                throw new ToolException("the game folder is needed to read the original values (pass --game)");
            int changed = 0;
            foreach (var t in All)
            {
                if (src.Value(t, true) is not double o) continue;
                // presets start from the game's values, so applying one replaces the last
                double v = p.Apply(t, o) ?? o;
                if (src.Value(t) != v) changed++;
                src.Set(t, v);
            }
            src.Save();
            Console.WriteLine($"Applied {p.Name}: {changed} value(s) changed.");
            Done(src);
            return 0;
        }

        private static void Done(Sources src)
        {
            if (src.Dirty.Count > 0)
                Console.WriteLine("Run 'dcotemod build' and 'dcotemod install' to play it, or 'dcotemod pack export' to share it.");
        }
    }
}
