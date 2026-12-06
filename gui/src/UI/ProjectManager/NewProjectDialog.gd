## Project > New Project: the mod's name, what it does, who made it, and the folder to keep it in. The folder follows the
## name (Documents\DCoTE-mods\projects\<name>) until it is changed by hand.
extends ConfirmationDialog

const ExportPackScript := preload("res://src/UI/Dialogs/ExportPack.gd")

var name_edit: LineEdit
var description_edit: LineEdit
var author_edit: LineEdit
var folder_edit: LineEdit
var _folder_by_hand := false


func _ready() -> void:
	add_to_group("new_project")
	title = "New Project"
	ok_button_text = "Create"
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	name_edit = _row(grid, "Mod Name", "What the mod is called, e.g. Harder Combat")
	grid.add_child(Control.new())
	description_edit = _row(grid, "Description", "What the mod does, in a sentence")
	grid.add_child(Control.new())
	author_edit = _row(grid, "Created by", "Your name as the launcher shows it on the mod (\"by ...\")")
	grid.add_child(Control.new())
	folder_edit = _row(grid, "Folder", "Where the project keeps its scripts and files")
	var browse := Button.new()
	browse.icon = preload("res://assets/graphics/icons/godot/FolderBrowse.svg")
	browse.tooltip_text = "Browse"
	browse.pressed.connect(_browse)
	grid.add_child(browse)
	name_edit.text_changed.connect(_on_name_changed)
	name_edit.text_submitted.connect(_on_submitted)
	folder_edit.text_changed.connect(_on_folder_changed)
	confirmed.connect(_create)


func _row(grid: GridContainer, label: String, tooltip: String) -> LineEdit:
	var l := Label.new()
	l.text = label
	grid.add_child(l)
	var e := LineEdit.new()
	e.custom_minimum_size.x = 520
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.tooltip_text = tooltip
	grid.add_child(e)
	return e


func popup_new() -> void:
	name_edit.text = ""
	description_edit.text = ""
	author_edit.text = String(Global.config.get_value("pack", "author", ""))
	_folder_by_hand = false
	_on_name_changed("")
	reset_size()
	popup_centered()
	name_edit.grab_focus()


func _on_name_changed(_t: String) -> void:
	if not _folder_by_hand:
		folder_edit.set_block_signals(true)
		folder_edit.text = Global.native_path(Global.projects_root().path_join(ExportPackScript.make_id(name_edit.text)))
		folder_edit.set_block_signals(false)
	_update()


func _on_folder_changed(_t: String) -> void:
	_folder_by_hand = true
	_update()


func _on_submitted(_t: String) -> void:
	if not get_ok_button().disabled:
		_create()


func _update() -> void:
	var dir := folder_edit.text.strip_edges().replace("\\", "/")
	var taken := dir != "" and FileAccess.file_exists(dir.path_join(Global.PROJECT_FILE))
	get_ok_button().disabled = name_edit.text.strip_edges() == "" or dir == "" or taken
	get_ok_button().tooltip_text = "There is a project in that folder already" if taken else ""


func _browse() -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	fd.title = "Folder for the project"
	fd.dir_selected.connect(func(d: String) -> void:
		folder_edit.text = Global.native_path(d)
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _create() -> void:
	hide()
	var mod_name := name_edit.text.strip_edges()
	var dir := folder_edit.text.strip_edges()
	var desc := description_edit.text.strip_edges()
	var author := author_edit.text.strip_edges()
	Global.leave_project.call(_make.bind(mod_name, desc, dir, author))


func _make(mod_name: String, desc: String, dir: String, author: String) -> void:
	if Global.new_project(mod_name, desc, dir, author) and Global.is_game_valid():
		Global.confirm.call("Extract the game's scripts into %s now?\nIt takes about half a minute." % mod_name,
			"Extract Scripts", Workflow.extract)
