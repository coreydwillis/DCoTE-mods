## Project > Project Settings: the mod's name and details (kept in the project file), the game folder, the
## project folder and where dcotemod.exe is.
extends AcceptDialog

## Project details: key in the project file -> [label, tooltip]
const DETAILS := {
	"name": ["Mod Name", "What the mod is called; also the name of its mod pack"],
	"author": ["Author", "Who made it"],
	"version": ["Version", "The mod's version, e.g. 1.0"],
	"description": ["Description", "What the mod does. The launcher's Mods tab shows it"],
	"attribution": ["Attribution", "Credits: whose work the mod uses or builds on (tools, sounds, ideas), and their licenses. The launcher's Mods tab shows it"],
}
## Keys edited in a box of several lines.
const MULTILINE := ["description", "attribution"]

@onready var edits := {"game": %GameEdit, "dcotemod": %ToolEdit}
var details := {}   # key -> LineEdit


func _ready() -> void:
	_add_details()
	# the project folder is the open project's: switch with Project > Open Project
	%WorkLabel.text = "Project Folder"
	%WorkEdit.editable = false
	%WorkEdit.tooltip_text = "The open project's folder: its scripts, notes and settings edits. Use Project > Open Project to switch."
	%WorkBrowse.icon = preload("res://assets/graphics/icons/godot/Folder.svg")
	%WorkBrowse.tooltip_text = "Show in File Explorer"
	%WorkBrowse.pressed.connect(func() -> void: Global.open_folder(Global.work_dir()))
	%GameBrowse.pressed.connect(_browse.bind("game", true))
	%ToolBrowse.pressed.connect(_browse.bind("dcotemod", false))
	%Detect.pressed.connect(Workflow.detect_game)
	for key in edits:
		var e: LineEdit = edits[key]
		e.text_submitted.connect(_apply.bind(key).unbind(1))
		e.focus_exited.connect(_apply.bind(key))
	confirmed.connect(_apply_all)
	close_requested.connect(_apply_all)
	Global.settings_changed.connect(_on_settings_changed)
	Global.project_changed.connect(_fill_details)


func _add_details() -> void:
	var grid := GridContainer.new()
	grid.name = "Details"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for key in DETAILS:
		var l := Label.new()
		l.text = DETAILS[key][0]
		l.custom_minimum_size.x = %GameLabel.get_combined_minimum_size().x
		grid.add_child(l)
		var e: Control
		if key in MULTILINE:
			var t := TextEdit.new()
			t.custom_minimum_size.y = 72
			t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			e = t
		else:
			var le := LineEdit.new()
			le.text_submitted.connect(_apply_detail.bind(key).unbind(1))
			e = le
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.tooltip_text = DETAILS[key][1]
		e.focus_exited.connect(_apply_detail.bind(key))
		grid.add_child(e)
		details[key] = e
	var content: VBoxContainer = %GameEdit.get_parent().get_parent()
	content.add_child(grid)
	content.move_child(grid, 0)
	var sep := HSeparator.new()
	content.add_child(sep)
	content.move_child(sep, 1)


func _fill_details() -> void:
	for key in details:
		details[key].text = str(Global.project_value(key, ""))


func _apply_detail(key: String) -> void:
	var value: String = details[key].text.strip_edges()
	if key == "name" and value == "":
		details[key].text = Global.project_name()   # a project keeps a name
		return
	Global.set_project_value(key, value)


func popup_settings() -> void:
	for key in edits:
		edits[key].text = _current(key)
	%WorkEdit.text = Global.work_dir()
	_fill_details()
	reset_size()   # fit the content: the window keeps a size it grew to before
	popup_centered()


func _current(key: String) -> String:
	match key:
		"work":
			return Global.work_dir()
		"dcotemod":
			return Global.runner.exe_path
		_:
			return Global.get_setting(key)


func _apply(key: String) -> void:
	var value: String = edits[key].text.strip_edges().replace("\\", "/")
	if value != _current(key):
		Global.set_setting(key, value)


func _apply_all() -> void:
	for key in edits:
		_apply(key)
	for key in details:
		_apply_detail(key)


func _on_settings_changed(key: String) -> void:
	if edits.has(key):
		edits[key].text = _current(key)
	elif key == "work":
		%WorkEdit.text = Global.work_dir()


func _browse(key: String, is_dir: bool) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR if is_dir else FileDialog.FILE_MODE_OPEN_FILE
	if not is_dir:
		fd.filters = PackedStringArray(["dcotemod.exe ; dcotemod"])
	var cur := _current(key)
	if cur != "":
		fd.current_dir = cur if is_dir else cur.get_base_dir()
	fd.dir_selected.connect(_picked.bind(key))
	fd.file_selected.connect(_picked.bind(key))
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _picked(value: String, key: String) -> void:
	edits[key].text = value
	_apply(key)
