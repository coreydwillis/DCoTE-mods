## What the Levels screen's Add menu writes into a level's scripts, and how it finds, changes and removes it again.
## Each thing added is a group of new scripts in <level folder>/dcote (the main one, plus a start script for a
## spawned character) and one RunScript line that starts the main one, in the level's main script or an event
## script. Every script it writes starts with HEADER; the main one also keeps its settings on a SETTINGS line (a
## comment, key=value pairs), so the Inspector can show them and write the scripts again when one is changed.
extends RefCounted

const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const ScriptRefs := preload("res://src/UI/MainScreens/LevelViewer/ScriptRefs.gd")
const Links := preload("res://src/Classes/Links.gd")

const HEADER := "// Made by the DCoTE Mod Studio (Levels > Add): %s"
const HEADER_START := "// Made by the DCoTE Mod Studio (Levels > Add)"
const SETTINGS := "// DCoTE Mod Studio settings: "
const MARK := "(DCoTE Mod Studio)"
const WEAPONS := ["", "coltrevolver", "coltsemi", "tommygun", "shotgundouble", "springfieldrifle", "knife", "axe",
	"nightstick", "torch", "claws", "fist"]
## the lines of a character's start script that set it up (copied for "behaves like"); not where it goes or waits
const SETUP := "^\\s*(RunScript\\w*|SetStatus\\w*|AddWeapon|SelectWeapon|SetEventResponse|SetFaction\\w*|SetTeam\\w*|SetAI\\w*|D_SetAI\\w*|SetHealth\\w*|D_SetCharacter\\w*)\\s*\\("

## kind -> [menu text, what it is (the menu's tooltip and the dialog's title), the marker kind its point shows as]
const KINDS := {
	"spawn": ["Character Spawn Here...", "A character of this level appears here", "new"],
	"sound": ["Positional Sound Here...", "A sound plays from here, heard nearby", "sound"],
	"player": ["Player Teleport Here...", "The player is moved here (D_PlayerTeleport), keeping where they face", "player"],
	"look": ["Player Looks Here...", "The player's view turns to face this point (D_PlayerLookAtPoint)", "look"],
	"path": ["Walk-to Point Here...", "A character of this level walks or runs here (MoveToPositionEx)", "path"],
	"stored": ["Named Point Here...", "A point stored under a name (D_SetGlobalPoint), for your scripts to read with D_GetGlobalPoint", "stored"],
	"glance": ["Glance Point Here...", "Something nearby characters glance at when they come close (CreateGlancePoint)", "look"],
	"tweak": ["Character Changes", "A character of the level hunts the player, or the player's attacks can't hurt it", "character"],
	"bodies": ["Bodies After Death", "The bodies of the level's characters stay where they fall, for a time or for good, instead of fading out a few seconds after death", "character"],
	"event": ["Event Here...", "Something happens to the player (lower sanity, hurt, give an item, shake the camera), when they come near this point or when the level or an event starts it", "distance"],
}
## The order of the kinds in the Add menu.
const ORDER := ["spawn", "sound", "player", "look", "path", "stored", "glance", "event"]


# ---- settings ----------------------------------------------------------------------------------------

## The settings as the SETTINGS comment line: key=value; ... (values URI-encoded, so no quotes reach the script).
static func settings_line(s: Dictionary) -> String:
	var parts := []
	for k: String in s:
		var v: Variant = s[k]
		var t := ",".join((v as Array).map(func(x: Variant) -> String: return str(x).uri_encode())) if v is Array else str(v).uri_encode()
		parts.append("%s=%s" % [k, t])
	return SETTINGS + "; ".join(parts)


## The settings of a SETTINGS line ({} when it isn't one). model comes back as an array.
static func parse_settings(line: String) -> Dictionary:
	var t := line.strip_edges()
	if not t.begins_with(SETTINGS.strip_edges()):
		return {}
	var r := {}
	for part in t.substr(SETTINGS.strip_edges().length()).split(";", false):
		var kv := part.strip_edges().split("=", true, 1)
		if kv.size() != 2:
			continue
		var k := kv[0].strip_edges()
		if k == "model":
			r[k] = Array(kv[1].split(",")).map(func(x: String) -> String: return x.uri_decode())
		else:
			r[k] = kv[1].uri_decode()
	return r


static func _f(s: Dictionary, k: String, d: float) -> float:
	return float(s[k]) if s.has(k) and String(str(s[k])).is_valid_float() else d


## What a thing added is, for the Output panel, the RunScript line's comment and the Inspector: "spawn Visitor".
static func describe(s: Dictionary) -> String:
	match String(s.get("kind", "")):
		"spawn":
			return "spawn %s" % s.get("name", "Visitor")
		"sound":
			return "%s %s" % ["loop" if String(s.get("loop", "0")) == "1" else "play", String(s.get("sound", "")).get_file()]
		"player":
			return "Play from Here start" if String(s.get("playhere", "")) == "1" else "teleport the player"
		"look":
			return "turn the player to look"
		"path":
			return "%s %s here" % [s.get("who", "someone"), "runs" if s.get("run", "0") == "1" else "walks"]
		"stored":
			return "named point %s" % s.get("name", "")
		"glance":
			return "glance point %s" % s.get("name", "")
		"event":
			return "event: %s" % String(s.get("line", "")).strip_edges().get_slice("(", 0)
		"tweak":
			var what := []
			if String(s.get("hunt", "0")) == "1":
				what.append("hunts the player")
			if String(s.get("immune", "0")) == "1":
				what.append("can't be hurt")
			return "%s %s" % [s.get("who", "someone"), " and ".join(what) if not what.is_empty() else "unchanged"]
		"bodies":
			var keep := int(_f(s, "keep", 0.0))
			return "bodies stay" if keep <= 0 else "bodies stay %s" % keep_text(keep)
	return "something added"


## A time a body stays, as the Inspector shows it: "1 minute", "90 seconds".
static func keep_text(seconds: int) -> String:
	if seconds % 60 == 0:
		return "%d minute%s" % [seconds / 60, "" if seconds == 60 else "s"]
	return "%d seconds" % seconds


## A name made safe for a file and a script name: letters, digits and _ only.
static func safe(text: String, fallback: String) -> String:
	var t := RegEx.create_from_string("[^A-Za-z0-9_]").sub(text, "", true)
	return t if t != "" else fallback


## The file names (without folder) the kind writes: [main, start] for a spawn, [main] for the rest.
static func base_names(s: Dictionary) -> Array:
	match String(s.get("kind", "")):
		"spawn":
			var n := safe(String(s.get("name", "")), "Visitor")
			return [n + "Spawn", n + "Start"]
		"sound":
			return ["Sound" + safe(String(s.get("sound", "")).get_file().get_basename().capitalize().replace(" ", ""), "Here")]
		"player":
			return ["PlayFromHere" if String(s.get("playhere", "")) == "1" else "PlayerTeleport"]
		"look":
			return ["PlayerLook"]
		"path":
			return [safe(String(s.get("who", "")), "Someone") + ("Run" if s.get("run", "0") == "1" else "Walk")]
		"stored":
			return ["Point" + safe(String(s.get("name", "")), "Named")]
		"glance":
			return ["Glance" + safe(String(s.get("name", "")), "Point")]
		"event":
			return ["Event" + safe(String(s.get("line", "")).strip_edges().get_slice("(", 0).trim_prefix("D_"), "Here")]
		"tweak":
			return ["Change" + safe(String(s.get("who", "")), "Someone")]
		"bodies":
			return ["KeepBodies"]
	return ["Added"]


# ---- writing -----------------------------------------------------------------------------------------

## The scripts a character can be given, shared by everything added to a level: <level folder>/dcotelib/<file>.
## Each waits first, so the character's own start script has set it up (and can't undo the change). Hunting is how
## the game's own scripts turn a character on the player (the marines in 07, the coast hybrids in 05): the player
## made a target, the character unfriendly and turned on the player, seeing far and keeping track a long time, its
## other scripts stopped, then Attack. Losing track of the player runs it again.
const HUNT_FILE := "huntplayer.hfs"
const IMMUNE_FILE := "cantbehurt.hfs"


static func lib_rel(work: String, level: String, file: String) -> String:
	var folder := level_folder(work, level)
	return "" if folder == "" else folder.path_join("dcotelib").path_join(file)


## Writes the level's shared character scripts when missing. "" or what went wrong.
static func ensure_lib(work: String, level: String) -> String:
	var hunt := lib_rel(work, level, HUNT_FILE)
	if hunt == "":
		return "No script folder of %s in the project." % level
	var texts := {
		hunt: PackedStringArray(["// Made by the DCoTE Mod Studio: run on a character, it hunts the player until one of them dies",
			"Print(\"%s\");" % HUNT_FILE, "Wait(2F);", "StopAllScripts(Me);", "SetStatus(Player, \"CanBeAITarget\", 1F);",
			"SetStatus(Me, \"Friendly\", 0F);", "SetStatus(Me, \"TurnOnPlayer\", 1F);", "SetStatus(Me, \"VisionRange\", 40000F);",
			"SetStatus(Me, \"LosingTrackTime\", 300F);",
			"SetEventResponse(\"LostTrackOfPlayer\", \"%s\", 1F);" % script_name(hunt), "Attack(Player, 0.9F);"]),
		lib_rel(work, level, IMMUNE_FILE): PackedStringArray(["// Made by the DCoTE Mod Studio: run on a character, the player's attacks can't hurt it",
			"Print(\"%s\");" % IMMUNE_FILE, "Wait(1F);", "SetStatus(Me, \"Hittable\", 0F);"]),
	}
	for rel: String in texts:
		if FileAccess.file_exists(work.path_join(rel)):
			continue
		DirAccess.make_dir_recursive_absolute(work.path_join(rel.get_base_dir()))
		var e := write(work, rel, texts[rel])
		if e != "":
			return e
	return ""


