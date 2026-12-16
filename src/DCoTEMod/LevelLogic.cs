// DCoTE-mods - how a level's scripts fit together, and what of it reaches every player in multiplayer:
//   dcotemod level logic <LEVEL> [--json] [--work W] [--scripts DIR] [--dobs FILE]
//
// Reads the project's scripts of the level (work\src\scripts\<level> and work\src\gamescripts\<level>, as the Studio's
// Levels screen finds them, or every .hfs under --scripts DIR) and the script hooks of the level file's objects (the
// game's Resources\Xbox\<LEVEL>.xbd, or a raw DOBS chunk from --dobs FILE). It lists:
//   - what starts each script: an object of the level (used, walked into, walked out of), another script (RunScript,
//     RunGameScript, D_RunGameScript, D_SetScriptTimer), an event (SetEventResponse) or a character (AddCharacter);
//   - who runs it in multiplayer: every player's game, or only the game of the player who set it off. Each game runs
//     the level's scripts on its own, so a script a use point or a trigger volume starts runs only where that player
//     is, and so does every script it starts;
//   - the globals the scripts set and read, and where;
//   - what the scripts do that matters to other players (doors, pickups, characters, deaths, cutscenes, triggers,
//     events, level changes, saves, the player), each marked shared or not as the DCoTE Launcher's shared world has it
//     (protocol 7: deaths by Kill, doors that open, close or lock, and pickups someone takes);
//   - the level changes, and the gaps: things only one player's game does, which the others never see.
// The text is a report to read; --json is what the Studio reads. Nothing from the scripts is copied but names, the
// file and line, and the call as written.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace DCoTEMods
{
    internal static class LevelLogic
    {
        /// <summary>What a function does, and whether the DCoTE Launcher shares it between players: "shared" (every
        /// player sees it), "partly" (some of it is) or "own" (only the game that runs it).</summary>
        internal static readonly Dictionary<string, (string Category, string Sync)> Effects = Build();

        private static Dictionary<string, (string, string)> Build()
        {
            var d = new Dictionary<string, (string, string)>(StringComparer.Ordinal);
            void Add(string category, string sync, params string[] names) { foreach (var n in names) d[n] = (category, sync); }
            Add("door", "shared", "D_SetDoorOpen", "D_ForceDoorOpen", "D_SetDoorOpenPlayer", "D_SetDoorLocked", "D_BreakDoorOpen");
            Add("door", "own", "D_SetDoorAutoClose", "D_SetDoorBoltLock", "D_SetDoorBoltEnable", "D_SetDoorBreakStage",
                "D_SetDoorNextBreakStage", "D_RattleBreakableDoor", "D_SetDoorIotOpen", "D_SetDoorIotPassive", "D_SetDoorPhysicsEnabled",
                "D_SetDoorOpeningSpeed", "D_SetDoorDegreesToOpen", "D_SetDoorReachTargetsEnabled");
            Add("pickup", "partly", "D_DobPickUpShow", "D_DobPickUpEnable", "D_EnableBonusPickup");
            Add("inventory", "own", "D_AddToInventory", "D_RemoveAllOfItem", "D_AddPlayerWeaponItem", "D_RemovePlayerWeaponEx", "D_AddItemToBonusDob");
            Add("character", "own", "AddCharacter", "CreateModel", "ActivateCharacter", "DeactivateCharacter", "DeleteCharacter",
                "CullCharacter", "CullAllCharacters", "TeleportToPosition", "TeleportToPositionEx", "AddWeapon", "LockCharacter");
            Add("death", "shared", "Kill");
            Add("death", "own", "D_PlayerKill");
            Add("player", "own", "D_PlayerTeleport", "D_PlayerTeleportXb", "D_PlayerLockMove", "D_PlayerLockMoveAndRotate", "D_PlayerLockToNode",
                "D_PlayerUnlock", "D_PlayerHealthSet", "D_SetPlayerHealthLossMultiplier", "D_SetInputMode");
            Add("cutscene", "own", "D_PlayDobCutScene", "D_SetNextCutScene", "D_SkipDobCutScene", "D_StopDobCutScene", "D_CullCutScene", "D_SetSkipCutScene");
            Add("trigger", "own", "D_EnablePlanarTrigger", "D_EnableVisibilityTrigger", "D_EnableCylinderTrigger", "D_EnableShootTrigger",
                "D_EnableTriggers", "D_SmInsanityEmitterEnableTrigger");
            Add("event", "own", "D_GenerateEvent", "SendEvent", "D_AddEvent", "D_RemoveEvent", "D_AddResumeEvent", "D_RemoveResumeEvent",
                "D_GenerateAiEvent", "D_GenerateAiEventInRange", "RemoveEventResponse", "RemoveEventResponseEx");
            Add("level", "own", "D_LoadLevel", "D_LoadSubLevel", "D_SetLevelName");
            Add("save", "own", "D_AutoSave", "D_SaveMenu");
            Add("journal", "own", "D_JournalAddEntry");
            Add("scenery", "own", "D_SceneryMorphEnable", "D_SceneryMorphSetStartTime", "D_SceneryMorphResetTime", "D_SceneryMorphSetEndTime",
                "D_AnimatedPhysicsPlay", "D_AnimatedPhysicsEnableScript", "D_AnimatedPhysicsEnableCollision", "D_EnablePhysics", "D_LockRigidBody",
                "D_SetStaticPhysicsCollidable", "D_SetStaticPhysicsVisible");
            return d;
        }

        internal static readonly Dictionary<string, string> CategoryNames = new Dictionary<string, string>
        {
            ["door"] = "Doors", ["pickup"] = "Pickups", ["inventory"] = "Inventory", ["character"] = "Characters", ["death"] = "Deaths",
            ["player"] = "The player", ["cutscene"] = "Cutscenes", ["trigger"] = "Triggers", ["event"] = "Events",
            ["level"] = "Level changes", ["save"] = "Saves", ["journal"] = "Journal", ["scenery"] = "Scenery and physics",
        };

        /// <summary>What the property key of a script hook means: when the level runs the script.</summary>
        internal static string EventName(int e) => e switch
        {
            1 => "used",
            3 => "walked into",
            6 => "walked out of",
            _ => "event " + e,
        };

        // functions that start a script, and how; the script is any argument that is (or holds) a path ending in .hfs
        private static readonly Dictionary<string, string> Starters = new Dictionary<string, string>(StringComparer.Ordinal)
        {
            ["RunScript"] = "run", ["RunScriptEx"] = "run", ["RunGameScript"] = "run", ["RunGameScriptEx"] = "run", ["D_RunGameScript"] = "run",
            ["D_SetScriptTimer"] = "timer", ["SetEventResponse"] = "event", ["SetEventResponseEx"] = "event", ["AddCharacter"] = "character",
        };

        private static readonly Regex GlobalCall = new Regex(
            @"^D_(Set|Get|Create|Delete|Populate|Randomize|ResetIndex|GetNextItem|GetIndex|SetAll)Global(Int|Float|Point|String)(Array(?:Entry|Entries|Exists)?|ArrayEntries)?(Persistent)?$",
            RegexOptions.Compiled);
        private static readonly Regex StringAssign = new Regex(@"^\s*(\w+)\s*=\s*""([^""]*)""\s*;", RegexOptions.Compiled);
        private static readonly Regex Literal = new Regex(@"^""([^""]*)""$", RegexOptions.Compiled);

        public sealed class Ref { public string Script = ""; public int Line; }

        public sealed class Start
        {
            public string How = "";     // object, run, timer, event, character
            public string By = "";      // the script that starts it, or the object's name
            public int Line;            // in By, for a script
            public string Detail = "";  // the function, or the object's kind and event
            public int Event;           // object: the hook's event
        }

        public sealed class ScriptInfo
        {
            public string Key = "", Path = "";
            public readonly List<Start> Starts = new List<Start>();
            public string Runs = "";    // "all", "player", "unknown"
            public string Why = "";
        }

        public sealed class GlobalInfo
        {
            public string Name = "", Type = "";
            public bool Persistent, Array;
            public readonly List<Ref> Sets = new List<Ref>(), Reads = new List<Ref>();
        }

        public sealed class Effect
        {
            public string Category = "", Sync = "", Function = "", Script = "", Text = "", Target = "", Runs = "";
            public int Line;
        }

        public sealed class Report
        {
            public string Level = "";
            public readonly Dictionary<string, ScriptInfo> Scripts = new Dictionary<string, ScriptInfo>();
            public readonly List<UsePoints.Hook> Hooks = new List<UsePoints.Hook>();
            public readonly Dictionary<string, GlobalInfo> Globals = new Dictionary<string, GlobalInfo>(StringComparer.OrdinalIgnoreCase);
            public readonly List<Effect> Effects = new List<Effect>();
            public readonly List<string> Notes = new List<string>();
        }

        public static int Run(Options opts)
        {
            string level = opts.Arg(1, "level").ToUpperInvariant();
            var files = new List<(string Key, string Path, string[] Lines)>();
            string scriptsDir = opts.Get("scripts");
            if (scriptsDir != null)
            {
                if (!Directory.Exists(scriptsDir)) throw new ToolException($"no folder '{scriptsDir}'");
                foreach (string f in Directory.EnumerateFiles(scriptsDir, "*.hfs", SearchOption.AllDirectories))
                    files.Add((KeyOf(Path.GetRelativePath(scriptsDir, f)), Rel(scriptsDir, f), File.ReadAllLines(f, Encoding.Latin1)));
            }
            else
            {
                var w = Workspace.From(opts);
                foreach (string dir in Folders(w.Root, level))
                    foreach (string f in Directory.EnumerateFiles(dir, "*.hfs", SearchOption.AllDirectories))
                        files.Add((KeyOf(Path.GetRelativePath(w.Src, f)), Rel(w.Root, f), File.ReadAllLines(f, Encoding.Latin1)));
            }
            files.Sort((a, b) => string.CompareOrdinal(a.Path, b.Path));
            byte[] dobs = null;
            string note = null;
            if (opts.Get("dobs") is string df)
            {
                if (!File.Exists(df)) throw new ToolException($"no file '{df}'");
                dobs = File.ReadAllBytes(df);
            }
            else if (scriptsDir == null)
            {
                try
                {
                    string file = Path.Combine(Game.Locate(opts), "Resources", "Xbox", level + ".xbd");
                    if (File.Exists(file)) dobs = DynamicObjects.Chunk(File.ReadAllBytes(file), "DOBS");
                    else note = $"The game has no level {level}, so what its objects start is left out.";
                }
                catch (ToolException) { note = "The game folder was not found, so what the level's objects start is left out."; }
            }
            var report = Analyse(level, files, dobs);
            if (note != null) report.Notes.Add(note);
            if (files.Count == 0) report.Notes.Add($"No scripts of {level} were found in the project.");
            Console.Write(opts.Flag("json") ? Json(report) : Text(report));
            return 0;
        }

        private static string Rel(string root, string f) => Path.GetRelativePath(root, f).Replace('\\', '/');

        /// <summary>The key scripts use for each other: the path under scripts or gamescripts, lower case, with /.
        /// "scripts\01_house\a.hfs", "01_HOUSE/A.hfs" and "src/gamescripts/01_house/a.hfs" are all "01_house/a.hfs".</summary>
        internal static string KeyOf(string path)
        {
            string p = path.Replace('\\', '/').Trim().TrimStart('/').ToLowerInvariant();
            foreach (string top in new[] { "src/scripts/", "src/gamescripts/", "scripts/", "gamescripts/" })
                if (p.StartsWith(top, StringComparison.Ordinal)) return p.Substring(top.Length);
            return p;
        }

        /// <summary>The level's script folders, as the Studio's Levels screen finds them (ScriptMarkers.folders_for):
        /// its own name, the name without _PT1, or a folder with its number.</summary>
        internal static List<string> Folders(string work, string level)
        {
            string name = level.ToLowerInvariant();
            string b = Regex.Replace(name, @"_pt\d+$", "");
            var r = new List<string>();
            foreach (string top in new[] { Path.Combine("src", "gamescripts"), Path.Combine("src", "scripts") })
            {
                string dir = Path.Combine(work, top);
                if (!Directory.Exists(dir)) continue;
                var dirs = Directory.GetDirectories(dir).Select(Path.GetFileName).OrderBy(x => x, StringComparer.Ordinal).ToList();
                string found = dirs.LastOrDefault(d => d.ToLowerInvariant() == name || d.ToLowerInvariant() == b);
                if (found == null && name.Length >= 3 && int.TryParse(name.Substring(0, 2), out _))
                    found = dirs.LastOrDefault(d => d.Length >= 3 && d.Substring(0, 3).ToLowerInvariant() == name.Substring(0, 3));
                if (found != null) r.Add(Path.Combine(dir, found));
            }
            return r;
        }

        public static Report Analyse(string level, List<(string Key, string Path, string[] Lines)> files, byte[] dobs)
        {
            var report = new Report { Level = level };
            foreach (var f in files)
                if (!report.Scripts.ContainsKey(f.Key)) report.Scripts[f.Key] = new ScriptInfo { Key = f.Key, Path = f.Path };
            if (dobs != null)
                foreach (var h in UsePoints.Hooks(dobs))
                {
                    report.Hooks.Add(h);
                    Info(report, KeyOf(h.Script), h.Script).Starts.Add(new Start
                    {
                        How = "object", By = h.Name, Event = h.Event,
                        Detail = (h.Kind != "" ? h.Kind.ToLowerInvariant() + ", " : "") + EventName(h.Event),
                    });
                }
            foreach (var f in files)
                Scan(report, f.Key, f.Path, f.Lines);
            Reach(report);
            foreach (var e in report.Effects)
                e.Runs = report.Scripts.TryGetValue(KeyOf(e.Script), out var si) ? si.Runs : "unknown";
            return report;
        }

        private static ScriptInfo Info(Report r, string key, string path)
        {
            if (!r.Scripts.TryGetValue(key, out var s))
                r.Scripts[key] = s = new ScriptInfo { Key = key, Path = path.Replace('\\', '/') };
            return s;
        }

        private static void Scan(Report report, string key, string path, string[] lines)
        {
            var strings = new Dictionary<string, string>(StringComparer.Ordinal);   // String variables and the text last put in them
            for (int i = 0; i < lines.Length; i++)
            {
                string l = ScriptSignatures.StripComment(lines[i]);
                var sa = StringAssign.Match(l);
                if (sa.Success) strings[sa.Groups[1].Value] = sa.Groups[2].Value;
                foreach (var (name, args) in ScriptSignatures.Calls(l))
                {
                    var vals = args.Select(a => Value(a, strings)).ToList();
                    int line = i + 1;
                    if (Starters.TryGetValue(name, out string how))
                        foreach (string v in vals)
                            if (v != null && v.EndsWith(".hfs", StringComparison.OrdinalIgnoreCase))
                                Info(report, KeyOf(v), v).Starts.Add(new Start { How = how, By = path, Line = line, Detail = name });
                    var g = GlobalCall.Match(name);
                    if (g.Success)
                    {
                        string gname = vals.Count > 0 ? (vals[0] ?? "<" + args[0] + ">") : "";
                        if (gname != "")
                        {
                            if (!report.Globals.TryGetValue(gname, out var gi))
                                report.Globals[gname] = gi = new GlobalInfo { Name = gname, Type = g.Groups[2].Value };
                            gi.Persistent |= g.Groups[4].Success;
                            gi.Array |= g.Groups[3].Success;
                            string verb = g.Groups[1].Value;
                            (verb == "Get" || verb == "GetNextItem" || verb == "GetIndex" ? gi.Reads : gi.Sets).Add(new Ref { Script = path, Line = line });
                        }
                    }
                    if (Effects.TryGetValue(name, out var eff))
                        report.Effects.Add(new Effect
                        {
                            Category = eff.Category, Sync = eff.Sync, Function = name, Script = path, Line = line,
                            Text = Call(name, args), Target = vals.FirstOrDefault(v => v != null) ?? "",
                        });
                }
            }
        }

        private static string Call(string name, List<string> args)
        {
            string t = name + "(" + string.Join(", ", args) + ")";
            return t.Length > 160 ? t.Substring(0, 157) + "..." : t;
        }

        /// <summary>The text an argument holds: a string literal, or a String variable last given one; else null.</summary>
        private static string Value(string arg, Dictionary<string, string> strings)
        {
            var m = Literal.Match(arg.Trim());
            if (m.Success) return m.Groups[1].Value;
            return strings.TryGetValue(arg.Trim(), out var v) ? v : null;
        }

        /// <summary>Who runs each script in multiplayer. Each game runs the level's scripts itself: one the level's
        /// object starts when a player uses it or walks into or out of it runs only in that player's game; one a
        /// script starts runs wherever that script runs; one nothing starts (the level's start) runs in every game.</summary>
        private static void Reach(Report r)
        {
            foreach (var s in r.Scripts.Values) { s.Runs = ""; s.Why = ""; }
            bool changed = true;
            for (int pass = 0; changed && pass < 50; pass++)
            {
                changed = false;
                foreach (var s in r.Scripts.Values)
                {
                    string runs, why;
                    var player = s.Starts.FirstOrDefault(st => st.How == "object" && (st.Event == 1 || st.Event == 3 || st.Event == 6));
                    var fromPlayer = s.Starts.FirstOrDefault(st => st.How is "run" or "timer" && r.Scripts.TryGetValue(KeyOf(st.By), out var p) && p.Runs == "player");
                    if (player != null) { runs = "player"; why = $"{player.By} starts it when a player {(player.Event == 1 ? "uses it" : player.Event == 3 ? "walks into it" : "walks out of it")}"; }
                    else if (fromPlayer != null) { runs = "player"; why = $"started by {fromPlayer.By}, which runs only for that player"; }
                    else if (s.Starts.Count == 0) { runs = "all"; why = "nothing in the level starts it by name: the level's start, or a name made at run time"; }
                    else if (s.Starts.All(st => st.How is "run" or "timer" or "character" && r.Scripts.TryGetValue(KeyOf(st.By), out var p) && p.Runs == "all"))
                    { runs = "all"; why = "started by scripts every game runs"; }
                    else if (s.Starts.Any(st => st.How == "event")) { runs = "unknown"; why = "an event starts it, in the game where the event happens"; }
                    else if (s.Starts.Any(st => st.How == "object")) { runs = "unknown"; why = "the level's object starts it on an event not known yet"; }
                    else { runs = "unknown"; why = "started by scripts whose players are not known"; }
                    if (runs != s.Runs || why != s.Why) { s.Runs = runs; s.Why = why; changed = true; }
                }
            }
        }

        private static string SyncText(string sync) => sync switch
        {
            "shared" => "shared",
            "partly" => "partly shared",
            _ => "not shared",
        };

        private static string RunsText(string runs) => runs switch
        {
            "all" => "every player's game",
            "player" => "only the game of the player who set it off",
            _ => "not known",
        };

        private static string RunsShort(string runs) => runs switch
        {
            "all" => "every game runs it",
            "player" => "one player's game runs it",
            _ => "who runs it is not known",
        };

        /// <summary>The places a global is set in a script only one player's game runs: there its value differs
        /// between players.</summary>
        private static List<Ref> OneSets(Report r, GlobalInfo g) =>
            g.Sets.Where(x => r.Scripts.TryGetValue(KeyOf(x.Script), out var s) && s.Runs == "player").ToList();

        public static string Text(Report r)
        {
            var sb = new StringBuilder();
            var gaps = r.Effects.Where(e => e.Runs == "player" && e.Sync != "shared").ToList();
            sb.AppendLine($"{r.Level}: {N(r.Scripts.Count, "script")}, {N(r.Hooks.Count, "script hook")} on the level's objects, " +
                $"{N(r.Globals.Count, "global")}, {N(r.Effects.Count, "thing")} the scripts do that other players may need to see " +
                $"({gaps.Count} only one player's game does)");
            foreach (string n in r.Notes) sb.AppendLine(n);

            sb.AppendLine().AppendLine("What starts each script, and who runs it in multiplayer");
            foreach (var s in r.Scripts.Values.OrderBy(s => s.Path, StringComparer.Ordinal))
            {
                sb.AppendLine($"  {s.Path}: {RunsText(s.Runs)} ({s.Why})");
                foreach (var st in s.Starts)
                    sb.AppendLine(st.How == "object" ? $"    the level's {st.By} ({st.Detail})" : $"    {st.Detail} in {st.By}:{st.Line}");
            }

            sb.AppendLine().AppendLine("Globals (not shared between players yet)");
            foreach (var g in r.Globals.Values.OrderBy(g => g.Name, StringComparer.OrdinalIgnoreCase))
            {
                string kind = g.Type + (g.Array ? " array" : "") + (g.Persistent ? ", kept between levels" : "");
                sb.AppendLine($"  {g.Name} ({kind}): set in {Refs(g.Sets)}; read in {Refs(g.Reads)}");
            }

            sb.AppendLine().AppendLine("What the scripts do, by kind");
            foreach (var grp in r.Effects.GroupBy(e => e.Category).OrderBy(g => g.Key, StringComparer.Ordinal))
            {
                sb.AppendLine($"  {CategoryNames[grp.Key]}");
                foreach (var e in grp)
                    sb.AppendLine($"    {e.Script}:{e.Line}  {e.Text}  [{SyncText(e.Sync)}; {RunsShort(e.Runs)}]");
            }

            var exits = r.Effects.Where(e => e.Category == "level").ToList();
            sb.AppendLine().AppendLine("Level changes");
            if (exits.Count == 0) sb.AppendLine("  none in these scripts");
            foreach (var e in exits)
                sb.AppendLine($"  {e.Function} {(e.Target != "" ? e.Target : "(a name made at run time)")} in {e.Script}:{e.Line}, runs in {RunsText(e.Runs)}");

            var oneGlobals = r.Globals.Values.Where(g => OneSets(r, g).Count > 0).OrderBy(g => g.Name, StringComparer.OrdinalIgnoreCase).ToList();
            sb.AppendLine().AppendLine("Gaps: what only one player's game does");
            if (gaps.Count == 0 && oneGlobals.Count == 0) sb.AppendLine("  none found");
            foreach (var g in oneGlobals)
                sb.AppendLine($"  global {g.Name}: set in {Refs(OneSets(r, g))}, so its value differs between players");
            foreach (var e in gaps)
                sb.AppendLine($"  {e.Script}:{e.Line}  {e.Text} ({CategoryNames[e.Category].ToLowerInvariant()}, {SyncText(e.Sync)})");
            return sb.ToString();
        }

        private static string N(int n, string what) => n == 1 ? $"1 {what}" : $"{n} {what}s";

        private static string Refs(List<Ref> refs) =>
            refs.Count == 0 ? "no script here" : string.Join(", ", refs.Take(6).Select(x => $"{x.Script}:{x.Line}")) + (refs.Count > 6 ? $" and {refs.Count - 6} more" : "");

        public static string Json(Report r)
        {
            var o = new Dictionary<string, object>
            {
                ["level"] = r.Level,
                ["notes"] = r.Notes,
                ["scripts"] = r.Scripts.Values.OrderBy(s => s.Path, StringComparer.Ordinal).Select(s => new Dictionary<string, object>
                {
                    ["key"] = s.Key, ["path"] = s.Path, ["runs"] = s.Runs, ["why"] = s.Why,
                    ["starts"] = s.Starts.Select(st => new Dictionary<string, object>
                    {
                        ["how"] = st.How, ["by"] = st.By, ["line"] = st.Line, ["detail"] = st.Detail, ["event"] = st.Event,
                    }).ToList(),
                }).ToList(),
                ["hooks"] = r.Hooks.Select(h => new Dictionary<string, object>
                {
                    ["object"] = h.Name, ["kind"] = h.Kind, ["event"] = h.Event, ["when"] = EventName(h.Event), ["script"] = h.Script,
                    ["place"] = h.HasPlace ? new[] { h.Place.X, h.Place.Y, h.Place.Z } : null,
                }).ToList(),
                ["globals"] = r.Globals.Values.OrderBy(g => g.Name, StringComparer.OrdinalIgnoreCase).Select(g => new Dictionary<string, object>
                {
                    ["name"] = g.Name, ["type"] = g.Type, ["array"] = g.Array, ["persistent"] = g.Persistent, ["oneplayer"] = OneSets(r, g).Count > 0,
                    ["sets"] = g.Sets.Select(x => new Dictionary<string, object> { ["script"] = x.Script, ["line"] = x.Line }).ToList(),
                    ["reads"] = g.Reads.Select(x => new Dictionary<string, object> { ["script"] = x.Script, ["line"] = x.Line }).ToList(),
                }).ToList(),
                ["effects"] = r.Effects.Select(e => new Dictionary<string, object>
                {
                    ["category"] = e.Category, ["sync"] = e.Sync, ["function"] = e.Function, ["script"] = e.Script, ["line"] = e.Line,
                    ["text"] = e.Text, ["target"] = e.Target, ["runs"] = e.Runs,
                }).ToList(),
            };
            return JsonSerializer.Serialize(o) + Environment.NewLine;
        }
    }
}
