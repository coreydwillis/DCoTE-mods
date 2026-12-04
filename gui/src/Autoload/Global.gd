## Settings, paths, the dcotemod runner and signals shared by the whole app.
extends Node

## The Output panel listens to this.
signal message_logged(text: String, kind: LogKind)
## Emitted when a setting (game, work, dcotemod) changes.
signal settings_changed(key: String)
## Emitted after the list of changed scripts is refreshed.
signal script_status_changed
## Emitted when sound replacements change.
signal sounds_changed
## The Inspector shows whatever was selected last: kind is "script", "sound" or "".
signal selection_changed(kind: String, rel: String)
## Asks the Script editor to open a script (path relative to the work folder) at a line.
signal script_open_requested(rel: String, line: int)
## Asks Main to switch the main screen.
signal main_screen_requested(screen_name: String)
## Asks the Search Results panel to show results: an Array of [rel, line, text].
signal search_results_ready(title: String, results: Array)
signal busy_changed(busy: bool)
## The running task's progress (see DcoteRunner.progress).
signal progress_changed(done: int, total: int, label: String)
## A sound started or stopped playing.
signal playback_changed(rel: String, playing: bool)
## The sound descriptions (subtitles, script uses, sound banks) or a note changed.
signal sound_info_changed

enum LogKind { NORMAL, COMMAND, ERROR, SUCCESS }

const SETTINGS_PATH := "user://settings.cfg"
const SOUND_BACKUP := "_dcotemod_original"
const SCRIPT_BACKUP := "Scripts/_dcotemod_original"
const GAME_EXE := "Engine/CoCMainWin32.exe"
const DOCS_URL := "https://github.com/coreydwillis/DCoTE-mods/tree/main/docs"
const ISSUES_URL := "https://github.com/coreydwillis/DCoTE-mods/issues"

var config := ConfigFile.new()
var runner: DcoteRunner
## Changed scripts since extracting: rel path -> "modified" or "new".
var modified := {}
## False until the first status check has finished.
var script_status_known := false
## Set by the Script editor: returns false if saving an open script failed.
var save_all_scripts := func() -> bool: return true
## Set by Main: shows a confirmation dialog and calls the action on OK.
var confirm := func(_text: String, _ok: String, action: Callable) -> void: action.call()

var player: AudioStreamPlayer
## The sound that is playing (relative to Pc Sound), or "".
var playing_rel := ""

var _status_pending := false

## What dcotemod knows about each sound, by path relative to Pc Sound: text, uses, useCount, banks.
var sound_info := {}
## The user's own notes, by the same path; kept in the work folder's sound-notes.json.
var sound_notes := {}
var _sound_info_loaded := false
var _sound_info_pending := false
var _sound_info_retried := false
var _sound_info_text := ""   # the index as last read, to skip redrawing when a refresh changes nothing


func _ready() -> void:
	_migrate_old_settings()
	config.load(SETTINGS_PATH)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			var kv := a.substr(6).split("=", true, 1)
			if kv.size() == 2:
				config.set_value("paths", kv[0], kv[1])
				config.save(SETTINGS_PATH)
	OS.set_environment("DCOTEMOD_PROGRESS", "1")   # dcotemod reports progress for the progress bar
	runner = DcoteRunner.new()
	runner.name = "DcoteRunner"
	add_child(runner)
	runner.exe_path = get_setting("dcotemod", default_dcotemod())
	if cmd_arg("tool") != "":
		runner.exe_path = cmd_arg("tool")   # for testing another build; not saved
	runner.line.connect(_on_runner_line)
	runner.busy_changed.connect(func(b: bool) -> void: busy_changed.emit(b))
	runner.progress.connect(func(d: int, t: int, l: String) -> void: progress_changed.emit(d, t, l))
	player = AudioStreamPlayer.new()
	player.name = "SoundPreview"
	add_child(player)
	player.finished.connect(stop_sound)
	get_tree().node_added.connect(_on_node_added)
	apply_ui_scale(true)


