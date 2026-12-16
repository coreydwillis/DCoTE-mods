## Where a level's scripts place things: every MakePoint(x, y, z) in the project's scripts of that level, sorted by
## what the script does with the point (puts the player there, spawns or walks a character, plays a sound, looks at
## it, stores it as a named point, ...). The Levels viewer shows them as see-through markers and can move them, which
## rewrites the numbers in the script (set_point). Points are in the game's units (centimetres, Z up). The project's
## own scripts are read, so an edited point shows where it now is; points that differ from the game's own scripts
## (compared with dcotemod originals) are marked as yours, and a character spawn of yours is a "new spawn".
extends RefCounted

## kind -> [name in the list, colour, what it is]
const KINDS := {
	"player": ["Player start / teleport", Color(0.3, 1.0, 0.45), "Where the player starts, is teleported, moves or glides to"],
	"character": ["Character spawn", Color(1.0, 0.32, 0.3), "Where a character is put (TeleportToPosition): a spawn point of the game's scripts"],
	"new": ["New spawn (yours)", Color(0.25, 0.9, 1.0), "A character spawn your scripts add or move: not in the game's own scripts"],
	"path": ["Walk-to point", Color(1.0, 0.6, 0.2), "Where a character is sent to walk or run (MoveToPosition)"],
	"sound": ["Sound source", Color(0.35, 0.65, 1.0), "Where a sound or a spoken line plays from"],
	"use": ["Use point", Color(0.65, 1.0, 0.3), "A spot the player can use (the use button): its script runs when they do. From the level file, not the scripts; moves with what it stands on"],
	"look": ["Look-at point", Color(1.0, 0.9, 0.3), "What a character or the camera turns to face"],
	"stored": ["Named point", Color(0.75, 0.45, 1.0), "A point stored under a name for other scripts (D_SetGlobalPoint)"],
	"script": ["Passed to a script", Color(0.9, 0.5, 0.85), "Handed to another script it starts (RunGameScriptEx), which uses it"],
	"shot": ["Gunfire", Color(1.0, 0.45, 0.6), "Where scripted shots come from or are aimed at (D_FireTracerBullet, D_FireBullet)"],
	"distance": ["Distance check", Color(0.4, 0.85, 0.8), "A place the script measures distance from (PointLength): something happens when the player or a character comes within range"],
	"push": ["Push", Color(1.0, 0.75, 0.5), "Where a push on the player or an object is aimed from or to (impulses and forces)"],
	"maths": ["Point maths", Color(0.55, 0.7, 0.75), "Taken from or added to another point for a use the Studio doesn't sort yet"],
	"unused": ["Unused point", Color(0.6, 0.6, 0.6), "Made by the script but never read: a leftover that does nothing"],
	"other": ["Other point", Color(0.8, 0.8, 0.8), "Used another way"],
}
## kind -> what the game does with such a point, for the Inspector: is it a spawn, a scripted walk, a sound, ...
const CONTEXT := {
	"player": "The player is put or moved here when the script runs: the start of the level, the end of a cutscene, a fall or a door to another area. Moving it changes where the player ends up.",
	"character": "A character appears here when the script runs: when the level starts or when an event fires (the player reaches a spot, someone dies, a cutscene ends). From here the character's own AI takes over; this is where it starts, not a patrol route.",
	"new": "A spawn your scripts add or moved: the game's own scripts don't put anyone here. It works like any other spawn when the script that has it runs.",
	"path": "A scripted walk: the character walks or runs here when the script runs, usually in a cutscene or a set piece (fleeing, opening a door, taking cover). Free movement in a fight uses the level's own navigation, not these points.",
	"sound": "A 3D sound or spoken line plays from here when the script runs, louder as the player gets near: a scream behind a door, footsteps, a radio, a voice in another room.",
	"look": "Where a character or the camera is told to face: framing a cutscene, a guard turning to the player, the player looking at something.",
	"stored": "Saved under a name for other scripts to read later (D_SetGlobalPoint): places enemies run to, search or patrol, checkpoints, or spots a later event uses. Moving it moves every use.",
	"script": "Handed to another script it starts (RunGameScriptEx), which decides what to do with it: often where a helper script spawns or sends someone.",
	"shot": "Scripted gunfire: the script takes one point from the other to get the direction of a shot (a tracer through a window, an enemy firing in a cutscene). One point is where the shot starts, the other where it is aimed. Moving it changes where the shot goes.",
	"distance": "The script measures how far the player or a character is from this place (PointLength) and acts when they are close enough or far enough: a line said as you approach, an enemy that notices you, a door that shuts behind you. Moving it moves where that happens.",
	"push": "The direction of a push (an impulse or force on the player or an object, such as a blast) comes from this point and another. Moving it changes which way the push goes.",
	"maths": "Taken from or added to another point for a use the Studio doesn't sort yet; see the script line.",
	"unused": "The script makes this point but never reads it: nothing is ever placed, walked to or played here, and moving it changes nothing in the game. The game's compiled scripts keep such leftovers (a point written and then replaced before use, or never passed to anything).",
	"other": "Used by a call the Studio doesn't sort yet; see the script line.",
	"use": "The player can use this spot (the use button, up close): look at a picture, press a button, read a note, open the save menu. The game runs this script when they do; many play a line Jack says about it. It comes from the level file (its DOBS chunk), not from a MakePoint. It moves with the item or room part it stands on, and can be dragged on its own or turned off; it can't be copied yet.",
}
## Event triggers (the spots and volumes that start events when the player walks in) are part of the level file,
## not the scripts; the scripts answer them with SetEventResponse("EventName", "script.hfs", delay).
const TRIGGER_NOTE := "What runs a script: an event (SetEventResponse, often a spot in the level the player walks into, or something happening such as a death), another script starting it (RunScript), or a character's own start script (AddCharacter)."

