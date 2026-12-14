## The title bar, laid out like the Godot editor's: menus on the left, Home and the three areas (World, Assets,
## Logic) in the middle, the run bar on the right. Under it, the screens of the open area as sub-tabs.
extends PanelContainer

signal main_screen_selected(screen_name: String)

## File and Project share these ids (both menus go to _on_project_menu).
enum ProjectMenu { NEW_PROJECT, OPEN_PROJECT, SAVE_PROJECT, CLOSE_PROJECT, SETTINGS, EXTRACT, BUILD, INSTALL, RESTORE, VERIFY, EXPORT_PACK, OPEN_PACKS, OPEN_GAME, OPEN_WORK, QUIT, IMPORT_PACK, RESET_GAME, EXPLORE_GAME, RUN, STOP }
## Editor and View share these ids (both menus go to _on_editor_menu).
enum EditorMenu { TOGGLE_BOTTOM, SCREENSHOT, FULLSCREEN, OPEN_DATA, SETTINGS, EXPLORE }
enum HelpMenu { DOCS, SCRIPTING_DOCS, ISSUES, ABOUT, GETTING_STARTED, UPDATES, THIS_SCREEN }

## Each screen's page in the docs (Help > Help for This Screen, F1).
const SCREEN_DOCS := {
	"Home": "mod-studio.md", "Levels": "studio/levels.md", "Models": "studio/models-and-characters.md#models",
	"Characters": "studio/models-and-characters.md#characters", "Wiki": "studio/lore.md", "Scripts": "studio/scripts.md",
	"Settings": "studio/logic.md#settings", "Difficulty": "studio/logic.md#difficulty", "Logs": "studio/logic.md#logs",
	"Textures": "studio/assets.md#textures", "Sounds": "studio/assets.md#sounds", "Text": "studio/assets.md#text",
	"Shaders": "studio/assets.md#shaders",
}

@onready var file_menu: PopupMenu = %File
@onready var project_menu: PopupMenu = %Project
@onready var editor_menu: PopupMenu = %Editor
@onready var help_menu: PopupMenu = %Help
@onready var main_screens: HBoxContainer = %MainScreens
@onready var build_button: Button = %Build
@onready var run_button: Button = %Run
@onready var stop_button: Button = %Stop
## The three areas of the app and their screens, in sub-tab order.
const AREAS := [
	["World", preload("res://assets/graphics/icons/World.svg"), "The levels in 3D with their props, and every model", ["Levels", "Models"]],
	["Lore", preload("res://assets/graphics/icons/Lore.svg"), "The game's story: a wiki of its people, places and events, and every character", ["Wiki", "Characters"]],
	["Assets", preload("res://assets/graphics/icons/Media.svg"), "The game's pictures, sounds, text and shaders", ["Textures", "Sounds", "Text", "Shaders"]],
	["Logic", preload("res://assets/graphics/icons/Logic.svg"), "Level scripts, game settings and difficulty, and the game's log", ["Scripts", "Settings", "Logs"]],
]
## Ctrl+F1, F2, ... open these screens.
const SHORTCUT_ORDER := ["Home", "Levels", "Models", "Characters", "Textures", "Sounds", "Text", "Scripts", "Settings", "Difficulty", "Wiki"]
const ACCENT := Color("57a0ff")

var _home: Button
var _area_buttons := {}   # area -> Button
var _screen_buttons := {} # screen -> Button
var _last := {}           # area -> the screen of it shown last
var _sub_bar: PanelContainer
var _sub_row: HBoxContainer
var _scale_menu: PopupMenu
var _recent_menu: PopupMenu
var _bar: HBoxContainer   # the row with the menus (the sub-tabs are under it)
var _menu_bar: MenuBar
var view_menu: PopupMenu
var _run_bar: Control
var _explore_button: Button
const EXPLORE_ICON := preload("res://assets/graphics/icons/Explore.svg")