## The lines that give a character the shared scripts s asks for: on "Me" (its start script) with RunScript, or on a
## character variable with RunScriptEx, as the game starts scripts on others. level_dir: the level's script folder.
static func lib_lines(s: Dictionary, level_dir: String, on := "Me") -> PackedStringArray:
	var r := PackedStringArray()
	for pair: Array in [["immune", IMMUNE_FILE], ["hunt", HUNT_FILE]]:
		if String(s.get(pair[0], "0")) != "1":
			continue
		var name := script_name(level_dir.path_join("dcotelib").path_join(pair[1]))
		r.append("RunScript(\"%s\", 1F, 3);" % name if on == "Me" else "RunScriptEx(%s, \"%s\", 1F, 4);" % [on, name])
	return r

## The lines that turn a new spawn the way its settings say (face: degrees, 0 the level's +Y, 90 its +X), last in
## its start script: PointAtLocation(Me, point, 0.5F, 2), as the game's start scripts turn their own characters, at
## a point 1 m in front of where it stands. None when face is unset (the game's default facing).
static func face_lines(s: Dictionary, at: Vector3) -> PackedStringArray:
	var face := String(s.get("face", "")).strip_edges()
	if not face.is_valid_float():
		return PackedStringArray()
	var d := ScriptMarkers.deg_dir(float(face))
	return PackedStringArray(["// Faces %s degrees (set in Levels)" % ScriptMarkers._num(fposmod(float(face), 360.0)),
		"Point %s;" % ScriptMarkers.FACE_VAR, "%s = %s;" % [ScriptMarkers.FACE_VAR, point(at + Vector3(d.x, d.y, 0.0) * 100.0)],
		"PointAtLocation(Me, %s, %s);" % [ScriptMarkers.FACE_VAR, ScriptMarkers.TURN_TAIL]])


static func point(cm: Vector3) -> String:
	return "MakePoint(%sF, %sF, %sF)" % [ScriptMarkers._num(cm.x), ScriptMarkers._num(cm.y), ScriptMarkers._num(cm.z)]


## The text of each script of a thing added: rel -> lines. rels: [main rel, start rel (a spawn)]. at: the point (cm).
static func build(work: String, s: Dictionary, rels: Array, at: Vector3) -> Dictionary:
	var kind := String(s.get("kind", ""))
	var main_rel: String = rels[0]
	var main := PackedStringArray([HEADER % describe(s), settings_line(s), "Print(\"%s\");" % main_rel.get_file()])
	# a level in parts (02_STREETS_ONE_PT1, _PT2, _PT3) runs the same main script for each part: a thing added in one
	# part would also happen in the others, at this part's coordinates (off the map there, or a character whose body
	# that part's archive lacks)
	var part := String(s.get("part", ""))
	if part != "":
		main.append_array(["String szDcoteLevel;", "szDcoteLevel = D_GetCurrentLevel();",
			"if (szDcoteLevel != \"%s\")" % part, "{", "    Exit();", "}"])
	var delay := _f(s, "delay", 0.0)
	if delay > 0.0:
		main.append("Wait(%sF);" % ScriptMarkers._num(delay))
	var r := {}
	match kind:
		"spawn":
			var shown := String(s.get("name", "Visitor")).replace("\"", "")
			var model: Array = s.get("model", ["", "0", "1"])
			var start_rel: String = rels[1]
			var start := PackedStringArray([HEADER % ("where %s starts" % shown), "Print(\"%s\");" % start_rel.get_file()])
			var like_rel := String(s.get("like", ""))
			var setup_rx := RegEx.create_from_string(SETUP)
			var name_rx := RegEx.create_from_string("SetStatusString\\(\\s*Me\\s*,\\s*\"Name\"\\s*,\\s*\"[^\"]*\"")
			var has_name := false
			if like_rel != "" and FileAccess.file_exists(work.path_join(like_rel)):
				start.append("// Set up like %s" % like_rel.get_file())
				var idle := String(s.get("idle", "0")) == "1"
				var behaviour_rx := RegEx.create_from_string("^\\s*(RunScript\\w*|SetEventResponse)\\s*\\(")
				# a status a start script sets in several branches (Rebecca's ResourceID, per part of the level): the
				# first only, as the lines are copied without their branches
				var status_rx := RegEx.create_from_string("^SetStatus\\w*\\(\\s*Me\\s*,\\s*\"([^\"]+)\"")
				var statuses := {}
				for l in TextCodec.read_file(work.path_join(like_rel)).split("\n"):
					if setup_rx.search(l):
						var t := l.strip_edges()
						var sm := status_rx.search(t)
						if sm:
							if statuses.has(sm.get_string(1).to_lower()):
								continue
							statuses[sm.get_string(1).to_lower()] = true
						# idle: none of its behaviour scripts or event answers run on it; a stat preset
						# (GENERAL/DefaultStatusSettings) is only numbers and stays
						if idle and behaviour_rx.search(t) and not t.to_lower().contains("status"):
							start.append("// idle, so left out: %s" % t.replace("//", "/ /"))
							continue
						var why := unsafe_reason(work, t, 0, {})
						if why != "":
							start.append("// left out: %s (%s)" % [t.replace("//", "/ /"), why])
							continue
						if name_rx.search(t):
							t = name_rx.sub(t, "SetStatusString(Me, \"Name\", \"%s\"" % shown)
							has_name = true
						start.append(t)
			if not has_name:
				start.append("SetStatusString(Me, \"Name\", \"%s\");" % shown)
			# every character the game adds gets a ResourceID (the text id of the name shown for it), often in its
			# pre-start script. One without it is suspected of crashing the game when its name is shown (looked at,
			# fought): take it from the copied character's scripts, else from a character of the level made with the
			# same body, else from any character of the level
			if not "\n".join(start).contains("\"ResourceID\""):
				var rid := resource_id_for(work, s, like_rel, model)
				if rid != "":
					start.append(rid)
			var w := String(s.get("weapon", ""))
			if w != "":
				start.append("AddWeapon(Me, \"%s\", 100);" % w)
				start.append("SelectWeapon(Me, \"%s\");" % w)
			start.append("Point ptStart;")
			start.append("ptStart = %s;" % point(at))
			start.append("TeleportToPosition(ptStart);")
			start.append_array(lib_lines(s, main_rel.get_base_dir().get_base_dir()))
			start.append_array(face_lines(s, at))
			# as the game does it: a model made under its own name (CreateModel, then AddCharacter), and a character
			# name no other script uses. Spawns made before kept "reuse" (the level's model, no CreateModel): written
			# again they get their own (unique_names)
			var model_name := String(s.get("model_name", safe(shown, "Visitor") + "Model"))
			main.append("Character cNew;")
			if s.get("reuse", "0") != "1":
				main.append("CreateModel(\"%s\", %d, %d);" % [model_name, int(model[1]), maxi(int(model[2]) - 1, 0)])
			main.append_array(["cNew = AddCharacter(\"%s\", \"%s\", \"%s\");" % [shown, model_name, script_name(start_rel)],
				"ActivateCharacter(cNew);"])
			r[start_rel] = start
		"sound":
			# the last argument is 1, as nearly every call of the game has it. It does not make a sound loop: a sound
			# loops when its level's XACT bank says so (Loop Count = 65535). Such a sound is played once and its handle
			# kept, for D_StopSound; any other is played again by the script each time it ends, until the stop flag is set
			var args := "\"%s\", ptSound, %sF, %sF, 1);" % [Links.script_sound(String(s.get("sound", ""))),
				ScriptMarkers._num(clampf(_f(s, "volume", 1.0), 0.0, 1.0)), ScriptMarkers._num(_f(s, "range", 50.0) * 100.0)]
			main.append_array(["Point ptSound;", "ptSound = %s;" % point(at)])
			if String(s.get("loop", "0")) != "1":
				main.append("D_PlaySoundPositional(" + args)
			elif bank_loops(s):
				main.append_array(["int nSound;", "nSound = D_PlaySoundPositional(" + args,
					"D_SetGlobalInt(\"%s\", nSound);" % loop_handle(s)])
			else:
				# Wait(0.1F) keeps a sound that can't play (not in the level's bank) from spinning the loop
				main.append_array(["int nStop;", "D_SetGlobalInt(\"%s\", 0);" % loop_stop(s), "nStop = 0;",
					"while (nStop == 0)", "{", "    D_PlaySoundPositionalWait(" + args, "    Wait(0.1F);",
					"    nStop = D_GetGlobalInt(\"%s\");" % loop_stop(s), "}"])
		"player":
			main.append_array(["Point ptTo;", "ptTo = %s;" % point(at), "D_PlayerTeleport(ptTo, 0F, 0F, 0F, 0F);"])
			var look := String(s.get("look", "")).split(",")
			if look.size() == 3:   # Play from Here: the player faces the way the view did
				main.append_array(["Point ptLook;", "ptLook = %s;" % point(Vector3(float(look[0]), float(look[1]), float(look[2]))),
					"D_PlayerLookAtPoint(ptLook, 0F);"])
		"look":
			main.append_array(["Point ptLook;", "ptLook = %s;" % point(at),
				"D_PlayerLookAtPoint(ptLook, %sF);" % ScriptMarkers._num(_f(s, "time", 0.0))])
		"path":
			main.append_array(["Character cWho;", "Point ptTo;", "cWho = GetCharacterByName(\"%s\");" % String(s.get("who", "")).replace("\"", ""),
				"ptTo = %s;" % point(at), "MoveToPositionEx(cWho, ptTo, %d);" % (1 if s.get("run", "0") == "1" else 0)])
		"stored":
			main.append_array(["Point ptNamed;", "ptNamed = %s;" % point(at),
				"D_SetGlobalPoint(\"%s\", ptNamed);" % String(s.get("name", "")).replace("\"", "")])
		"glance":
			main.append_array(["Point ptGlance;", "ptGlance = %s;" % point(at),
				"CreateGlancePoint(\"%s\", ptGlance, %sF, %sF);" % [String(s.get("name", "")).replace("\"", ""),
					ScriptMarkers._num(_f(s, "range", 4.0) * 100.0), ScriptMarkers._num(_f(s, "time", 0.7))]])
		"event":
			# as the game's scripts wait for the player to come near a place: the player's position less the point,
			# its length checked every 0.2 s (htl3checkplayerrunning and others). Near 0: it happens at once
			var near := _f(s, "range", 0.0)
			main.append_array(["Point ptEvent;", "ptEvent = %s;" % point(at)])
			if near > 0.0:
				main.append_array(["Point ptPlayer;", "Point ptGap;", "Float fGap;", "fGap = 1000000F;",
					"while (fGap > %sF)" % ScriptMarkers._num(near * 100.0), "{", "    Wait(0.2F);",
					"    ptPlayer = GetPositionOfCharacter(Player);", "    ptGap = D_PointSubtract(ptPlayer, ptEvent);",
					"    fGap = PointLength(ptGap);", "}"])
			var line := String(s.get("line", "")).strip_edges()
			if line != "":
				main.append(line if line.ends_with(";") else line + ";")
		"tweak":
			# the character may be added later, or only in some states of the level: wait until it is in the level
			var who := String(s.get("who", "")).replace("\"", "")
			main.append_array(["int nDcoteHere;", "nDcoteHere = 0;", "while (nDcoteHere == 0)", "{", "    Wait(0.5F);",
				"    nDcoteHere = IsCharacterAliveAndActive(\"%s\");" % who, "}", "Character cDcoteWho;",
				"cDcoteWho = GetCharacterByName(\"%s\");" % who])
			main.append_array(lib_lines(s, main_rel.get_base_dir().get_base_dir(), "cDcoteWho"))
		"bodies":
			var target := String(s.get("target", "")).replace("\\", "/").split("/")
			var level := String(target[2]) if target.size() > 2 else ""
			main.append_array(body_lines(body_names(work, level), int(_f(s, "keep", 0.0)), level))
	r[main_rel] = main
	return r


