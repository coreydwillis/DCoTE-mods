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
//   - the events the scripts raise (D_GenerateEvent, D_GenerateAiEvent, SendEvent) matched to the scripts that answer
//     them (SetEventResponse), whatever their case; an answer runs in the game that raised the event, and one no
//     script raises is raised by the game itself;
//   - the globals the scripts set and read, and where (kept between levels: the Persistent forms and names that start
//     P02_ to P10_ or PERSIS_; how far the player got: nGamePart);
//   - the characters and models the scripts add (AddCharacter, CreateModel), and the sub-levels they name;
//   - what the scripts do that matters to other players: every command of the game that changes the world, a
//     character, the player, the inventory or a sound (CommandKinds), each marked shared or not as the DCoTE
//     Launcher's shared world has it (protocol 7: deaths by Kill, doors that open, close or lock, and pickups someone
//     takes); the player's own business (camera, input, the player's moves) is marked as that player's own;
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
        /// player sees it), "partly" (some of it is), "own" (only the game that runs it) or "local" (the player's own
        /// business, like the camera or the player's moves: the other players need not see it). The functions named
        /// here first are sorted by hand; every other command of the game takes its kind from CommandKinds.</summary>
        internal static readonly Dictionary<string, (string Category, string Sync)> Effects = Build();

        private static Dictionary<string, (string, string)> Build()
        {
            var d = new Dictionary<string, (string, string)>(StringComparer.OrdinalIgnoreCase);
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
            Add("player", "local", "D_PlayerTeleport", "D_PlayerTeleportXb", "D_PlayerLockMove", "D_PlayerLockMoveAndRotate", "D_PlayerLockToNode",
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
            // the rest of the game's commands, by kind; globals, script flow, queries and debug commands are left out
            foreach (var (n, kind) in CommandKinds.Kinds)
            {
                if (d.ContainsKey(n)) continue;
                string category = kind switch
                {
                    "world" => "world", "oneshot" => "oneshot", "char" => "character", "player" => "player", "item" => "inventory",
                    "sound" => "sound", _ => null,
                };
                if (category != null) d[n] = (category, kind == "player" ? "local" : "own");
            }
            return d;
        }

        internal static readonly Dictionary<string, string> CategoryNames = new Dictionary<string, string>
        {
            ["door"] = "Doors", ["pickup"] = "Pickups", ["inventory"] = "Inventory", ["character"] = "Characters", ["death"] = "Deaths",
            ["player"] = "The player", ["cutscene"] = "Cutscenes", ["trigger"] = "Triggers", ["event"] = "Events",
            ["level"] = "Level changes", ["save"] = "Saves", ["journal"] = "Journal", ["scenery"] = "Scenery and physics",
            ["world"] = "World state", ["oneshot"] = "One-time world actions", ["sound"] = "Sounds",
        };

        /// <summary>What the property key of a script hook means: when the level runs the script. The key means
        /// different things for different kinds of object (DOB(KIND) in the object's name property); a trigger, use
        /// point or action node has its own set.</summary>
        internal static string EventName(int e) => EventName("", e);

        internal static string EventName(string kind, int e)
        {
            string k = (kind ?? "").ToUpperInvariant();
            string r = k switch
            {
                "DOOR" => e switch { 5 => "tried", 7 => "opened", 9 => "closed", _ => null },
                "FAKEDOOR" => e == 5 ? "tried" : null,
                "KFANIMDOOR" => e == 7 ? "opened" : null,
                "MAXPICKUP" => e == 1 ? "picked up" : null,
                "ANIMATEDREACHTARGET" => e == 2 ? "reached" : null,
                "ANIMATEDREACHTARGETMULTI" => e == 4 ? "reached" : null,
                "PLAYERARMSANDCAMERA" => e switch { 3 => "starts", 13 => "ends", _ => null },
                "SAFEVIEW" => e switch { 3 => "solved", 7 => "disabled", 8 => "given a wrong combination", 12 => "used", _ => null },
                _ => null,
            };
            return r ?? e switch
            {
                1 => "used",
                2 => "comes into view",
                3 => "walked into",
                5 => "goes out of view",
                6 => "walked out of",
                9 => "the player is in its room",
                10 => "the player left its room",
                _ => "event " + e,
            };
        }

        // functions that raise an event, and which argument names it
        private static readonly Dictionary<string, int> Raisers = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase)
        {
            ["D_GenerateEvent"] = 0, ["D_GenerateAiEvent"] = 0, ["D_GenerateAiEventInRange"] = 0, ["SendEvent"] = 1,
        };

        private static readonly Regex PersistentName = new Regex(@"^(P(0[2-9]|10)_|PERSIS_)", RegexOptions.Compiled | RegexOptions.IgnoreCase);

        // functions that start a script, and how; the script is any argument that is (or holds) a path ending in .hfs
        private static readonly Dictionary<string, string> Starters = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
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
            public string EventText = ""; // event: the event's name, as the answer names it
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
            public bool Persistent, Array, Progress;
            public readonly List<Ref> Sets = new List<Ref>(), Reads = new List<Ref>();
        }

        public sealed class Effect
        {
            public string Category = "", Sync = "", Function = "", Script = "", Text = "", Target = "", Runs = "";
            public int Line;
        }

        /// <summary>An event: the scripts that raise it and the scripts that answer it (SetEventResponse). Names
        /// match whatever their case. One no script raises is raised by the game itself.</summary>
        public sealed class EventInfo
        {
            public string Name = "";
            public readonly List<Ref> Raisers = new List<Ref>();
            public readonly List<(string Script, Ref By)> Answers = new List<(string, Ref)>();
            public string Runs = "";
        }

        /// <summary>A character (AddCharacter) or model (CreateModel) a script adds.</summary>
        public sealed class Spawn
        {
            public string Function = "", Name = "", Model = "", Start = "", Script = "", Runs = "";
            public int Line;
        }

        public sealed class Report
        {
            public string Level = "";
            public readonly Dictionary<string, ScriptInfo> Scripts = new Dictionary<string, ScriptInfo>();
            public readonly List<UsePoints.Hook> Hooks = new List<UsePoints.Hook>();
            public readonly Dictionary<string, GlobalInfo> Globals = new Dictionary<string, GlobalInfo>(StringComparer.OrdinalIgnoreCase);
            public readonly List<Effect> Effects = new List<Effect>();
            public readonly Dictionary<string, EventInfo> Events = new Dictionary<string, EventInfo>(StringComparer.OrdinalIgnoreCase);
            public readonly List<Spawn> Spawns = new List<Spawn>();
            public readonly SortedSet<string> SubLevels = new SortedSet<string>(StringComparer.Ordinal);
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
                        Detail = (h.Kind != "" ? h.Kind.ToLowerInvariant() + ", " : "") + EventName(h.Kind, h.Event),
                    });
                }
            foreach (var f in files)
                Scan(report, f.Key, f.Path, f.Lines);
            Reach(report);
            foreach (var e in report.Effects)
                e.Runs = RunsOf(report, e.Script);
            foreach (var sp in report.Spawns)
                sp.Runs = RunsOf(report, sp.Script);
            foreach (var ev in report.Events.Values)
                ev.Runs = EventRuns(report, ev);
            return report;
        }

        private static string RunsOf(Report r, string script) => r.Scripts.TryGetValue(KeyOf(script), out var si) ? si.Runs : "unknown";

        /// <summary>Where an event's answers run: in the game that raised it. "player" when a script only one player's
        /// game runs raises it, "all" when every raiser runs in every game, "engine" when no script raises it (the game
        /// itself does, in each game where it happens), else "unknown".</summary>
        private static string EventRuns(Report r, EventInfo ev)
        {
            if (ev.Raisers.Count == 0) return "engine";
            var runs = ev.Raisers.Select(x => RunsOf(r, x.Script)).ToList();
            if (runs.Contains("player")) return "player";
            return runs.All(x => x == "all") ? "all" : "unknown";
        }

        private static EventInfo EventOf(Report r, string name)
        {
            if (!r.Events.TryGetValue(name, out var ev)) r.Events[name] = ev = new EventInfo { Name = name };
            return ev;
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
                    {
                        string evName = "";
                        if (how == "event")
                        {
                            int at = name.EndsWith("Ex", StringComparison.OrdinalIgnoreCase) ? 1 : 0;
                            evName = at < vals.Count ? vals[at] ?? "" : "";
                        }
                        foreach (string v in vals)
                            if (v != null && v.EndsWith(".hfs", StringComparison.OrdinalIgnoreCase))
                            {
                                Info(report, KeyOf(v), v).Starts.Add(new Start { How = how, By = path, Line = line, Detail = name, EventText = evName });
                                if (evName != "") EventOf(report, evName).Answers.Add((v.Replace('\\', '/'), new Ref { Script = path, Line = line }));
                            }
                    }
                    if (Raisers.TryGetValue(name, out int ra) && ra < vals.Count && !string.IsNullOrEmpty(vals[ra]))
                        EventOf(report, vals[ra]).Raisers.Add(new Ref { Script = path, Line = line });
                    if ((name.Equals("D_SetLevelName", StringComparison.OrdinalIgnoreCase) || name.Equals("D_LoadSubLevel", StringComparison.OrdinalIgnoreCase))
                        && vals.Count > 0 && !string.IsNullOrEmpty(vals[0]))
                        report.SubLevels.Add(vals[0].ToUpperInvariant());
                    if (name.Equals("AddCharacter", StringComparison.OrdinalIgnoreCase) || name.Equals("CreateModel", StringComparison.OrdinalIgnoreCase))
                    {
                        string At(int k) => k < vals.Count && vals[k] != null ? vals[k] : k < args.Count ? args[k].Trim() : "";
                        bool add = name.Equals("AddCharacter", StringComparison.OrdinalIgnoreCase);
                        report.Spawns.Add(new Spawn
                        {
                            Function = name, Name = At(0), Model = At(1), Start = add ? At(2) : "", Script = path, Line = line,
                        });
                    }
                    var g = GlobalCall.Match(name);
                    if (g.Success)
                    {
                        string gname = vals.Count > 0 ? (vals[0] ?? "<" + args[0] + ">") : "";
                        if (gname != "")
                        {
                            if (!report.Globals.TryGetValue(gname, out var gi))
                                report.Globals[gname] = gi = new GlobalInfo { Name = gname, Type = g.Groups[2].Value };
                            gi.Persistent |= g.Groups[4].Success || PersistentName.IsMatch(gname);
                            gi.Progress |= gname.Equals("nGamePart", StringComparison.OrdinalIgnoreCase);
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
        /// object starts (a player uses it, walks into it, opens it, picks it up, sees it) runs only in the game of the
        /// player who set it off; one a script starts, or a character a script adds, runs wherever that script runs; an
        /// event's answer runs in the game that raised the event; one nothing starts (the level's start) runs in every
        /// game.</summary>
        private static void Reach(Report r)
        {
            foreach (var s in r.Scripts.Values) { s.Runs = ""; s.Why = ""; }
            bool changed = true;
            for (int pass = 0; changed && pass < 50; pass++)
            {
                changed = false;
                foreach (var s in r.Scripts.Values)
                {
                    var (runs, why) = Who(r, s);
                    if (runs != s.Runs || why != s.Why) { s.Runs = runs; s.Why = why; changed = true; }
                }
            }
        }

        private static string RunsOfStarter(Report r, Start st) => r.Scripts.TryGetValue(KeyOf(st.By), out var p) ? p.Runs : "unknown";

        /// <summary>Where one start runs its script: "player", "all", "engine" (an event no script raises) or "unknown",
        /// and why.</summary>
        private static (string Runs, string Why) StartRuns(Report r, Start st)
        {
            switch (st.How)
            {
                case "object":
                    return ("player", $"the level's {st.By} starts it ({st.Detail}), in the game of the player who set it off");
                case "event":
                {
                    string by = RunsOfStarter(r, st);
                    if (st.EventText == "" || !r.Events.TryGetValue(st.EventText, out var ev))
                        return ("unknown", $"an event starts it ({st.Detail} in {st.By}), in the game where the event happens");
                    var raiser = ev.Raisers.FirstOrDefault(x => RunsOf(r, x.Script) == "player");
                    if (raiser != null) return ("player", $"event {st.EventText} is raised by {raiser.Script}, which runs only for that player");
                    if (by == "player") return ("player", $"{st.By} answers event {st.EventText} only in one player's game");
                    if (ev.Raisers.Count == 0)
                        return ("engine", $"the game raises event {st.EventText} itself (no script here does), in each game where it happens");
                    if (by == "all" && ev.Raisers.All(x => RunsOf(r, x.Script) == "all"))
                        return ("all", $"event {st.EventText} is raised by scripts every game runs");
                    return ("unknown", $"event {st.EventText} is raised by scripts whose players are not known");
                }
                default:
                {
                    string by = RunsOfStarter(r, st);
                    string what = st.How == "character" ? $"a character {st.By} adds" : $"started by {st.By}";
                    if (by == "player") return ("player", $"{what}, which runs only for that player");
                    if (by == "all") return ("all", $"{what}, which every game runs");
                    return ("unknown", $"{what}, whose players are not known");
                }
            }
        }

        private static (string, string) Who(Report r, ScriptInfo s)
        {
            if (s.Starts.Count == 0) return ("all", "nothing in the level starts it by name: the level's start, or a name made at run time");
            var each = s.Starts.Select(st => StartRuns(r, st)).ToList();
            var one = each.FirstOrDefault(x => x.Runs == "player");
            if (one.Runs != null) return one;
            if (each.All(x => x.Runs == "all")) return ("all", s.Starts.Count == 1 ? each[0].Why : "started only by scripts every game runs");
            var unknown = each.FirstOrDefault(x => x.Runs == "unknown");
            if (unknown.Runs != null) return unknown;
            return each.First(x => x.Runs == "engine");
        }

        private static string SyncText(string sync) => sync switch
        {
            "shared" => "shared",
            "partly" => "partly shared",
            "local" => "that player's own",
            _ => "not shared",
        };

        private static string RunsText(string runs) => runs switch
        {
            "all" => "every player's game",
            "player" => "only the game of the player who set it off",
            "engine" => "each game where the game raises its event",
            _ => "not known",
        };

        private static string RunsShort(string runs) => runs switch
        {
            "all" => "every game runs it",
            "player" => "one player's game runs it",
            "engine" => "each game where its event happens runs it",
            _ => "who runs it is not known",
        };

        /// <summary>The places a global is set in a script only one player's game runs: there its value differs
        /// between players.</summary>
        private static List<Ref> OneSets(Report r, GlobalInfo g) =>
            g.Sets.Where(x => r.Scripts.TryGetValue(KeyOf(x.Script), out var s) && s.Runs == "player").ToList();

        /// <summary>A gap: something only one player's game does that the others would need to see.</summary>
        internal static bool IsGap(Effect e) => e.Runs == "player" && e.Sync != "shared" && e.Sync != "local";

        private static string GlobalKind(GlobalInfo g) =>
            g.Type + (g.Array ? " array" : "") + (g.Persistent ? ", kept between levels" : "") + (g.Progress ? ", how far the player got" : "");

        private static string EventRunsText(string runs) => runs switch
        {
            "player" => "answered in one player's game",
            "all" => "answered in every game",
            "engine" => "raised by the game itself, in each game where it happens",
            _ => "who answers it is not known",
        };

        public static string Text(Report r)
        {
            var sb = new StringBuilder();
            var gaps = r.Effects.Where(IsGap).ToList();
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
                sb.AppendLine($"  {g.Name} ({GlobalKind(g)}): set in {Refs(g.Sets)}; read in {Refs(g.Reads)}");
            }

            sb.AppendLine().AppendLine("Events: who raises each, and the scripts that answer it");
            if (r.Events.Count == 0) sb.AppendLine("  none in these scripts");
            foreach (var ev in r.Events.Values.OrderBy(e => e.Name, StringComparer.OrdinalIgnoreCase))
            {
                sb.AppendLine($"  {ev.Name}: {EventRunsText(ev.Runs)}; raised in {(ev.Raisers.Count == 0 ? "no script here" : Refs(ev.Raisers))}");
                foreach (var a in ev.Answers)
                    sb.AppendLine($"    answered by {a.Script} ({a.By.Script}:{a.By.Line})");
                if (ev.Answers.Count == 0) sb.AppendLine("    no script here answers it");
            }

            sb.AppendLine().AppendLine("Characters and models the scripts add");
            if (r.Spawns.Count == 0) sb.AppendLine("  none in these scripts");
            foreach (var sp in r.Spawns)
                sb.AppendLine($"  {sp.Script}:{sp.Line}  {sp.Function} {sp.Name} ({sp.Model}{(sp.Start != "" ? ", starts " + sp.Start : "")}), {RunsShort(sp.Runs)}");

            sb.AppendLine().AppendLine("What the scripts do, by kind");
            foreach (var grp in r.Effects.GroupBy(e => e.Category).OrderBy(g => g.Key, StringComparer.Ordinal))
            {
                sb.AppendLine($"  {CategoryNames[grp.Key]}");
                foreach (var e in grp)
                    sb.AppendLine($"    {e.Script}:{e.Line}  {e.Text}  [{SyncText(e.Sync)}; {RunsShort(e.Runs)}]");
            }

            var exits = r.Effects.Where(e => e.Category == "level").ToList();
            sb.AppendLine().AppendLine("Level changes");
            if (r.SubLevels.Count > 0) sb.AppendLine($"  sub-levels named here: {string.Join(", ", r.SubLevels)}");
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
                ["sublevels"] = r.SubLevels.ToList(),
                ["hooks"] = r.Hooks.Select(h => new Dictionary<string, object>
                {
                    ["object"] = h.Name, ["kind"] = h.Kind, ["event"] = h.Event, ["when"] = EventName(h.Kind, h.Event), ["script"] = h.Script,
                    ["runs"] = "player",
                    ["place"] = h.HasPlace ? new[] { h.Place.X, h.Place.Y, h.Place.Z } : null,
                }).ToList(),
                ["globals"] = r.Globals.Values.OrderBy(g => g.Name, StringComparer.OrdinalIgnoreCase).Select(g => new Dictionary<string, object>
                {
                    ["name"] = g.Name, ["type"] = g.Type, ["array"] = g.Array, ["persistent"] = g.Persistent, ["progress"] = g.Progress,
                    ["oneplayer"] = OneSets(r, g).Count > 0,
                    ["sets"] = g.Sets.Select(x => new Dictionary<string, object> { ["script"] = x.Script, ["line"] = x.Line }).ToList(),
                    ["reads"] = g.Reads.Select(x => new Dictionary<string, object> { ["script"] = x.Script, ["line"] = x.Line }).ToList(),
                }).ToList(),
                ["effects"] = r.Effects.Select(e => new Dictionary<string, object>
                {
                    ["category"] = e.Category, ["sync"] = e.Sync, ["function"] = e.Function, ["script"] = e.Script, ["line"] = e.Line,
                    ["text"] = e.Text, ["target"] = e.Target, ["runs"] = e.Runs,
                }).ToList(),
                ["events"] = r.Events.Values.OrderBy(e => e.Name, StringComparer.OrdinalIgnoreCase).Select(e => new Dictionary<string, object>
                {
                    ["name"] = e.Name, ["runs"] = e.Runs,
                    ["raisers"] = e.Raisers.Select(x => new Dictionary<string, object> { ["script"] = x.Script, ["line"] = x.Line }).ToList(),
                    ["answers"] = e.Answers.Select(a => new Dictionary<string, object> { ["answer"] = a.Script, ["script"] = a.By.Script, ["line"] = a.By.Line }).ToList(),
                }).ToList(),
                ["spawns"] = r.Spawns.Select(sp => new Dictionary<string, object>
                {
                    ["function"] = sp.Function, ["name"] = sp.Name, ["model"] = sp.Model, ["start"] = sp.Start, ["script"] = sp.Script,
                    ["line"] = sp.Line, ["runs"] = sp.Runs,
                }).ToList(),
            };
            return JsonSerializer.Serialize(o) + Environment.NewLine;
        }
    }
}