## macOS has a Help menu of its own in the menu bar: ours becomes that one, so there aren't two. Before the menus
## enter the tree, as the MenuBar then adds them.
func _enter_tree() -> void:
	if NativeMenu.has_system_menu(NativeMenu.HELP_MENU_ID):
		($HBox/Left/MenuBar/Help as PopupMenu).system_menu_id = NativeMenu.HELP_MENU_ID


func _ready() -> void:
	_menu_bar = $HBox/Left/MenuBar
	_run_bar = $HBox/Right/RunBar
	_explore_button = Button.new()
	_explore_button.text = "Explore"
	_explore_button.icon = EXPLORE_ICON
	_explore_button.toggle_mode = true
	_explore_button.flat = true
	_explore_button.focus_mode = Control.FOCUS_NONE
	_explore_button.tooltip_text = "Explore mode: look at everything the game has (levels lit, models, characters, pictures, sounds, text) with nothing to edit, and nothing changed. Press again to edit"
	_explore_button.toggled.connect(_on_explore_toggled)
	($HBox/Right as HBoxContainer).add_child(_explore_button)
	($HBox/Right as HBoxContainer).move_child(_explore_button, _run_bar.get_index())
	Global.explore_changed.connect(func(_on: bool) -> void: _apply_explore())
	Global.project_changed.connect(_apply_explore)
	Global.project_changed.connect(_apply_extract_gate)
	Global.script_status_changed.connect(_apply_extract_gate)
	Global.settings_changed.connect(func(k: String) -> void: if k in Global.FOLDER_KEYS: _apply_extract_gate())
	# File, View, Project, Editor, Help: View is made here, after File
	view_menu = PopupMenu.new()
	view_menu.name = "View"
	_menu_bar.add_child(view_menu)
	_menu_bar.move_child(view_menu, file_menu.get_index() + 1)
	_setup_file_menu()
	_setup_view_menu()
	if not Global.world_explorer:
		_setup_project_menu()
		_setup_editor_menu()
	else:
		_menu_bar.set_menu_hidden(_menu_index(editor_menu), true)
	_setup_help_menu()
	for m: PopupMenu in [file_menu, view_menu, project_menu, editor_menu, help_menu]:
		m.about_to_popup.connect(_below_bar.bind(m))
	if Global.cmd_arg("menu") != "":   # testing: --menu=1 prints every menu's items once the screens are up
		get_tree().create_timer(15.0).timeout.connect(func() -> void:
			for i in _menu_bar.get_menu_count():
				if _menu_bar.is_menu_hidden(i):
					continue
				var pm := _menu_bar.get_menu_popup(i)
				var items := PackedStringArray()
				for k in pm.item_count:
					items.append("|" if pm.is_item_separator(k) else pm.get_item_text(k) + (" >" if pm.get_item_submenu_node(k) != null else ""))
				print("MENU ", _menu_bar.get_menu_title(i), ": ", ", ".join(items)))
	_build_areas()
	_apply_extract_gate.call_deferred()
	build_button.shortcut = shortcut_for("build_project")
	run_button.shortcut = shortcut_for("run_project")
	stop_button.shortcut = shortcut_for("stop_project")
	build_button.pressed.connect(Workflow.build)
	run_button.pressed.connect(Workflow.run_project)
	stop_button.pressed.connect(Workflow.stop_project)
	Workflow.game_running_changed.connect(_on_game_running)
	Global.busy_changed.connect(_on_busy)
	_apply_explore()