## The global int a looping sound's handle is kept in: "Loop04790Handle". Used for a sound its bank loops.
static func loop_handle(s: Dictionary) -> String:
	return "Loop%sHandle" % safe(String(s.get("sound", "")).get_file().get_basename(), "Sound")


## The global int that ends a loop the script repeats: "Loop04790Stop", set to 1.
static func loop_stop(s: Dictionary) -> String:
	return "Loop%sStop" % safe(String(s.get("sound", "")).get_file().get_basename(), "Sound")


## Whether the sound's XACT bank loops it by itself (dcotemod sound info, "loops").
static func bank_loops(s: Dictionary) -> bool:
	return bool(Global.sound_info.get(String(s.get("sound", "")), {}).get("loops", false))


## The line that stops a looping sound added, for a script of your own.
static func stop_line(s: Dictionary) -> String:
	if bank_loops(s):
		# the handle in a variable first: a call passed straight into another loses its result in the game
		var h := loop_handle(s)
		return "int n%s; n%s = D_GetGlobalInt(\"%s\"); D_StopSound(n%s, 1F);" % [h, h, h, h]
	return "D_SetGlobalInt(\"%s\", 1);" % loop_stop(s)


## The RunScript line that starts a thing added.
static func run_line(s: Dictionary, main_rel: String) -> String:
	return "RunScript(\"%s\", 1F, 3);   // %s %s" % [script_name(main_rel), describe(s), MARK]


## Why a set-up line copied from another character's start script is not safe on a new one ("" when it is): the
## script it runs (a few calls deep) talks to other characters by name or changes the level's story. Those scripts
## were written for that one character at that point in the story; run again on a spawn they can kill, move or
## re-add characters the level already has, which is how the game crashes.
const STORY_CALLS := ["D_SetGlobal", "AddCharacter", "Kill(", "KillCharacter", "DeactivateCharacter", "RemoveCharacter",
	"D_LoadLevel", "LoadLevel", "D_ChangeLevel", "D_EndLevel", "D_SaveCheckpoint", "CreateModel"]

static func unsafe_reason(work: String, line: String, depth: int = 0, seen: Dictionary = {}) -> String:
	var rx := RegEx.create_from_string("\"([^\"]+\\.hfs)\"")
	var m := rx.search(line)
	if m == null:
		return ""
	var rel := script_file(work, m.get_string(1))
	if rel == "" or seen.has(rel):
		return ""
	seen[rel] = true
	var text := TextCodec.read_file(work.path_join(rel))
	var by_name := RegEx.create_from_string("(?:D_)?GetCharacterByName\\(\\s*\"([^\"]*)\"")
	for n in by_name.search_all(text):
		if n.get_string(1).to_lower() != "player":
			return "talks to other characters by name"
	for call in STORY_CALLS:
		if text.contains(call):
			return "changes the level's story"
	if depth < 3:
		for l in text.split("\n"):
			var why := unsafe_reason(work, l, depth + 1, seen)
			if why != "":
				return why
	return ""


## The project file of a script named as scripts name it ("01_HOUSE/x.hfs" -> "src/scripts/01_house/x.hfs"); "" if none.
static func script_file(work: String, name: String) -> String:
	var p := name.replace("\\", "/")
	for top in ["src/scripts/", "src/gamescripts/"]:
		for cand in [p.to_lower(), p]:
			var parts := String(cand).split("/")
			parts[0] = parts[0].to_lower()
			var rel: String = top + "/".join(parts)
			if FileAccess.file_exists(work.path_join(rel)):
				return rel
	return ""


## How scripts name a script: its path under src/scripts, the level folder in capitals ("01_HOUSE/dcote/x.hfs").
static func script_name(rel: String) -> String:
	var p := rel.replace("\\", "/")
	for top in ["src/scripts/", "src/gamescripts/"]:
		if p.begins_with(top):
			p = p.substr(top.length())
	var parts := p.split("/")
	parts[0] = parts[0].to_upper()
	return "/".join(parts)


## Where the RunScript line goes in target: at the end of the level's main script, after all its setup,
## at the top of an event script. Line index (0: the top).
static func insert_at(work: String, target: String, when: String) -> int:
	var at := 0
	if when == "level":
		# at the end of the level's main script, after its own setup: its action nodes, its characters, the player.
		# Run before that (just past D_CloseLoadingScreen), a spawn, a look or a sound reaches things not made yet
		# and the game crashes. The game starts its own intro there too (RunScript Play_Intro, last)
		var lines := text_of(work, target).split("\n")
		at = lines.size()
		while at > 0 and lines[at - 1].strip_edges() == "":
			at -= 1
	return at


## The ResourceID line for a spawn (see build): from the folder of the character it behaves like, else of a character
## of the level made with the same body (the same variant first), else of any character of the level. "" when none.
static func resource_id_for(work: String, s: Dictionary, like_rel: String, model: Array) -> String:
	var rid_rx := RegEx.create_from_string("SetStatusInt\\(\\s*Me\\s*,\\s*\"ResourceID\"\\s*,\\s*\\d+\\s*\\)\\s*;")
	var folders := []
	if like_rel != "":
		folders.append(like_rel.get_base_dir())
	var target := String(s.get("target", "")).replace("\\", "/").split("/")
	if target.size() > 2:
		var level := String(s.get("part", "")) if String(s.get("part", "")) != "" else target[2]
		var made := character_models(work, level)
		var keys := index(work, level)
		var body := "%s/%s" % [model[1], maxi(int(model[2]) - 1, 0)] if model.size() > 2 else ""
		var same_body := []
		var others := []
		for key: String in made:
			var rel := String(keys.get(key, ""))
			if rel == "":
				continue
			if String(made[key]) == body:
				folders.append(rel.get_base_dir())
			elif body != "" and String(made[key]).get_slice("/", 0) == body.get_slice("/", 0):
				same_body.append(rel.get_base_dir())
			else:
				others.append(rel.get_base_dir())
		others.sort()
		folders.append_array(same_body)
		folders.append_array(others)
	for dir: String in folders:
		if not DirAccess.dir_exists_absolute(work.path_join(dir)):
			continue
		for f in DirAccess.get_files_at(work.path_join(dir)):
			if f.get_extension().to_lower() != "hfs":
				continue
			var m := rid_rx.search(TextCodec.read_file(work.path_join(dir.path_join(f))))
			if m:
				return m.get_string()
	return ""


## The model each character of the level is added with: its start script (as scripts name it, lower case, with /)
## -> "class/variant" (the variant as CreateModel takes it, from 0), from the AddCharacter and CreateModel lines.
static func character_models(work: String, level: String) -> Dictionary:
	var add_rx := RegEx.create_from_string("AddCharacter\\(\\s*\"[^\"]+\"\\s*,\\s*\"([^\"]+)\"\\s*,\\s*\"([^\"]+)\"\\s*\\)")
	var cm_rx := RegEx.create_from_string("CreateModel\\(\\s*\"([^\"]+)\"\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)")
	var var_rx := RegEx.create_from_string("AddCharacter\\(\\s*\"[^\"]+\"\\s*,\\s*(\\w+)\\s*,\\s*\"([^\"]+)\"\\s*\\)")
	var texts := []
	var models := {}
	for rel: String in index(work, level).values():
		var t := text_of(work, rel)
		if t.contains("AddCharacter") or t.contains("CreateModel"):
			texts.append(t)
			for m in cm_rx.search_all(t):
				models[m.get_string(1).to_lower()] = "%s/%s" % [m.get_string(2), m.get_string(3)]
	var r := {}
	for t: String in texts:
		for m in add_rx.search_all(t):
			var cv := String(models.get(m.get_string(1).to_lower(), ""))
			if cv != "":
				r[m.get_string(2).replace("\\", "/").to_lower()] = cv
		# a model picked at run time (06_REFINERY): szVar = D_AppendToString("HybridModel", number), then
		# AddCharacter("Name", szVar, ...): any model of the level made under that prefix
		for m in var_rx.search_all(t):
			var pm := RegEx.create_from_string("\\b%s\\s*=\\s*D_AppendToString\\(\\s*\"([^\"]+)\"" % m.get_string(1)).search(t)
			if pm == null:
				continue
			var prefix := pm.get_string(1).to_lower()
			var keys := models.keys()
			keys.sort()
			for k: String in keys:
				if k.begins_with(prefix):
					r[m.get_string(2).replace("\\", "/").to_lower()] = models[k]
					break
	return r


