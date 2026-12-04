## The title bar, laid out like the Godot editor's: menus on the left, main-screen buttons in the middle,
## the run bar on the right.
extends PanelContainer

signal main_screen_selected(screen_name: String)

enum ProjectMenu { NEW_PROJECT, OPEN_PROJECT, SAVE_PROJECT, CLOSE_PROJECT, SETTINGS, EXTRACT, BUILD, INSTALL, RESTORE, VERIFY, EXPORT_PACK, OPEN_PACKS, OPEN_GAME, OPEN_WORK, QUIT }
enum EditorMenu { TOGGLE_BOTTOM, SCREENSHOT, FULLSCREEN, OPEN_DATA }
enum HelpMenu { DOCS, SCRIPTING_DOCS, ISSUES, ABOUT, GETTING_STARTED }

@onready var project_menu: PopupMenu = %Project
@onready var editor_menu: PopupMenu = %Editor
@onready var help_menu: PopupMenu = %Help
@onready var main_screens: HBoxContainer = %MainScreens
@onready var build_button: Button = %Build
@onready var run_button: Button = %Run
@onready var stop_button: Button = %Stop
var _scale_menu: PopupMenu
var _recent_menu: PopupMenu


func _ready() -> void:
	_setup_project_menu()
	_setup_editor_menu()
	_setup_help_menu()
	for m: PopupMenu in [project_menu, editor_menu, help_menu]:
		m.about_to_popup.connect(_below_bar.bind(m))
	var group := ButtonGroup.new()
	var n := 1
	for b: Button in main_screens.get_children():
		b.button_group = group
		b.pressed.connect(main_screen_selected.emit.bind(b.name))
		b.shortcut = shortcut_for("main_screen_%d" % n)
		n += 1
	build_button.shortcut = shortcut_for("build_project")
	run_button.shortcut = shortcut_for("run_project")
	stop_button.shortcut = shortcut_for("stop_project")
	build_button.pressed.connect(Workflow.build)
	run_button.pressed.connect(Workflow.run_project)
	stop_button.pressed.connect(Workflow.stop_project)
	Workflow.game_running_changed.connect(_on_game_running)
	Global.busy_changed.connect(_on_busy)


## The MenuBar opens a menu at the foot of its own row, which is shorter than this bar (the main-screen buttons
## are taller), so the menu covered the lower half of the menu names. Open it under the whole bar instead.
func _below_bar(m: PopupMenu) -> void:
	m.position.y = int((get_screen_transform() * Vector2(0, size.y)).y)


## A Shortcut for an input action from the project's Input Map.
static func shortcut_for(action: String) -> Shortcut:
	var ev := InputEventAction.new()
	ev.action = action
	var s := Shortcut.new()
	s.events = [ev]
	return s


func set_main_screen(screen_name: String) -> void:
	for b: Button in main_screens.get_children():
		b.set_pressed_no_signal(b.name == screen_name)


func _setup_project_menu() -> void:
	var m := project_menu
	m.add_item("New Project...", ProjectMenu.NEW_PROJECT)
	m.add_item("Open Project...", ProjectMenu.OPEN_PROJECT)
	_recent_menu = PopupMenu.new()
	_recent_menu.name = "RecentProjects"
	_recent_menu.index_pressed.connect(_on_recent)
	m.add_submenu_node_item("Open Recent", _recent_menu)
	m.add_item("Save Project", ProjectMenu.SAVE_PROJECT)
	m.add_item("Close Project", ProjectMenu.CLOSE_PROJECT)
	m.add_separator()
	m.add_item("Project Settings...", ProjectMenu.SETTINGS)
	m.add_separator()
	m.add_item("Extract Scripts...", ProjectMenu.EXTRACT)
	m.add_shortcut(shortcut_for("build_project"), ProjectMenu.BUILD)
	m.set_item_text(m.get_item_index(ProjectMenu.BUILD), "Build Changed Scripts")
	m.add_item("Install into Game...", ProjectMenu.INSTALL)
	m.add_item("Restore Original Scripts...", ProjectMenu.RESTORE)
	m.add_item("Verify Tool Chain", ProjectMenu.VERIFY)
	m.add_separator()
	m.add_item("Export Mod Pack...", ProjectMenu.EXPORT_PACK)
	m.add_item("Open Mod Packs Folder", ProjectMenu.OPEN_PACKS)
	m.add_separator()
	m.add_item("Open Game Folder", ProjectMenu.OPEN_GAME)
	m.add_item("Open Work Folder", ProjectMenu.OPEN_WORK)
	m.add_separator()
	m.add_shortcut(shortcut_for("quit"), ProjectMenu.QUIT)
	m.set_item_text(m.get_item_index(ProjectMenu.QUIT), "Quit")
	m.id_pressed.connect(_on_project_menu)
	m.about_to_popup.connect(_fill_recent)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.SAVE_PROJECT), "Saves the open scripts and the project's details")
	m.set_item_tooltip(m.get_item_index(ProjectMenu.CLOSE_PROJECT), "Back to the project list")


