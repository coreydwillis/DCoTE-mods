## The main window, laid out like the Godot editor: title bar with menus, main-screen buttons and run bar;
## the FileSystem dock on the left (on the screens that use its files); the main screen in the middle; the Inspector
## on the right (not on Home, which has nothing to inspect);
## the bottom panel with Output and Search Results.
extends Control

var _confirm_action := Callable()
var _quitting := false
var _after_extract_screen := ""   # a screen asked for before the scripts were extracted: opened once they are
var _quit_dialog: ConfirmationDialog
var _leave_dialog: ConfirmationDialog
var _leave_next := Callable()
var _base_min_size := Vector2i.ZERO

@onready var top_menu := %TopMenuContainer
@onready var ui_split: VSplitContainer = %UI
var _split_before := -200   # where the split was before the bottom panel folded
@onready var main_screen: PanelContainer = %MainScreen
@onready var bottom_panel := %BottomPanel
@onready var script_editor := %Scripts
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog
@onready var left_docks: VSplitContainer = %LeftDocks
@onready var right_docks: TabContainer = %DockSlotRightUL

## The screens that use the FileSystem dock (scripts and sounds are its files).
const FILE_SCREENS := ["Scripts", "Sounds"]


func _ready() -> void:
	preload("res://src/Classes/UiStyle.gd").apply()
	get_tree().auto_accept_quit = false
	_set_min_size()
	get_window().dpi_changed.connect(func() -> void:   # moved to another screen: Global changes the scale first
		_set_min_size()
		_fit_min_width.call_deferred())
	Global.confirm = _confirm
	Global.leave_project = _leave_project
	add_child(preload("res://src/Classes/UpdateCheck.gd").new())   # Help > Check for Updates, and once a day
	if not Global.world_explorer:
		_create_project_manager()
	Global.project_changed.connect(_update_title)
	Global.project_changed.connect(func() -> void:
		if not Global.world_explorer and Global.has_project and Global.cmd_arg("section") == "":
			# this project's last screen (Editor Settings > Reopen the Last Screen); a new project opens on Home
			var last := String(Global.get_kept("last_screen", Global.work_dir().md5_text(), "")) if Global.get_flag("restore_screen", true) else ""
			if last == "":
				last = "Home"
			if last != Global.current_screen:
				show_main_screen.call_deferred(last))
	var settings_dialog := preload("res://src/UI/Dialogs/EditorSettings.gd").new()
	settings_dialog.name = "EditorSettings"
	%Dialogs.add_child(settings_dialog)
	var logs := preload("res://src/UI/MainScreens/LogsScreen/LogsScreen.gd").new()
	logs.name = "Logs"
	logs.visible = false
	main_screen.add_child(logs)
	var wiki := preload("res://src/UI/MainScreens/LoreScreen/LoreScreen.gd").new()   # Lore > Wiki
	wiki.name = "Wiki"
	wiki.visible = false
	main_screen.add_child(wiki)
	confirm_dialog.confirmed.connect(_on_confirmed)
	top_menu.main_screen_selected.connect(show_main_screen)
	Global.script_status_changed.connect(_open_after_extract)
	Global.project_changed.connect(func() -> void:
		_after_extract_screen = ""
		# a project without its own copy of the game's scripts takes one now, unasked, in the background: copied
		# from the project list's extraction (made first if it is somehow missing)
		_copy_scripts()
		# a screen opened before the project (--section, or the last one) is checked again now
		if Global.needs_extract() and Global.current_screen != "" and not Global.current_screen in Global.BEFORE_EXTRACT:
			show_main_screen.call_deferred(Global.current_screen))
	Global.main_screen_requested.connect(show_main_screen)
	Global.explore_changed.connect(func(_on: bool) -> void:
		if not Global.world_explorer and Global.current_screen != "":
			show_main_screen.call_deferred(Global.current_screen))
	bottom_panel.collapsed_changed.connect(_on_bottom_collapsed)
	Global.settings_changed.connect(func(k: String) -> void: if k in Global.FOLDER_KEYS: _update_title())
	_update_title()
	if Global.world_explorer:
		_open_world_explorer()
		return
	show_main_screen(Global.cmd_arg("section", "Home"))
	Global.log_message("DCoTE Mod Studio %s, Godot %s, interface scale %d%% (screen %d dpi)" % [
		ProjectSettings.get_setting("application/config/version"), Engine.get_version_info()["string"],
		roundi(Global.ui_scale() * 100), DisplayServer.screen_get_dpi()])
	Global.open_last_project()
	match Global.cmd_arg("explore"):   # testing: --explore=1 turns Explore mode on, --explore=workspace opens the workspace
		"1":
			Global.set_explore(true)
		"workspace":
			Global.close_project()
			Global.open_explore()
	var switch_dir := Global.cmd_arg("new-project-after")   # testing: a new project in <dir> after 35 s, the level opened again
	if switch_dir != "":
		get_tree().create_timer(35.0).timeout.connect(func() -> void:
			var lv := get_tree().get_first_node_in_group("levels_screen")
			var was := String(lv.get("level")) if lv else ""
			var pe := get_tree().get_first_node_in_group("prop_editor")
			print("test switch before: level ", was, " moves ", pe.get("moves") if pe else "none")
			Global.leave_project.call(func() -> void:
				print("test switch new project: ", Global.new_project("Switch Test", "", switch_dir))
				if lv and was != "":
					lv.set("_pending_open", was))
			get_tree().create_timer(30.0).timeout.connect(func() -> void:
				print("test switch after: level ", lv.get("level") if lv else "", " moves ", pe.get("moves") if pe else "none")))
	if Global.game_dir() == "":
		Workflow.detect_game()
		Global.busy_changed.connect(_first_run_check, CONNECT_ONE_SHOT)
	# get the sound descriptions ready in the background, so the Sounds screen has them when it opens
	get_tree().create_timer(1.0).timeout.connect(func() -> void: Global.load_sound_info())
	_cmdline_actions()


