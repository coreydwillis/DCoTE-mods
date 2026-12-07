## The Project Manager, laid out like Godot's: a title bar, a toolbar (Create, Import, Scan, a filter and a sort),
## the project list (name, author, description, folder, last edited) and the actions for the selected project on the
## right. Shown when no project is open (on a first run, or after Project > Close Project). It covers the editor
## until a project is created or opened.
extends PanelContainer

const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")
const SEARCH_ICON := preload("res://assets/graphics/icons/godot/Search.svg")
const EDIT_ICON := preload("res://assets/graphics/icons/godot/Edit.svg")
const LOAD_ICON := preload("res://assets/graphics/icons/godot/Load.svg")
const CLOSE_ICON := preload("res://assets/graphics/icons/godot/Close.svg")
const CLEAR_ICON := preload("res://assets/graphics/icons/godot/Clear.svg")
const BROWSE_ICON := preload("res://assets/graphics/icons/godot/FolderBrowse.svg")
const APP_ICON := preload("res://assets/graphics/icon.svg")
const EXPLORE_ICON := preload("res://assets/graphics/icons/Explore.svg")
const PackLogo := preload("res://src/Classes/PackLogo.gd")
const SORTS := ["Last Edited", "Name", "Path"]

var list: VBoxContainer
var filter_edit: LineEdit
var sort_menu: OptionButton
var empty_label: Label
var count_label: Label
var _actions: Array[Button] = []
var _remove_missing: Button
var _selected := ""            # the selected project's folder
var _rows := {}                # folder -> its row
var _group := ButtonGroup.new()
var _shared_label: Label
var _shared_button: Button
var _shared_redo: Button
var _shared_bar: ProgressBar
var _shared_step: Label
var _locked: Array[Button] = []   # turned off while the game's scripts are extracted
var _auto_tried := ""             # the game folder the extraction was started for by itself (once per run)
var _failed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("1f2124")
	add_theme_stylebox_override("panel", bg)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	# title bar: the app's name on the left, like Godot's logo
	var bar := HBoxContainer.new()
	page.add_child(bar)
	var logo := TextureRect.new()
	logo.texture = APP_ICON
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(32, 32)
	bar.add_child(logo)
	var title := Label.new()
	title.text = "DCoTE Mod Studio"
	title.add_theme_font_size_override("font_size", 20)
	bar.add_child(title)
	var tab := Label.new()
	tab.text = "Projects"
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.add_theme_font_size_override("font_size", 16)
	bar.add_child(tab)
	var version := Label.new()
	version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	version.theme_type_variation = &"DimLabel"
	bar.add_child(version)

	# toolbar
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	page.add_child(tools)
	_locked.append(_tool(tools, "Create", EDIT_ICON, "Name a new mod and make a folder for it (Ctrl+N)", _new_project))
	_locked.append(_tool(tools, "Import", LOAD_ICON, "Open a project file (project.dcotemod) from any folder", _browse))
	_locked.append(_tool(tools, "Scan", BROWSE_ICON, "Find the projects in a folder and add them to the list", _scan))
	var look := _tool(tools, "Explore the Game", EXPLORE_ICON, "Look at everything the game has (levels lit, models, characters, pictures, sounds, text) with nothing to edit and nothing changed. No project needed", func() -> void:
		_when_ready(Global.open_explore))
	_locked.append(look)
	look.add_theme_color_override("font_color", Color("57a0ff"))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(gap)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter Projects"
	filter_edit.right_icon = SEARCH_ICON
	filter_edit.clear_button_enabled = true
	filter_edit.custom_minimum_size.x = 280
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill())
	tools.add_child(filter_edit)
	var sl := Label.new()
	sl.text = "Sort:"
	tools.add_child(sl)
	sort_menu = OptionButton.new()
	for s in SORTS:
		sort_menu.add_item(s)
	sort_menu.select(maxi(0, SORTS.find(Global.get_setting("project_sort", "Last Edited"))))
	sort_menu.item_selected.connect(func(i: int) -> void:
		Global.set_setting("project_sort", SORTS[i])
		_fill())
	tools.add_child(sort_menu)

	# the list and the actions
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("17181b")
	fs.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", fs)
	row.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	empty_label = Label.new()
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_label.theme_type_variation = &"DimLabel"
	frame.add_child(empty_label)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 200
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	_actions.append(_tool(side, "Edit", EDIT_ICON, "Open the selected project (or double-click it, or press Enter)", _open_selected))
	_actions.append(_tool(side, "Show in File Manager", FOLDER_ICON, "Open the project's folder", func() -> void:
		Global.open_folder(_selected)))
	_actions.append(_tool(side, "Remove", CLOSE_ICON, "Take the project off this list; its folder and files are kept", _remove_selected))
	_remove_missing = _tool(side, "Remove Missing", CLEAR_ICON, "Take projects whose folders are gone off the list", func() -> void:
		Global.remove_missing_projects()
		refresh())
	_locked.append(_actions[0])   # Edit
	_locked.append(_actions[2])   # Remove
	_locked.append(_remove_missing)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	# the game's scripts, extracted once for every project
	var head := Label.new()
	head.text = "Game Scripts"
	side.add_child(head)
	_shared_label = Label.new()
	_shared_label.theme_type_variation = &"DimLabel"
	_shared_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shared_label.custom_minimum_size.x = 200
	side.add_child(_shared_label)
	_shared_bar = ProgressBar.new()
	_shared_bar.visible = false
	_shared_bar.max_value = 1
	side.add_child(_shared_bar)
	_shared_step = Label.new()
	_shared_step.theme_type_variation = &"DimLabel"
	_shared_step.add_theme_font_size_override("font_size", 12)
	_shared_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shared_step.custom_minimum_size.x = 200
	_shared_step.visible = false
	side.add_child(_shared_step)
	_shared_button = _tool(side, "Extract Game Scripts", LOAD_ICON, "Get the game's scripts ready (a minute or two, once). Every project then copies them in seconds", func() -> void:
		Workflow.make_shared(false))
	_shared_redo = _tool(side, "Extract Again", CLEAR_ICON, "Extract the game's scripts again, if they seem wrong. Projects keep their own copies until they reset their scripts", func() -> void:
		Global.confirm.call("Extract the game's scripts again?\nProjects keep their own copies; Project > Reset Scripts to the Game's copies the new ones.", "Extract Again", Workflow.make_shared.bind(true)))
	side.add_child(HSeparator.new())
	Global.settings_changed.connect(func(what: String) -> void:
		if what == "game":
			Global.shared_status(true)   # another game folder: is it extracted?
		if what in ["shared", "work", "game"] and visible:
			_show_shared())
	Global.progress_changed.connect(_on_progress)
	Global.busy_changed.connect(func(busy: bool) -> void:
		if not busy and visible:
			_show_shared.call_deferred())
	Global.message_logged.connect(func(line: String, kind: Global.LogKind) -> void:
		if kind == Global.LogKind.ERROR and Global.making_shared:
			_failed = true
			_shared_step.text = line)
	_tool(side, "Quit", null, "Close DCoTE Mod Studio", func() -> void: get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST))
	count_label = Label.new()
	count_label.theme_type_variation = &"DimLabel"
	page.add_child(count_label)

	Global.project_changed.connect(refresh)
	refresh()