const FUNCS := {
	"D_PlayerTeleport": "player", "D_PlayerTeleportXb": "player", "D_PlayerMoveExt": "player", "D_PlayerGlideXb": "player",
	"D_PlayerGlideNoPhysicsXb": "player", "D_PlayerGlideNoRotate": "player", "D_PsSetStartPosition": "player",
	"D_PlayerApplyTimedForce": "player", "D_PlayerApplyForce": "player",
	"TeleportToPosition": "character", "TeleportToPositionEx": "character",
	"MoveToPosition": "path", "MoveToPositionEx": "path", "MoveToPositionWithoutSuspend": "path", "MoveToPositionExWithoutSuspend": "path",
	"D_PlaySoundPositional": "sound", "D_PlaySoundPositionalFade": "sound", "D_PlaySoundPositionalWait": "sound",
	"D_PlaySoundPositionalFadeWait": "sound", "LocationSay": "sound", "LocationSayWithoutSuspend": "sound",
	"LocationSayOverrideSubtitles": "sound", "LocationSayWithoutSuspendOverrideSubtitles": "sound",
	"PointAtLocation": "look", "CreateGlancePoint": "look", "D_GetAngleForCameraToFacePoint": "look", "D_PlayerLookAtPoint": "look",
	"D_PsSetLookAtPosition": "look",
	"D_SetGlobalPoint": "stored", "D_SetGlobalPointArrayEntry": "stored",
	"RunGameScriptEx": "script", "RunScriptEx": "script",
	"D_PointSubtract": "maths", "D_PointAdd": "maths", "D_PointGetX": "maths", "D_PointGetY": "maths", "D_PointGetZ": "maths",
}
## The short tag on a marker, by function (else by kind): "Player teleport", "Spawn", "Walks here", ...
const TAGS := {
	"D_PsSetStartPosition": "Player start", "D_PlayerTeleport": "Player teleport", "D_PlayerTeleportXb": "Player teleport",
	"D_PlayerMoveExt": "Player moves here", "D_PlayerGlideXb": "Player glides here", "D_PlayerGlideNoPhysicsXb": "Player glides here",
	"D_PlayerGlideNoRotate": "Player glides here", "D_PlayerApplyTimedForce": "Player pushed toward", "D_PlayerApplyForce": "Player pushed toward",
	"D_PsSetLookAtPosition": "Player looks here", "D_PlayerLookAtPoint": "Player looks here",
	"CreateGlancePoint": "Glance point", "D_GetAngleForCameraToFacePoint": "Camera faces",
}
const KIND_TAGS := {"use": "Use", "character": "Spawn", "new": "New spawn", "path": "Walks here", "sound": "Sound", "look": "Looks here",
	"stored": "Named point", "script": "Script point", "shot": "Gunfire", "distance": "Distance check", "push": "Push",
	"maths": "Point maths", "unused": "Unused", "other": "Point"}
## What turns someone after they are put somewhere: call -> what its argument is. A character's PointAt calls are
## orders like MoveToPosition, so the character turns and keeps facing that way until its AI moves it.
const FACE_FUNCS := {
	"PointAtLocation": "point", "PointAtAngle": "angle", "PointAtCharacter": "character",
	"D_PsSetLookAtPosition": "point", "D_PlayerLookAtPoint": "point",
}
## The kinds of points that put someone somewhere, and so can have a facing.
const FACE_KINDS := ["player", "character", "path"]
## The point variable Add writes for the way a new spawn faces: shown as the spawn's arrow, not as a marker of its own.
const FACE_VAR := "ptDcoteFace"
## The facing a character has when no script turns it: an actor's facing starts at 0, and the game makes the
## direction (sin, cos) from it, so 0 is the level's +Y. Not yet checked in the game.
const DEFAULT_FACE_DEG := 0.0

static var _rx_face := RegEx.create_from_string("\\b(PointAtLocation|PointAtAngle|PointAtCharacter|D_PsSetLookAtPosition|D_PlayerLookAtPoint)\\s*\\(")
static var _rx_number := RegEx.create_from_string("^-?[\\d.]+F?$")
## The line that turns a character another script put somewhere, written by Levels: it runs a small script of the
## level's dcotelib folder on the character (1 the character, 2 the script, 3 the degrees it turns it to).
static var _rx_face_run := RegEx.create_from_string("\\bRunScriptEx\\(\\s*(\\w+)\\s*,\\s*\"([^\"]*/dcotelib/face_[^\"]*\\.hfs)\"[^;]*\\)\\s*;\\s*// turned in Levels: faces (-?[\\d.]+) degrees")

## What the result of D_PointSubtract / D_PointAdd goes to -> the kind of the points it was made from
const MATHS_USES := {
	"D_FireTracerBullet": "shot", "D_FireTracerBulletNoNPC": "shot", "D_FireBullet": "shot", "D_FireBulletNoNPC": "shot",
	"PointLength": "distance",
	"D_RigidBodyApplyImpulse": "push", "D_PlayerApplyImpulse": "push", "D_PlayerApplyTimedForce": "push", "D_PlayerApplyForce": "push",
}
## The tag of a shot or push point by which side of the subtraction it is: D_PointSubtract(a, b) is the way from b to a
const SIDE_TAGS := {"shot": ["Shot aimed here", "Shot fired from"], "push": ["Push toward", "Push from"]}

static var _rx_point := RegEx.create_from_string("(\\w+)\\s*=\\s*MakePoint\\(\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*\\)")
static var _rx_make := RegEx.create_from_string("MakePoint\\(\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*\\)")
static var _rx_call := RegEx.create_from_string("(\\w+)\\s*\\(")
static var _rx_string := RegEx.create_from_string("\"([^\"]*)\"")
static var _rx_event := RegEx.create_from_string("SetEventResponse\\(\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*\\.hfs)\"")
static var _rx_run := RegEx.create_from_string("\\b(RunScript\\w*|RunGameScript\\w*)\\(\\s*(?:\\w+\\s*,\\s*)?\"([^\"]*\\.hfs)\"")
static var _rx_add := RegEx.create_from_string("AddCharacter\\(\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*\\.hfs)\"")