func _create_project_manager() -> void:
	var dialog := preload("res://src/UI/ProjectManager/NewProjectDialog.gd").new()
	dialog.name = "NewProjectDialog"
	%Dialogs.add_child(dialog)
	var projects := preload("res://src/UI/ProjectManager/ProjectManager.gd").new()
	projects.name = "ProjectManager"
	add_child(projects)


func _open_world_explorer() -> void:
	show_main_screen("Home")
	Global.explorer_game_folder_requested.connect(_choose_explorer_game)
	Global.explorer_retry_requested.connect(_explore_selected_game)
	Global.settings_changed.connect(func(key: String) -> void:
		if key == "game" and Global.is_game_valid():
			_explore_selected_game())
	get_tree().create_timer(1.0).timeout.connect(func() -> void: Global.load_sound_info())
	if Global.is_game_valid():
		_explore_selected_game.call_deferred()
	else:
		Workflow.detect_game.call_deferred()
	if Global.cmd_arg("screenshot") != "":   # the start test
		_cmdline_actions()


func _explore_selected_game() -> void:
	Global.explorer_detecting = false
	Global.explorer_setup_failed = false
	Global.open_explore()
	if not Global.has_project:
		Global.explorer_setup_failed = true
		Global.settings_changed.emit("work")
		return
	show_main_screen(Global.cmd_arg("section", "Levels"))


func _choose_explorer_game() -> void:
	var picker := FileDialog.new()
	picker.title = "Choose Game Folder"
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	if Global.is_game_valid():
		picker.current_dir = Global.game_dir()
	picker.dir_selected.connect(func(dir: String) -> void:
		picker.queue_free()
		if not Global.is_game_folder(dir):
			Global.alert("Choose the game folder that contains Engine and Scripts.", "Game Folder Not Found")
			return
		if dir.simplify_path() != Global.game_dir().simplify_path():
			Global.close_project()
			Global.set_setting("game", dir)
		elif not Global.has_project:
			_explore_selected_game())
	picker.canceled.connect(picker.queue_free)
	add_child(picker)
	picker.popup_centered_ratio(0.65)


func _first_run_check(_busy: bool) -> void:
	await get_tree().process_frame
	if Global.game_dir() == "" and Global.cmd_arg("screenshot") == "":
		%ProjectSettings.popup_settings()