## Explore mode: the Logic area, the Project menu and the run bar go (nothing there is for looking around).
func _apply_explore() -> void:
	var on := Global.explore
	_explore_button.visible = Global.has_project and not Global.world_explorer
	_explore_button.set_pressed_no_signal(on)
	_explore_button.text = "Exploring" if on else "Explore"
	_explore_button.add_theme_color_override("font_color", ACCENT if on else Color(1, 1, 1, 0.7))
	_explore_button.add_theme_color_override("font_pressed_color", ACCENT)
	_explore_button.add_theme_color_override("icon_pressed_color", ACCENT)
	_run_bar.visible = not on
	if _area_buttons.has("Logic"):
		(_area_buttons["Logic"] as Button).visible = not on
	var pi := _menu_index(project_menu)
	if pi >= 0:
		_menu_bar.set_menu_hidden(pi, on)
	if on and area_of(Global.current_screen) == "Logic":
		main_screen_selected.emit("Home")


func _menu_index(m: PopupMenu) -> int:
	for i in _menu_bar.get_menu_count():
		if _menu_bar.get_menu_popup(i) == m:
			return i
	return -1


func _on_explore_toggled(on: bool) -> void:
	if not on and Global.is_explore_workspace():
		_explore_button.set_pressed_no_signal(true)
		Global.confirm.call("This is the Explore workspace: it has nothing to edit.\nGo to the project list to create or open a project?", "Projects", func() -> void:
			Global.leave_project.call(Global.close_project))
		return
	Global.set_explore(on)

func _build_areas() -> void:
	# a second row under the bar, for the sub-tabs
	var bar := $HBox as HBoxContainer
	_bar = bar
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	remove_child(bar)
	add_child(rows)
	rows.add_child(bar)
	_sub_bar = PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.025)
	bg.border_color = Color(1, 1, 1, 0.06)
	bg.border_width_top = 1
	_sub_bar.add_theme_stylebox_override("panel", bg)
	rows.add_child(_sub_bar)
	_sub_row = HBoxContainer.new()
	_sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_row.add_theme_constant_override("separation", 4)
	_sub_bar.add_child(_sub_row)

	if main_screens.get_node_or_null("Logs") == null:   # the Logs screen's tab (made here, like its screen in Main)
		var lb := Button.new()
		lb.name = "Logs"
		lb.text = "Logs"
		lb.icon = preload("res://assets/graphics/icons/godot/StatusWarning.svg")
		lb.tooltip_text = "The game's log, live while it runs, and what was running when it crashed"
		main_screens.add_child(lb)
	if main_screens.get_node_or_null("Wiki") == null:   # Lore > Wiki's tab (its screen is made in Main)
		var wb := Button.new()
		wb.name = "Wiki"
		wb.text = "Wiki"
		wb.icon = preload("res://assets/graphics/icons/Lore.svg")
		wb.tooltip_text = "The game's story as a wiki: characters, places, groups, creatures, events and levels, linked to each other and to the rest of the Studio"
		main_screens.add_child(wb)
	var screens := {}
	for b: Button in main_screens.get_children():
		screens[String(b.name)] = b
	_home = screens["Home"]
	_home.text = ""
	_home.pressed.connect(main_screen_selected.emit.bind("Home"))
	for b: Button in screens.values():
		if b != _home:
			main_screens.remove_child(b)
	for a: Array in AREAS:
		var area: String = a[0]
		var ab := Button.new()
		ab.name = area
		ab.text = area
		ab.icon = a[1]
		ab.tooltip_text = a[2]
		ab.toggle_mode = true
		ab.theme_type_variation = &"MainScreenButton"
		ab.focus_mode = Control.FOCUS_NONE
		ab.pressed.connect(func() -> void: main_screen_selected.emit(_last.get(area, a[3][0])))
		main_screens.add_child(ab)
		_area_buttons[area] = ab
		for screen: String in a[3]:
			var sb: Button = screens[screen]
			_style_sub_tab(sb)
			sb.pressed.connect(main_screen_selected.emit.bind(screen))
			_sub_row.add_child(sb)
			_screen_buttons[screen] = sb
	for i in SHORTCUT_ORDER.size():
		var b: Button = _home if SHORTCUT_ORDER[i] == "Home" else _screen_buttons.get(SHORTCUT_ORDER[i])
		if b:
			b.tooltip_text += " (Ctrl+F%d)" % (i + 1)