## Every place the RunScript line goes in target, last first: [line index, indent]. For the level starting, the end
## of its main script and also just before each Exit() that ends a branch after the level is set up (a
## D_CloseLoadingScreen earlier in that branch): many main scripts end each of their states with Exit()
## (02_STREETS_ONE on a first visit, 05, 06, 07, 09), and a line only at the end never ran there. Only one of them
## runs each time, as Exit() ends the script. An Exit() before the loading screen closes is left alone: things
## started that early reach characters not made yet.
static func insert_points(work: String, target: String, when: String) -> Array:
	var end := insert_at(work, target, when)
	if when != "level":
		return [[end, ""]]
	var lines := text_of(work, target).split("\n")
	var r := []
	var set_up := [false]   # per open block: the loading screen closed earlier in it or a block around it
	var last_exit := -1
	for i in lines.size():
		var t := lines[i].strip_edges()
		if t == "" or t.begins_with("//"):
			continue
		last_exit = -1
		if t == "{":
			set_up.append(set_up[-1])
			continue
		if t == "}":
			if set_up.size() > 1:
				set_up.pop_back()
			continue
		if t.contains("D_CloseLoadingScreen"):
			set_up[-1] = true
		if t.begins_with("Exit()"):
			if set_up.size() == 1:
				last_exit = i
			if set_up[-1]:
				r.append([i, lines[i].substr(0, lines[i].length() - lines[i].strip_edges(true, false).length())])
	if last_exit < 0:   # after a last top-level Exit(), the end is never reached (the line before it is there)
		r.append([end, ""])
	r.reverse()
	return r


## Puts line at every place insert_points gives, last first. [the first line number (1-based), error or ""].
static func _insert_all(work: String, target: String, when: String, line: String) -> Array:
	var points := insert_points(work, target, when)
	for p: Array in points:
		var e := _insert(work, target, int(p[0]), String(p[1]) + line)
		if e != "":
			return [0, e]
	return [int(points[-1][0]) + 1, ""]


## The part of a level in parts a thing is added to ("02_STREETS_ONE_PT1"), or "" for a level of one part.
static func part_of(work: String, level: String) -> String:
	var folder := level_folder(work, level)
	if folder == "" or folder.get_file().to_lower() == level.to_lower():
		return ""
	return level.to_upper()


## What can start a thing added: [label, "level" | "script", rel]: the level starting (its main script), then each
## script of the level that answers an event.
static func starts(work: String, level: String, folder: String) -> Array:
	var files := index(work, level)
	var r := [["When the level starts", "level", main_script(work, folder)]]
	var seen := {}
	var trig := ScriptMarkers.triggers_cached(work, level)
	var more := []
	for key: String in trig:
		if not files.has(key) or seen.has(key):
			continue
		for e: Dictionary in trig[key]:
			if e["how"] == "event":
				seen[key] = true
				more.append(["When event \"%s\" fires (%s)" % [e["name"], key.get_file()], "script", files[key]])
				break
	more.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).naturalnocasecmp_to(b[0]) < 0)
	return r + more


## The characters the level's scripts add: [[name, start script rel]], sorted.
static func characters(work: String, level: String) -> Array:
	var files := index(work, level)
	var r := []
	var seen := {}
	var trig := ScriptMarkers.triggers_cached(work, level)
	for key: String in trig:
		for e: Dictionary in trig[key]:
			if e["how"] == "character" and files.has(key) and not seen.has(String(e["name"]).to_lower()):
				seen[String(e["name"]).to_lower()] = true
				r.append([e["name"], files[key]])
	r.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).naturalnocasecmp_to(b[0]) < 0)
	return r


## Every script of the level: script key -> work-relative path.
static func index(work: String, level: String) -> Dictionary:
	var r := {}
	for f: String in ScriptMarkers.folders_for(work, level):
		_index(work, f, r)
	return r