## The script folders of a level: its own name, or the name without "_PT1", or the folders with its number.
static func folders_for(work: String, level: String) -> Array:
	var name := level.to_lower()
	var base := RegEx.create_from_string("_pt\\d+$").sub(name, "")
	var r := []
	for top in ["src/gamescripts", "src/scripts"]:
		var dir := work.path_join(top)
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var found := ""
		for d in DirAccess.get_directories_at(dir):
			if d.to_lower() == name or d.to_lower() == base:
				found = d
		if found == "":
			for d in DirAccess.get_directories_at(dir):
				if d.substr(0, 3) == name.substr(0, 3) and name.substr(0, 2).is_valid_int():
					found = d
		if found != "":
			r.append(top.path_join(found))
	return r


## The key scripts use for each other: the path under src/scripts (or src/gamescripts), lower case, with /.
static func script_key(rel: String) -> String:
	var p := rel.replace("\\", "/").to_lower()
	for top in ["src/scripts/", "src/gamescripts/"]:
		if p.begins_with(top):
			return p.substr(top.length())
	return p


## What starts each script of a level: script key -> [{how: "event" | "run" | "character", name, from (rel), line}].
## Read from every script of the level's folders: SetEventResponse("Event", "x.hfs"), RunScript("x.hfs"), and
## AddCharacter("Name", "Model", "x.hfs") (the character's own start script).
static func triggers(work: String, level: String) -> Dictionary:
	var r := {}
	for folder: String in folders_for(work, level):
		_triggers_dir(work, folder, r)
	return r


static var _trigger_cache := {}   # level -> [msec read, triggers]


## triggers(), read again only when older than 20 seconds (the Inspector asks for it on every script picked).
static func triggers_cached(work: String, level: String) -> Dictionary:
	var c: Array = _trigger_cache.get(level.to_lower(), [])
	if c.is_empty() or Time.get_ticks_msec() - int(c[0]) > 20000:
		c = [Time.get_ticks_msec(), triggers(work, level)]
		_trigger_cache[level.to_lower()] = c
	return c[1]


## Forgets the triggers read for every level (another project's scripts).
static func clear_all() -> void:
	_trigger_cache.clear()


## Forgets the triggers read for a level (after the Studio wrote scripts to it).
static func clear_cache(level: String) -> void:
	_trigger_cache.erase(level.to_lower())


