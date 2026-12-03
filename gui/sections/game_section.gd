## Game section: where things are, and the extract / build / install / restore workflow.
extends ScrollContainer

var app
var edits := {}
var info: RichTextLabel
var action_buttons: Array[Button] = []
var confirm: ConfirmationDialog
var _confirm_action := Callable()
var _changed := -1


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	add_child(v)

	v.add_child(_heading("Game and work folder"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	_path_row(grid, "Game folder", "game", true, "The folder that holds Engine and Scripts", "Detect", _detect)
	_path_row(grid, "Work folder", "work", true, "Where the extracted, editable scripts are kept")
	_path_row(grid, "dcotemod.exe", "dcotemod", false, "The command-line tool this app uses")

	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size = Vector2(0, 90)
	v.add_child(info)

	v.add_child(_heading("Workflow"))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	v.add_child(row)
	_action(row, "1. Extract scripts", "Unpack and decompile all level scripts into the work folder (about a minute)", _extract)
	_action(row, "2. Build", "Recompile the scripts you changed and rebuild the bundles", _build)
	_action(row, "3. Install into game", "Back up the original bundles once, then copy the rebuilt ones into the game", _install)
	_action(row, "Restore original scripts", "Put the game's own script bundles back", _restore)
	_action(row, "Verify tool chain", "Round-trip test on the game's scripts in a temporary folder (about 2 minutes)", _verify)

	var help := RichTextLabel.new()
	help.bbcode_enabled = true
	help.fit_content = true
	help.text = "[color=#9aa0a8]Edit scripts in the [b]Scripts[/b] section, then Build and Install here. " \
		+ "After installing, start a [b]New Game[/b] or reach the level from the one before it: " \
		+ "a saved game keeps the scripts that were running when it was saved, so loading a save does not show script changes.\n" \
		+ "Sound replacements in the [b]Sounds[/b] section take effect straight away and need no build.[/color]"
	v.add_child(help)

	confirm = ConfirmationDialog.new()
	confirm.confirmed.connect(_on_confirmed)
	add_child(confirm)


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	return l


func _path_row(grid: GridContainer, label: String, key: String, is_dir: bool, hint: String, extra := "", extra_cb := Callable()) -> void:
	var l := Label.new()
	l.text = label
	l.tooltip_text = hint
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(l)
	var e := LineEdit.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.tooltip_text = hint
	e.text = _current(key)
	e.text_submitted.connect(_picked.bind(key))
	e.focus_exited.connect(_on_edit_left.bind(key))
	grid.add_child(e)
	edits[key] = e
	var h := HBoxContainer.new()
	var b := Button.new()
	b.text = "Browse…"
	b.pressed.connect(_browse.bind(key, is_dir))
	h.add_child(b)
	if extra != "":
		var x := Button.new()
		x.text = extra
		x.pressed.connect(extra_cb)
		h.add_child(x)
	grid.add_child(h)


func _current(key: String) -> String:
	match key:
		"work":
			return app.work_dir()
		"dcotemod":
			return app.runner.exe_path
		_:
			return app.get_setting(key)


func _picked(value: String, key: String) -> void:
	_set_path(key, value)


func _on_edit_left(key: String) -> void:
	if edits[key].text != _current(key):
		_set_path(key, edits[key].text)


func _set_path(key: String, value: String) -> void:
	value = value.strip_edges().replace("\\", "/")
	app.set_setting(key, value)
	edits[key].text = value
	_changed = -1
	refresh()


func _browse(key: String, is_dir: bool) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR if is_dir else FileDialog.FILE_MODE_OPEN_FILE
	if not is_dir:
		fd.filters = PackedStringArray(["dcotemod.exe ; dcotemod"])
	var cur: String = _current(key)
	if cur != "":
		fd.current_dir = cur if is_dir else cur.get_base_dir()
	fd.dir_selected.connect(_picked.bind(key))
	fd.file_selected.connect(_picked.bind(key))
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _action(row: Container, text: String, hint: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = hint
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(cb)
	row.add_child(b)
	action_buttons.append(b)


func on_show() -> void:
	if app.game_dir() == "" and not app.runner.busy:
		_detect()
	refresh()
	_count_changes()


func on_busy(b: bool) -> void:
	for btn in action_buttons:
		btn.disabled = b


func refresh() -> void:
	var g: String = app.game_dir()
	var lines := PackedStringArray()
	if g == "":
		lines.append("[color=#e0b060]Game folder not set.[/color] Press Detect, or Browse to the folder that holds Engine and Scripts.")
	elif not FileAccess.file_exists(g.path_join("Scripts/01_house.bat")):
		lines.append("[color=#e06c6c]That folder does not look like the game[/color] (no Scripts/01_house.bat).")
	else:
		lines.append("[color=#6fb38a]Game found.[/color]")
		if DirAccess.dir_exists_absolute(g.path_join("Scripts/_dcotemod_original")):
			lines.append("Original scripts are backed up; modded scripts may be installed (Restore puts the originals back).")
		else:
			lines.append("The game's scripts are its own (nothing installed yet).")
	if app.is_extracted():
		var c := "" if _changed < 0 else "  %d script(s) changed since extracting." % _changed
		lines.append("[color=#6fb38a]Scripts extracted[/color] to " + app.work_dir() + "." + c)
	else:
		lines.append("[color=#e0b060]Scripts not extracted yet.[/color] Press Extract scripts.")
	if not FileAccess.file_exists(app.runner.exe_path):
		lines.append("[color=#e06c6c]dcotemod.exe not found[/color] at " + app.runner.exe_path)
	info.text = "\n".join(lines)
	app.refresh_status()


func _count_changes() -> void:
	if not app.is_extracted() or app.runner.busy:
		return
	app.runner.run(PackedStringArray(["status"]) + app.work_args(), _on_status, true)


func _on_status(_code: int, out: String) -> void:
	var n := 0
	for l in out.split("\n"):
		if l.begins_with("  modified") or l.begins_with("  new"):
			n += 1
	_changed = n
	refresh()


func _detect() -> void:
	app.runner.run(PackedStringArray(["game"]), _on_detected)


func _on_detected(code: int, out: String) -> void:
	if code == 0:
		_set_path("game", out.split("\n")[0].strip_edges())
	else:
		app.log_line("Game not found automatically; use Browse.", true)


func _ask(text: String, ok: String, action: Callable) -> void:
	confirm.dialog_text = text
	confirm.ok_button_text = ok
	_confirm_action = action
	confirm.popup_centered()


func _on_confirmed() -> void:
	if _confirm_action.is_valid():
		_confirm_action.call()


func _refresh_after(_code: int, _out: String) -> void:
	refresh()


func _extract() -> void:
	if app.game_dir() == "":
		app.log_line("Set the game folder first.", true)
		return
	if app.is_extracted():
		_ask("The work folder already has extracted scripts.\nExtracting again replaces it and LOSES your script edits.", "Replace", _run_extract.bind(true))
	else:
		_run_extract(false)


func _run_extract(force: bool) -> void:
	var args: PackedStringArray = PackedStringArray(["extract"]) + app.game_args() + app.work_args()
	if force:
		args.append("--force")
	app.runner.run(args, _after_extract)


func _after_extract(_code: int, _out: String) -> void:
	_changed = 0
	refresh()
	if app.sections.has("Scripts"):
		app.sections["Scripts"].reload_tree()


func _build() -> void:
	if app.sections.has("Scripts") and not app.sections["Scripts"].save_if_dirty():
		return
	app.runner.run(PackedStringArray(["build"]) + app.work_args(), _after_build)


func _after_build(_code: int, _out: String) -> void:
	_count_changes()


func _install() -> void:
	_ask("Copy the rebuilt script bundles into the game?\nThe originals are backed up first, and Restore puts them back.", "Install", _do_install)


func _do_install() -> void:
	app.runner.run(PackedStringArray(["install"]) + app.work_args() + app.game_args(), _refresh_after)


func _restore() -> void:
	_ask("Put the game's original script bundles back?", "Restore", _do_restore)


func _do_restore() -> void:
	app.runner.run(PackedStringArray(["restore"]) + app.game_args(), _refresh_after)


func _verify() -> void:
	app.runner.run(PackedStringArray(["verify"]) + app.game_args())