func _style_sub_tab(b: Button) -> void:
	b.theme_type_variation = &""
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	var pad := func(s: StyleBox) -> StyleBox:
		s.content_margin_left = 14
		s.content_margin_right = 14
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		return s
	var normal := StyleBoxEmpty.new()
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.05)
	hover.set_corner_radius_all(4)
	var on := StyleBoxFlat.new()
	on.bg_color = Color(ACCENT, 0.08)
	on.border_color = ACCENT
	on.border_width_bottom = 2
	on.corner_radius_top_left = 4
	on.corner_radius_top_right = 4
	for st: Array in [["normal", normal], ["hover", hover], ["pressed", on], ["hover_pressed", on], ["focus", StyleBoxEmpty.new()]]:
		b.add_theme_stylebox_override(st[0], pad.call(st[1].duplicate()))
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.62))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 0.9))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.55))
	b.add_theme_color_override("icon_pressed_color", ACCENT)
	b.add_theme_color_override("icon_hover_pressed_color", ACCENT)


## Before the scripts are extracted the areas are dimmed, saying why: clicking one offers to extract them.
func _apply_extract_gate() -> void:
	var gated := Global.needs_extract()
	for a: String in _area_buttons:
		var b: Button = _area_buttons[a]
		b.modulate.a = 0.45 if gated else 1.0
		var tip: String = b.get_meta("tip", b.tooltip_text)
		b.set_meta("tip", tip)
		b.tooltip_text = tip + ("\n\nOpens once the game's scripts are copied into the project (a few seconds)." if gated else "")


func area_of(screen: String) -> String:
	for a: Array in AREAS:
		if screen in a[3]:
			return a[0]
	return ""


func _shortcut_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	for i in SHORTCUT_ORDER.size():
		var action := "main_screen_%d" % (i + 1)   # Project Settings > Input Map: one for each screen in SHORTCUT_ORDER
		if InputMap.has_action(action) and event.is_action_pressed(action):
			if Global.explore and area_of(SHORTCUT_ORDER[i]) == "Logic":
				return   # not in Explore mode
			main_screen_selected.emit(SHORTCUT_ORDER[i])
			get_viewport().set_input_as_handled()
			return


## The MenuBar opens a menu at the foot of its own row, which is shorter than the bar's row (the main-screen
## buttons are taller), so the menu covered the lower half of the menu names. Open it under that row: not under the
## sub-tabs below it, which left a gap between a menu and its name.
func _below_bar(m: PopupMenu) -> void:
	var row: Control = _bar if _bar != null else self
	m.position.y = int((row.get_screen_transform() * Vector2(0, row.size.y)).y)


## A Shortcut for an input action from the project's Input Map.
static func shortcut_for(action: String) -> Shortcut:
	var ev := InputEventAction.new()
	ev.action = action
	var s := Shortcut.new()
	s.events = [ev]
	return s


func set_main_screen(screen_name: String) -> void:
	var area := area_of(screen_name)
	if area != "":
		_last[area] = screen_name
	_home.set_pressed_no_signal(screen_name == "Home")
	for a: String in _area_buttons:
		(_area_buttons[a] as Button).set_pressed_no_signal(a == area)
	for a: Array in AREAS:
		for s: String in a[3]:
			var b: Button = _screen_buttons[s]
			b.visible = a[0] == area and (s != "Shaders" or not Global.explore)
			b.set_pressed_no_signal(s == screen_name)
	_sub_bar.visible = area != ""