static func _triggers_dir(work: String, rel: String, r: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(work.path_join(rel)):   # a project whose scripts are still being copied
		return
	for d in DirAccess.get_directories_at(work.path_join(rel)):
		_triggers_dir(work, rel.path_join(d), r)
	for f in DirAccess.get_files_at(work.path_join(rel)):
		if f.get_extension().to_lower() != "hfs":
			continue
		var file := rel.path_join(f)
		var lines := _lines(work.path_join(file))
		for i in lines.size():
			var t := lines[i]
			if not (t.contains("SetEventResponse") or t.contains("RunScript") or t.contains("RunGameScript") or t.contains("AddCharacter")):
				continue
			for m in _rx_event.search_all(t):
				_add_trigger(r, m.get_string(2), {"how": "event", "name": m.get_string(1), "from": file, "line": i + 1})
			for m in _rx_run.search_all(t):
				_add_trigger(r, m.get_string(2), {"how": "run", "name": m.get_string(1), "from": file, "line": i + 1})
			for m in _rx_add.search_all(t):
				_add_trigger(r, m.get_string(3), {"how": "character", "name": m.get_string(1), "model": m.get_string(2), "from": file, "line": i + 1})


static func _add_trigger(r: Dictionary, path: String, e: Dictionary) -> void:
	var k := path.replace("\\", "/").to_lower()
	if not r.has(k):
		r[k] = []
	(r[k] as Array).append(e)


## A line for the Inspector: what starts the script.
static func trigger_text(e: Dictionary) -> String:
	match String(e["how"]):
		"event":
			return "When event \"%s\" fires (set in %s)" % [e["name"], String(e["from"]).get_file()]
		"character":
			return "When %s is added (its start script, from %s)" % [e["name"], String(e["from"]).get_file()]
	return "Started by %s (%s)" % [String(e["from"]).get_file(), e["name"]]


## The level folder name a script belongs to (src/scripts/01_house/... -> "01_house"), or "".
static func level_folder_of(rel: String) -> String:
	var p := rel.replace("\\", "/").split("/")
	return p[2] if p.size() > 3 and p[0] == "src" and p[1] in ["gamescripts", "scripts"] else ""


## Every point: {pos (cm), kind, func, tag, who, yours, sources: [[rel, line], ...]}, the same point and kind merged.
## changed: Global.modified (work-relative path -> "modified" or "new"); originals: where dcotemod originals wrote the
## game's own text of the changed scripts. A point of a changed script that the original doesn't have is yours.
static func scan(work: String, level: String, changed := {}, originals := "") -> Array:
	var merged := {}
	for folder: String in folders_for(work, level):
		_scan_dir(work, folder, merged, changed, originals)
	for p: Dictionary in merged.values():
		if p["kind"] == "character" and p["yours"]:
			p["kind"] = "new"
			p["tag"] = KIND_TAGS["new"]
	return merged.values()


static func _scan_dir(work: String, rel: String, merged: Dictionary, changed: Dictionary, originals: String) -> void:
	var dir := work.path_join(rel)
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_scan_dir(work, rel.path_join(d), merged, changed, originals)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "hfs":
			var file := rel.path_join(f)
			var theirs = null   # the game's own points of a changed script: kind + who + place -> true
			var game_points := []   # the same, in order: where a moved point was (paired by order, else by line)
			if changed.get(file, "") == "new":
				theirs = {}
			elif changed.has(file) and originals != "" and FileAccess.file_exists(originals.path_join(file)):
				theirs = {}
				game_points = points_of(_lines(originals.path_join(file)), file)
				for p: Dictionary in game_points:
					theirs[_key(p)] = true
			var mine := points_of(_lines(work.path_join(file)), file)
			for pi in mine.size():
				var p: Dictionary = mine[pi]
				var yours: bool = theirs != null and not (theirs as Dictionary).has(_key(p))
				var key := "%s %d %d %d" % [p["kind"], roundi(p["pos"].x), roundi(p["pos"].y), roundi(p["pos"].z)]
				if not merged.has(key):
					merged[key] = {"pos": p["pos"], "kind": p["kind"], "func": p["func"], "tag": p["tag"], "who": p["who"],
						"yours": false, "sources": []}
				merged[key]["sources"].append([file, p["line"], p["use_line"]])
				if p.has("face") and not merged[key].has("face"):
					var face: Dictionary = (p["face"] as Dictionary).duplicate()
					face["file"] = file
					merged[key]["face"] = face
				if yours:
					merged[key]["yours"] = true
					# the game's own place of a moved point: the point in the same place in the game's script
					var was = null
					if game_points.size() == mine.size():
						was = game_points[pi]
					else:
						for g: Dictionary in game_points:
							if g["line"] == p["line"]:
								was = g
					if was != null and (was as Dictionary)["kind"] == p["kind"] and (was as Dictionary)["pos"] != p["pos"]:
						merged[key]["orig"] = (was as Dictionary)["pos"]


static func _key(p: Dictionary) -> String:
	return "%s|%s|%d %d %d" % [p["kind"], p["who"], roundi(p["pos"].x), roundi(p["pos"].y), roundi(p["pos"].z)]


static func _lines(path: String) -> PackedStringArray:
	var bytes := FileAccess.get_file_as_bytes(path)
	return bytes.get_string_from_ascii().split("\n") if not bytes.is_empty() else PackedStringArray()   # Windows-1252: ASCII for all that matters here


## The points one script's lines make: {pos, kind, func, tag, who, line (1-based)}.
static func points_of(lines: PackedStringArray, rel: String) -> Array:
	var r := []
	for i in lines.size():
		var m := _rx_point.search(lines[i])
		if m == null:
			continue
		var v := m.get_string(1)
		if v.begins_with(FACE_VAR):
			continue   # the way a spawn faces (Add's, or one turned in Levels): its arrow, not a marker of its own
		var pos := Vector3(float(m.get_string(2)), float(m.get_string(3)), float(m.get_string(4)))
		var use := _first_use(lines, i, v)
		var fn: String = use[0]
		var line: String = use[1]
		var kind: String = "unused" if use[2] < 0 else FUNCS.get(fn, "other")
		var tag: String = TAGS.get(fn, KIND_TAGS.get(kind, "Point"))
		if kind == "maths":
			# not an offset: the game's scripts subtract two places to get a direction or a distance, so the point is
			# named for what the result is used for
			var sorted := _maths_kind(lines, use, v)
			kind = sorted[0]
			tag = sorted[1]
		elif MATHS_USES.has(fn):
			kind = MATHS_USES[fn]
			tag = KIND_TAGS[kind]
		var who := ""
		match kind:
			"player":
				who = "Player"
			"character", "path", "look":
				who = _character(lines, use[2], line, rel)
			"stored", "sound", "script":
				var s := _rx_string.search(line)
				who = s.get_string(1) if s else ""
			_:   # gunfire, distance checks, pushes and the rest: named for the script, so each is told apart
				who = rel.get_file().get_basename()
		var p := {"pos": pos, "kind": kind, "func": fn, "tag": tag, "who": who, "line": i + 1, "use_line": int(use[2]) + 1}
		if kind in FACE_KINDS and int(use[2]) >= 0:
			var face := facing(lines, int(use[2]), fn, kind)
			if not face.is_empty():
				p["face"] = face
		r.append(p)
	return r


## How someone put somewhere by a call on line index at (fn: the call) faces afterwards: the first line after it that
## turns the same someone, before another line puts them elsewhere. {how: "point" (to: cm), "angle" (angle: the
## script's number), "character" (who), or "unknown"; line (1-based); call} or {} when no line turns them.
static func facing(lines: PackedStringArray, at: int, fn: String, kind: String) -> Dictionary:
	var subject := "player" if kind == "player" else _subject(lines, at, _args(lines[at], fn))
	for j in range(at + 1, mini(at + 60, lines.size())):
		var t := lines[j]
		if t.strip_edges().begins_with("//"):
			continue
		var run := _rx_face_run.search(t)
		if run and kind != "player" and _who_key(run.get_string(1)) == subject:
			return {"line": j + 1, "call": "RunScriptEx", "how": "deg", "deg": float(run.get_string(3)), "script": run.get_string(2)}
		var m := _rx_face.search(t)
		if m:
			var call := m.get_string(1)
			var for_player := call.begins_with("D_P")
			var args := _args(t, call)
			if for_player == (kind == "player") and not args.is_empty():
				var arg: String = args[0]
				var on := "player"
				if not for_player:
					# PointAtLocation(point) turns Me; PointAtLocation(c, point) turns c
					on = ""
					var first_is_who: bool = FACE_FUNCS[call] == "character" and args.size() >= 2 and not _rx_number.search(args[1]) \
						or FACE_FUNCS[call] != "character" and args.size() >= 2 and not _is_point(lines, j, args[0]) and not _rx_number.search(args[0])
					if first_is_who:
						on = _who_key(args[0])
						arg = args[1]
				if on == subject:
					var r := {"line": j + 1, "call": call, "how": "unknown"}
					match String(FACE_FUNCS[call]):
						"angle":
							if _rx_number.search(arg):
								r["how"] = "angle"
								r["angle"] = float(arg.trim_suffix("F"))
						"character":
							r["how"] = "character"
							r["who"] = _name_of(lines, j, arg)
						_:
							var v: Variant = _point_value(lines, j, arg)
							if v is Vector3:
								r["how"] = "point"
								r["to"] = v
							elif v is String:
								r["how"] = "character"
								r["who"] = v
					return r
		# put somewhere else first: a facing after that is for the new place
		for c in _rx_call.search_all(t):
			var name := c.get_string(1)
			var k: String = FUNCS.get(name, "")
			if k in FACE_KINDS and ("player" if k == "player" else _subject(lines, j, _args(t, name))) == subject \
					and (k == "player") == (kind == "player"):
				return {}
	return {}


## The arguments of a call on a line, split at its own commas: TeleportToPositionEx(c, MakePoint(1F, 2F, 3F)) ->
## ["c", "MakePoint(1F, 2F, 3F)"].
static func _args(line: String, call: String) -> PackedStringArray:
	var r := PackedStringArray()
	var a := line.find(call + "(")
	if a < 0:
		var m := RegEx.create_from_string("\\b" + call + "\\s*\\(").search(line)
		if m == null:
			return r
		a = m.get_end() - 1
	else:
		a += call.length()
	var depth := 0
	var cur := ""
	for k in range(a, line.length()):
		var ch := line[k]
		if ch == "(":
			depth += 1
			if depth == 1:
				continue
		elif ch == ")":
			depth -= 1
			if depth == 0:
				if cur.strip_edges() != "":
					r.append(cur.strip_edges())
				return r
		elif ch == "," and depth == 1:
			r.append(cur.strip_edges())
			cur = ""
			continue
		cur += ch
	return r


## Who a placing call acts on, as a key: "" for Me (TeleportToPosition(point)), else its first argument when that is
## a character (TeleportToPositionEx(c, point), MoveToPositionEx(c, point, 0)).
static func _subject(lines: PackedStringArray, at: int, args: PackedStringArray) -> String:
	if args.size() >= 2 and not _is_point(lines, at, args[0]) and not _rx_number.search(args[0]):
		return _who_key(args[0])
	return ""


static func _who_key(a: String) -> String:
	var t := a.strip_edges()
	return "" if t == "Me" else t.to_lower()


## Whether an argument is a point: MakePoint(...), a point variable (ptStart, ptVar12) or one declared as Point.
static func _is_point(lines: PackedStringArray, at: int, a: String) -> bool:
	var t := a.strip_edges()
	if t.begins_with("MakePoint") or t.begins_with("pt") or t.begins_with("GetPosition") or t.begins_with("D_GetGlobalPoint") \
			or t.begins_with("D_Point"):
		return true
	if not t.is_valid_identifier():
		return false
	var rx := RegEx.create_from_string("^\\s*Point\\s+" + t + "\\s*;")
	for k in range(at, -1, -1):
		if rx.search(lines[k]):
			return true
	return false


## What a point argument is, read back from the lines before line at: a place (Vector3, cm), the name of a
## character whose position it is (String), or null when the script works it out some other way.
static func _point_value(lines: PackedStringArray, at: int, a: String) -> Variant:
	var t := a.strip_edges()
	var direct: Variant = _point_expr(lines, at, t)
	if direct != null:
		return direct
	if not t.is_valid_identifier():
		return null
	var rx := RegEx.create_from_string("^\\s*" + t + "\\s*=\\s*(.+?)\\s*;")
	# a spawn turned in Levels sets its point on the line that turns it: "Point v; v = MakePoint(...); PointAtLocation(v);"
	var same := RegEx.create_from_string("(?:^|;)\\s*" + t + "\\s*=\\s*(MakePoint\\([^)]*\\))\\s*;").search(lines[at])
	if same:
		return _point_expr(lines, at, same.get_string(1))
	for k in range(at - 1, -1, -1):
		var m := rx.search(lines[k])
		if m:
			return _point_expr(lines, k, m.get_string(1))
	return null


static func _point_expr(lines: PackedStringArray, at: int, e: String) -> Variant:
	if e.begins_with("MakePoint"):
		var m := _rx_make.search(e)
		return Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))) if m else null
	var g := RegEx.create_from_string("^GetPositionOfCharacter(?:Head)?\\(\\s*(\\w+)\\s*\\)").search(e)
	if g:
		return _name_of(lines, at, g.get_string(1))
	return null