func _fill_recent() -> void:
	_recent_menu.clear()
	for p in Global.recent_projects():
		_recent_menu.add_item(p["name"])
		_recent_menu.set_item_metadata(_recent_menu.item_count - 1, p["dir"])
		_recent_menu.set_item_tooltip(_recent_menu.item_count - 1, String(p["dir"]).replace("/", "\\"))
		if Global.has_project and p["dir"] == Global.work_dir():
			_recent_menu.set_item_disabled(_recent_menu.item_count - 1, true)   # the open one
	if _recent_menu.item_count == 0:
		_recent_menu.add_item("No recent projects")
		_recent_menu.set_item_disabled(0, true)
	var has := Global.has_project
	for id in [ProjectMenu.SAVE_PROJECT, ProjectMenu.CLOSE_PROJECT, ProjectMenu.SETTINGS]:
		project_menu.set_item_disabled(project_menu.get_item_index(id), not has)


func _on_recent(index: int) -> void:
	var dir = _recent_menu.get_item_metadata(index)
	if dir != null:
		Global.leave_project.call(Global.open_project.bind(dir))


func _setup_editor_menu() -> void:
	var m := editor_menu
	m.add_shortcut(shortcut_for("toggle_bottom_panel"), EditorMenu.TOGGLE_BOTTOM)
	m.set_item_text(m.get_item_index(EditorMenu.TOGGLE_BOTTOM), "Toggle Bottom Panel")
	m.add_shortcut(shortcut_for("take_screenshot"), EditorMenu.SCREENSHOT)
	m.set_item_text(m.get_item_index(EditorMenu.SCREENSHOT), "Take Screenshot")
	m.add_shortcut(shortcut_for("toggle_fullscreen"), EditorMenu.FULLSCREEN)
	m.set_item_text(m.get_item_index(EditorMenu.FULLSCREEN), "Toggle Fullscreen")
	m.add_separator()
	_scale_menu = PopupMenu.new()
	_scale_menu.name = "InterfaceScale"
	_scale_menu.add_radio_check_item("Auto (%d%%)" % roundi(Global.auto_ui_scale() * 100), 0)
	for i in Global.UI_SCALES.size():
		_scale_menu.add_radio_check_item("%d%%" % roundi(Global.UI_SCALES[i] * 100), i + 1)
	_scale_menu.id_pressed.connect(_on_scale_menu)
	m.add_submenu_node_item("Interface Scale", _scale_menu)
	_sync_scale_menu()
	m.add_separator()
	m.add_item("Open Editor Data Folder", EditorMenu.OPEN_DATA)
	m.id_pressed.connect(_on_editor_menu)


func _on_scale_menu(id: int) -> void:
	Global.set_ui_scale("auto" if id == 0 else str(Global.UI_SCALES[id - 1]))
	_sync_scale_menu()