## File: projects, mod packs and folders, as in most apps (Godot's Scene menu holds scenes the same way).
func _setup_file_menu() -> void:
	var m := file_menu
	if Global.world_explorer:
		m.add_item("Choose Game Folder...", ProjectMenu.SETTINGS)
		m.add_item("Open Game Folder", ProjectMenu.OPEN_GAME)
		m.add_separator()
		m.add_shortcut(shortcut_for("quit"), ProjectMenu.QUIT)
		m.set_item_text(m.get_item_index(ProjectMenu.QUIT), "Quit")
		m.id_pressed.connect(_on_project_menu)
		return
	m.add_item("New Project...", ProjectMenu.NEW_PROJECT)
	m.add_item("Open Project...", ProjectMenu.OPEN_PROJECT)
	_recent_menu = PopupMenu.new()
	_recent_menu.name = "RecentProjects"
	_recent_menu.index_pressed.connect(_on_recent)
	m.add_submenu_node_item("Open Recent", _recent_menu)
	m.add_item("Explore the Game", ProjectMenu.EXPLORE_GAME)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.EXPLORE_GAME), "Look at everything the game has (levels lit, models, characters, pictures, sounds, text) with nothing to edit and nothing changed")
	m.add_separator()
	m.add_item("Save Project", ProjectMenu.SAVE_PROJECT)
	m.add_item("Close Project", ProjectMenu.CLOSE_PROJECT)
	m.add_separator()
	m.add_item("Import Mod Pack...", ProjectMenu.IMPORT_PACK)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.IMPORT_PACK), "Adds a mod pack (a .zip) to the game's mod packs, as the launcher's Mods page does")
	m.add_item("Export Mod Pack...", ProjectMenu.EXPORT_PACK)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.EXPORT_PACK), "Save everything this project changed as one mod pack to share")
	m.add_separator()
	m.add_item("Open Game Folder", ProjectMenu.OPEN_GAME)
	m.add_item("Open Project Folder", ProjectMenu.OPEN_WORK)
	m.add_item("Open Mod Packs Folder", ProjectMenu.OPEN_PACKS)
	m.add_separator()
	m.add_shortcut(shortcut_for("quit"), ProjectMenu.QUIT)
	m.set_item_text(m.get_item_index(ProjectMenu.QUIT), "Quit")
	m.id_pressed.connect(_on_project_menu)
	m.about_to_popup.connect(_fill_recent)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.SAVE_PROJECT), "Saves the open scripts and the project's details")
	m.set_item_tooltip(m.get_item_index(ProjectMenu.CLOSE_PROJECT), "Back to the project list")


## Project: what is done with the open project: its settings, then building, installing and running it, then
## undoing what it changed in the game, then checking the tools.
func _setup_project_menu() -> void:
	var m := project_menu
	m.add_item("Project Settings...", ProjectMenu.SETTINGS)
	m.add_separator()
	m.add_item("Reset Scripts to the Game's...", ProjectMenu.EXTRACT)
	m.add_shortcut(shortcut_for("build_project"), ProjectMenu.BUILD)
	m.set_item_text(m.get_item_index(ProjectMenu.BUILD), "Build Changed Scripts")
	m.add_item("Install into Game...", ProjectMenu.INSTALL)
	m.add_item("Run the Game", ProjectMenu.RUN)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.RUN), "Builds and installs changed scripts first (F5, or the run bar at the top right)")
	m.add_item("Stop the Game", ProjectMenu.STOP)
	m.add_separator()
	m.add_item("Restore Original Scripts...", ProjectMenu.RESTORE)
	m.add_item("Reset Game to Original...", ProjectMenu.RESET_GAME)
	m.set_item_tooltip(m.get_item_index(ProjectMenu.RESET_GAME), "Undo everything this project changed in the game: installed scripts, replaced sounds and textures, edited text, moved props and collision. Your scripts and pictures in the project folder stay")
	m.id_pressed.connect(_on_project_menu)
	m.about_to_popup.connect(func() -> void:
		for id in [ProjectMenu.SETTINGS, ProjectMenu.EXTRACT, ProjectMenu.BUILD, ProjectMenu.INSTALL, ProjectMenu.RUN, ProjectMenu.RESTORE, ProjectMenu.RESET_GAME]:
			m.set_item_disabled(m.get_item_index(id), not Global.has_project)
		m.set_item_disabled(m.get_item_index(ProjectMenu.STOP), not Workflow.game_running))


