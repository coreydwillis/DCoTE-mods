## The main window, laid out like the Godot editor: title bar with menus, main-screen buttons and run bar;
## Mod and FileSystem docks on the left; the main screen in the middle; the Inspector on the right;
## the bottom panel with Output and Search Results.
extends Control

var _confirm_action := Callable()
var _quitting := false
var _quit_dialog: ConfirmationDialog
var _leave_dialog: ConfirmationDialog
var _leave_next := Callable()
var _left_docks_dragged := false
var _fitting := false
var _refit := false

@onready var top_menu := %TopMenuContainer
@onready var ui_split: VSplitContainer = %UI
@onready var main_screen: PanelContainer = %MainScreen
@onready var bottom_panel := %BottomPanel
@onready var script_editor := %Scripts
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog
@onready var left_docks: VSplitContainer = $Background/MenuAndUI/UI/Docks/LeftDocks
@onready var mod_dock: ScrollContainer = $Background/MenuAndUI/UI/Docks/LeftDocks/DockSlotLeftUL/Mod


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	var min_size := Vector2(1000, 600) * Global.ui_scale()
	get_window().min_size = Vector2i(mini(int(min_size.x), area.x), mini(int(min_size.y), area.y))
	Global.confirm = _confirm
	Global.leave_project = _leave_project
	var dialog := preload("res://src/UI/ProjectManager/NewProjectDialog.gd").new()
	dialog.name = "NewProjectDialog"
	%Dialogs.add_child(dialog)
	var projects := preload("res://src/UI/ProjectManager/ProjectManager.gd").new()
	projects.name = "ProjectManager"
	add_child(projects)   # the last child: drawn over the editor while no project is open
	Global.project_changed.connect(_update_title)
	confirm_dialog.confirmed.connect(_on_confirmed)
	top_menu.main_screen_selected.connect(show_main_screen)
	Global.main_screen_requested.connect(show_main_screen)
	bottom_panel.collapsed_changed.connect(_on_bottom_collapsed)
	Global.settings_changed.connect(func(_k: String) -> void: _update_title())
	show_main_screen(Global.cmd_arg("section", "Scripts"))
	_update_title()
	Global.log_message("DCoTE Mod Studio %s, Godot %s, interface scale %d%% (screen %d dpi)" % [
		ProjectSettings.get_setting("application/config/version"), Engine.get_version_info()["string"],
		roundi(Global.ui_scale() * 100), DisplayServer.screen_get_dpi()])
	Global.open_last_project()
	if Global.game_dir() == "":
		Workflow.detect_game()
		Global.busy_changed.connect(_first_run_check, CONNECT_ONE_SHOT)
	# open the Mod dock tall enough to show all of it; once the divider is dragged, leave it where it was put
	left_docks.dragged.connect(func(_o: int) -> void: _left_docks_dragged = true)
	mod_dock.get_child(0).minimum_size_changed.connect(_fit_mod_dock, CONNECT_DEFERRED)
	_fit_mod_dock.call_deferred()
	# get the sound descriptions ready in the background, so the Sounds screen has them when it opens
	get_tree().create_timer(1.0).timeout.connect(func() -> void: Global.load_sound_info())
	_cmdline_actions()


## Moves the divider between the Mod and FileSystem docks so the Mod dock needs no scrollbar, keeping at least
## a third of the column for the FileSystem dock.
func _fit_mod_dock() -> void:
	if _fitting:
		_refit = true   # the content changed again while waiting: measure once more afterwards
		return
	_fitting = true
	_refit = true
	while _refit and not _left_docks_dragged:
		_refit = false
		for i in 2:
			await get_tree().process_frame   # let the dock and its wrapped hint text take their size first
		var want: float = (mod_dock.get_child(0) as Control).get_combined_minimum_size().y
		var most := left_docks.size.y * 2.0 / 3.0
		var change := roundi(minf(want, most) - mod_dock.size.y)
		if change != 0 and not _left_docks_dragged:
			left_docks.split_offset += change
	_fitting = false


func _first_run_check(_busy: bool) -> void:
	await get_tree().process_frame
	if Global.game_dir() == "" and Global.cmd_arg("screenshot") == "":
		%ProjectSettings.popup_settings()


func show_main_screen(screen_name: String) -> void:
	var target := main_screen.get_node_or_null(NodePath(screen_name))
	if target == null:
		return
	for c in main_screen.get_children():
		c.visible = c == target
	top_menu.set_main_screen(screen_name)
	Global.current_screen = screen_name
	Global.replay_selection()


func _update_title() -> void:
	get_window().title = "DCoTE Mod Studio"   # just the app's name; the Mod dock shows the project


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
	var next := _leave_next
	_leave_next = Callable()
	if next.is_valid():
		next.call()


func _on_bottom_collapsed(collapsed: bool) -> void:
	ui_split.collapsed = collapsed
	ui_split.dragger_visibility = SplitContainer.DRAGGER_HIDDEN_COLLAPSED if collapsed else SplitContainer.DRAGGER_VISIBLE


# ---- confirmation dialog (Global.confirm) -------------------------------------------------------

func _confirm(text: String, ok_text: String, action: Callable) -> void:
	confirm_dialog.dialog_text = text
	confirm_dialog.ok_button_text = ok_text
	_confirm_action = action
	confirm_dialog.popup_centered()


func _on_confirmed() -> void:
	if _confirm_action.is_valid():
		_confirm_action.call()


# ---- quitting -----------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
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
	_quitting = true
	Global.stop_sound()
	get_tree().quit()


# ---- command line (testing aid; see docs/mod-studio.md) -----------------------------------------

func _cmdline_actions() -> void:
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
	for which in ["speaker", "level"]:
		var v := Global.cmd_arg("sound-" + which)
		if v != "":
			show_main_screen("Sounds")
			%Sounds.choose_filter(which, v)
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
	# --menu=0|1|2: click a top menu (Project, Editor, Help) as the mouse would, to check where its popup opens
	var menu := Global.cmd_arg("menu")
	if menu != "":
		await get_tree().create_timer(1.0).timeout
		var bar: MenuBar = top_menu.get_node("%MenuBar")
		var at := bar.get_global_transform_with_canvas() * Vector2(bar.size.x / bar.get_menu_count() * (int(menu) + 0.5), bar.size.y / 2)
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = at
			e.global_position = at
			get_viewport().push_input(e)
		dialog = "menu"
	if dialog == "Editor":
		top_menu.editor_menu.popup(Rect2i(get_window().position + Vector2i(Vector2(100, 30) * Global.ui_scale()), Vector2i.ZERO))
	elif dialog != "":
		var d := get_node_or_null("Dialogs/" + dialog)
		if d != null:
			if d.has_method("popup_settings"):
				d.popup_settings()
			elif d.has_method("popup_new"):
				d.popup_new()
			else:
				d.popup_centered()
	var shot := Global.cmd_arg("screenshot")
	if shot != "":
		await get_tree().create_timer(float(Global.cmd_arg("wait", "4"))).timeout
		OS.low_processor_usage_mode = false  # an idle window does not redraw otherwise
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if dialog != "":
			# dialogs and menus are separate windows: capture the screen
			DisplayServer.screen_get_image(DisplayServer.window_get_current_screen()).save_png(shot)
		else:
			get_viewport().get_texture().get_image().save_png(shot)
		if Global.cmd_arg("task") == "verify":
			Global.runner.kill()   # verify only reads the game: don't keep the window open until it ends
		_quit()