func show_main_screen(screen_name: String) -> void:
	if screen_name == "Placement":
		screen_name = "Levels"   # moving props is part of the Levels viewer now
	elif screen_name == "Lore":
		screen_name = "Wiki"     # the Lore category's pages are the Wiki screen (there is no screen named Lore)
	var open_difficulty := screen_name == "Difficulty"
	if Global.world_explorer and screen_name not in Global.EXPLORER_SCREENS:
		return
	if Global.explore and screen_name == "Shaders":
		screen_name = "Textures"
	# the other screens read the extracted scripts: before that they would be empty, so the first step comes first
	if Global.needs_extract() and not screen_name in Global.BEFORE_EXTRACT:
		_after_extract_screen = screen_name
		if not Global.extracting:
			_copy_scripts()
		if Global.extracting:
			Global.log_message("The game's scripts are being copied into the project: %s opens when that is done." % screen_name)
		screen_name = "Home"
	if open_difficulty and screen_name == "Difficulty":
		screen_name = "Settings"
	var target := main_screen.get_node_or_null(NodePath(screen_name))
	if target == null:
		return
	if screen_name == "Settings":
		target.get_node("Tabs").current_tab = 1 if open_difficulty else 0
	for c in main_screen.get_children():
		c.visible = c == target
	top_menu.set_main_screen(screen_name)
	left_docks.visible = screen_name in FILE_SCREENS and not Global.explore   # Explore mode: no files to open
	right_docks.visible = screen_name != "Home"
	Global.current_screen = screen_name
	if Global.has_project:
		Global.set_kept("last_screen", Global.work_dir().md5_text(), screen_name)   # Editor Settings > Reopen the Last Screen
	Global.replay_selection()
	_fit_min_width.call_deferred()


## Copies the game's scripts into the open project if it has none yet: no question, in the background (the
## progress bar shows it). Explore mode inside a project leaves it as it is.
func _copy_scripts() -> void:
	if not Global.needs_extract() or Global.extracting or Global.explore or not Global.is_game_valid():
		return
	if Global.is_busy():   # another task first: then copy (one dcotemod runs at a time)
		if not Global.busy_changed.is_connected(_copy_when_idle):
			Global.busy_changed.connect(_copy_when_idle)
		return
	Global.log_message("Copying the game's scripts into this project...")
	if Global.current_screen != "" and not Global.current_screen in Global.BEFORE_EXTRACT:
		_after_extract_screen = Global.current_screen
	Workflow.extract()


func _copy_when_idle(busy: bool) -> void:
	if not busy:
		Global.busy_changed.disconnect(_copy_when_idle)
		_copy_scripts.call_deferred()


## Opens the screen asked for before the scripts were extracted, once they are.
func _open_after_extract() -> void:
	if _after_extract_screen != "" and Global.has_project and Global.is_extracted():
		var s := _after_extract_screen
		_after_extract_screen = ""
		show_main_screen(s)


func _set_min_size() -> void:
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	var min_size := Vector2(1000, 600) * Global.ui_scale()
	get_window().min_size = Vector2i(mini(int(min_size.x), area.x), mini(int(min_size.y), area.y))
	_base_min_size = get_window().min_size


## Keeps the window at least as wide as the open screen needs, so a narrow window can't push the screen's edges
## out of sight (as far as the screen it is on allows).
func _fit_min_width() -> void:
	var w := get_window()
	var need := int(ceilf(($Background as Control).get_combined_minimum_size().x * w.content_scale_factor))
	var area := DisplayServer.screen_get_usable_rect(w.current_screen).size
	w.min_size = Vector2i(clampi(need, _base_min_size.x, maxi(area.x, _base_min_size.x)), _base_min_size.y)


func _update_title() -> void:
	get_window().title = "DCoTE World Explorer" if Global.world_explorer else "DCoTE Mod Studio"


# ---- leaving a project (Global.leave_project) ---------------------------------------------------

## Before closing or switching projects: offers to save changed scripts, closes the open ones, then runs next.
func _leave_project(next: Callable) -> void:
	_leave_next = next
	if not script_editor.has_unsaved():
		_finish_leaving()
		return
	if _leave_dialog == null:
		_leave_dialog = ConfirmationDialog.new()
		_leave_dialog.title = "Close Project"
		_leave_dialog.dialog_text = "Save changes to the open scripts first?"
		_leave_dialog.ok_button_text = "Save"
		_leave_dialog.add_button("Don't Save", true, "dont_save")
		_leave_dialog.confirmed.connect(func() -> void:
			if script_editor.save_all():
				_finish_leaving())
		_leave_dialog.custom_action.connect(func(action: StringName) -> void:
			if action == &"dont_save":
				_leave_dialog.hide()
				_finish_leaving())
		%Dialogs.add_child(_leave_dialog)
	_leave_dialog.popup_centered()