func _fill_recent() -> void:
	_recent_menu.clear()
	for p in Global.recent_projects():
		_recent_menu.add_item(p["name"])
		_recent_menu.set_item_metadata(_recent_menu.item_count - 1, p["dir"])
		_recent_menu.set_item_tooltip(_recent_menu.item_count - 1, Global.native_path(String(p["dir"])))
		if Global.has_project and p["dir"] == Global.work_dir():
			_recent_menu.set_item_disabled(_recent_menu.item_count - 1, true)   # the open one
	if _recent_menu.item_count == 0:
		_recent_menu.add_item("No recent projects")
		_recent_menu.set_item_disabled(0, true)
	var has := Global.has_project
	for id in [ProjectMenu.SAVE_PROJECT, ProjectMenu.CLOSE_PROJECT, ProjectMenu.OPEN_WORK]:
		file_menu.set_item_disabled(file_menu.get_item_index(id), not has)
	file_menu.set_item_disabled(file_menu.get_item_index(ProjectMenu.EXPORT_PACK), not has or Global.explore)
	file_menu.set_item_disabled(file_menu.get_item_index(ProjectMenu.SAVE_PROJECT), not has or Global.explore)
	file_menu.set_item_disabled(file_menu.get_item_index(ProjectMenu.EXPLORE_GAME), Global.is_explore_workspace())


func _on_recent(index: int) -> void:
	var dir = _recent_menu.get_item_metadata(index)
	if dir != null:
		Global.leave_project.call(Global.open_project.bind(dir))


## View: how the Studio looks (Explore mode, panels, fullscreen, size) and a picture of it.
func _setup_view_menu() -> void:
	var m := view_menu
	if not Global.world_explorer:
		m.add_check_item("Explore Mode", EditorMenu.EXPLORE)
		m.set_item_tooltip(m.get_item_index(EditorMenu.EXPLORE), "Look around with nothing to edit: the Logic screens, the run bar and every edit are hidden, and levels open lit (the Explore button in the title bar does the same)")
		m.add_separator()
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
	m.id_pressed.connect(_on_editor_menu)
	m.about_to_popup.connect(func() -> void:
		var i := m.get_item_index(EditorMenu.EXPLORE)
		if i >= 0:
			m.set_item_checked(i, Global.explore)
			m.set_item_disabled(i, not Global.has_project))