static func _index(work: String, rel: String, r: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(work.path_join(rel)):
		return
	for d in DirAccess.get_directories_at(work.path_join(rel)):
		_index(work, rel.path_join(d), r)
	for f in DirAccess.get_files_at(work.path_join(rel)):
		if f.get_extension().to_lower() == "hfs":
			r[ScriptMarkers.script_key(rel.path_join(f))] = rel.path_join(f)


## The level's own script folder: under src/scripts when it has one there, else under src/gamescripts.
static func level_folder(work: String, lvl: String) -> String:
	var all := ScriptMarkers.folders_for(work, lvl)
	for f: String in all:
		if f.begins_with("src/scripts/"):
			return f
	return all[0] if not all.is_empty() else ""


## The script the game runs for the level: the engine runs the level folder's PlayerConstructor.hfs on the player,
## and that starts the level's own script (house1.hfs, Streets1.hfs, Refinery.hfs, which then starts one of many game
## parts). The last script of the level folder it starts with RunScript; else main_script.
static func entry_script(work: String, folder: String) -> String:
	var files := {}
	for f in DirAccess.get_files_at(work.path_join(folder)):
		files[f.to_lower()] = folder.path_join(f)
	var pc := String(files.get("playerconstructor.hfs", ""))
	if pc != "":
		var run_rx := RegEx.create_from_string("RunScript\\(\\s*\"([^\"]+)\"")
		var lvl := folder.get_file().to_lower()
		var best := ""
		for m in run_rx.search_all(TextCodec.read_file(work.path_join(pc))):
			var parts := m.get_string(1).replace("\\", "/").to_lower().split("/")
			if parts.size() == 2 and parts[0] == lvl and files.has(parts[1]) and not parts[1].begins_with("playerconstructor"):
				best = files[parts[1]]
		if best != "":
			return best
	return main_script(work, folder)


## The level's main script: the one that adds the most characters (house1.hfs and the like), else the biggest
## script at the top of the folder.
static func main_script(work: String, folder: String) -> String:
	var best := ""
	var most := 0
	var stack := [folder]
	while not stack.is_empty():
		var rel: String = stack.pop_back()
		for d in DirAccess.get_directories_at(work.path_join(rel)):
			if d.to_lower() != "dcote":
				stack.append(rel.path_join(d))
		for f in DirAccess.get_files_at(work.path_join(rel)):
			if f.get_extension().to_lower() != "hfs":
				continue
			var n := TextCodec.read_file(work.path_join(rel.path_join(f))).count("AddCharacter(")
			if n > most:
				most = n
				best = rel.path_join(f)
	if best != "":
		return best
	var size := -1
	for f in DirAccess.get_files_at(work.path_join(folder)):
		if f.get_extension().to_lower() == "hfs":
			var s := TextCodec.read_file(work.path_join(folder.path_join(f))).length()
			if s > size:
				size = s
				best = folder.path_join(f)
	return best


## A free script path in folder: base + ".hfs", or base2.hfs, ...; taken: rels already chosen (lower case).
static func free_rel(work: String, folder: String, base: String, taken := {}) -> String:
	var n := 1
	while true:
		# lower case: the game finds scripts by lower-case names (see dcotemod build)
		var rel := folder.path_join(("%s%s.hfs" % [base, "" if n == 1 else str(n)]).to_lower())
		if not FileAccess.file_exists(work.path_join(rel)) and not taken.has(rel.to_lower()):
			return rel
		n += 1
	return ""


## The script's text: from the Scripts screen when it is open there (it may have changes not saved yet), else the file.
static func text_of(work: String, rel: String) -> String:
	var se := _editor()
	if se and se.has_method("open_text"):
		var t: String = se.open_text(rel)
		if t != "":
			return t
	return TextCodec.read_file(work.path_join(rel))


static func _editor() -> Node:
	var loop := Engine.get_main_loop()
	return (loop as SceneTree).get_first_node_in_group("script_editor") if loop is SceneTree else null


## Writes a whole script: in the Scripts screen when it is open there, else the file. "" or what went wrong.
static func write(work: String, rel: String, lines: PackedStringArray) -> String:
	var text := "\r\n".join(lines) + "\r\n"
	var se := _editor()
	if se and se.has_method("set_script_text"):
		return se.set_script_text(rel, text)
	return "" if TextCodec.write_file(work.path_join(rel), text) == OK else "could not write " + rel.get_file()


## The names the level's scripts use (skip: scripts not to count, a spawn's own when it is written again):
## {chars: lower-case character names (AddCharacter), models: lower-case model names (CreateModel), main_models:
## "class/variant" (as CreateModel has them) -> model name, for the models the level's main script makes}.
static func names_used(work: String, level: String, folder: String, skip: Array) -> Dictionary:
	var all := {}
	for f: String in ScriptMarkers.folders_for(work, level):
		_read_all(work, f, all)
	var skipped := skip.map(func(x: String) -> String: return x.to_lower())
	var add_rx := RegEx.create_from_string("AddCharacter\\(\\s*\"([^\"]*)\"")
	var cm_rx := RegEx.create_from_string("CreateModel\\(\\s*\"([^\"]*)\"\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)")
	var main := main_script(work, folder).to_lower()
	var r := {"chars": {}, "models": {}, "main_models": {}}
	for rel: String in all:
		if rel.to_lower() in skipped:
			continue
		var t: String = all[rel]
		for m in add_rx.search_all(t):
			r["chars"][m.get_string(1).to_lower()] = true
		for m in cm_rx.search_all(t):
			r["models"][m.get_string(1).to_lower()] = true
			if rel.to_lower() == main:
				var k := "%s/%s" % [m.get_string(2), m.get_string(3)]
				if not r["main_models"].has(k):
					r["main_models"][k] = m.get_string(1)
	return r


## The class/variant pairs ("18/0", as CreateModel has them) that the level's scripts make models of.
static func classes_made(work: String, level: String) -> Dictionary:
	var all := {}
	for f: String in ScriptMarkers.folders_for(work, level):
		_read_all(work, f, all)
	var cm_rx := RegEx.create_from_string("CreateModel\\(\\s*\"[^\"]*\"\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)")
	var r := {}
	for t: String in all.values():
		for m in cm_rx.search_all(t):
			r["%s/%s" % [m.get_string(1), m.get_string(2)]] = true
	return r


## Makes a spawn's names safe to use, as the game's scripts keep them: a character name no other script of the level
## adds (Visitor, Visitor2, ...), and a model: the one the level's main script makes of the same class and variant
## (reuse, as the game spawns many characters from one model), else a new one under a name nothing else uses.
static func unique_names(work: String, level: String, folder: String, s: Dictionary, own: Array) -> void:
	var used := names_used(work, level, folder, own)
	var name := String(s.get("name", "")).replace("\"", "").strip_edges()
	if name == "":
		name = "Visitor"
	var base := name
	var n := 1
	while used["chars"].has(name.to_lower()):
		n += 1
		name = "%s%d" % [base, n]
	s["name"] = name
	# always a model of its own: the level's own model of the same kind may only be made on some paths through its
	# main script (01_HOUSE makes its cultists' models in one branch), and AddCharacter with a model not made yet
	# crashes the game as the level loads
	var mname := safe(name, "Visitor") + "Model"
	var mbase := mname
	n = 1
	while used["models"].has(mname.to_lower()):
		n += 1
		mname = "%s%d" % [mbase, n]
	s["model_name"] = mname
	s["reuse"] = "0"


## Adds a thing: writes its scripts and the RunScript line. at: the point (cm). Returns {made: [rels], target, line}
## or {error}.
static func add(work: String, level: String, s: Dictionary, at: Vector3) -> Dictionary:
	var r := _add_one(work, level, s, at)
	if String(s.get("kind", "")) == "spawn" and not r.has("error"):
		refresh_bodies(work, level)   # its body stays too
	return r


static func _add_one(work: String, level: String, s: Dictionary, at: Vector3) -> Dictionary:
	var folder := level_folder(work, level)
	if folder == "":
		return {"error": "No script folder of %s in the project: reset the scripts (Project > Reset Scripts to the Game's)." % level}
	var own_error := _own_scripts_error(work, level, s)
	if own_error != "":
		return {"error": own_error}
	var dcote := folder.path_join("dcote")
	DirAccess.make_dir_recursive_absolute(work.path_join(dcote))
	var rels := []
	var taken := {}
	for b: String in base_names(s):
		var rel := free_rel(work, dcote, b, taken)
		taken[rel.to_lower()] = true
		rels.append(rel)
	var part := part_of(work, level)
	if part != "" and not String(s.get("kind", "")) in ["tweak", "bodies"]:   # a character is the same one in every part
		s["part"] = part
	else:
		s.erase("part")
	if String(s.get("hunt", "0")) == "1" or String(s.get("immune", "0")) == "1":
		var le := ensure_lib(work, level)
		if le != "":
			return {"error": le}
	if is_full_copy(work, s):
		return clone(work, level, s, at)
	if String(s.get("kind", "")) == "spawn":
		s.erase("clone")
		s.erase("at")
		unique_names(work, level, folder, s, [])
	if not s.has("target") or String(s["target"]) == "":
		var st: Array = starts(work, level, folder)[0]
		s["target"] = st[2]
		s["when"] = st[1]
	var texts := build(work, s, rels, at)
	for rel: String in rels:
		var e := write(work, rel, texts[rel])
		if e != "":
			return {"error": e}
	var target := String(s["target"])
	var ins := _insert_all(work, target, String(s.get("when", "script")), run_line(s, rels[0]))
	if ins[1] != "":
		return {"error": "Adding the RunScript line: " + ins[1], "made": rels}
	ScriptMarkers.clear_cache(level)
	return {"made": rels, "target": target, "line": ins[0]}


## Whether a spawn is made as a full copy of one of the level's numbered characters (all its scripts): not when idle.
static func is_full_copy(work: String, s: Dictionary) -> bool:
	return String(s.get("kind", "")) == "spawn" and String(s.get("idle", "0")) != "1" \
		and not clone_source(work, String(s.get("like", ""))).is_empty()


static func _own_scripts_error(work: String, level: String, s: Dictionary) -> String:
	if not is_full_copy(work, s):
		return ""
	var model: Array = s.get("model", [])
	if model.size() < 3:
		return "Choose a character model before copying its scripts."
	var source := script_name(String(s.get("like", ""))).replace("\\", "/").to_lower()
	var source_model := String(character_models(work, level).get(source, ""))
	var requested := "%d/%d" % [int(model[1]), maxi(int(model[2]) - 1, 0)]
	if source_model != requested:
		return "Its Own requires a confirmed match for this character model and variant. Choose a matching Behaves like entry or use Idle."
	if _added_at(work, level, String(s["like"])).is_empty():
		return "Studio couldn't find where this character is created and activated together. Use Idle for this spawn."
	return ""


# ---- a full copy of one of the level's characters -------------------------------------------------------

## A character a spawn can be a full copy of: one whose scripts are in a folder named for it with a number
## (01_HOUSE/Police/Police1): [folder rel, name prefix, number], or [] when like_rel is not one.
static func clone_source(work: String, like_rel: String) -> Array:
	if like_rel == "" or not FileAccess.file_exists(work.path_join(like_rel)):
		return []
	var dir := like_rel.get_base_dir()
	if dir.split("/").size() < 4:   # src/scripts/<level>/<character>: not the level's own folder
		return []
	var m := RegEx.create_from_string("^([A-Za-z_]*[A-Za-z_])(\\d+)$").search(dir.get_file())
	if m == null:
		return []
	return [dir, m.get_string(1), int(m.get_string(2))]


## Where the level adds the character whose entry script is like_rel: {rel, line (index), name, var, model, class,
## variant, indent} from an AddCharacter and its nearby ActivateCharacter in the same block.
static func _added_at(work: String, level: String, like_rel: String) -> Dictionary:
	var want := script_name(like_rel).to_lower().replace("\\", "/")
	var add_rx := RegEx.create_from_string("^(\\s*)(\\w+)\\s*=\\s*AddCharacter\\(\\s*\"([^\"]+)\"\\s*,\\s*\"([^\"]+)\"\\s*,\\s*\"([^\"]+)\"\\s*\\)")
	var files := index(work, level)
	for key: String in files:
		var rel: String = files[key]
		var text := text_of(work, rel)
		if not text.contains("AddCharacter"):
			continue
		var lines := text.split("\n")
		for i in lines.size():
			var m := add_rx.search(lines[i])
			if m == null or m.get_string(5).replace("\\", "/").to_lower() != want:
				continue
			var r := {"rel": rel, "line": i, "indent": m.get_string(1), "var": m.get_string(2), "name": m.get_string(3),
				"model": m.get_string(4), "class": -1, "variant": 0}
			var cm := RegEx.create_from_string("CreateModel\\(\\s*\"" + m.get_string(4) + "\"\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)").search(text)
			if cm:
				r["class"] = int(cm.get_string(1))
				r["variant"] = int(cm.get_string(2))
			var activate := RegEx.create_from_string("^\\s*ActivateCharacter\\(\\s*" + m.get_string(2) + "\\s*\\)\\s*;")
			for k in range(i + 1, mini(i + 8, lines.size())):
				var next := lines[k].strip_edges()
				if next.begins_with("{") or next.begins_with("}") or next.begins_with("if") or next.begins_with("Exit(") or next.contains("AddCharacter("):
					break
				if activate.search(lines[k]):
					r["line"] = k
					return r
	return {}


## Adds a spawn as a full copy of a character of the level: its whole script folder copied under the next free
## number (police1 -> police7), with the character's name changed everywhere in it (file names, the scripts it runs,
## the globals it keeps), its start point moved to at, and one line in the script that adds the original, right
## after it: the copy's globals set as the original's are, then CreateModel, AddCharacter and ActivateCharacter, as
## the game adds its own. Returns {made, target, line} or {error}.
static func clone(work: String, level: String, s: Dictionary, at: Vector3) -> Dictionary:
	var like_rel := String(s.get("like", ""))
	var src := clone_source(work, like_rel)
	var dir: String = src[0]
	var prefix: String = src[1]
	var n: int = src[2]
	var added := _added_at(work, level, like_rel)
	if added.is_empty():
		return {"error": "No script of %s adds the character that runs %s, so it can't be copied." % [level, like_rel.get_file()]}
	var parent := dir.get_base_dir()
	var used := names_used(work, level, level_folder(work, level), [])
	var num := n + 1
	while DirAccess.dir_exists_absolute(work.path_join(parent.path_join(prefix.to_lower() + str(num)))) \
			or used["chars"].has((prefix + str(num)).to_lower()):
		num += 1
	var rx := RegEx.create_from_string("(?i)(" + prefix + ")" + str(n) + "(?!\\d)")
	var new_dir := parent.path_join(prefix.to_lower() + str(num))
	var name := rx.sub(String(added["name"]), "${1}" + str(num), true)
	if name == String(added["name"]):
		name = String(added["name"]) + "_" + str(num)
	s["name"] = name
	s["clone"] = "1"
	s["target"] = added["rel"]
	s["at"] = "%s,%s,%s" % [ScriptMarkers._num(at.x), ScriptMarkers._num(at.y), ScriptMarkers._num(at.z)]
	# the copies, renamed
	var texts := {}
	var entry := ""
	for f in DirAccess.get_files_at(work.path_join(dir)):
		if f.get_extension().to_lower() != "hfs":
			continue
		var rel := new_dir.path_join(rx.sub(f, "${1}" + str(num), true).to_lower())
		texts[rel] = rx.sub(text_of(work, dir.path_join(f)).replace("\r\n", "\n"), "${1}" + str(num), true)
		if dir.path_join(f).to_lower() == like_rel.to_lower():
			entry = rel
	if entry == "":
		return {"error": "%s is not in %s." % [like_rel.get_file(), dir]}
	# where it starts: the places its start scripts (pre-start, start) teleport it to, all moved to at. The game
	# often puts a character at a holding place in pre-start and where it is seen in start. Its event scripts (a
	# later scene) keep theirs
	var moved := false
	var tp_rx := RegEx.create_from_string("TeleportToPosition\\(\\s*(\\w+)\\s*\\)")
	for rel: String in texts:
		if not rel.get_file().contains("start"):
			continue
		for tm in tp_rx.search_all(texts[rel]):
			var pm := RegEx.create_from_string("(\\b" + tm.get_string(1) + "\\s*=\\s*)MakePoint\\([^)]*\\)").search(texts[rel])
			if pm:
				texts[rel] = String(texts[rel]).replace(pm.get_string(), pm.get_string(1) + point(at))
				moved = true
	var start_pt := "moved" if moved else ""
	var made := []
	for rel: String in texts:
		var t: String = texts[rel]
		var lines := PackedStringArray(t.trim_suffix("\n").split("\n"))
		if rel == entry:
			lines.insert(0, settings_line(s))
			lines.insert(0, HEADER % describe(s))
			if start_pt == "":
				lines.append_array(["Point ptDcoteStart;", "ptDcoteStart = %s;" % point(at), "TeleportToPosition(ptDcoteStart);"])
			# hunting and can't be hurt: at the top, as the start script may end early with Exit(); the scripts wait
			# for it to finish its setup
			var extra := lib_lines(s, level_folder(work, level))
			for k in extra.size():
				lines.insert(2 + k, extra[k])
		DirAccess.make_dir_recursive_absolute(work.path_join(new_dir))
		var e := write(work, rel, lines)
		if e != "":
			return _failed_clone(work, level, entry, made, e)
		made.append(rel)
	# the line that adds it
	var main_rel: String = added["rel"]
	var main_text := text_of(work, main_rel)
	var parts := []
	var g_rx := RegEx.create_from_string("^\\s*D_SetGlobal(Int|Float|String)\\(\\s*\"([^\"]*)\"\\s*,\\s*(-?[\\d.]+F?|\"[^\"]*\")\\s*\\)\\s*;")
	var seen := {}
	for l in main_text.split("\n"):
		var gm := g_rx.search(l)
		if gm and rx.search(gm.get_string(2)) and not seen.has(gm.get_string(2)):
			seen[gm.get_string(2)] = true
			parts.append("D_SetGlobal%s(\"%s\", %s);" % [gm.get_string(1), rx.sub(gm.get_string(2), "${1}" + str(num), true), gm.get_string(3)])
	var model := String(added["model"])
	if int(added["class"]) >= 0:
		var mbase := RegEx.create_from_string("\\d+$").sub(model, "") + str(num)
		model = mbase
		var k := 2
		while used["models"].has(model.to_lower()):
			model = "%s_%d" % [mbase, k]
			k += 1
		parts.append("CreateModel(\"%s\", %d, %d);" % [model, int(added["class"]), int(added["variant"])])
	var cv := "cDcote" + safe(name, "Copy")
	parts.append_array(["Character %s;" % cv, "%s = AddCharacter(\"%s\", \"%s\", \"%s\");" % [cv, name, model, script_name(entry)],
		"ActivateCharacter(%s);" % cv])
	var part := String(s.get("part", ""))
	if part != "":
		var sv := "szDcote" + safe(name, "Copy")
		parts = ["String %s;" % sv, "%s = D_GetCurrentLevel();" % sv, "if (%s == \"%s\") {" % [sv, part]] + parts + ["}"]
	var line := String(added["indent"]) + " ".join(parts) + "   // %s %s" % [describe(s), MARK]
	var e := _insert(work, main_rel, int(added["line"]) + 1, line)
	if e != "":
		return _failed_clone(work, level, entry, made, "Adding the AddCharacter line: " + e)
	e = _clone_runs(work, level, dir, rx, num, name, s, texts)
	if e != "":
		return _failed_clone(work, level, entry, made, "Starting the copy's scripts: " + e)
	ScriptMarkers.clear_cache(level)
	return {"made": made, "target": main_rel, "line": int(added["line"]) + 2}


static func _failed_clone(work: String, level: String, entry: String, made: Array, error: String) -> Dictionary:
	var group := group_of(work, level, entry)
	if group.is_empty():
		group = {"starts": [], "files": made, "main": entry}
	var failures := remove(work, group)
	ScriptMarkers.clear_cache(level)
	return {"error": error + ("; cleanup: " + "; ".join(failures) if not failures.is_empty() else "")}


## Other scripts of the level start the original's scripts on it by name: 01_house's RunStartupScripts runs
## RunScriptEx(<Cultist1>, ".../Cultist1Start.hfs", ...), the script that puts a cultist where it is seen, arms it and
## sets its events. Without the same for the copy, the copy never shows up. Other scripts also give a character its
## events by name: SetEventResponseEx(<char>, "<event>", ".../X.hfs", ...). Each such line (a script of the
## original's folder, run on or given to a character) gets one after it that does the same for the copy with the
## copy's script. Police worked without this only because their own pre-start scripts start them. Returns an error, or "".
static func _clone_runs(work: String, level: String, dir: String, rx: RegEx, num: int, name: String, s: Dictionary, texts: Dictionary) -> String:
	var own := script_name(dir.path_join("x.hfs")).get_base_dir().to_lower() + "/"
	# 1 the function, 2 the arguments before the script (an event name), 3 the script, 4 the arguments after it
	var run_rx := RegEx.create_from_string("(?i)^\\s*(RunScriptEx|SetEventResponseEx)\\(\\s*\\w+\\s*,((?:\\s*(?:\"[^\"]*\"|\\w+)\\s*,)*?)\\s*\"([^\"]+\\.hfs)\"([^;]*)\\)\\s*;\\s*(?://.*)?$")
	var all := {}
	for folder: String in ScriptMarkers.folders_for(work, level):
		_read_all(work, folder, all)
	var k := 0
	for rel: String in all:
		var low := rel.to_lower()
		if low.get_base_dir() == dir.to_lower() or texts.has(rel):
			continue   # calls within the copied scripts were already renamed
		var lines := text_of(work, rel).replace("\r\n", "\n").split("\n")
		var at := []   # [line index, text], inserted from the bottom so the indexes hold
		for i in lines.size():
			var t := lines[i]
			if t.contains(MARK):
				continue
			for m in run_rx.search_all(t):
				var path := m.get_string(3).replace("\\", "/")
				if not path.to_lower().begins_with(own) or path.substr(own.length()).contains("/"):
					continue
				var copy_path := rx.sub(path, "${1}" + str(num), true)
				if not texts.keys().any(func(f: String) -> bool: return ScriptMarkers.script_key(f) == copy_path.to_lower()):
					continue
				k += 1
				var cv := "cDcote%sRun%d" % [safe(name, "Copy"), k]
				var indent := t.substr(0, t.length() - t.strip_edges(true, false).length())
				var before := m.get_string(2)
				at.append([i + 1, indent + "int %sActive; %sActive = IsCharacterAliveAndActive(\"%s\"); if (%sActive == 1) { Character %s; %s = GetCharacterByName(\"%s\"); %s(%s,%s \"%s\"%s); }   // %s of %s %s" % [
					cv, cv, name, cv, cv, cv, name, m.get_string(1), cv, before, copy_path, m.get_string(4),
					"start" if m.get_string(1).to_lower() == "runscriptex" else "event", describe(s), MARK]])
		at.reverse()
		for a: Array in at:
			var e := _insert(work, rel, int(a[0]), String(a[1]))
			if e != "":
				return e
	return ""


static func _insert(work: String, rel: String, at: int, text: String) -> String:
	var se := _editor()
	if se and se.has_method("insert_line"):
		return se.insert_line(rel, at, text)
	return insert_line_in_file(work.path_join(rel), at, text)


## Puts a line into a script file before line index at (0: the top).
static func insert_line_in_file(path: String, at: int, text: String) -> String:
	if not FileAccess.file_exists(path):
		return "%s is missing" % path.get_file()
	var whole := TextCodec.read_file(path)
	# split on \n, each line keeping its own \r: a file can mix line endings, and splitting on \r\n then puts the
	# line at the wrong place (the end)
	var lines := whole.split("\n")
	lines.insert(clampi(at, 0, lines.size()), text + ("\r" if whole.contains("\r\n") else ""))
	if TextCodec.write_file(path, "\n".join(lines)) != OK:
		return "could not write " + path.get_file()
	return ""


## Takes one line out of a script file that isn't open (old: what it must still be). "" or what went wrong.
static func remove_line_in_file(path: String, line: int, old: String) -> String:
	if not FileAccess.file_exists(path):
		return "%s is missing" % path.get_file()
	var lines := TextCodec.read_file(path).split("\n")   # keeping each line's own \r: files can mix line endings
	if line < 1 or line > lines.size() or lines[line - 1].trim_suffix("\r") != old:
		return "line %d of %s has changed" % [line, path.get_file()]
	lines.remove_at(line - 1)
	if TextCodec.write_file(path, "\n".join(lines)) != OK:
		return "could not write " + path.get_file()
	return ""


static func _remove_line(work: String, rel: String, line: int, old: String) -> String:
	var se := _editor()
	if se and se.has_method("remove_line"):
		return se.remove_line(rel, line, old)
	return remove_line_in_file(work.path_join(rel), line, old)


# ---- finding ------------------------------------------------------------------------------------------

## Everything added to the level: [{main (rel), files: [rels], settings: {} (none for one made before settings were
## kept), what, at (cm, or null), starts: [[rel, line, text]]}].
static func groups(work: String, level: String) -> Array:
	var made := {}   # rel -> text, of every script the Studio made in the level's dcote folders
	var all := {}    # every script of the level: rel -> text
	for folder: String in ScriptMarkers.folders_for(work, level):
		_read_all(work, folder, all)
	for rel: String in all:
		var parts := rel.to_lower().split("/")
		if parts.size() > 1 and parts[parts.size() - 2] == "dcote" and String(all[rel]).begins_with(HEADER_START):
			made[rel] = all[rel]
	var copies := {}   # a full copy's entry script -> its folder's scripts
	for rel: String in all:
		if String(all[rel]).begins_with(HEADER_START) and not made.has(rel):
			var sl := String(all[rel]).split("\n")
			if sl.size() > 1 and String(parse_settings(sl[1]).get("clone", "")) == "1":
				copies[rel] = all.keys().filter(func(o: String) -> bool: return o.get_base_dir() == rel.get_base_dir())
	# the scripts another made script names (a spawn's start script) belong to that one
	var owned := {}
	var r := []
	for rel: String in made:
		for other: String in made:
			if other != rel and String(made[rel]).to_lower().contains(script_name(other).to_lower()):
				owned[other] = rel
	for rel: String in copies:
		made[rel] = all[rel]
	for rel: String in made:
		if owned.has(rel):
			continue
		var text: String = made[rel]
		var lines := text.split("\n")
		var s := parse_settings(lines[1]) if lines.size() > 1 else {}
		var g := {"main": rel, "files": [rel], "settings": s, "starts": []}
		for other: String in owned:
			if owned[other] == rel:
				g["files"].append(other)
		for other: String in copies.get(rel, []):
			if other != rel:
				g["files"].append(other)
		var first := lines[0].strip_edges()
		g["what"] = first.substr(first.find(":") + 1).strip_edges() if first.contains(":") else rel.get_file()
		g["at"] = null
		var spawn := String(s.get("kind", "")) == "spawn"
		var placement := RegEx.create_from_string("\\bpt(?:Dcote)?Start\\s*=\\s*" + ScriptMarkers._rx_make.get_pattern()) if spawn else null
		for f: String in g["files"]:
			var content := String(all.get(f, ""))
			var m: RegExMatch = placement.search(content) if spawn else ScriptMarkers._rx_make.search(content)
			if m:
				g["at"] = Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3)))
				break
		if g["at"] == null and String(s.get("at", "")).split(",").size() == 3:
			var a := String(s["at"]).split(",")
			g["at"] = Vector3(float(a[0]), float(a[1]), float(a[2]))
		if g["at"] == null and spawn and String(s.get("clone", "")) != "1":
			for f: String in g["files"]:
				var m := ScriptMarkers._rx_make.search(String(all.get(f, "")))
				if m:
					g["at"] = Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3)))
					break
		# the line that starts it: RunScript("<it>" for most, AddCharacter(..., "<it>") for a full copy
		# (and for a full copy, the lines that start its other scripts on it: RunScriptEx(..., "<one of its scripts>")
		var calls := ["\"%s\"" % script_name(rel).to_lower()] if copies.has(rel) else ["runscript(\"%s\"" % script_name(rel).to_lower()]
		if copies.has(rel):
			for f: String in g["files"]:
				if f != rel:
					calls.append("\"%s\"" % script_name(f).to_lower())
		for src: String in all:
			var sl := String(all[src]).split("\n")
			for i in sl.size():
				var t := sl[i].trim_suffix("\r")
				if not t.contains(MARK):
					continue
				var tl := t.to_lower().replace(" ", "")
				if calls.any(func(c: String) -> bool: return tl.contains(c.replace(" ", ""))):
					g["starts"].append([src, i + 1, t])
		r.append(g)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["main"]).naturalnocasecmp_to(b["main"]) < 0)
	return r