func _sync_scale_menu() -> void:
	var v := Global.get_setting("ui_scale", "auto")
	for i in _scale_menu.item_count:
		var id := _scale_menu.get_item_id(i)
		var on := (v == "auto") if id == 0 else (v.is_valid_float() and is_equal_approx(float(v), Global.UI_SCALES[id - 1]))
		_scale_menu.set_item_checked(i, on)


func _setup_help_menu() -> void:
	var m := help_menu
	m.add_item("Getting Started", HelpMenu.GETTING_STARTED)
	m.add_item("Online Documentation", HelpMenu.DOCS)
	m.add_item("Script Language Reference", HelpMenu.SCRIPTING_DOCS)
	m.add_separator()
	m.add_item("Report a Bug", HelpMenu.ISSUES)
	m.add_separator()
	m.add_item("About DCoTE Mod Studio", HelpMenu.ABOUT)
	m.id_pressed.connect(_on_help_menu)


func _on_project_menu(id: int) -> void:
	match id:
		ProjectMenu.NEW_PROJECT:
			get_tree().call_group("new_project", "popup_new")
		ProjectMenu.OPEN_PROJECT:
			preload("res://src/UI/ProjectManager/ProjectManager.gd").browse_project(self)
		ProjectMenu.SAVE_PROJECT:
			if Global.save_all_scripts.call():
				Global.save_project()
				Global.log_message("Saved project %s." % Global.project_name(), Global.LogKind.SUCCESS)
		ProjectMenu.CLOSE_PROJECT:
			Global.leave_project.call(Global.close_project)
		ProjectMenu.SETTINGS:
			get_tree().call_group("project_settings", "popup_settings")
		ProjectMenu.EXTRACT:
			Workflow.extract()
		ProjectMenu.BUILD:
			Workflow.build()
		ProjectMenu.INSTALL:
			Workflow.install()
		ProjectMenu.RESTORE:
			Workflow.restore()
		ProjectMenu.VERIFY:
			Workflow.verify()
		ProjectMenu.EXPORT_PACK:
			get_tree().call_group("export_pack", "popup_export")
		ProjectMenu.OPEN_PACKS:
			var packs := Global.game_dir().path_join(Global.PACKS_FOLDER)
			DirAccess.make_dir_recursive_absolute(packs)
			Global.open_folder(packs)
		ProjectMenu.OPEN_GAME:
			Global.open_folder(Global.game_dir())
		ProjectMenu.OPEN_WORK:
			Global.open_folder(Global.work_dir())
		ProjectMenu.QUIT:
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)


func _on_editor_menu(id: int) -> void:
	match id:
		EditorMenu.TOGGLE_BOTTOM:
			get_tree().call_group("bottom_panel", "toggle")
		EditorMenu.SCREENSHOT:
			_take_screenshot()
		EditorMenu.FULLSCREEN:
			var w := get_window()
			w.mode = Window.MODE_MAXIMIZED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		EditorMenu.OPEN_DATA:
			OS.shell_open(ProjectSettings.globalize_path("user://"))


func _on_help_menu(id: int) -> void:
	match id:
		HelpMenu.GETTING_STARTED:
			OS.shell_open(Global.DOCS_URL + "/mod-studio.md#getting-started")
		HelpMenu.DOCS:
			OS.shell_open(Global.DOCS_URL)
		HelpMenu.SCRIPTING_DOCS:
			OS.shell_open(Global.DOCS_URL + "/scripting.md")
		HelpMenu.ISSUES:
			OS.shell_open(Global.ISSUES_URL)
		HelpMenu.ABOUT:
			get_tree().call_group("about_dialog", "popup_centered")


func _take_screenshot() -> void:
	var dir := ProjectSettings.globalize_path("user://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("screenshot_%s.png" % Time.get_datetime_string_from_system().replace(":", ""))
	get_viewport().get_texture().get_image().save_png(path)
	Global.log_message("Screenshot saved: " + path, Global.LogKind.SUCCESS)


func _on_busy(busy: bool) -> void:
	build_button.disabled = busy
	run_button.disabled = busy


func _on_game_running(running: bool) -> void:
	stop_button.disabled = not running