# ---- interface scale ----------------------------------------------------------------------------

## Interface scales offered in Editor > Interface Scale, besides Auto.
const UI_SCALES := [0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
const BASE_WINDOW := Vector2i(1440, 900)

## The scale in use: --scale=<factor> on the command line, else the "ui_scale" setting, else auto_ui_scale().
func ui_scale() -> float:
	var v := cmd_arg("scale", get_setting("ui_scale", "auto"))
	return clampf(float(v), 0.5, 4.0) if v.is_valid_float() else auto_ui_scale()


## Follows Windows' display scaling (Settings > Display > Scale), as the Godot editor does: 144 dpi is 150%.
func auto_ui_scale() -> float:
	var screen := DisplayServer.window_get_current_screen()
	var s := DisplayServer.screen_get_scale(screen)   # macOS and Wayland report it directly
	if s <= 1.0:
		var dpi := DisplayServer.screen_get_dpi(screen)
		s = dpi / 96.0 if dpi > 0 else 1.0
	var size := DisplayServer.screen_get_size(screen)
	if s <= 1.0 and mini(size.x, size.y) >= 1700:
		s = 1.5   # a 4K-class screen that reports 96 dpi
	return clampf(snappedf(s, 0.25), 0.75, 3.0)


## Applies the scale to the main window and every other window (menus and dialogs are separate windows).
## first: also sizes the main window to fit the scale, centred on its screen.
func apply_ui_scale(first := false) -> void:
	var s := ui_scale()
	var root := get_tree().root
	root.content_scale_factor = s
	for w in root.find_children("*", "Window", true, false):
		(w as Window).content_scale_factor = s
	if first and root.mode == Window.MODE_WINDOWED:
		var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var want := Vector2i(Vector2(BASE_WINDOW) * s)
		var size := Vector2i(mini(want.x, int(area.size.x * 0.92)), mini(want.y, int(area.size.y * 0.92)))
		root.size = size
		root.position = area.position + (area.size - size) / 2


func set_ui_scale(value: String) -> void:
	set_setting("ui_scale", value)
	apply_ui_scale()


func _on_node_added(node: Node) -> void:
	if node is Window:
		(node as Window).content_scale_factor = get_tree().root.content_scale_factor


## Settings used to live in Godot's shared app_userdata folder (version 0.1).
func _migrate_old_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		return
	var old := OS.get_config_dir().path_join("Godot/app_userdata/DCoTE Mod Studio/settings.cfg")
	if FileAccess.file_exists(old):
		DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SETTINGS_PATH))


# ---- command line -------------------------------------------------------------------------------

## Value of a --key=value argument passed after "--", or fallback.
func cmd_arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


# ---- settings and paths -------------------------------------------------------------------------

func get_setting(key: String, fallback := "") -> String:
	var v = config.get_value("paths", key, "")
	return v if v != "" else fallback


func set_setting(key: String, value: String) -> void:
	value = value.strip_edges().replace("\\", "/")
	config.set_value("paths", key, value)
	config.save(SETTINGS_PATH)
	if key == "dcotemod":
		runner.exe_path = value
	settings_changed.emit(key)


func default_dcotemod() -> String:
	var exe_dir := OS.get_executable_path().get_base_dir()
	var candidates := [
		exe_dir.path_join("dcotemod.exe"),
		exe_dir.path_join("tools/dcotemod.exe"),
		ProjectSettings.globalize_path("res://").path_join("../dist/dcotemod.exe").simplify_path(),
	]
	for c in candidates:
		if FileAccess.file_exists(c):
			return c
	return candidates[0]


func game_dir() -> String:
	return get_setting("game")


func work_dir() -> String:
	return get_setting("work", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("DCoTE-mods/work"))


func sound_dir() -> String:
	return game_dir().path_join("Pc Sound")


func game_args() -> PackedStringArray:
	var g := game_dir()
	return PackedStringArray(["--game", g]) if g != "" else PackedStringArray()


