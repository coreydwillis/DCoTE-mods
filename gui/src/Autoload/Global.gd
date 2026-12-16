## Settings, paths, the dcotemod runner and signals shared by the whole app.
extends Node

## The Output panel listens to this.
signal message_logged(text: String, kind: LogKind)
## Emitted when a setting (game, work, dcotemod) changes.
signal settings_changed(key: String)
## The settings_changed keys that change which files the app shows (the game, project, shared scripts, dcotemod).
## Screens that read files listen for these only, so ticking an Editor Settings box doesn't rescan anything.
const FOLDER_KEYS := ["game", "work", "shared", "dcotemod", "packs"]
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
## A project was opened or closed, or its name or details changed.
signal project_changed
## Explore mode turned on or off (set_explore): screens hide what edits the game.
signal explore_changed(on: bool)
## Show the Sounds screen filtered: which is "speaker" or "level".
signal sound_filter_requested(which: String, value: String)
## A texture was replaced or restored (rel: its file in the game folder): 3D views that show it convert again.
signal textures_changed(rel: String)

enum LogKind { NORMAL, COMMAND, ERROR, SUCCESS, SCRIPT }   # SCRIPT: the Studio changed a script for you

const SETTINGS_PATH := "user://settings.cfg"
const ToolPick := preload("res://src/Classes/ToolPick.gd")
const GAME_STATE := "game-state"   # in a project folder: its changes to the game, while another project is open
const SOUND_BACKUP := "_dcotemod_original"
const SCRIPT_BACKUP := "Scripts/_dcotemod_original"
const MODS_INSTALLED := "mods/.dcotemod-installed.txt"
## Where mod packs are kept: inside the mods folder, which Vortex and DCoTEHook use too.
const PACKS_FOLDER := "mods/ModPacks"
const GAME_EXE := "Engine/CoCMainWin32.exe"
## The command-line tool's file name on this system.
var world_explorer := OS.has_feature("world_explorer")
var TOOL_NAME := ("dcoteexplore" if world_explorer else "dcotemod") + (".exe" if OS.has_feature("windows") else "")
const EXPLORER_SCREENS := ["Home", "Levels", "Models", "Wiki", "Characters", "Textures", "Sounds", "Text"]
signal explorer_game_folder_requested
signal explorer_retry_requested
var explorer_detecting := true
var explorer_setup_failed := false
var explorer_closing := false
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