## The name of a character argument: Player, Me, or the name GetCharacterByName gave a variable before line at.
static func _name_of(lines: PackedStringArray, at: int, a: String) -> String:
	var t := a.strip_edges()
	if t == "Player" or t == "Me" or not t.is_valid_identifier():
		return t
	var rx := RegEx.create_from_string("\\b" + t + "\\s*=\\s*(?:GetCharacterByName|AddCharacter)\\(\\s*\"([^\"]*)\"")
	for k in range(at, -1, -1):
		var m := rx.search(lines[k])
		if m:
			return m.get_string(1)
	return t


## The way a point faces, as a direction in the game's X and Y (a unit vector), and whether it is read from a script
## line (sure) or the game's default. {} when it can't be drawn (it faces a character, or a point worked out in-game).
## p: a marker point; from: where the one facing stands (cm).
static func face_direction(p: Dictionary) -> Dictionary:
	var f: Dictionary = p.get("face", {})
	var from: Vector3 = p["pos"]
	match String(f.get("how", "")):
		"point":
			var d := Vector2((f["to"] as Vector3).x - from.x, (f["to"] as Vector3).y - from.y)
			return {} if d.length() < 1.0 else {"dir": d.normalized(), "sure": true}
		"angle":
			return {"dir": deg_dir(float(f["angle"])), "sure": false}
		"deg":
			return {"dir": deg_dir(float(f["deg"])), "sure": true}
		"":
			if p["kind"] in ["character", "new"]:
				return {"dir": deg_dir(DEFAULT_FACE_DEG), "sure": false, "default": true}
	return {}


## A facing in degrees as a direction in the game's X and Y: 0 is +Y, 90 is +X (the game's (sin, cos)).
static func deg_dir(deg: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))


## A direction in the game's X and Y as degrees, 0 to 359: the inverse of deg_dir.
static func dir_deg(d: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(d.x, d.y)), 360.0)


