## Jumping between screens: from a script line to the point in its level, a sound, a character or another script,
## and back. Every screen uses these, so a link does the same thing wherever it is clicked. Loaded with
## preload("res://src/Classes/Links.gd"); everything here is static.
extends RefCounted

const Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")


## A sound as the scripts name it ("Sound/SFX/04643.wav", "Sound\sfx\02758.wav") as a path under Pc Sound
## ("SFX/04643.ogg"), or "" when it isn't one.
static func sound_rel(script_name: String) -> String:
	var s := script_name.replace("\\", "/")
	if s.to_lower().begins_with("sound/"):
		s = s.substr(6)
	var ext := s.get_extension().to_lower()
	if ext not in ["wav", "ogg"]:
		return ""
	s = s.get_basename() + ".ogg"
	# the folder's case as on disk: SFX, Voice, Music
	var top := s.get_slice("/", 0)
	for c in ["SFX", "Voice", "Music"]:
		if top.to_lower() == c.to_lower():
			s = c + s.substr(top.length())
	return s


## The other way: a Pc Sound path as a script names it ("Sound/SFX/04643.wav").
static func script_sound(rel: String) -> String:
	return "Sound/" + rel.get_basename() + ".wav"


static func open_sound(rel: String) -> void:
	Global.main_screen_requested.emit("Sounds")
	Global.get_tree().call_group("sounds_screen", "select_sound", rel)


static func open_character(name: String) -> void:
	Global.main_screen_requested.emit("Characters")
	Global.get_tree().call_group("characters_screen", "show_character", name)


static func open_text(id: int) -> void:
	Global.main_screen_requested.emit("Text")
	Global.get_tree().call_group("text_screen", "select_line", id)


## A script as other scripts name it ("01_HOUSE/Cultists/Cultist1/Cultist1FinalPosition.hfs") as a path in the
## work folder (src/scripts/01_house/cultists/cultist1/cultist1finalposition.hfs), or "" when there is none. The
## names are matched without case, folder by folder.
static func script_path(ref: String) -> String:
	var work := Global.work_dir()
	var parts := ref.replace("\\", "/").split("/", false)
	for top in ["src/scripts", "src/gamescripts"]:
		var at: String = top
		var ok := true
		for i in parts.size():
			var found := ""
			var names := DirAccess.get_files_at(work.path_join(at)) if i == parts.size() - 1 else DirAccess.get_directories_at(work.path_join(at))
			for n in names:
				if n.to_lower() == parts[i].to_lower():
					found = n
					break
			if found == "":
				ok = false
				break
			at = at.path_join(found)
		if ok:
			return at
	return ""


static func open_script_ref(ref: String) -> bool:
	var rel := script_path(ref)
	if rel == "":
		Global.log_error("No script %s in this project." % ref)
		return false
	Global.open_script(rel)
	return true


## Shows a point (centimetres) of a script in the Levels screen: the level the script belongs to, with the marker
## at that point picked.
static func open_point(script_rel: String, pos_cm: Vector3) -> void:
	var folder := Markers.level_folder_of(script_rel)
	if folder == "":
		Global.log_error("%s is not in a level's folder, so its level is not known." % script_rel)
		return
	Global.main_screen_requested.emit("Levels")
	Global.get_tree().call_group("levels_screen", "show_point", folder, pos_cm)