func _tool(parent: Control, text: String, tex: Texture2D, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = tex
	b.tooltip_text = tooltip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or Global.making_shared:
		return
	if event.keycode == KEY_N and event.ctrl_pressed:
		_new_project()
	elif event.keycode == KEY_ENTER and _selected != "":
		_open_selected()
	else:
		return
	get_viewport().set_input_as_handled()


## Shown while no project is open; force: show it anyway (--project-list, for testing).
func refresh(force := false) -> void:
	visible = force or not Global.has_project
	if visible:
		_fill()


func _fill() -> void:
	for c in list.get_children():
		c.queue_free()
	_rows.clear()
	var projects := Global.recent_projects()
	var f := filter_edit.text.strip_edges().to_lower()
	if f != "":
		projects = projects.filter(func(p: Dictionary) -> bool:
			return (p["name"] + " " + p["author"] + " " + p["description"] + " " + p["dir"]).to_lower().contains(f))
	match sort_menu.selected:
		0: projects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["modified"] > b["modified"])
		1: projects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
		2: projects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["dir"].naturalnocasecmp_to(b["dir"]) < 0)
	for p in projects:
		_add_row(p)
	empty_label.visible = projects.is_empty()
	if f != "" and projects.is_empty():
		empty_label.text = "No project matches \"%s\"." % filter_edit.text
	else:
		empty_label.text = "No projects yet.\nPress Create to start a mod, or Import to open one."
	if not _rows.has(_selected):
		_selected = projects[0]["dir"] if not projects.is_empty() else ""
	if _rows.has(_selected):
		(_rows[_selected] as Button).button_pressed = true
	var missing := Global.missing_projects().size()
	_remove_missing.disabled = missing == 0
	count_label.text = "%d project(s)%s." % [projects.size(), (", %d missing" % missing) if missing > 0 else ""]
	_show_shared()
	_update_buttons()


## Whether the game's scripts are extracted for every project to copy, and the buttons that make it.
## Started by itself: when the game is found and its scripts are not extracted yet, they are, once, here on the
## project list, so no project has to wait for it.
func _show_shared() -> void:
	var making := Global.making_shared
	_set_locked(making)
	_shared_bar.visible = making
	_shared_step.visible = making or _failed
	if making:
		_shared_label.text = "Getting the game's scripts ready. This happens once and takes a minute or two; projects open when it is done."
		_shared_button.visible = false
		_shared_redo.visible = false
		return
	if Global.extracting:   # a project's copy (not shown here)
		return
	var st := Global.shared_status()
	var ready: bool = st.get("ready", false)
	if ready:
		_failed = false
		_shared_step.visible = false
	if st.is_empty():
		_shared_label.text = "The game folder isn't set. Create or open a project, then set it in Project > Project Settings; the game's scripts are then made ready here."
	elif ready:
		_shared_label.text = "Ready: %d scripts (extracted %s). New projects copy them in seconds." % [int(st.get("scripts", 0)), st.get("made", "")]
	elif _failed:
		_shared_label.text = "The game's scripts could not be extracted. Press Extract Game Scripts to try again."
	else:
		_shared_label.text = "The game's scripts aren't extracted yet."
	_shared_button.visible = not ready and not st.is_empty()
	_shared_redo.visible = ready
	# found the game, nothing extracted: start now, once per game folder (a failed one waits for the button)
	if visible and not ready and not st.is_empty() and _auto_tried != Global.game_dir() and Global.cmd_arg("no-auto-extract") == "":
		_auto_start.call_deferred()   # after startup has reopened the last project, if it does