## Editor: the Studio's own settings and data (as Godot's Editor menu).
func _setup_editor_menu() -> void:
	var m := editor_menu
	m.add_item("Editor Settings...", EditorMenu.SETTINGS)
	m.set_item_tooltip(m.get_item_index(EditorMenu.SETTINGS), "How the app starts, what the Levels screen shows when a level opens, and more")
	m.add_separator()
	m.add_item("Open Editor Data Folder", EditorMenu.OPEN_DATA)
	m.set_item_tooltip(m.get_item_index(EditorMenu.OPEN_DATA), "The Studio's settings, kept game logs, screenshots and caches")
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
	m.add_item("Help for This Screen", HelpMenu.THIS_SCREEN, KEY_F1)
	m.set_item_tooltip(m.get_item_index(HelpMenu.THIS_SCREEN), "Open the docs page for the screen in front")
	m.add_item("Getting Started", HelpMenu.GETTING_STARTED)
	m.add_item("Online Documentation", HelpMenu.DOCS)
	if not Global.world_explorer:
		m.add_item("Script Language Reference", HelpMenu.SCRIPTING_DOCS)
	m.add_separator()
	m.add_item("Report a Bug", HelpMenu.ISSUES)
	m.add_separator()
	m.add_item("Check for Updates...", HelpMenu.UPDATES)
	m.set_item_tooltip(m.get_item_index(HelpMenu.UPDATES), "Ask GitHub whether a newer release is available")
	m.add_item("About DCoTE World Explorer" if Global.world_explorer else "About DCoTE Mod Studio", HelpMenu.ABOUT)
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
			if Global.world_explorer:
				Global.explorer_game_folder_requested.emit()
			else:
				get_tree().call_group("project_settings", "popup_settings")
		ProjectMenu.EXTRACT:
			Workflow.extract()
		ProjectMenu.BUILD:
			Workflow.build()
		ProjectMenu.INSTALL:
			Workflow.install()
		ProjectMenu.RESTORE:
			Workflow.restore()
		ProjectMenu.RESET_GAME:
			Workflow.reset_game()
		ProjectMenu.VERIFY:
			Workflow.verify()
		ProjectMenu.EXPORT_PACK:
			get_tree().call_group("export_pack", "popup_export")
		ProjectMenu.IMPORT_PACK:
			_import_pack()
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
		ProjectMenu.EXPLORE_GAME:
			if Global.has_project:
				Global.leave_project.call(func() -> void:
					Global.close_project()
					Global.open_explore())
			else:
				Global.open_explore()
		ProjectMenu.RUN:
			Workflow.run_project()
		ProjectMenu.STOP:
			Workflow.stop_project()


func _on_editor_menu(id: int) -> void:
	match id:
		EditorMenu.SETTINGS:
			get_tree().call_group("editor_settings", "popup_settings")
		EditorMenu.TOGGLE_BOTTOM:
			get_tree().call_group("bottom_panel", "toggle")
		EditorMenu.SCREENSHOT:
			_take_screenshot()
		EditorMenu.FULLSCREEN:
			var w := get_window()
			w.mode = Window.MODE_MAXIMIZED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		EditorMenu.OPEN_DATA:
			OS.shell_open(ProjectSettings.globalize_path("user://"))
		EditorMenu.EXPLORE:
			if Global.has_project:
				_on_explore_toggled(not Global.explore)


func _on_help_menu(id: int) -> void:
	match id:
		HelpMenu.THIS_SCREEN:
			OS.shell_open(Global.DOCS_URL.replace("/tree/", "/blob/") + "/" + SCREEN_DOCS.get(Global.current_screen, "mod-studio.md"))
		HelpMenu.GETTING_STARTED:
			OS.shell_open(Global.DOCS_URL + ("/world-explorer.md" if Global.world_explorer else "/getting-started.md"))
		HelpMenu.DOCS:
			OS.shell_open(Global.DOCS_URL)
		HelpMenu.SCRIPTING_DOCS:
			OS.shell_open(Global.DOCS_URL + "/scripting.md")
		HelpMenu.ISSUES:
			OS.shell_open(Global.ISSUES_URL)
		HelpMenu.ABOUT:
			get_tree().call_group("about_dialog", "popup_centered")
		HelpMenu.UPDATES:
			get_tree().call_group("update_check", "check", true)


## Project > Import Mod Pack: a .zip into the game's mod packs (dcotemod mods import), as the launcher does.
func _import_pack() -> void:
	if Global.game_dir() == "":
		Global.log_error("Set the game folder first (Project > Project Settings).")
		return
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.title = "Import Mod Pack"
	d.filters = PackedStringArray(["*.zip ; Mod pack"])
	d.file_selected.connect(func(path: String) -> void:
		d.queue_free()
		Global.run(PackedStringArray(["mods", "import", path]) + Global.game_args(), func(code: int, out: String) -> void:
			if code == 0:
				Global.log_message(out.strip_edges(), Global.LogKind.SUCCESS)
				get_tree().call_group("home_screen", "refresh")
			else:
				Global.log_error("Importing the mod pack failed. See the Output panel.")))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.6)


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
