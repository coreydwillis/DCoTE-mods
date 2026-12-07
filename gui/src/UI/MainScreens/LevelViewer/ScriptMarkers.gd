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
		r.append({"pos": pos, "kind": kind, "func": fn, "tag": tag, "who": who, "line": i + 1, "use_line": int(use[2]) + 1})
	return r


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
