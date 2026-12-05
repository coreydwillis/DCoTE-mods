## Where a level's scripts place things: every MakePoint(x, y, z) in the project's scripts of that level, sorted by
## what the script does with the point next (teleports the player, places or walks a character, plays a sound, looks
## at it, stores it as a named point). The Levels viewer shows them as see-through markers. Points are in the game's
## units (centimetres, Z up). The project's own scripts are read, so an edited point shows where it now is.
extends RefCounted

## kind -> [name in the list, colour, what the functions do]
const KINDS := {
	"player": ["Player", Color(0.3, 1.0, 0.45), "Where the player is put, moved or glides to"],
	"character": ["Characters placed", Color(1.0, 0.32, 0.3), "Where a character is put (TeleportToPosition): spawn points"],
	"path": ["Characters walk to", Color(1.0, 0.6, 0.2), "Where a character is sent to walk or run (MoveToPosition)"],
	"sound": ["Sounds", Color(0.35, 0.65, 1.0), "Where a sound or a spoken line plays from"],
	"look": ["Looked at", Color(1.0, 0.9, 0.3), "What a character or the camera turns to face"],
	"stored": ["Named points", Color(0.75, 0.45, 1.0), "Points stored under a name for other scripts (D_SetGlobalPoint)"],
	"other": ["Other points", Color(0.75, 0.75, 0.75), "Points used another way, or later in the script"],
}
const FUNCS := {
	"D_PlayerTeleport": "player", "D_PlayerTeleportXb": "player", "D_PlayerMoveExt": "player", "D_PlayerGlideXb": "player",
	"D_PlayerGlideNoPhysicsXb": "player", "D_PsSetStartPosition": "player", "D_PlayerApplyTimedForce": "player",
	"TeleportToPosition": "character", "TeleportToPositionEx": "character",
	"MoveToPosition": "path", "MoveToPositionEx": "path", "MoveToPositionWithoutSuspend": "path", "MoveToPositionExWithoutSuspend": "path",
	"D_PlaySoundPositional": "sound", "D_PlaySoundPositionalFade": "sound", "D_PlaySoundPositionalWait": "sound",
	"LocationSayWithoutSuspendOverrideSubtitles": "sound", "LocationSay": "sound",
	"PointAtLocation": "look", "CreateGlancePoint": "look", "D_GetAngleForCameraToFacePoint": "look", "D_PlayerLookAtPoint": "look",
	"D_SetGlobalPoint": "stored", "D_SetGlobalPointArrayEntry": "stored",
}

static var _rx_point := RegEx.create_from_string("(\\w+)\\s*=\\s*MakePoint\\(\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*\\)")
static var _rx_call := RegEx.create_from_string("(\\w+)\\s*\\(")
static var _rx_string := RegEx.create_from_string("\"([^\"]*)\"")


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


## Every point: {pos (cm), kind, func, who, sources: [[rel, line], ...]}, the same point and kind merged.
static func scan(work: String, level: String) -> Array:
	var merged := {}
	for folder: String in folders_for(work, level):
		_scan_dir(work, folder, merged)
	return merged.values()


static func _scan_dir(work: String, rel: String, merged: Dictionary) -> void:
	var dir := work.path_join(rel)
	for d in DirAccess.get_directories_at(dir):
		_scan_dir(work, rel.path_join(d), merged)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "hfs":
			_scan_file(work, rel.path_join(f), merged)


static func _scan_file(work: String, rel: String, merged: Dictionary) -> void:
	var bytes := FileAccess.get_file_as_bytes(work.path_join(rel))
	if bytes.is_empty():
		return
	var lines := bytes.get_string_from_ascii().split("\n")   # Windows-1252: ASCII for all that matters here
	for i in lines.size():
		var m := _rx_point.search(lines[i])
		if m == null:
			continue
		var v := m.get_string(1)
		var pos := Vector3(float(m.get_string(2)), float(m.get_string(3)), float(m.get_string(4)))
		var fn := ""
		var line := ""
		var rx_v := RegEx.create_from_string("\\b" + v + "\\b")
		for k in range(i + 1, mini(i + 80, lines.size())):
			var hit := rx_v.search(lines[k])
			if hit == null:
				continue
			if lines[k].strip_edges().begins_with(v + " ="):
				break   # the variable gets another value before it is used
			var calls := _rx_call.search_all(lines[k].substr(0, hit.get_start()))
			if not calls.is_empty():
				fn = calls[-1].get_string(1)
				line = lines[k]
			break
		var kind: String = FUNCS.get(fn, "other")
		var who := ""
		match kind:
			"player":
				who = "Player"
			"character", "path", "look":
				who = _character(lines, i, line, rel)
			"stored", "sound":
				var s := _rx_string.search(line)
				who = s.get_string(1) if s else ""
		var key := "%s %d %d %d" % [kind, roundi(pos.x), roundi(pos.y), roundi(pos.z)]
		if not merged.has(key):
			merged[key] = {"pos": pos, "kind": kind, "func": fn, "who": who, "sources": []}
		merged[key]["sources"].append([rel, i + 1])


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