## A line for the Inspector: which way it faces and why.
static func face_text(p: Dictionary) -> String:
	var f: Dictionary = p.get("face", {})
	var at := " (%s, line %d)" % [String(f.get("file", "")).get_file(), int(f.get("line", 0))] if f.has("line") and String(f.get("file", "")) != "" else ""
	match String(f.get("how", "")):
		"point":
			var d := face_direction(p)
			if d.is_empty():
				return "Toward the point it stands on" + at
			return "%d° toward %s m (%s)%s" % [roundi(dir_deg(d["dir"])), _m3(f["to"]), f["call"], at]
		"angle":
			return "Angle %s (%s). The arrow reads it as degrees; this is not checked in the game yet%s" % [_num(float(f["angle"])), f["call"], at]
		"character":
			return "Toward %s (%s)%s" % [f.get("who", "a character"), f["call"], at]
		"deg":
			return "%s° (turned in Levels, by %s)%s" % [_num(fposmod(float(f["deg"]), 360.0)), String(f.get("script", "")).get_file(), at]
		"unknown":
			return "Turned by %s, toward a place the script works out in the game%s" % [f["call"], at]
	if p["kind"] in ["character", "new"]:
		return "Not set by its script: the game's default, which the arrow shows as the level's +Y (not checked in the game yet)"
	return "Not set by its script"


static func _m3(cm: Vector3) -> String:
	return "%.2f, %.2f, %.2f" % [cm.x / 100.0, cm.y / 100.0, cm.z / 100.0]


## The kind and tag of a point passed to point maths (use: [call, line, index] from _first_use, v: its variable),
## from what the result goes to: "res = D_PointSubtract(a, b)" and then res used by a shot, a distance or a push.
static func _maths_kind(lines: PackedStringArray, use: Array, v: String) -> Array:
	var line: String = use[1]
	var fn: String = use[0]
	var m := RegEx.create_from_string("^\\s*(\\w+)\\s*=\\s*" + fn + "\\s*\\(").search(line)
	var to := ""
	var read := true
	if m:
		var next := _first_use(lines, int(use[2]), m.get_string(1))
		to = String(next[0])
		read = int(next[2]) >= 0
	else:   # used inline: PointLength(D_PointSubtract(a, b))
		var calls := _rx_call.search_all(line.substr(0, line.find(fn)))
		to = calls[-1].get_string(1) if not calls.is_empty() else ""
	if not read:
		return ["unused", KIND_TAGS["unused"]]   # the result is never read: the point does nothing
	var kind: String = MATHS_USES.get(to, "maths")
	if not SIDE_TAGS.has(kind):
		return [kind, KIND_TAGS[kind]]
	# which side of the subtraction the point is on
	var args := line.substr(line.find(fn) + fn.length())
	var first := args.find(v) < args.find(",")
	var side: Array = SIDE_TAGS[kind]
	return [kind, side[0] if first == (fn == "D_PointSubtract") else side[1]]


## The first line that uses variable v after line i (then from the top, for a point set in one handler and used in
## another), stopping where it is set again in the same block (a set in another branch does not stop it): [the call it is passed to, the line, its index], index -1 for none.
static func _first_use(lines: PackedStringArray, i: int, v: String) -> Array:
	var rx_v := RegEx.create_from_string("\\b" + v + "\\b")
	var order := range(i + 1, lines.size()) + range(0, i)
	for k: int in order:
		if not lines[k].contains(v):
			continue
		var hit := rx_v.search(lines[k])
		if hit == null:
			continue
		var s := lines[k].strip_edges()
		# a declaration sets nothing: the decompiler often declares a point after the line that sets it
		if s.begins_with("Point " + v):
			continue
		if s.begins_with(v + " ="):
			if k > i and not _block_ends(lines, i + 1, k):
				break   # set again in the same block before any use: this value is never read
			continue   # set in another branch (an if's else): a use after the branches may still read this one
		var calls := _rx_call.search_all(lines[k].substr(0, hit.get_start()))
		return [calls[-1].get_string(1) if not calls.is_empty() else "", lines[k], k]
	return ["", "", -1]


## Whether a block closes between lines a and b (b not included).
static func _block_ends(lines: PackedStringArray, a: int, b: int) -> bool:
	for k in range(a, b):
		if lines[k].contains("}"):
			return true
	return false


## Who a call acts on: its first argument when that is a character found by name earlier in the script, else the
## character whose own scripts these are (src/scripts/<level>/<group>/<character>/...), else nobody known.
static func _character(lines: PackedStringArray, at: int, text: String, rel: String) -> String:
	var open := text.find("(")
	var first := text.substr(open + 1).get_slice(",", 0).strip_edges() if open >= 0 else ""
	if first.begins_with("cVar"):
		var rx := RegEx.create_from_string("\\b" + first + "\\s*=\\s*(?:GetCharacterByName|AddCharacter)\\(\\s*\"([^\"]*)\"")
		for k in range(at, -1, -1):
			var m := rx.search(lines[k])
			if m:
				return m.get_string(1)
		return ""
	if rel.begins_with("src/scripts/"):
		return rel.get_base_dir().get_file()
	return ""


## Rewrites the MakePoint on a script line to a new point (centimetres), keeping the rest of the line. Returns an
## error, or "" when done. The file keeps its line ends and Windows-1252 bytes.
static func set_point(path: String, line: int, pos: Vector3) -> String:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return "can't read " + path
	# split on \n bytes, so the other lines' bytes stay exactly as they are
	var starts := [0]
	for k in bytes.size():
		if bytes[k] == 10:
			starts.append(k + 1)
	if line < 1 or line > starts.size():
		return "%s has no line %d" % [path.get_file(), line]
	var a: int = starts[line - 1]
	var b: int = starts[line] - 1 if line < starts.size() else bytes.size()
	var text := bytes.slice(a, b).get_string_from_ascii()
	var m := _rx_make.search(text)
	if m == null:
		return "line %d of %s has no MakePoint any more" % [line, path.get_file()]
	var new_text := text.substr(0, m.get_start()) + made_point(m, pos) + text.substr(m.get_end())
	var out := bytes.slice(0, a)
	out.append_array(new_text.to_ascii_buffer())
	out.append_array(bytes.slice(b))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "can't write %s: %s" % [path.get_file(), error_string(FileAccess.get_open_error())]
	f.store_buffer(out)
	f.close()
	return ""