func _auto_start() -> void:
	await get_tree().process_frame
	if not visible or Global.making_shared or _auto_tried == Global.game_dir():   # visible: no project is open
		return
	if Global.is_busy():
		return   # busy_changed shows this again when the other task is done
	if bool(Global.shared_status().get("ready", true)):
		return
	_auto_tried = Global.game_dir()
	Workflow.make_shared(false)
	_show_shared()


func _on_progress(done: int, total: int, label: String) -> void:
	if not Global.making_shared:
		return
	if total > 0:
		_shared_bar.indeterminate = false
		_shared_bar.max_value = total
		_shared_bar.value = done
		_shared_step.text = "%s: %d of %d" % [label, done, total]
	else:
		_shared_bar.indeterminate = true
		_shared_step.text = label + "..."


## While the game's scripts are extracted nothing can make or open a project.
func _set_locked(on: bool) -> void:
	for b in _locked:
		b.disabled = on or (b in _actions and _selected == "")
	for r: Button in _rows.values():
		r.disabled = on
	if on:
		_remove_missing.disabled = true
	else:
		_remove_missing.disabled = Global.missing_projects().is_empty()


## Runs action now, or after the game's scripts are extracted if they aren't yet (and the game is set).
func _when_ready(action: Callable) -> void:
	if Global.making_shared:
		return
	var st := Global.shared_status()
	if not st.is_empty() and not bool(st.get("ready", false)):
		Workflow.make_shared(false, action)
		_show_shared()
	else:
		action.call()


func _add_row(p: Dictionary) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _group
	b.custom_minimum_size.y = 68
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = Global.native_path(String(p["dir"]))
	var dir: String = p["dir"]
	b.toggled.connect(func(on: bool) -> void:
		if on:
			_selected = dir
			_update_buttons())
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.double_click and e.button_index == MOUSE_BUTTON_LEFT:
			_selected = dir
			_open_selected())
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 10)
	b.add_child(h)
	var icon := TextureRect.new()
	var logo: Texture2D = PackLogo.project_texture(dir, String(p.get("logo", "")))   # the mod's own logo, or the app's icon
	icon.texture = logo if logo != null else APP_ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(56, 44)
	h.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	h.add_child(text)
	var name := Label.new()
	name.text = p["name"] + ("    by " + p["author"] if p["author"] != "" else "")
	name.add_theme_font_size_override("font_size", 17)
	name.clip_text = true
	text.add_child(name)
	if p["description"] != "":
		var d := Label.new()
		d.text = p["description"]
		d.clip_text = true
		d.theme_type_variation = &"DimLabel"
		text.add_child(d)
	var path := Label.new()
	path.text = Global.native_path(String(p["dir"]))
	path.clip_text = true
	path.theme_type_variation = &"DimLabel"
	path.add_theme_font_size_override("font_size", 12)
	text.add_child(path)
	var when := Label.new()
	when.text = _when(int(p["modified"]))
	when.theme_type_variation = &"DimLabel"
	h.add_child(when)
	var pad := Control.new()
	pad.custom_minimum_size.x = 8
	h.add_child(pad)
	for c in h.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(b)
	_rows[dir] = b


static func _when(unix: int) -> String:
	if unix <= 0:
		return ""
	var t := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system()["bias"]) * 60)
	return "%04d-%02d-%02d %02d:%02d" % [t["year"], t["month"], t["day"], t["hour"], t["minute"]]


func _update_buttons() -> void:
	for b in _actions:
		b.disabled = _selected == "" or (Global.making_shared and b in _locked)


func _open_selected() -> void:
	if _selected != "" and not Global.making_shared:
		var dir := _selected
		_when_ready(func() -> void: Global.open_project(dir))


func _remove_selected() -> void:
	if _selected != "":
		Global.remove_recent(_selected)
		_selected = ""
		refresh()


func _new_project() -> void:
	_when_ready(func() -> void: get_tree().call_group("new_project", "popup_new"))


func _browse() -> void:
	_when_ready(browse_project.bind(self))


func _scan() -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	fd.title = "Scan a Folder for Projects"
	if DirAccess.dir_exists_absolute(Global.projects_root()):
		fd.current_dir = Global.projects_root()
	fd.dir_selected.connect(func(d: String) -> void:
		fd.queue_free()
		var n := Global.scan_projects(d)
		Global.log_message("Found %d new project(s) in %s." % [n, Global.native_path(d)])
		refresh())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


## Asks for a project file and opens its folder.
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