func _finish_leaving() -> void:
	script_editor.close_all()
	# moves in Levels are written a moment after the last one: into this project, before the game switches
	var pe := get_tree().get_first_node_in_group("prop_editor")
	if pe != null and pe.has_method("flush_moves") and pe.flush_moves(_finish_leaving):
		return
	var next := _leave_next
	_leave_next = Callable()
	if next.is_valid():
		next.call()


## The bottom panel folded to its tab bar: the split goes as far down as it can, keeping its gap. (The split's own
## collapsed mode dropped the gap, so the bar covered the bottom edge, border and padding of the panels above it.)
func _on_bottom_collapsed(collapsed: bool) -> void:
	if collapsed:
		_split_before = ui_split.split_offset
		ui_split.dragger_visibility = SplitContainer.DRAGGER_HIDDEN
		ui_split.split_offset = 100000   # the container keeps it within the panels' minimum sizes
	else:
		ui_split.dragger_visibility = SplitContainer.DRAGGER_VISIBLE
		ui_split.split_offset = _split_before
		ui_split.clamp_split_offset()   # (with the dragger hidden it has no dragger to clamp, and Godot reports an error)


# ---- confirmation dialog (Global.confirm) -------------------------------------------------------

func _confirm(text: String, ok_text: String, action: Callable) -> void:
	confirm_dialog.dialog_text = text
	confirm_dialog.ok_button_text = ok_text
	_confirm_action = action
	confirm_dialog.reset_size()
	confirm_dialog.popup_centered(Vector2i(460, 0))


func _on_confirmed() -> void:
	if _confirm_action.is_valid():
		_confirm_action.call()


# ---- quitting -----------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
		if Global.settings_saving:
			Global.alert("Wait for the game settings to finish saving before quitting.", "Saving Game Settings")
			return
		if Workflow.level_run_active:
			Global.alert("Close the game before quitting Studio. This lets Studio finish restoring its startup settings.", "Level Test Running")
			return
		if script_editor.has_unsaved():
			if _quit_dialog == null:
				_quit_dialog = ConfirmationDialog.new()
				_quit_dialog.title = "Quit"
				_quit_dialog.dialog_text = "Save changes to the open scripts before closing?"
				_quit_dialog.ok_button_text = "Save & Quit"
				_quit_dialog.add_button("Don't Save", true, "dont_save")
				_quit_dialog.confirmed.connect(_save_and_quit)
				_quit_dialog.custom_action.connect(_on_dont_save)
				%Dialogs.add_child(_quit_dialog)
			_quit_dialog.popup_centered()
		else:
			_quit()


func _save_and_quit() -> void:
	if script_editor.save_all():
		_quit()


func _on_dont_save(action: StringName) -> void:
	if action == &"dont_save":
		_quit()


func _quit() -> void:
	if Global.world_explorer:
		_quitting = true
		Global.explorer_closing = true
		Global.stop_sound()
		# Keep the tree alive until the reader has closed its pipes and delivered its result.
		while Global.is_busy():
			await Global.busy_changed
		await get_tree().process_frame
		get_tree().quit()
		return
	var pe := get_tree().get_first_node_in_group("prop_editor")
	if pe != null and pe.flush_moves(_quit):
		return   # moves in Levels written first
	_quitting = true
	Global.stop_sound()
	get_tree().quit()


# ---- command line (testing aid; see docs/mod-studio.md) -----------------------------------------

## --layout-check=1: prints how wide each screen needs the window to be, and the controls that ask for the most,
## so a screen that pushes the window's edges off can be found.
func _layout_check() -> void:
	var cur: String = Global.current_screen
	for c: Control in main_screen.get_children():
		show_main_screen(String(c.name))
		await get_tree().process_frame
		var need: float = ($Background as Control).get_combined_minimum_size().x
		print("LAYOUT %s needs %d (window %d)" % [c.name, need, get_viewport_rect().size.x])
		var wide := []
		for n in c.find_children("*", "Control", true, false):
			var k := n as Control
			if k.is_visible_in_tree() and not (k.get_parent() is ScrollContainer) and k.get_combined_minimum_size().x > 260:
				wide.append([k.get_combined_minimum_size().x, String(c.get_path_to(k)), k.get_class()])
		wide.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for w in wide.slice(0, 6):
			print("   %d %s (%s)" % w)
	show_main_screen(cur)