func work_args() -> PackedStringArray:
	return PackedStringArray(["--work", work_dir()])


func is_game_valid() -> bool:
	return game_dir() != "" and FileAccess.file_exists(game_dir().path_join("Scripts/01_house.bat"))


func is_extracted() -> bool:
	return FileAccess.file_exists(work_dir().path_join(".dcotemod/src.sha256"))


func has_script_backup() -> bool:
	return game_dir() != "" and DirAccess.dir_exists_absolute(game_dir().path_join(SCRIPT_BACKUP))


func is_sound_replaced(rel: String) -> bool:
	return FileAccess.file_exists(sound_dir().path_join(SOUND_BACKUP).path_join(rel))


# ---- running dcotemod ---------------------------------------------------------------------------

## Runs dcotemod.exe; on_done(exit_code, output) is called on the main thread.
func run(args: PackedStringArray, on_done := Callable(), quiet := false) -> bool:
	return runner.run(args, on_done, quiet)


func is_busy() -> bool:
	return runner.busy


## Asks dcotemod which scripts changed since extracting, then emits script_status_changed.
func refresh_script_status() -> void:
	if not is_extracted():
		modified.clear()
		script_status_changed.emit()
		return
	if runner.busy:
		if not _status_pending:
			_status_pending = true
			get_tree().create_timer(0.5).timeout.connect(_retry_status)
		return
	run(PackedStringArray(["status"]) + work_args(), _on_status, true)


func _retry_status() -> void:
	_status_pending = false
	refresh_script_status()


func _on_status(_code: int, out: String) -> void:
	script_status_known = true
	modified.clear()
	for l in out.split("\n"):
		var kind := ""
		if l.begins_with("  modified"):
			kind = "modified"
		elif l.begins_with("  new"):
			kind = "new"
		if kind == "":
			continue
		var rel := l.substr(11).strip_edges()
		var br := rel.find("  [")
		if br > 0:
			rel = rel.substr(0, br)
		modified[rel.replace("\\", "/")] = kind
	script_status_changed.emit()


# ---- messages and requests ----------------------------------------------------------------------

func log_message(text: String, kind := LogKind.NORMAL) -> void:
	message_logged.emit(text, kind)


func log_error(text: String) -> void:
	message_logged.emit(text, LogKind.ERROR)


func _on_runner_line(text: String, is_error: bool) -> void:
	if is_error:
		log_message(text, LogKind.ERROR)
	elif text.begins_with("> "):
		log_message(text, LogKind.COMMAND)
	else:
		log_message(text)


func open_script(rel: String, line := 0) -> void:
	main_screen_requested.emit("Scripts")
	script_open_requested.emit(rel.replace("\\", "/"), line)


func select(kind: String, rel: String) -> void:
	selection_changed.emit(kind, rel)


func open_folder(path: String) -> void:
	if path == "" or not DirAccess.dir_exists_absolute(path):
		log_error("Folder not found: " + path)
		return
	OS.shell_open(path)


# ---- sound descriptions ---------------------------------------------------------------------------

const SOUND_NOTES_FILE := "sound-notes.json"


func _sound_index_path() -> String:
	return work_dir().path_join(".dcotemod/sounds.json")


## Builds the sound index (dcotemod sound info) unless it is loaded already; rebuild forces it, after an
## extract or a change of game or work folder.
func load_sound_info(rebuild := false) -> void:
	_load_sound_notes()
	if _sound_info_loaded and not rebuild:
		return
	if not is_game_valid():
		return
	if runner.busy:
		if not _sound_info_pending:
			_sound_info_pending = true
			get_tree().create_timer(0.5).timeout.connect(func() -> void:
				_sound_info_pending = false
				load_sound_info(rebuild))
		return
	_sound_info_loaded = true
	var out := _sound_index_path()
	# show the index from the last run at once; the refresh below replaces it only if something changed
	if sound_info.is_empty() and not rebuild and FileAccess.file_exists(out):
		_apply_sound_info(FileAccess.get_file_as_string(out))
	run(PackedStringArray(["sound", "info", "--out", out]) + work_args() + game_args(), _on_sound_info.bind(out), true)


