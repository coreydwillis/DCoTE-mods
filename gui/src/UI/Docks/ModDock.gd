## The Mod dock (top left, where Godot keeps the Scene dock): the state of the mod and the workflow buttons.
extends ScrollContainer

const OK_ICON := preload("res://assets/graphics/icons/godot/StatusSuccess.svg")
const WARN_ICON := preload("res://assets/graphics/icons/godot/StatusWarning.svg")
const ERROR_ICON := preload("res://assets/graphics/icons/godot/StatusError.svg")
const INFO_ICON := preload("res://assets/graphics/icons/godot/Info.svg")
const PROJECT_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")

var _buttons: Array[Button] = []

@onready var status_box: VBoxContainer = %Status
@onready var buttons_box: GridContainer = %Buttons


func _ready() -> void:
	add_to_group("mod_dock")
	_add_button("Extract Scripts", "Unpack and decompile all level scripts into the project folder (about half a minute)", Workflow.extract)
	_add_button("Build", "Recompile the changed scripts and rebuild the level bundles in the work folder (Alt+B). Install puts them in the game", Workflow.build)
	_add_button("Install into Game", "Build, then put the changed bundles in the game's mods folder, where the HD Patch and DCoTEHook make the game read them. The game's own files are not changed.
Start a New Game to see the changes: a saved game keeps the scripts it was saved with", Workflow.install)
	_add_button("Restore Originals", "Remove the installed bundles, so the game uses its own scripts again", Workflow.restore)
	_add_button("Verify Tool Chain", "Round-trip test on the game's scripts in a temporary folder (under a minute)", Workflow.verify)
	var settings := Button.new()
	settings.text = "Project Settings..."
	settings.tooltip_text = "The mod's name, description and credits, the game folder and where dcotemod.exe is"
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func() -> void: get_tree().call_group("project_settings", "popup_settings"))
	buttons_box.add_child(settings)
	Global.settings_changed.connect(func(_k: String) -> void: refresh())
	Global.project_changed.connect(refresh)
	Global.script_status_changed.connect(refresh)
	Global.busy_changed.connect(_on_busy)
	refresh()


func _add_button(text: String, tooltip: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: action.call())
	buttons_box.add_child(b)
	_buttons.append(b)


func _row(tex: Texture2D, text: String, tooltip := "") -> void:
	var h := HBoxContainer.new()
	var i := TextureRect.new()
	i.texture = tex
	i.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(i)
	var l := Label.new()
	l.text = text
	l.tooltip_text = tooltip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	status_box.add_child(h)


func refresh() -> void:
	for c in status_box.get_children():
		c.queue_free()
	if Global.has_project:
		var desc := str(Global.project_value("description", ""))
		_row(PROJECT_ICON, "Project: " + Global.project_name(), (desc + "\n" if desc != "" else "") + Global.work_dir().replace("/", "\\"))
	var g := Global.game_dir()
	if g == "":
		_row(WARN_ICON, "Game folder not set", "Project > Project Settings")
	elif not Global.is_game_valid():
		_row(ERROR_ICON, "Not the game folder", g + " has no Scripts/01_house.bat")
	else:
		_row(OK_ICON, "Game folder found", g.replace("/", "\\"))
		var ch := Global.installed_changes()
		_change_row(ch["scripts"], "script bundle", "Scripts: original", "Your changed bundles are in the game's mods folder; Restore Originals removes them")
		_change_row(ch["sounds"], "sound", "Sounds: original", "Replaced in Pc Sound (originals kept in " + Global.SOUND_BACKUP + "); restore them in the Sounds screen")
		_change_row(ch["textures"], "texture file", "Textures: original", "Replacements in the game's mods folder; restore them in the Textures screen")
		_change_row(ch["text"], "text line", "Text: original", "Subtitles and other lines you changed (dcotemod text set); the edited archives are in the mods folder")
	var settings := get_tree().get_first_node_in_group("settings_screen")
	if Global.has_project and settings and settings.has_method("change_count"):
		var sn: int = settings.change_count()
		_row(WARN_ICON if sn > 0 else OK_ICON, "%d setting(s) changed" % sn if sn > 0 else "Settings: original",
			"Settings screen edits (weapons, AI, player). They go into the game through a mod pack: Project > Export Mod Pack, then enable it in the launcher")
	if Global.is_extracted():
		var n := Global.modified.size()
		_row(OK_ICON, "Scripts extracted", Global.work_dir())
		if Global.script_status_known:
			_row(WARN_ICON if n > 0 else INFO_ICON, "%d script(s) changed" % n, "Changed since extracting; marked (*) in the FileSystem dock")
		else:
			_row(INFO_ICON, "Checking for changed scripts...")
	else:
		_row(WARN_ICON, "Scripts not extracted", "Press Extract Scripts")
	if not FileAccess.file_exists(Global.runner.exe_path):
		_row(ERROR_ICON, "dcotemod.exe not found", Global.runner.exe_path)


## One kind of installed change: a count, with the files in the tooltip.
func _change_row(files: Array, noun: String, none: String, about: String) -> void:
	if files.is_empty():
		_row(OK_ICON, none)
		return
	var shown := files.slice(0, 25)
	var tip := about + "

" + "
".join(PackedStringArray(shown)).replace("/", "\\")
	if files.size() > shown.size():
		tip += "
... and %d more" % (files.size() - shown.size())
	_row(WARN_ICON, "%d %s%s installed" % [files.size(), noun, "" if files.size() == 1 else "s"], tip)


func _on_busy(busy: bool) -> void:
	for b in _buttons:
		b.disabled = busy