func _cmdline_actions() -> void:
	var picker := Global.cmd_arg("sound-picker")   # testing: --sound-picker=<level> (or 1: any level) opens Choose a Sound
	if picker != "":
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			preload("res://src/Classes/SoundPicker.gd").pick(self, func(_r: String) -> void: pass, "", "" if picker == "1" else picker)
			if Global.cmd_arg("screenshot") != "":   # its own picture: a dialog is a window of its own
				await get_tree().create_timer(5.0).timeout
				for w in find_children("*", "ConfirmationDialog", true, false):
					if w.visible and (w as Window).title == "Choose a Sound":
						(w as Window).get_texture().get_image().save_png(Global.cmd_arg("screenshot").get_basename() + "_picker.png"))
	var open := Global.cmd_arg("open")
	if open != "":
		var i := open.rfind(":")
		if i > 2:
			Global.open_script(open.substr(0, i), int(open.substr(i + 1)))
		else:
			Global.open_script(open)
	var sound := Global.cmd_arg("sound")
	if sound != "":
		show_main_screen("Sounds")
		%Sounds.select_sound(sound)
		if Global.cmd_arg("record") != "":   # --record=1: open the recorder too (testing)
			get_tree().call_group.call_deferred("inspector", "open_recorder", sound)
			var shot := Global.cmd_arg("screenshot")
			if shot != "":
				get_tree().create_timer(3.0).timeout.connect(func() -> void:
					for w in get_tree().root.find_children("*", "Window", true, false):
						if w.visible and w.has_method("open"):
							w.get_texture().get_image().save_png(shot.get_basename() + "_recorder.png"))
	var pre := Global.cmd_arg("filter-all")   # --filter-all=<words>: every screen's search, and Changed Only, set (testing: links clear them)
	if pre != "":
		for c in main_screen.get_children():
			if "filter_edit" in c and c.filter_edit is LineEdit:
				c.filter_edit.text = pre
				c.filter_edit.text_changed.emit(pre)
			for check in ["changed_only", "replaced_only"]:
				if check in c and c.get(check) is BaseButton:
					c.get(check).button_pressed = true
	for which in ["speaker", "level"]:
		var v := Global.cmd_arg("sound-" + which)
		if v != "":
			show_main_screen("Sounds")
			%Sounds.choose_filter(which, v, true)   # both test flags together
	Global.sound_filter_requested.connect(func(which: String, v: String) -> void:
		show_main_screen("Sounds")
		%Sounds.choose_filter(which, v))
	var search := Global.cmd_arg("search")
	if search != "":
		script_editor.find_in_files(search)
	if Global.cmd_arg("uses") != "" and sound != "":
		await get_tree().create_timer(2.0).timeout
		Workflow.find_sound_uses(%Sounds.selected)
	# --project-list: show the project list (nothing is closed or saved)
	if Global.cmd_arg("project-list") != "":
		print("PROJECTS ", Global.projects_root())
		$ProjectManager.refresh(true)
	# --task=verify: start a long task, to check the progress bar
	if Global.cmd_arg("task") == "verify":
		await get_tree().create_timer(1.5).timeout
		Workflow.verify()
	if Global.cmd_arg("level") != "":
		show_main_screen("Levels")   # the Levels screen opens --level itself once its list is loaded
	if Global.cmd_arg("bottom") == "0":
		bottom_panel.set_collapsed(true)
	# --dialog=ProjectSettings|About|ExportPack|Editor: open a dialog or the Editor menu, to check how they look
	var dialog := Global.cmd_arg("dialog")
	# --menu=0|1|2|3: click a top menu (File, Project, Editor, Help) as the mouse would, to check where its popup opens
	var menu := Global.cmd_arg("menu")
	if menu != "":
		await get_tree().create_timer(1.0).timeout
		var bar: MenuBar = top_menu.file_menu.get_parent()
		var at := bar.get_global_transform_with_canvas() * Vector2(bar.size.x / bar.get_menu_count() * (int(menu) + 0.5), bar.size.y / 2)
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = at
			e.global_position = at
			get_viewport().push_input(e)
		# where it opened, from the window's own numbers (no picture of the screen): the gap under the menu's name
		await get_tree().create_timer(0.8).timeout
		var pm := bar.get_menu_popup(int(menu))
		var name_bottom := (bar.get_screen_transform() * Vector2(0, bar.size.y)).y
		print("TOPMENU %s: visible %s, opens at y %d, its name ends at y %d (gap %d)" % [bar.get_menu_title(int(menu)), pm.visible, pm.position.y, int(name_bottom), pm.position.y - int(name_bottom)])
		if Global.cmd_arg("screenshot") != "":
			pm.get_texture().get_image().save_png(Global.cmd_arg("screenshot").get_basename() + "_menu.png")
	# --menu-button=<text>: open a toolbar menu with that text once it is on screen, to check how it looks
	if Global.cmd_arg("menu-button") != "":
		_open_menu_button(Global.cmd_arg("menu-button"))
	if dialog == "Editor":
		top_menu.editor_menu.popup(Rect2i(get_window().position + Vector2i(Vector2(100, 30) * Global.ui_scale()), Vector2i.ZERO))
	elif dialog != "":
		var d := get_node_or_null("Dialogs/" + dialog)
		if d != null:
			if d.has_method("popup_settings"):
				d.popup_settings()
				# --settings-tab=N: show that page of Editor Settings
				var tabs := d.find_children("*", "TabContainer", true, false)
				if Global.cmd_arg("settings-tab") != "" and not tabs.is_empty():
					(tabs[0] as TabContainer).current_tab = int(Global.cmd_arg("settings-tab"))
			elif d.has_method("popup_new"):
				d.popup_new()
			else:
				d.popup_centered()
	var ws := Global.cmd_arg("window-size")   # --window-size=1100x800: a smaller window, to check nothing is cut off
	if ws.contains("x"):
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(int(ws.get_slice("x", 0)), int(ws.get_slice("x", 1)))
		_fit_min_width()
	var shot := Global.cmd_arg("screenshot")
	if Global.cmd_arg("layout-check") != "":
		await get_tree().create_timer(float(Global.cmd_arg("wait", "4")) - 0.5).timeout
		_layout_check()
	if shot != "":
		await get_tree().create_timer(float(Global.cmd_arg("wait", "4"))).timeout
		OS.low_processor_usage_mode = false  # an idle window does not redraw otherwise
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var w: Window = top_menu.editor_menu if dialog == "Editor" else get_node_or_null("Dialogs/" + dialog) as Window
		if dialog != "" and w != null and w.visible:
			# dialogs and menus are separate windows: their own picture (never the screen, which shows other apps)
			w.get_texture().get_image().save_png(shot)
		else:
			get_viewport().get_texture().get_image().save_png(shot)
		if Global.cmd_arg("task") == "verify":
			Global.runner.kill()   # verify only reads the game: don't keep the window open until it ends
		_quit()