static func _read_all(work: String, rel: String, out: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(work.path_join(rel)):
		return
	for d in DirAccess.get_directories_at(work.path_join(rel)):
		_read_all(work, rel.path_join(d), out)
	for f in DirAccess.get_files_at(work.path_join(rel)):
		if f.get_extension().to_lower() == "hfs":
			var p := rel.path_join(f)
			out[p] = text_of(work, p)


## The change made to one of the level's characters (by name), or {}.
static func tweak_of(groups_: Array, who: String) -> Dictionary:
	for g: Dictionary in groups_:
		var st: Dictionary = g["settings"]
		if String(st.get("kind", "")) == "tweak" and String(st.get("who", "")).to_lower() == who.to_lower():
			return g
	return {}


## Turns hunting ("hunt") or can't be hurt ("immune") on or off for one of the level's characters: the change is
## added, written again, or taken out when nothing is left on. Returns the errors.
static func set_tweak(work: String, level: String, who: String, key: String, on: bool) -> Array:
	var g := tweak_of(groups(work, level), who)
	var s: Dictionary = (g["settings"] as Dictionary).duplicate() if not g.is_empty() else {"kind": "tweak", "who": who}
	s[key] = "1" if on else "0"
	if String(s.get("hunt", "0")) != "1" and String(s.get("immune", "0")) != "1":
		var errs := remove(work, g) if not g.is_empty() else []
		ScriptMarkers.clear_cache(level)
		return errs
	if g.is_empty():
		var r := add(work, level, s, Vector3.ZERO)
		return [r["error"]] if r.has("error") else []
	return change(work, level, g, s)


# ---- bodies after death --------------------------------------------------------------------------------
# A character that dies is not removed: the engine fades its model out (CoCCharactersBlendController, the same one
# SetVisibility uses) when its death animation reaches a note for it, over what is left of 5 s from the death, and the
# body stays in the level, active and invisible. So a script that sets a dead character visible again (SetVisibility,
# 1) while that fade runs keeps the body. The game's own scripted fades (StartDeathFade, then DeactivateCharacter) are
# left alone: those characters are not watched.

## How often the watcher looks (s), and how long it holds a new body visible (ticks): past the end of any death fade.
const BODY_TICK := 0.2
const BODY_HOLD := 75
const BODY_REVISION := "2"
const BODY_STORY_FLAGS := {"01_house": {"Police2": "Police2_Dead"}}


## The level's characters whose bodies the watcher keeps: every AddCharacter name in its scripts (Studio spawns too),
## less those a script fades out itself (StartDeathFade on them, by name or as Me in their own folder).
static func body_names(work: String, level: String) -> Array:
	if level == "":
		return []
	var add_rx := RegEx.create_from_string("AddCharacter\\(\\s*\"([^\"]+)\"\\s*,\\s*[^,]+,\\s*\"([^\"]+)\"\\s*\\)")   # the model may be a variable
	var by_rx := RegEx.create_from_string("GetCharacterByName\\(\\s*\"([^\"]+)\"\\s*\\)")
	var fade_rx := RegEx.create_from_string("StartDeathFade\\(\\s*(?:GetCharacterByName\\(\\s*\"([^\"]+)\"\\s*\\)|([A-Za-z_][A-Za-z_0-9]*))\\s*\\)")
	var names := {}
	var start_dirs := {}
	var fading := []
	for rel: String in index(work, level).values():
		var source := text_of(work, rel)
		if not source.contains("AddCharacter") and not source.contains("StartDeathFade"):
			continue
		var t := "\n".join(Array(source.split("\n")).map(ScriptRefs._code))
		if t.contains("AddCharacter"):
			for m in add_rx.search_all(t):
				var n := m.get_string(1)
				names[n.to_lower()] = n
				start_dirs[n.to_lower()] = m.get_string(2).replace("\\", "/").get_base_dir().to_lower()
		if t.contains("StartDeathFade"):
			fading.append([rel.replace("\\", "/").to_lower(), t])
	var skip := {}
	for f: Array in fading:
		var source := String(f[1])
		for fade: RegExMatch in fade_rx.search_all(source):
			var target := fade.get_string(2)
			if not fade.get_string(1).is_empty():
				skip[fade.get_string(1).to_lower()] = true
				continue
			if target.nocasecmp_to("Me") != 0:
				var assignment := RegEx.create_from_string("\\b"+ target + "\\s*=\\s*" + by_rx.get_pattern())
				var matches := assignment.search_all(source, 0, fade.get_start())
				if not matches.is_empty():
					skip[matches[-1].get_string(1).to_lower()] = true
				continue
			for n: String in start_dirs:
				if start_dirs[n] != "" and String(f[0]).contains("/" + String(start_dirs[n]) + "/"):
					skip[n] = true
	var r := []
	for n: String in names:
		if not skip.has(n):
			r.append(names[n])
	r.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return r


## Keep combat corpses, and story deaths where a known flag replaces the engine's death state.
## A name that disappears or becomes alive again (waves reuse names) starts over.
static func body_lines(names: Array, keep: int, level := "") -> PackedStringArray:
	var r := PackedStringArray(["int nDcoteThere;", "Character cDcoteBody;", "int nDcotePulse;", "nDcotePulse = 0;"])
	for k in names.size():
		r.append_array(["int nDcoteDead%d;" % k, "nDcoteDead%d = 0;" % k])
	if names.is_empty():
		r.append("Print(\"No characters to keep the bodies of\");")
		return r
	var keep_ticks := int(round(keep / BODY_TICK)) if keep > 0 else 0
	var flags: Dictionary = BODY_STORY_FLAGS.get(level.to_lower(), {})
	r.append_array(["Print(\"DCoTE Bodies After Death watcher started\");",
		"while (1)", "{", "    Wait(%sF);" % ScriptMarkers._num(BODY_TICK),
		"    nDcotePulse = nDcotePulse + 1;", "    if (nDcotePulse >= 5) { nDcotePulse = 0; }"])
	for k in names.size():
		var n := String(names[k]).replace("\"", "")
		var v := "nDcoteDead%d" % k
		r.append_array([
			"    nDcoteThere = DoesCharacterExist(\"%s\");" % n,
			"    if (nDcoteThere == 1)", "    {",
			"        cDcoteBody = GetCharacterByName(\"%s\");" % n,
			"        nDcoteThere = IsCharacterDead(cDcoteBody);"])
		if flags.has(n):
			r.append_array(["        if (D_GetGlobalInt(\"%s\") == 1)" % flags[n],
				"        {", "            nDcoteThere = 1;", "        }"])
		r.append_array(["    }", "    if (nDcoteThere == 1)", "    {",
			"        if (%s == 0) { Print(\"DCoTE body detected: %s\"); }" % [v, n],
			"        if (%s <= %d) { %s = %s + 1; }" % [v, maxi(BODY_HOLD, keep_ticks), v, v]])
		var still_kept := "%s < %d && " % [v, keep_ticks] if keep_ticks > 0 else ""
		r.append_array(["        if (%s(%s <= %d || nDcotePulse == 0))" % [still_kept, v, BODY_HOLD],
			"        {", "            SetVisibility(cDcoteBody, 1, 0.1F);", "        }"])
		if keep_ticks > 0:
			r.append_array(["        if (%s == %d)" % [v, keep_ticks], "        {",
				"            SetVisibility(cDcoteBody, 0, 5F);", "        }"])
		r.append_array(["    }", "    else", "    {", "        %s = 0;" % v, "    }"])
	r.append("}")
	return r


## The level's bodies setting (a thing added of kind "bodies"), or {}.
static func bodies_of(groups_: Array) -> Dictionary:
	for g: Dictionary in groups_:
		if String((g["settings"] as Dictionary).get("kind", "")) == "bodies":
			return g
	return {}


## Sets how long the level's bodies stay: -1 as the game does (the setting taken out), 0 for good, else seconds.
static func set_bodies(work: String, level: String, keep: int) -> Array:
	var g := bodies_of(groups(work, level))
	if keep < 0 or body_names(work, level).is_empty():   # no characters (09_REEF): nothing to watch
		var errs := remove(work, g) if not g.is_empty() else []
		ScriptMarkers.clear_cache(level)
		return errs
	var folder := level_folder(work, level)
	if folder == "":
		return ["No script folder of %s in the project." % level]
	var s := {"kind": "bodies", "keep": str(keep), "body_revision": BODY_REVISION, "target": entry_script(work, folder), "when": "level"}
	if g.is_empty():
		var r := add(work, level, s, Vector3.ZERO)
		return [r["error"]] if r.has("error") else []
	return change(work, level, g, s)


## The playable levels of the project (01_HOUSE to 10_AIR_FILLED_TUNNELS): its src/scripts folders named NN_...
static func game_levels(work: String) -> Array:
	var r := []
	var root := work.path_join("src/scripts")
	if not DirAccess.dir_exists_absolute(root):
		return r
	var rx := RegEx.create_from_string("^\\d\\d_")
	for d in DirAccess.get_directories_at(root):
		if rx.search(d):
			r.append(d.to_upper())
	r.sort()
	return r


## The project's Bodies After Death setting (Settings screen): every playable level gets the watcher with keep
## (-1: taken out everywhere). Levels that already match are left alone, unless all is set. Returns the errors.
static func apply_bodies(work: String, keep: int, all := false) -> Array:
	var errs := []
	for level: String in game_levels(work):
		var g := bodies_of(groups(work, level))
		if keep < 0 and g.is_empty():
			continue
		var settings: Dictionary = g.get("settings", {})
		if not all and keep >= 0 and settings.get("keep") == str(keep) and settings.get("body_revision") == BODY_REVISION:
			continue
		for e: String in set_bodies(work, level, keep):
			errs.append("%s: %s" % [level, e])
	return errs


## Writes the bodies watcher again (when there is one), so it knows characters added since.
static func refresh_bodies(work: String, level: String) -> Array:
	var g := bodies_of(groups(work, level))
	if g.is_empty():
		return []
	return change(work, level, g, (g["settings"] as Dictionary).duplicate())


## The thing added that a script belongs to (any of its scripts), or {}.
static func group_of(work: String, level: String, rel: String) -> Dictionary:
	rel = rel.replace("\\", "/").to_lower()
	for g: Dictionary in groups(work, level):
		for f: String in g["files"]:
			if f.to_lower() == rel:
				return g
	return {}


# ---- written by an older Studio --------------------------------------------------------------------

## Why a thing added differs from what this version of the Studio writes for the same settings ("" when it doesn't,
## or when it can't be written again: one made before settings were kept, a full copy, Bodies After Death). An older
## Studio wrote it (a fix since changes what it writes), or its scripts were changed by hand. change() with its own
## settings writes it again.
static func stale_reason(work: String, level: String, g: Dictionary) -> String:
	var s: Dictionary = (g["settings"] as Dictionary).duplicate(true)
	var kind := String(s.get("kind", ""))
	if s.is_empty() or not kind in ORDER or String(s.get("clone", "")) == "1" or String(s.get("playhere", "")) == "1":
		return ""
	if kind == "spawn" and (g["at"] == null or is_full_copy(work, s)):
		return ""
	var rels: Array = (g["files"] as Array).duplicate()
	if kind == "spawn" and rels.size() < 2:
		return "its start script is missing"
	var part := part_of(work, level)
	if part != "":
		s["part"] = part
	else:
		s.erase("part")
	var texts := build(work, s, rels, g["at"] if g["at"] != null else Vector3.ZERO)
	for rel: String in texts:
		if _plain(text_of(work, rel)) != _plain("\n".join(texts[rel])):
			return "%s differs" % rel.get_file()
	var line := run_line(s, rels[0])
	var starts: Array = g["starts"]
	var target := String(s.get("target", ""))
	if target != "" and starts.size() < insert_points(work, target, String(s.get("when", "script"))).size():
		return "%s starts it in fewer places" % target.get_file()
	for st: Array in starts:
		if String(st[2]).strip_edges() != line.strip_edges() and not String(st[2]).strip_edges().begins_with("//"):
			return "the line that starts it differs"
	return ""


## A script's text for comparing: no \r, no spaces at line ends, no empty lines at the end.
static func _plain(text: String) -> String:
	var lines := Array(text.replace("\r", "").split("\n")).map(func(l: String) -> String: return l.strip_edges(false, true))
	while not lines.is_empty() and lines[-1] == "":
		lines.pop_back()
	return "\n".join(lines)


# ---- Play from Here ----------------------------------------------------------------------------------

## The seconds Play from Here waits after the level starts before it moves the player, so the level's own start
## (the scripts that put the player at its start) has run first.
const PLAY_HERE_DELAY := 1.0

## The settings of the temporary start Play from Here writes: the player is moved to its point a moment after the
## level starts and turns to look at look_cm (the game's centimetres).
static func play_here_settings(look_cm: Vector3) -> Dictionary:
	return {"kind": "player", "playhere": "1", "delay": ScriptMarkers._num(PLAY_HERE_DELAY),
		"look": "%s,%s,%s" % [ScriptMarkers._num(snappedf(look_cm.x, 0.01)), ScriptMarkers._num(snappedf(look_cm.y, 0.01)),
			ScriptMarkers._num(snappedf(look_cm.z, 0.01))]}


## The temporary starts Play from Here wrote in a level (normally none: each is taken out when the game closes).
static func play_here_groups(work: String, level: String) -> Array:
	return groups(work, level).filter(func(g: Dictionary) -> bool:
		return String((g["settings"] as Dictionary).get("playhere", "")) == "1")


## Takes every Play from Here start out of a level. Returns the errors.
static func remove_play_here(work: String, level: String) -> Array:
	var errors := []
	for g: Dictionary in play_here_groups(work, level):
		errors.append_array(remove(work, g))
	ScriptMarkers.clear_cache(level)
	return errors


# ---- changing and removing ---------------------------------------------------------------------------

## Takes a thing added out of the level: its RunScript line(s) and its scripts. Returns the errors.
static func remove(work: String, g: Dictionary) -> Array:
	var errors := []
	var starts_: Array = (g["starts"] as Array).duplicate()
	starts_.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and int(a[1]) > int(b[1])))
	for st: Array in starts_:   # bottom up in each script, so the line numbers above stay right
		var e := _remove_line(work, st[0], st[1], st[2])
		if e != "":
			errors.append(e)
	if not errors.is_empty():
		return errors
	var se := _editor()
	for f: String in g["files"]:
		if se and se.has_method("close_script"):
			se.close_script(f, true)
		if FileAccess.file_exists(work.path_join(f)) and DirAccess.remove_absolute(work.path_join(f)) != OK:
			errors.append("could not delete " + f.get_file())
	var dir := work.path_join(String(g["main"]).get_base_dir())
	if DirAccess.dir_exists_absolute(dir) and DirAccess.get_files_at(dir).is_empty() and DirAccess.get_directories_at(dir).is_empty():
		DirAccess.remove_absolute(dir)
	return errors