## The new MakePoint text for a match of _rx_make: a number that hasn't changed keeps the script's own spelling
## (2673.7375 stays 2673.7375), a changed one gets two decimals.
static func made_point(m: RegExMatch, pos: Vector3) -> String:
	var parts := []
	for i in 3:
		var old := m.get_string(i + 1)
		parts.append(old if absf(float(old) - pos[i]) < 0.006 else _num(pos[i]))
	return "MakePoint(%sF, %sF, %sF)" % parts


## Two decimals, as the game's scripts write them, without trailing zeros (3233.4, 12, -2314.65).
static func _num(v: float) -> String:
	var s := "%.2f" % v
	s = s.rstrip("0").rstrip(".")
	return "0" if s == "-0" or s == "" else s


## The comment on a line the Studio writes to turn a character of the game's scripts.
const TURN_NOTE := "// turned in Levels"


## How to turn the character or player that a script's lines put at a place (at: "<x> <y> <z>", whole centimetres)
## to deg (0 is +Y, 90 is +X): {face (degrees it faces now), edit} or {error}. An edit is {how: "replace", "insert" or
## "write" (a whole script, new), file, line (1-based), old, new}, or {how: "multi", file, line, edits: [...]}.
##
## PointAtLocation, as the game turns its own characters, turns only the one whose script runs it (Me): the game has
## no form of it for another character, and one given a character crashed the game (0.7.8). So the one a script put
## there itself is turned by a PointAtLocation line toward a point 1 m that way, which changes the line that turns it
## already or goes after the line that puts it there. One that a script put there by its variable (an Ex call, as
## TeleportToPositionEx(c, pt)) is turned by a small script of the level's dcotelib folder, run on it with RunScriptEx
## as the game runs scripts on others, on a line after the one that puts it there. Not inside a condition. The player
## is turned only when a line turns them already.
static func turn_edit(lines: PackedStringArray, rel: String, at: String, deg: float) -> Dictionary:
	var p := {}
	for q: Dictionary in points_of(lines, rel):
		var pq: Vector3 = q["pos"]
		if q["kind"] in ["character", "player"] and "%d %d %d" % [roundi(pq.x), roundi(pq.y), roundi(pq.z)] == at:
			p = q
			break
	if p.is_empty() or int(p["use_line"]) < 1:
		return {"error": "the spawn is no longer in %s" % rel.get_file()}
	var pos: Vector3 = p["pos"]
	var r := {"face": DEFAULT_FACE_DEG}
	var fd := face_direction(p)
	if fd.has("dir"):
		r["face"] = roundf(dir_deg(fd["dir"]))
	var d := deg_dir(deg)
	var to := _made_point_text(pos + Vector3(d.x, d.y, 0.0) * 100.0)
	var ui := int(p["use_line"]) - 1
	var put: String = lines[ui]
	var fn := String(p["func"])
	var pargs := _args(put, fn)
	# the character variable when another script's line puts it there by it, "" when it is Me or the player
	var who := ""
	if p["kind"] == "character" and pargs.size() >= 2 and not _is_point(lines, ui, pargs[0]) and pargs[0].strip_edges() != "Me":
		who = pargs[0].strip_edges()
	var f: Dictionary = p.get("face", {})
	if who != "":
		return _turn_by_script(lines, rel, r, f, who, ui, deg, to)
	# the point goes in a variable of its own on the line that turns them, never straight into the call: the game
	# loses a result passed straight into another call and reads garbage in its place (it crashed in 0.7.7)
	var v := _face_var_for(lines)
	if f.has("line"):
		# a line turns them already: it turns them toward the new way instead
		var li := int(f["line"]) - 1
		var text: String = lines[li]
		var call := String(f["call"])
		var args := _args(text, call)
		var span := call_span(text, call)
		if span.is_empty() or args.is_empty():
			return {"error": "line %d of %s turns them in a way the Studio can't change" % [li + 1, rel.get_file()]}
		var own := RegEx.create_from_string("\\b(" + FACE_VAR + "\\d+)\\s*=\\s*MakePoint\\([^)]*\\)").search(text)
		if own and args[args.size() - 1].strip_edges() == own.get_string(1):
			# turned in Levels before: its point is changed, the rest of the line kept
			var moved := text.substr(0, own.get_start()) + own.get_string(1) + " = " + to + text.substr(own.get_end())
			r["edit"] = {"how": "replace", "file": rel, "line": li + 1, "old": text, "new": moved}
			return r
		var before := text.substr(0, span[0])
		if before.strip_edges() != "" or _after_bare_condition(lines, li):
			return {"error": "line %d of %s turns them inside a condition or another statement" % [li + 1, rel.get_file()]}
		var made := ""
		if call.begins_with("D_P"):   # the player: the same call, at the new point
			args[0] = v
			made = "%s(%s)" % [call, ", ".join(args)]
		else:   # PointAtLocation, PointAtAngle or PointAtCharacter: they turn Me
			made = "PointAtLocation(%s)" % v
		var new_text: String = "%sPoint %s; %s = %s; %s%s" % [before, v, v, to, made, text.substr(span[1])]
		if not new_text.contains(TURN_NOTE):
			new_text += " " + TURN_NOTE
		r["edit"] = {"how": "replace", "file": rel, "line": li + 1, "old": text, "new": new_text}
		return r
	if p["kind"] == "player":
		return {"error": "no line of %s turns the player there" % rel.get_file()}
	# nothing turns them yet: a line after the one that puts them there, as Add writes for its spawns
	var e := _check_put_line(lines, rel, ui)
	if e != "":
		return {"error": e}
	r["edit"] = {"how": "insert", "file": rel, "line": ui + 2, "old": "",
		"new": "%sPoint %s; %s = %s; PointAtLocation(%s); %s" % [_indent(put), v, v, to, v, TURN_NOTE]}
	return r


