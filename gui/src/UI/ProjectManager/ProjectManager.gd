## The project list, like the Godot Project Manager: shown when no project is open (on a first run, or after
## Project > Close Project). It covers the editor until a project is created or opened.
extends PanelContainer

const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")

var list: Tree
var open_button: Button
var remove_button: Button
var empty_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("1f2124")
	add_theme_stylebox_override("panel", bg)

	var center := CenterContainer.new()
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(900, 520)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "DCoTE Mod Studio: Projects"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var hint := Label.new()
	hint.text = "A project holds one mod: its name and details, its own extracted scripts, sound notes and settings edits."
	hint.theme_type_variation = &"DimLabel"
	box.add_child(hint)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)

	list = Tree.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.columns = 2
	list.column_titles_visible = true
	list.set_column_title(0, "Project")
	list.set_column_title(1, "Folder")
	list.set_column_expand_ratio(0, 2)
	list.set_column_expand_ratio(1, 3)
	list.hide_root = true
	list.select_mode = Tree.SELECT_ROW
	list.item_activated.connect(_open_selected)
	list.item_selected.connect(_update_buttons)
	row.add_child(list)
	empty_label = Label.new()
	empty_label.text = "No projects yet. Press New Project to start one."
	empty_label.theme_type_variation = &"DimLabel"
	empty_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	list.add_child(empty_label)

	var buttons := VBoxContainer.new()
	buttons.custom_minimum_size.x = 190
	row.add_child(buttons)
	_button(buttons, "New Project...", "Name a new mod and make a folder for it", _new_project)
	_button(buttons, "Open...", "Open a project file (project.dcotemod) from any folder", _browse)
	open_button = _button(buttons, "Open Selected", "Open the project selected in the list (or double-click it)", _open_selected)
	remove_button = _button(buttons, "Remove from List", "Take the project off this list; its folder and files are kept", _remove_selected)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	_button(buttons, "Quit", "Close DCoTE Mod Studio", func() -> void: get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST))

	Global.project_changed.connect(refresh)
	refresh()


func _button(parent: Control, text: String, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Shown while no project is open; force: show it anyway (--project-list, for testing).
func refresh(force := false) -> void:
	visible = force or not Global.has_project
	if not visible:
		return
	list.clear()
	var root := list.create_item()
	for p in Global.recent_projects():
		var it := list.create_item(root)
		it.set_text(0, p["name"])
		it.set_icon(0, FOLDER_ICON)
		it.set_text(1, String(p["dir"]).replace("/", "\\"))
		it.set_tooltip_text(1, String(p["dir"]).replace("/", "\\"))
		it.set_metadata(0, p["dir"])
	var first := root.get_first_child()
	empty_label.visible = first == null
	if first != null:
		first.select(0)
	_update_buttons()


func _update_buttons() -> void:
	var has := list.get_selected() != null
	open_button.disabled = not has
	remove_button.disabled = not has


func _open_selected() -> void:
	var it := list.get_selected()
	if it != null:
		Global.open_project(it.get_metadata(0))


func _remove_selected() -> void:
	var it := list.get_selected()
	if it != null:
		Global.remove_recent(it.get_metadata(0))
		refresh()


func _new_project() -> void:
	get_tree().call_group("new_project", "popup_new")


func _browse() -> void:
	browse_project(self)


## Asks for a project file and opens its folder. A folder from before projects (no project file) can be opened
## by picking any file in it.
static func browse_project(owner: Node) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = "Open Project"
	fd.filters = PackedStringArray(["*.dcotemod ; DCoTE Mod Studio project"])
	fd.current_dir = Global.projects_root() if DirAccess.dir_exists_absolute(Global.projects_root()) else Global.work_dir().get_base_dir()
	fd.file_selected.connect(func(path: String) -> void:
		fd.queue_free()
		Global.leave_project.call(Global.open_project.bind(path.get_base_dir())))
	fd.canceled.connect(fd.queue_free)
	owner.add_child(fd)
	fd.popup_centered_ratio(0.6)