## Writes a thing added again with changed settings (its point stays where it is now). A changed trigger moves the
## RunScript line. Returns the errors.
static func change(work: String, level: String, g: Dictionary, s: Dictionary) -> Array:
	var errs := _change_one(work, level, g, s)
	if String(s.get("kind", "")) == "spawn":
		errs.append_array(refresh_bodies(work, level))   # a new name
	return errs


static func _change_one(work: String, level: String, g: Dictionary, s: Dictionary) -> Array:
	var old: Dictionary = g["settings"]
	if String(s.get("kind", "")) == "spawn" and g["at"] == null:
		return ["Could not determine the spawn's existing position. Its scripts were left unchanged."]
	var full_copy := is_full_copy(work, s)
	var own_error := _own_scripts_error(work, level, s)
	if own_error != "":
		return [own_error]
	var part := part_of(work, level)
	if part != "" and not String(s.get("kind", "")) in ["tweak", "bodies"]:
		s["part"] = part
	else:
		s.erase("part")
	if String(s.get("hunt", "0")) == "1" or String(s.get("immune", "0")) == "1":
		var le := ensure_lib(work, level)
		if le != "":
			return [le]
	if String(old.get("clone", "")) == "1" or full_copy:
		var errs := remove(work, g)
		if not errs.is_empty():
			return errs
		var at0: Vector3 = g["at"] if g["at"] != null else Vector3.ZERO
		var r := add(work, level, s, at0)
		if r.has("error"):
			errs.append(r["error"])
			var restored := add(work, level, old.duplicate(true), at0)
			if restored.has("error"):
				errs.append("Restoring the previous spawn: " + String(restored["error"]))
		ScriptMarkers.clear_cache(level)
		return errs
	var rels: Array = (g["files"] as Array).duplicate()
	if String(s.get("kind", "")) == "spawn" and rels.size() < 2:
		rels.append(free_rel(work, String(rels[0]).get_base_dir(), base_names(s)[1]))
	var at: Vector3 = g["at"] if g["at"] != null else Vector3.ZERO
	if String(s.get("kind", "")) == "spawn":
		unique_names(work, level, level_folder(work, level), s, rels)
	var texts := build(work, s, rels, at)
	var errors := []
	for rel: String in texts:
		var e := write(work, rel, texts[rel])
		if e != "":
			errors.append(e)
	# the RunScript lines are taken out and put in again: one made before the lines went in before each Exit() as
	# well gets them now
	var line := run_line(s, rels[0])
	var gone := {"starts": g["starts"], "files": [], "main": g["main"]}
	errors.append_array(remove(work, gone))
	var target := String(s.get("target", ""))
	if target != "":
		var ins := _insert_all(work, target, String(s.get("when", "script")), line)
		if ins[1] != "":
			errors.append(ins[1])
	ScriptMarkers.clear_cache(level)
	return errors
