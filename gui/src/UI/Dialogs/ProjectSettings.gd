## Project > Project Settings: the mod's name and details (kept in the project file), the game folder, the
## project folder and where dcotemod.exe is.
extends AcceptDialog

## Project details: key in the project file -> [label, tooltip]
const DETAILS := {
	"name": ["Mod Name", "What the mod is called; also the name of its mod pack"],
	"author": ["Author", "Who made it"],
	"version": ["Version", "The mod's version, e.g. 1.0"],
	"description": ["Description", "What the mod does. The launcher's Mods page shows it"],
	"attribution": ["Attribution", "Credits: whose work the mod uses or builds on (tools, sounds, ideas), and their licenses. The launcher's Mods page shows it"],
}
## Keys edited in a box of several lines.
const MULTILINE := ["description", "attribution"]
const PackLogo := preload("res://src/Classes/PackLogo.gd")
const APP_ICON := preload("res://assets/graphics/icon.svg")

@onready var edits := {"game": %GameEdit, "dcotemod": %ToolEdit}
var details := {}   # key -> LineEdit
var ai_box: CheckBox     # project value "ai_art": "yes" or "no"
var ai_note: LineEdit    # project value "ai_note"
var logo_preview: TextureRect   # project value "logo": logo.png or logo.jpg in the project folder
var logo_remove: Button
var logo_status: Label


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
	_add_logo_row(grid)
	_add_ai_row(grid)
	var content: VBoxContainer = %GameEdit.get_parent().get_parent()
	content.add_child(grid)
	content.move_child(grid, 0)
	var sep := HSeparator.new()
	content.add_child(sep)
	content.move_child(sep, 1)


## The mod's logo: shown in the project list, on Home, and on the launcher's Mods page once exported.
func _add_logo_row(grid: GridContainer) -> void:
	var l := Label.new()
	l.text = "Logo"
	grid.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_preview = TextureRect.new()
	logo_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_preview.custom_minimum_size = Vector2(48, 48)
	row.add_child(logo_preview)
	var pick := Button.new()
	pick.text = "Choose..."
	pick.tooltip_text = PackLogo.RULES + " It is copied into the project folder, and into the mod pack on export"
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.pressed.connect(_pick_logo)
	row.add_child(pick)
	logo_remove = Button.new()
	logo_remove.text = "Remove"
	logo_remove.tooltip_text = "No logo: the app's icon is shown instead"
	logo_remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo_remove.pressed.connect(func() -> void:
		PackLogo.remove(Global.work_dir())
		Global.set_project_value("logo", "")
		_fill_logo())
	row.add_child(logo_remove)
	logo_status = Label.new()
	logo_status.theme_type_variation = &"DimLabel"
	logo_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo_status.clip_text = true
	row.add_child(logo_status)
	grid.add_child(row)


func _pick_logo() -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = "Choose a Logo"
	fd.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; PNG or JPEG"])
	fd.file_selected.connect(func(path: String) -> void:
		set_logo(path)
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


## Makes a picture the project's logo, after checking it (also --logo=<file> with --dialog=ProjectSettings, testing).
func set_logo(path: String) -> void:
	var got: String = PackLogo.import(path, Global.work_dir())
	if got.begins_with("!"):
		Global.log_error("Can't use %s as the logo: %s. %s" % [path.get_file(), got.substr(1), PackLogo.RULES])
		logo_status.text = "Not used: " + got.substr(1)
		return
	if str(Global.project_value("logo", "")) == got:
		Global.project_changed.emit()   # the same name, a new picture: show it everywhere
	else:
		Global.set_project_value("logo", got)
	_fill_logo()


func _fill_logo() -> void:
	if logo_preview == null:
		return   # the project opened before this dialog was ready
	var rel := str(Global.project_value("logo", ""))
	var tex: Texture2D = PackLogo.project_texture(Global.work_dir(), rel)
	logo_preview.texture = tex if tex != null else APP_ICON
	logo_preview.modulate.a = 1.0 if tex != null else 0.4
	logo_remove.disabled = rel == ""
	if rel == "":
		logo_status.text = "None. " + PackLogo.RULES
	elif tex == null:
		logo_status.text = "%s can't be shown: choose another picture." % rel
	else:
		logo_status.text = "%s, %d x %d" % [rel, tex.get_width(), tex.get_height()]
	logo_status.tooltip_text = logo_status.text


## AI usage: a box the author ticks if AI made any of the mod's art, with an optional note. Packs carry the answer
## and the launcher shows it.
func _add_ai_row(grid: GridContainer) -> void:
	var l := Label.new()
	l.text = "AI Usage"
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_child(l)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai_box = CheckBox.new()
	ai_box.text = "AI was used to make art in this mod"
	ai_box.tooltip_text = "Pictures, textures, models, sounds, voices, music or writing made or changed with generative AI"
	ai_box.toggled.connect(func(on: bool) -> void:
		ai_note.editable = on
		Global.set_project_value("ai_art", "yes" if on else "no"))
	box.add_child(ai_box)
	ai_note = LineEdit.new()
	ai_note.placeholder_text = "What AI was used for (optional), e.g. the new poster textures"
	ai_note.tooltip_text = "Shown with your answer on the launcher's Mods page"
	ai_note.text_submitted.connect(func(_t: String) -> void: _apply_ai_note())
	ai_note.focus_exited.connect(_apply_ai_note)
	box.add_child(ai_note)
	box.add_child(honor_label())
	grid.add_child(box)


## The honor-system reminder shown under the AI usage box here and in Export Mod Pack.
static func honor_label() -> Label:
	var h := Label.new()
	h.text = "This is on the honor system: nobody checks it, so please be honest. Players see your answer on the launcher's Mods page."
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.custom_minimum_size.x = 300
	h.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	return h


func _apply_ai_note() -> void:
	Global.set_project_value("ai_note", ai_note.text.strip_edges() if ai_box.button_pressed else "")


func _fill_details() -> void:
	for key in details:
		details[key].text = str(Global.project_value(key, ""))
	ai_box.set_pressed_no_signal(str(Global.project_value("ai_art", "")) == "yes")
	ai_note.text = str(Global.project_value("ai_note", ""))
	ai_note.editable = ai_box.button_pressed
	_fill_logo()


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
	if Global.cmd_arg("logo") != "":   # --logo=<picture>: choose it as the logo (testing)
		set_logo(Global.cmd_arg("logo"))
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
	_apply_ai_note()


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
		fd.filters = PackedStringArray(["%s ; dcotemod" % Global.TOOL_NAME])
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