func _on_sound_info(code: int, out: String, path: String) -> void:
	var text := FileAccess.get_file_as_string(path) if code == 0 else ""
	if code == 0 and text == _sound_info_text:
		return   # unchanged since it was shown
	if not _apply_sound_info(text):
		_sound_info_loaded = false
		# a just-built dcotemod.exe can be refused for a moment while it is scanned: try once more
		if not _sound_info_retried:
			_sound_info_retried = true
			get_tree().create_timer(3.0).timeout.connect(load_sound_info)
			return
		log_error("Could not read the sound descriptions: " + out.strip_edges())
		return
	_sound_info_retried = false


func _apply_sound_info(text: String) -> bool:
	var data = JSON.parse_string(text) if text != "" else null
	if not data is Dictionary:
		return false
	_sound_info_text = text
	sound_info = data.get("sounds", {})
	sound_info_changed.emit()
	return true


func _load_sound_notes() -> void:
	var path := work_dir().path_join(SOUND_NOTES_FILE)
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	sound_notes = data if data is Dictionary else {}


## Saves (or, with empty text, removes) the user's note for a sound. Same file as "dcotemod sound note".
func set_sound_note(rel: String, text: String) -> void:
	text = text.strip_edges()
	if text == String(sound_notes.get(rel, "")):
		return
	if text == "":
		sound_notes.erase(rel)
	else:
		sound_notes[rel] = text
	var keys := sound_notes.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var ordered := {}
	for k in keys:
		ordered[k] = sound_notes[k]
	DirAccess.make_dir_recursive_absolute(work_dir())
	var f := FileAccess.open(work_dir().path_join(SOUND_NOTES_FILE), FileAccess.WRITE)
	if f == null:
		log_error("Could not save the note: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(ordered, "  "))
	f.close()
	sound_info_changed.emit()


## A one-line description: the user's note, else the subtitle, else where the sound is used.
func sound_description(rel: String) -> String:
	if sound_notes.has(rel):
		return sound_notes[rel]
	var i: Dictionary = sound_info.get(rel, {})
	if i.has("description"):
		return i["description"]
	if i.has("text"):
		return "“%s”" % i["text"]
	var parts := []
	if i.has("uses"):
		var scripts := {}
		for u in i["uses"]:
			scripts[String(u[0]).get_file().get_basename()] = true
		var names := scripts.keys()
		parts.append("Played by " + ", ".join(names.slice(0, 3)) + (" and %d more" % (names.size() - 3) if names.size() > 3 else ""))
	if i.has("banks"):
		var banks: Array = i["banks"]
		parts.append("Sound bank: " + ", ".join(banks.slice(0, 3)) + (" +%d" % (banks.size() - 3) if banks.size() > 3 else ""))
	return "; ".join(parts)


# ---- sound preview ------------------------------------------------------------------------------

## Plays a sound (path relative to Pc Sound); original plays the backed-up original of a replaced sound.
func play_sound(rel: String, original := false) -> void:
	stop_sound()
	var path := sound_dir().path_join(SOUND_BACKUP + "/" + rel if original else rel)
	var stream := AudioStreamOggVorbis.load_from_file(path)
	if stream == null:
		log_error("Could not play " + path)
		return
	player.stream = stream
	player.play()
	playing_rel = rel
	playback_changed.emit(rel, true)


func stop_sound() -> void:
	player.stop()
	player.stream = null  # releases the file so it can be replaced
	if playing_rel != "":
		var was := playing_rel
		playing_rel = ""
		playback_changed.emit(was, false)


## Shows the folder that holds a file, with the file selected.
func show_in_file_manager(path: String) -> void:
	OS.shell_show_in_file_manager(path)