## A message that needs to be seen (why something can't be done), in a small dialog; also in the Output panel.
func alert(text: String, title := "DCoTE Mod Studio") -> void:
	log_message(text.replace("

", " "))
	if cmd_arg("screenshot") != "":   # tests: the log is enough
		return
	var d := AcceptDialog.new()
	d.title = title
	d.dialog_text = text
	d.dialog_autowrap = true
	d.min_size = Vector2i(Vector2(460, 0) * ui_scale())
	get_tree().root.add_child(d)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	d.popup_centered()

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
	settings_changed.connect(func(k: String) -> void:
		if k == "game" or k == "work":
			_unknown_stale = true)
	if not world_explorer:
		_migrate_old_settings()
	config.load(SETTINGS_PATH)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			var kv := a.substr(6).split("=", true, 1)
			if kv.size() == 2:
				config.set_value("paths", kv[0], kv[1])
				config.save(SETTINGS_PATH)
	get_tree().node_added.connect(_watch_popup)   # every menu fits its items (_fit_popup)
	OS.set_environment("DCOTEMOD_PROGRESS", "1")   # dcotemod reports progress for the progress bar
	runner = DcoteRunner.new()
	runner.name = "DcoteRunner"
	add_child(runner)
	runner.exe_path = default_dcotemod() if world_explorer else _choose_dcotemod()
	if not world_explorer and cmd_arg("tool") != "":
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
	if OS.has_feature("macos"):   # the window was moved between a Retina screen and another one
		get_tree().root.dpi_changed.connect(apply_ui_scale)


# ---- interface scale ----------------------------------------------------------------------------

## Interface scales offered in Editor > Interface Scale, besides Auto.
const UI_SCALES := [0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
const BASE_WINDOW := Vector2i(1440, 900)
## What you changed looks the same on every screen: amber text on a faint amber band.
const CHANGED_FG := Color("ffd07b")
const CHANGED_BG := Color(1.0, 0.82, 0.48, 0.13)


## Marks a list row as changed by you (or clears the mark): the band behind every column and amber text.
func mark_changed(it: TreeItem, on := true) -> void:
	for c in it.get_tree().columns:
		if on:
			it.set_custom_bg_color(c, CHANGED_BG)
			it.set_custom_color(c, CHANGED_FG)
		else:
			it.clear_custom_bg_color(c)
			it.clear_custom_color(c)


const NEW_FG := Color("8ee69a")
const NEW_BG := Color(0.4, 0.95, 0.5, 0.12)
const REMOVED_FG := Color("ff8a80")
const REMOVED_BG := Color(1.0, 0.35, 0.3, 0.13)


## A list row's colour by what happened to it: "changed" (amber), "new" (green), "removed" (red), or "" (none).
func mark_state(it: TreeItem, state: String) -> void:
	if state == "changed":
		mark_changed(it, true)
		return
	var colours := {"new": [NEW_BG, NEW_FG], "removed": [REMOVED_BG, REMOVED_FG]}
	for c in it.get_tree().columns:
		if colours.has(state):
			it.set_custom_bg_color(c, colours[state][0])
			it.set_custom_color(c, colours[state][1])
		else:
			it.clear_custom_bg_color(c)
			it.clear_custom_color(c)


## The same for an ItemList item (the Textures grid, the Settings files).
func mark_changed_item(list: ItemList, i: int, on := true) -> void:
	list.set_item_custom_bg_color(i, CHANGED_BG if on else Color(0, 0, 0, 0))
	# ItemList uses Color() to inherit the theme's text color.
	list.set_item_custom_fg_color(i, CHANGED_FG if on else Color())

## The scale in use: --scale=<factor> on the command line, else the "ui_scale" setting, else auto_ui_scale().
func ui_scale() -> float:
	var v := cmd_arg("scale", get_setting("ui_scale", "auto"))
	return clampf(float(v), 0.5, 4.0) if v.is_valid_float() else auto_ui_scale()


## Follows Windows' display scaling (Settings > Display > Scale), as the Godot editor does: 144 dpi is 150%.
func auto_ui_scale() -> float:
	var screen := DisplayServer.window_get_current_screen()
	var s := DisplayServer.screen_get_scale(screen)   # macOS and Wayland report it directly
	if OS.has_feature("macos"):
		return clampf(s, 1.0, 3.0)   # 1 is an answer too, for a screen that isn't a Retina one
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


## An on or off setting (Editor Settings), "1" or "0" in the file.
func get_flag(key: String, fallback: bool) -> bool:
	var v := get_setting(key, "")
	return fallback if v == "" else v == "1"


func set_flag(key: String, on: bool) -> void:
	set_setting(key, "1" if on else "0")


func get_number(key: String, fallback: float) -> float:
	var v := get_setting(key, "")
	return float(v) if v.is_valid_float() else fallback


## A value kept between runs that is not a setting (where the camera was in a level, the last screen).
func get_kept(section: String, key: String, fallback: Variant = null) -> Variant:
	return config.get_value(section, key, fallback) if config.has_section_key(section, key) else fallback


func set_kept(section: String, key: String, value: Variant) -> void:
	config.set_value(section, key, value)
	config.save(SETTINGS_PATH)


func set_setting(key: String, value: String) -> void:
	value = value.strip_edges().replace("\\", "/")
	config.set_value("paths", key, value)
	config.save(SETTINGS_PATH)
	if key == "dcotemod" and not world_explorer:
		runner.exe_path = value
	settings_changed.emit(key)


## The dcotemod to run at startup (ToolPick): the one chosen in Project Settings while it is current, else the one
## that came with the Studio. Says in the Output panel when it doesn't use the chosen one.
func _choose_dcotemod() -> String:
	var bundled := default_dcotemod()
	var mine := String(ProjectSettings.get_setting("application/config/version"))
	var pick := ToolPick.pick(get_setting("dcotemod"), bundled, mine,
		func(p: String) -> String: return ToolPick.version_of(p), func(p: String) -> bool: return FileAccess.file_exists(p))
	if pick["forget"]:
		config.set_value("paths", "dcotemod", "")
		config.save(SETTINGS_PATH)
	if pick["note"] != "":
		print(pick["note"])
		log_message.call_deferred(pick["note"], LogKind.ERROR if pick["path"] != bundled else LogKind.NORMAL)
	return pick["path"]


func default_dcotemod() -> String:
	var exe_dir := OS.get_executable_path().get_base_dir()
	var candidates := [
		exe_dir.path_join(TOOL_NAME),
		exe_dir.path_join("tools").path_join(TOOL_NAME),
		ProjectSettings.globalize_path("res://").path_join("../dist").path_join(TOOL_NAME).simplify_path(),
	]
	if OS.has_feature("macos"):
		# DCoTEModStudio.app/Contents/MacOS: dcotemod sits inside the app, or beside it. Inside first: one left beside
		# the app by an older version would otherwise win after every update
		candidates.insert(1, exe_dir.path_join("../Resources").path_join(TOOL_NAME).simplify_path())
		candidates.insert(2, exe_dir.path_join("../../..").path_join(TOOL_NAME).simplify_path())
	for c in candidates:
		if FileAccess.file_exists(c):
			return c
	return candidates[0]


## A path written the way this system writes it: backslashes on Windows, slashes elsewhere.
static func native_path(path: String) -> String:
	return path.replace("/", "\\") if OS.has_feature("windows") else path.replace("\\", "/")


## A program of Windows by its full path: by name alone, one in the current folder would start instead.
static func windows_program(path: String) -> String:
	var root := OS.get_environment("SystemRoot")
	return (root if root != "" else "C:/Windows").replace("\\", "/").path_join("System32").path_join(path)


static func trash_name() -> String:
	return "Recycle Bin" if OS.has_feature("windows") else "Trash"


## Whether the game runs with DCoTE Recomp, its native version, which comes with the DCoTE Launcher for macOS and
## Linux. It reads the mods folder without the game hook (CoCHD.asi) that Windows needs.
static func uses_recomp() -> bool:
	return not OS.has_feature("windows")


## Whether this is the Flatpak for SteamOS and Bazzite, which sees only some of the player's folders.
static func in_flatpak() -> bool:
	return OS.get_environment("FLATPAK_ID") != ""


## The player's Documents folder. A Flatpak on a system without one only has a home folder that goes away when the app
## closes, so there it is ~/Games, which the Flatpak can always use.
static func documents_dir() -> String:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).trim_suffix("/")
	var home := OS.get_environment("HOME").trim_suffix("/")
	return home.path_join("Games") if in_flatpak() and (dir == "" or dir == home) else dir


## Moves a file to the trash. From inside a Flatpak, only the desktop can: gio asks it.
static func move_to_trash(path: String) -> bool:
	return (OS.execute("gio", ["trash", path]) if in_flatpak() else OS.move_to_trash(path)) == OK


## Where DCoTE Recomp keeps its log and saved games. The launcher's Flatpak has a folder of its own.
static func recomp_data_dir() -> String:
	var home := OS.get_environment("HOME")
	if OS.has_feature("macos"):
		return home.path_join("Library/Application Support/DCoTE Recomp")
	var xdg := OS.get_environment("XDG_DATA_HOME")
	var native := (xdg if xdg.begins_with("/") else home.path_join(".local/share")).path_join("dcote-recomp")
	var flatpak := home.path_join(".var/app/io.github.coreydwillis.DCoTELauncher/data/dcote-recomp")
	return flatpak if FileAccess.get_modified_time(flatpak.path_join("game.log")) > FileAccess.get_modified_time(native.path_join("game.log")) else native


func game_dir() -> String:
	if _game_override == null:   # testing: --game-dir=<folder> uses a copy of the game, never saved
		_game_override = cmd_arg("game-dir").replace("\\", "/")
	return _game_override if _game_override != "" else get_setting("game")

var _game_override = null


## The open project's folder: its extracted scripts, notes and settings edits.
func work_dir() -> String:
	if _work_override != "":
		return _work_override
	return get_setting("work", documents_dir().path_join("DCoTE-mods/work"))


# ---- projects -----------------------------------------------------------------------------------
# A project is a folder with a project.dcotemod file (a ConfigFile): the mod's name and details. The folder is
# the work folder, so each project has its own extracted scripts, sound notes, settings edits and tuning.

const PROJECT_FILE := "project.dcotemod"
const MAX_RECENT := 50

var project := ConfigFile.new()
## Set by Main: before closing or switching projects, offers to save changed scripts, closes them, then calls
## the Callable it is given.
var leave_project := func(next: Callable) -> void: next.call()
var has_project := false
var _work_override := ""   # --project=<folder>: open a project for this run only, for testing


## The folder new projects go in by default.
func projects_root() -> String:
	return documents_dir().path_join("DCoTE-mods/projects")


func project_name() -> String:
	return String(project.get_value("project", "name", "")) if has_project else ""


func project_value(key: String, fallback: Variant = "") -> Variant:
	return project.get_value("project", key, fallback)


func set_project_value(key: String, value: Variant) -> void:
	if not has_project or (project.has_section_key("project", key) and project.get_value("project", key) == value):
		return
	project.set_value("project", key, value)
	save_project()
	project_changed.emit()


func save_project() -> void:
	if has_project:
		project.save(work_dir().path_join(PROJECT_FILE))


## Opens the project in dir. A folder without a project file (a work folder from before projects) becomes one,
## named from the last mod pack export. remember: make it the project that opens next time.
func open_project(dir: String, remember := true, fresh := false, switch_state := true) -> bool:
	if settings_saving:
		log_error("Wait for the game settings to finish saving before switching projects.")
		return false
	dir = dir.replace("\\", "/").trim_suffix("/")
	if world_explorer and dir != explore_dir():
		return false
	if making_shared:
		log_error("The game's scripts are being extracted: open the project when that is done.")
		return false
	if explore and dir != explore_dir():
		set_explore(false)   # a project of yours opens for editing
	if not DirAccess.dir_exists_absolute(dir):
		log_error("Project folder not found: " + dir)
		_forget_recent(dir)
		return false
	var cfg := _project_file(dir)
	if cfg == null:
		return false
	var before := work_dir().replace("\\", "/").trim_suffix("/") if has_project else ""
	if before == explore_dir():
		before = ""   # the Explore workspace never owns the game's changes
	if switch_state and not world_explorer:
		if not _switch_game_state(dir, before, fresh):
			alert("Studio couldn't switch the applied game files to this project. See Output for details, then reopen the project.", "Could Not Open Project")
			return false
	project = cfg
	has_project = true
	if bool(cfg.get_value("game", "set_aside", false)):   # opening it put its set-aside changes back in the game
		cfg.set_value("game", "set_aside", false)
		cfg.save(dir.path_join(PROJECT_FILE))
	_sound_info_loaded = false
	sound_info = {}
	_sound_info_text = ""
	if remember:
		_work_override = ""
		config.set_value("paths", "project_open", "1")
		_add_recent(dir)
		set_setting("work", dir)   # saves the settings and tells every screen to reload
	else:
		_work_override = dir
		settings_changed.emit("work")
	_load_sound_notes()
	refresh_script_status()
	project_changed.emit()
	log_message("Opened project %s (%s)" % [project_name(), native_path(dir)], LogKind.SUCCESS)
	return true


## Each project has its own changes in the game (scripts installed, sounds, textures, text, moved props,
## collision). Opening one keeps the game's changes in the project they belong to (its game-state folder),
## resets the game and puts this one's back (dcotemod state switch). fresh: a new project, which starts from the
## game as it shipped. before: the project open until now, which owns the game's changes if none is recorded.
func _switch_game_state(dir: String, before: String, fresh: bool) -> bool:
	if cmd_arg("keep-game") != "":   # testing: --keep-game=1 opens a project without touching the game
		return true
	if not is_game_valid() or runner.exe_path == "" or not FileAccess.file_exists(runner.exe_path):
		return true
	var args := PackedStringArray(["state", "switch", native_path(dir.path_join(GAME_STATE))]) + game_args()
	if before == "" and fresh:
		var recent: Array = config.get_value("projects", "recent", [])
		if not recent.is_empty():
			before = String(recent[0])
	if before != "" and before != dir:
		args += PackedStringArray(["--from", native_path(before.path_join(GAME_STATE))])
	if fresh:
		args.append("--fresh")
	var out := []
	var code := OS.execute(runner.exe_path, args, out, true)
	for line: String in "\n".join(out).split("\n", false):
		if line.strip_edges() != "":
			log_message(line.strip_edges(), LogKind.ERROR if code != 0 else LogKind.NORMAL)
	if "\n".join(out).contains("Reset the game"):
		sounds_changed.emit()
		textures_changed.emit.call_deferred("Resources/Xbox/common.pc.xbd")   # cached pictures and levels show the old state
	return code == 0


## The project file of dir, made first for a work folder from before projects (named from the last mod pack
## export). null if it can't be read or written.
func _project_file(dir: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	var file := dir.path_join(PROJECT_FILE)
	if FileAccess.file_exists(file):
		if not ProjectFile.read(file, cfg):
			log_error("Could not read " + file)
			return null
		return cfg
	cfg.set_value("project", "name", String(config.get_value("pack", "name", "My Mod")))
	for k in ["author", "version", "description"]:
		cfg.set_value("project", k, String(config.get_value("pack", k, "1.0" if k == "version" else "")))
	if cfg.save(file) != OK:
		log_error("Could not write " + file)
		return null
	return cfg


## Makes a project folder and opens it; false if the folder already holds a project.
func new_project(name: String, description: String, dir: String, author: String = "") -> bool:
	if world_explorer:
		return false
	dir = dir.replace("\\", "/").trim_suffix("/")
	if making_shared:
		log_error("The game's scripts are being extracted: create the project when that is done.")
		return false
	if FileAccess.file_exists(dir.path_join(PROJECT_FILE)):
		log_error("There is a project in that folder already: " + dir)
		return false
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		log_error("Could not make the folder " + dir)
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("project", "name", name)
	cfg.set_value("project", "description", description)
	if author == "":
		author = String(config.get_value("pack", "author", ""))
	else:
		config.set_value("pack", "author", author)  # the next project starts with it
		config.save(SETTINGS_PATH)
	cfg.set_value("project", "author", author)
	cfg.set_value("project", "version", "1.0")
	if cfg.save(dir.path_join(PROJECT_FILE)) != OK:
		log_error("Could not write the project file in " + dir)
		return false
	return open_project(dir, true, true)


## Closes the project; the project list shows until one is opened. Save open scripts first.
func close_project() -> void:
	if settings_saving:
		log_error("Wait for the game settings to finish saving before closing the project.")
		return
	if not has_project:
		return
	has_project = false
	if explore:
		set_explore(false)
	if _work_override == "":
		config.set_value("paths", "project_open", "0")
		config.save(SETTINGS_PATH)
	project_changed.emit()


# ---- Explore mode -------------------------------------------------------------------------------
# For looking at everything the game has (levels lit, models, characters, pictures, sounds, text) without editing:
# the screens hide what changes the game, the Logic area and the build and run buttons, and nothing is tracked.
# On in a project with the title bar's Explore button; or opened straight from the project list (Explore the
# Game), in a workspace of its own that is never installed: the game is left as it is.

const EXPLORE_FOLDER := "user://explore"

## The game's scripts, extracted once (per game version) and kept read-only: each project's Extract Scripts copies
## them into its own work folder, which it then changes.
const SHARED_SCRIPTS := "user://shared-scripts"

## True while the project list's Extract Game Scripts runs: projects can't be created or opened until it is done.
var making_shared := false


## The folder of the shared extraction (testing: --shared-dir=<folder>, so test runs never replace the real one).
func shared_dir() -> String:
	var test := "" if world_explorer else cmd_arg("shared-dir").replace("\\", "/")
	return test if test != "" else ProjectSettings.globalize_path(SHARED_SCRIPTS)


## Whether the shared extraction is there for this game, so a project only copies it.
func has_shared_scripts() -> bool:
	return bool(shared_status().get("ready", false))


var _shared_status := {}

## The shared extraction, as dcotemod shared --json says: {ready, scripts, made, path}, or {} when it cannot tell
## (no game, no dcotemod). Asked once and kept; refresh asks again (after making it, or the game changed).
func shared_status(refresh := false) -> Dictionary:
	if not _shared_status.is_empty() and not refresh:
		return _shared_status
	_shared_status = {}
	if not is_game_valid() or runner.exe_path == "" or not FileAccess.file_exists(runner.exe_path):
		return _shared_status
	var out := []
	var args := PackedStringArray(["shared", "--cache", shared_dir(), "--json"]) + game_args()
	if OS.execute(runner.exe_path, args, out, false) == 0:
		for line: String in "\n".join(out).split("\n", false):
			if line.strip_edges().begins_with("{"):
				var j = JSON.parse_string(line.strip_edges())
				if j is Dictionary:
					_shared_status = j
	return _shared_status
var explore := world_explorer


## Inspector buttons that change something (hidden in Explore mode), by how their text starts.
const EDIT_ACTIONS := ["Replace", "Record", "Restore", "Put Back", "Put It Back", "Remove", "Duplicate", "Delete",
	"Use Original", "Use the Original", "Save", "Reset", "Turn Off", "Turn On", "Bring Back", "Edit", "Change", "Move",
	"Import", "Find Scripts", "Open in Script", "Open the Script", "Rename", "Add ", "Add...", "Cut ", "Undo", "Set ", "Make ", "Copy It"]
## Inspector sections that are about editing, or open scripts (left out in Explore mode).
const EDIT_SECTIONS := ["Moving It", "Copy It", "Put Back", "Added by You", "Scripts", "What Runs It", "In the Scripts", "Character Changes"]


func is_edit_action(text: String) -> bool:
	for w: String in EDIT_ACTIONS:
		if text.begins_with(w):
			return true
	return text.ends_with(" in Scripts") or text.ends_with(" in the Scripts")   # Scripts is not part of Explore mode


func is_edit_section(name: String) -> bool:
	for w: String in EDIT_SECTIONS:
		if name.begins_with(w):
			return true
	return false


func explore_dir() -> String:
	var root := ProjectSettings.globalize_path(EXPLORE_FOLDER).replace("\\", "/").trim_suffix("/")
	return root.path_join(game_dir().simplify_path().md5_text()) if world_explorer else root


## True in the Explore workspace (opened from the project list): there is no project of yours to edit.
func is_explore_workspace() -> bool:
	return has_project and work_dir().replace("\\", "/").trim_suffix("/") == explore_dir()


func set_explore(on: bool) -> void:
	if world_explorer or explore == on:
		return
	explore = on
	explore_changed.emit(on)
	log_message("Explore mode on: look around, nothing is changed." if on else "Explore mode off: editing is back.", LogKind.NORMAL)


## Project list > Explore the Game: the Explore workspace, opened without touching the game's files (its scripts
## are extracted there once, for the points and links; reading the game only).
func open_explore() -> void:
	if not is_game_valid():
		log_error("Set the game folder first (Project > Project Settings).")
		return
	var dir := explore_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(dir.path_join(PROJECT_FILE)):
		var cfg := ConfigFile.new()
		cfg.set_value("project", "name", "Exploring the Game")
		cfg.set_value("project", "description", "View only: nothing here is installed into the game")
		cfg.save(dir.path_join(PROJECT_FILE))
	explore = true
	if not open_project(dir, false, false, false):
		explore = world_explorer
		return
	explore_changed.emit(true)
	_extract_explore()


## The workspace's scripts (Characters and Levels read them): extracted once, when nothing else is running.
func _extract_explore() -> void:
	while is_busy():
		await busy_changed
	if has_project and is_explore_workspace() and not is_extracted():
		Workflow.extract()


## Called once at startup. Like Godot, the app starts at the project list rather than in a project; --project=<dir>
## opens one straight away (for testing). A work folder from before projects is put on the list, so it isn't lost.
func open_last_project() -> void:
	if world_explorer:
		return
	var test := cmd_arg("project")
	if test != "":
		open_project(test, false)
		return
	var dir := work_dir().replace("\\", "/").trim_suffix("/")
	var recent: Array = config.get_value("projects", "recent", [])
	# Editor Settings > On Startup: open the last project instead of showing the list
	if get_setting("startup", "list") == "last" and cmd_arg("project-list") == "" and not recent.is_empty() \
			and _project_file(String(recent[0])) != null:
		open_project(String(recent[0]))
		return
	if DirAccess.dir_exists_absolute(dir) and not recent.has(dir) and _project_file(dir) != null:
		recent.append(dir)
		config.set_value("projects", "recent", recent)
		config.save(SETTINGS_PATH)
		project_changed.emit()   # the project list is already up: show the folder on it


## Recent projects, newest first: [{"dir", "name"}] for folders that still have a project file.
func recent_projects() -> Array:
	var out := []
	for d in config.get_value("projects", "recent", []):
		var file := String(d).path_join(PROJECT_FILE)
		if FileAccess.file_exists(file):
			var cfg := ConfigFile.new()
			ProjectFile.read(file, cfg)
			out.append({"dir": d, "name": String(cfg.get_value("project", "name", String(d).get_file())),
				"author": String(cfg.get_value("project", "author", "")),
				"description": String(cfg.get_value("project", "description", "")),
				"logo": String(cfg.get_value("project", "logo", "")),
				"modified": FileAccess.get_modified_time(file)})
	return out


## Recent-list folders that no longer hold a project.
func missing_projects() -> Array:
	return config.get_value("projects", "recent", []).filter(func(d) -> bool:
		return not FileAccess.file_exists(String(d).path_join(PROJECT_FILE)))


func remove_missing_projects() -> void:
	for d in missing_projects():
		_forget_recent(d)


## Adds every project folder found under a folder (one level deep, and the folder itself) to the list.
func scan_projects(root: String) -> int:
	var found := 0
	var dirs := [root]
	for sub in DirAccess.get_directories_at(root):
		dirs.append(root.path_join(sub))
	var list: Array = config.get_value("projects", "recent", [])
	for d in dirs:
		d = String(d).replace("\\", "/").trim_suffix("/")
		if FileAccess.file_exists(d.path_join(PROJECT_FILE)) and not list.has(d):
			list.append(d)
			found += 1
	config.set_value("projects", "recent", list)
	config.save(SETTINGS_PATH)
	return found


func _add_recent(dir: String) -> void:
	var list: Array = config.get_value("projects", "recent", [])
	list.erase(dir)
	list.push_front(dir)
	config.set_value("projects", "recent", list.slice(0, MAX_RECENT))
	config.save(SETTINGS_PATH)


func _forget_recent(dir: String) -> void:
	var list: Array = config.get_value("projects", "recent", [])
	list.erase(dir)
	config.set_value("projects", "recent", list)
	config.save(SETTINGS_PATH)


## Takes a project off the recent list; its folder is left as it is.
func remove_recent(dir: String) -> void:
	_forget_recent(dir)


func sound_dir() -> String:
	return game_dir().path_join("Pc Sound")


func game_args() -> PackedStringArray:
	var g := game_dir()
	return PackedStringArray(["--game", g]) if g != "" else PackedStringArray()


func work_args() -> PackedStringArray:
	return PackedStringArray(["--work", work_dir()])


func is_game_valid() -> bool:
	return is_game_folder(game_dir())


static func is_game_folder(path: String) -> bool:
	return path != "" and FileAccess.file_exists(path.path_join("Scripts/01_house.bat"))


func is_extracted() -> bool:
	return FileAccess.file_exists(work_dir().path_join(".dcotemod/src.sha256"))


## Screens that work before the scripts are extracted. The others read the extracted scripts (and what extract
## unpacks with them), and show empty pages without them.
const BEFORE_EXTRACT := ["Home", "Logs", "Wiki"]


## Whether a project is open whose scripts are not extracted yet: then only Home and Logs open.
var extracting := false   # dcotemod extract is running (Workflow sets it)


func needs_extract() -> bool:
	return has_project and not is_extracted()


## Whether modded scripts are installed: in the mods folder (listed by dcotemod install), or over Scripts (an
## older install, or a game without a hook that reads the mods folder).
func has_script_backup() -> bool:
	return game_dir() != "" and (FileAccess.file_exists(game_dir().path_join(MODS_INSTALLED))
		or DirAccess.dir_exists_absolute(game_dir().path_join(SCRIPT_BACKUP)))


## What is installed in the game, as {"scripts": [...], "sounds": [...], "textures": [...]} of paths relative to
## the game folder. Scripts: the bundles dcotemod install listed. Sounds: the originals kept aside. Textures: copies
## in the mods folder (other than script bundles and mod packs).
func installed_changes() -> Dictionary:
	var out := {"scripts": [], "sounds": [], "textures": [], "text": []}
	var g := game_dir()
	if g == "":
		return out
	var listed := g.path_join(MODS_INSTALLED)
	if FileAccess.file_exists(listed):
		for line in FileAccess.get_file_as_string(listed).split("\n", false):
			if line.strip_edges() != "":
				out["scripts"].append(line.strip_edges())
	elif DirAccess.dir_exists_absolute(g.path_join(SCRIPT_BACKUP)):
		out["scripts"] = _files_under(g.path_join(SCRIPT_BACKUP), "")
	var backup := sound_dir().path_join(SOUND_BACKUP)
	if DirAccess.dir_exists_absolute(backup):
		out["sounds"] = _files_under(backup, "")
	# replaced textures: the files dcotemod's list names (one line per texture: "file|id"). Mod packs' files and
	# files no list knows are not this project's (unknown_mods_files lists those)
	var tex_list := g.path_join("mods/.dcotemod-textures.txt")
	if FileAccess.file_exists(tex_list):
		var seen := {}
		for line in FileAccess.get_file_as_string(tex_list).split("\n", false):
			var f := line.strip_edges().get_slice("|", 0)
			if line.contains("|") and f != "" and not seen.has(f.to_lower()):
				seen[f.to_lower()] = true
				out["textures"].append(f)
	var text_list := g.path_join("mods/.dcotemod-text.json")
	if FileAccess.file_exists(text_list):
		var t = JSON.parse_string(FileAccess.get_file_as_string(text_list))
		if t is Dictionary:
			for k in t:
				out["text"].append("%s: %s" % [k, t[k]])
	return out


var _unknown_cache := []   # [game folder, msec, files]
var _unknown_stale := false

## Game files in the mods folder that no project and no mod pack owns (dcotemod state unknown): left by an older
## version, another tool or by hand. Nothing resets them, and the game reads them. Read again after 20 s, or
## when the game's state may have changed (settings_changed "game").
func unknown_mods_files() -> Array:
	var g := game_dir()
	if g == "" or runner.exe_path == "" or not FileAccess.file_exists(runner.exe_path):
		return []
	if not _unknown_cache.is_empty() and _unknown_cache[0] == g and Time.get_ticks_msec() - int(_unknown_cache[1]) < 20000 and not _unknown_stale:
		return _unknown_cache[2]
	var out := []
	var files := []
	if OS.execute(runner.exe_path, PackedStringArray(["state", "unknown"]) + game_args(), out, false) == 0:
		for line: String in "\n".join(out).split("\n", false):
			if line.strip_edges() != "":
				files.append(line.strip_edges())
	_unknown_cache = [g, Time.get_ticks_msec(), files]
	_unknown_stale = false
	return files


func _files_under(dir: String, rel: String) -> Array:
	var out := []
	var d := DirAccess.open(dir.path_join(rel))
	if d == null:
		return out
	for f in d.get_files():
		out.append(rel.path_join(f) if rel != "" else f)
	for sub in d.get_directories():
		out.append_array(_files_under(dir, rel.path_join(sub) if rel != "" else sub))
	return out


func is_sound_replaced(rel: String) -> bool:
	return FileAccess.file_exists(sound_dir().path_join(SOUND_BACKUP).path_join(rel))


# ---- running dcotemod ---------------------------------------------------------------------------

## Runs dcotemod.exe; on_done(exit_code, output) is called on the main thread.
func run(args: PackedStringArray, on_done := Callable(), quiet := false) -> bool:
	if explorer_closing or settings_saving:
		return false
	if explore and Workflow.writes_game(args):
		log_error("Explore mode changes nothing in the game: turn off Explore (the title bar) to edit.")
		return false
	if not runner.busy and Workflow.changes_set_aside() and Workflow.writes_game(args):
		return Workflow.put_back_then(args, on_done, quiet)
	return runner.run(args, on_done, quiet)


var settings_saving := false

func set_settings_saving(saving: bool) -> void:
	settings_saving = saving
	busy_changed.emit(is_busy())


func is_busy() -> bool:
	return (runner != null and runner.busy) or settings_saving


## Runs dcotemod once the task now running is done: for a screen that reads its list as it opens, which may be while
## another task runs (run alone refuses then, and the screen would wait on "Reading..." for good). False if it could
## not start. The same command asked for again while it waits or runs is not run twice: a screen asked to reload
## several times as the Studio starts (the game and work folders are set one after the other) reads once.
func run_when_free(args: PackedStringArray, on_done := Callable(), quiet := false) -> bool:
	var key := "\n".join(args)
	if _waiting_runs.has(key):
		return true
	_waiting_runs[key] = true
	while is_busy():
		await busy_changed
	var ok := run(args, on_done, quiet)
	while ok and is_busy():
		await busy_changed
	_waiting_runs.erase(key)
	return ok


var _waiting_runs := {}   # the commands run_when_free has waiting or running


## For a quiet run that failed: logs its output unless the Output panel already shows why. dcotemod writes its
## errors ("ERROR: ...") to stderr, which shows even in a quiet run.
func log_failure(out: String) -> void:
	for l in out.split("\n", false):
		if l.strip_edges().begins_with("ERROR"):
			return
	if out.strip_edges() != "":
		log_error(out.strip_edges())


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
		if text.begins_with("Unknown command '"):   # a dcotemod older than the Studio
			log_error("The dcotemod Mod Studio runs (%s) is older than Mod Studio %s. Use the one that came with this Mod Studio: clear the dcotemod path in Project > Project Settings." % [native_path(runner.exe_path), ProjectSettings.get_setting("application/config/version")])
	elif text.begins_with("> "):
		log_message(text, LogKind.COMMAND)
	else:
		log_message(text)


func open_script(rel: String, line := 0) -> void:
	if explore:
		log_message("Scripts are not part of Explore mode: turn off Explore (the title bar) to read and edit them.", LogKind.NORMAL)
		return
	main_screen_requested.emit("Scripts")
	script_open_requested.emit(rel.replace("\\", "/"), line)


## The main screen shown (Main.show_main_screen), and what each screen last showed in the Inspector, so
## switching tabs brings back that tab's own selection: the Inspector always shows what is in front.
var current_screen := ""
var _by_screen := {}


## Every popup menu (the menu bar's, toolbar menus, right-click menus, the lists of OptionButtons), made now or
## later, fits its items each time it opens and is never taller than most of the window: a longer list scrolls.
## Godot keeps the size a menu once grew to, and opens a long OptionButton list as tall as the screen.
func _watch_popup(n: Node) -> void:
	var dlg := n as AcceptDialog
	if dlg != null and not dlg.has_meta("fitted"):
		dlg.set_meta("fitted", true)
		dlg.about_to_popup.connect(func() -> void: _fit_dialog.call_deferred(dlg))
		return
	var m := n as PopupMenu
	if m == null or m.has_meta("fitted"):
		return
	m.set_meta("fitted", true)
	m.about_to_popup.connect(_fit_popup.bind(m))


## Every dialog, once open, is as tall as its content at its real width and no taller than the window. A
## wrapping label is measured before the dialog has a width, one word to a line, which made dialogs (Add > Character
## Spawn) several screens tall.
func _fit_dialog(d: AcceptDialog) -> void:
	for i in 2:
		await get_tree().process_frame
	if not is_instance_valid(d) or not d.visible:
		return
	var win := get_tree().root
	var tall := int(minf(win.size.y, DisplayServer.screen_get_usable_rect(win.current_screen).size.y) * 0.9)
	var before := d.size
	d.size = Vector2i(d.size.x, 0)   # grows back to what its content needs at this width
	if d.size.y > tall:
		d.size = Vector2i(d.size.x, tall)
	if d.size != before:
		d.position = win.position + (win.size - d.size) / 2


func _fit_popup(m: PopupMenu) -> void:
	var win := get_tree().root
	var tall := maxi(int(minf(win.size.y, DisplayServer.screen_get_usable_rect(win.current_screen).size.y) * 0.6), 200)
	m.wrap_controls = true   # the size of its items...
	m.max_size = Vector2i.ZERO
	m.reset_size()
	if m.size.y > tall:
		m.wrap_controls = false   # ...but no taller than this: the list scrolls
		m.size = Vector2i(m.size.x + 16, tall)
	_clamp_popup.call_deferred(m, tall)   # an OptionButton sizes its list again after this


func _clamp_popup(m: PopupMenu, tall: int) -> void:
	if is_instance_valid(m) and m.visible and (m.size.y > tall or not m.wrap_controls) and m.size.y != tall:
		m.wrap_controls = false
		m.size = Vector2i(m.size.x, tall)


## Opens a menu's popup just under the control it drops from (a MenuBar or MenuButton). Godot places it at
## the foot of the bar's own row, which with the app's UI scale covers part of the menu names.
func drop_below(m: PopupMenu, under: Control) -> void:
	m.about_to_popup.connect(func() -> void:
		m.position.y = int((under.get_screen_transform() * Vector2(0, under.size.y)).y))


func select(kind: String, rel: String, from: Node = null) -> void:
	_by_screen[String(from.name) if from != null else current_screen] = ["sel", kind, rel]
	if from != null and not from.is_visible_in_tree():
		return
	selection_changed.emit(kind, rel)


## Shows the current screen's last selection in the Inspector, or nothing.
func replay_selection() -> void:
	var s: Array = _by_screen.get(current_screen, [])
	if s.is_empty():
		selection_changed.emit("", "")
	elif s[0] == "sel":
		selection_changed.emit(s[1], s[2])
	else:
		inspected = s[1]
		selection_changed.emit("info", str(inspected.get("title", "")))


## What the Inspector shows for kind "info": any screen's selection (a model, a difficulty value, a texture).
## {"title": String, "icon": Texture2D, "sections": [{"name": String, "rows": [[label, value, tooltip], ...],
## "buttons": [[text, Callable, tooltip], ...], "text": String}, ...]}
var inspected := {}


## from: the screen sending it. A screen that is not in front is remembered for when it is, not shown.
func inspect_info(info: Dictionary, from: Node = null) -> void:
	_by_screen[String(from.name) if from != null else current_screen] = ["info", info]
	if from != null and not from.is_visible_in_tree():
		return
	inspected = info
	selection_changed.emit("info", str(info.get("title", "")))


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
	# the original: the backup if the sound is replaced, else the file itself
	var path := sound_dir().path_join(SOUND_BACKUP + "/" + rel if original and is_sound_replaced(rel) else rel)
	if not FileAccess.file_exists(path):
		log_error("Could not play %s: the file is missing" % path)
		return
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