## turn_edit for a character another script's line puts somewhere by its variable (who): the script that turns it,
## and the line that runs it on it. A line written before, the Studio's own or one 0.7.7 and 0.7.8 wrote (a
## PointAtLocation given the character, which crashed the game), is changed; with none, one goes after line ui.
static func _turn_by_script(lines: PackedStringArray, rel: String, r: Dictionary, f: Dictionary, who: String, ui: int,
		deg: float, to: String) -> Dictionary:
	var face_rel := face_script_rel(rel, who)
	var face_deg := _num(fposmod(roundf(deg), 360.0))
	var write := {"how": "write", "file": face_rel, "line": 1, "old": "", "new": "\n".join(face_script(who, face_deg, to))}
	var run: String = "RunScriptEx(%s, \"%s\", 1F, 4); %s: faces %s degrees" % [who, game_script_name(face_rel), TURN_NOTE, face_deg]
	var at := ui
	var how := "insert"
	var old := ""
	if f.has("line"):
		at = int(f["line"]) - 1
		old = lines[at]
		how = "replace"
		if String(f["call"]) != "RunScriptEx" and not old.contains(TURN_NOTE):
			# the game's own line: turned the same way, with its comment kept
			var span := call_span(old, String(f["call"]))
			if span.is_empty() or old.substr(0, span[0]).strip_edges() != "" or _after_bare_condition(lines, at):
				return {"error": "line %d of %s turns them inside a condition or another statement" % [at + 1, rel.get_file()]}
			var rest := old.substr(span[1]).strip_edges().trim_prefix(";").strip_edges()
			if rest.begins_with("//"):
				run += " " + rest
	else:
		var e := _check_put_line(lines, rel, ui)
		if e != "":
			return {"error": e}
	var line := {"how": how, "file": rel, "line": at + (2 if how == "insert" else 1), "old": old, "new": _indent(lines[ui] if how == "insert" else old) + run}
	r["edit"] = {"how": "multi", "file": rel, "line": line["line"], "edits": [write, line]}
	return r


## The level's script that turns who for the one rel puts somewhere: <level folder>/dcotelib/face_<script>_<who>.hfs.
static func face_script_rel(rel: String, who: String) -> String:
	var p := rel.replace("\\", "/")
	var folder := p.get_base_dir()
	for top in ["src/scripts/", "src/gamescripts/"]:
		if p.begins_with(top):
			folder = top + p.substr(top.length()).get_slice("/", 0)
	var tag := (p.get_file().get_basename() + "_" + who).to_lower()
	tag = RegEx.create_from_string("[^a-z0-9_]").sub(tag, "_", true)
	return folder.path_join("dcotelib").path_join("face_%s.hfs" % tag)


## How the game's scripts name a script: from the scripts folder, the level's folder in capitals (as LevelMade does).
static func game_script_name(rel: String) -> String:
	var p := rel.replace("\\", "/")
	for top in ["src/scripts/", "src/gamescripts/"]:
		if p.begins_with(top):
			p = p.substr(top.length())
	var parts := p.split("/")
	parts[0] = parts[0].to_upper()
	return "/".join(parts)


## The lines of the script that turns who: run on it, PointAtLocation turns it toward the point 1 m that way.
static func face_script(who: String, face_deg: String, to: String) -> PackedStringArray:
	return PackedStringArray(["// Made by the DCoTE Mod Studio: run on %s, it turns it to face %s degrees (turned in Levels)" % [who, face_deg],
		"Point %s1;" % FACE_VAR, "%s1 = %s;" % [FACE_VAR, to], "PointAtLocation(%s1);" % FACE_VAR])


## "" when a line can go after line ui, which puts someone somewhere; else why not.
static func _check_put_line(lines: PackedStringArray, rel: String, ui: int) -> String:
	var code := lines[ui].get_slice("//", 0).strip_edges()
	if not code.ends_with(";") or RegEx.create_from_string("^(if|else|for|while)\\b").search(code):
		return "line %d of %s puts them there inside a condition" % [ui + 1, rel.get_file()]
	if _after_bare_condition(lines, ui):
		return "line %d of %s puts them there inside a condition with no braces" % [ui + 1, rel.get_file()]
	return ""


static func _indent(line: String) -> String:
	return line.substr(0, line.length() - line.strip_edges(true, false).length())


## Whether the statement on line i is the body of an if, else or while with no braces: a second statement put
## beside it would run whether or not the condition holds.
static func _after_bare_condition(lines: PackedStringArray, i: int) -> bool:
	for k in range(i - 1, -1, -1):
		var before := lines[k].get_slice("//", 0).strip_edges()
		if before == "":
			continue
		return RegEx.create_from_string("^(}\\s*)?(if|else|for|while)\\b").search(before) != null \
			and not before.ends_with("{") and not before.ends_with(";")
	return false


## A name for the point a turned spawn looks toward that the script doesn't use yet: ptDcoteFace1, 2 and so on.
static func _face_var_for(lines: PackedStringArray) -> String:
	var text := "\n".join(lines)
	var n := 1
	while RegEx.create_from_string("\\b" + FACE_VAR + str(n) + "\\b").search(text):
		n += 1
	return FACE_VAR + str(n)


## Where a call starts and ends on a line ([start, end after its closing bracket]), or [] when it doesn't close there.
static func call_span(text: String, call: String) -> Array:
	var m := RegEx.create_from_string("\\b" + call + "\\s*\\(").search(text)
	if m == null:
		return []
	var depth := 0
	for k in range(m.get_end() - 1, text.length()):
		if text[k] == "(":
			depth += 1
		elif text[k] == ")":
			depth -= 1
			if depth == 0:
				return [m.get_start(), k + 1]
	return []


## MakePoint(x, y, z) for a place in centimetres, as the game's scripts write it.
static func _made_point_text(cm: Vector3) -> String:
	return "MakePoint(%sF, %sF, %sF)" % [_num(cm.x), _num(cm.y), _num(cm.z)]