func _open_menu_button(text: String) -> void:
	if text == "long-list":   # an OptionButton with many items, as a character or sound picker has
		var ob := OptionButton.new()
		for k in 300:
			ob.add_item("Item %d" % k)
		add_child(ob)
		text = ob.text
	for i in 60:
		for n in find_children("*", "Button", true, false):
			var b := n as MenuButton if n is MenuButton else null
			var ob := n as OptionButton
			if ob and ob.text == text and ob.is_visible_in_tree():
				await get_tree().create_timer(1.0).timeout
				ob.show_popup()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				await get_tree().create_timer(0.5).timeout
				print("MENU %s: %d items, size %s" % [text, ob.get_popup().item_count, ob.get_popup().size])
				if Global.cmd_arg("screenshot") != "":
					ob.get_popup().get_texture().get_image().save_png(Global.cmd_arg("screenshot").get_basename() + "_menu.png")
				return
			if b == null:
				continue
			if b.text == text and b.is_visible_in_tree():
				await get_tree().create_timer(1.0).timeout
				b.show_popup()
				var pm := b.get_popup()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				print("MENU %s: %d items, size %s at %s, button at %s" % [text, pm.item_count, pm.size, pm.position, b.get_screen_position()])
				var shot := Global.cmd_arg("screenshot")
				if shot != "":
					pm.get_texture().get_image().save_png(shot.get_basename() + "_menu.png")
				return
		await get_tree().create_timer(1.0).timeout
