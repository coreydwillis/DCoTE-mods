## Scripts section: browse, search and edit the extracted level scripts (.hfs).
extends HSplitContainer

const MAX_RESULTS := 1500

var app
var tree: Tree
var filter_edit: LineEdit
var changed_only: CheckBox
var search_edit: LineEdit
var results: Tree
var results_label: Label
var path_label: Label
var editor: CodeEdit
var save_btn: Button
var revert_btn: Button
var build_btn: Button
var install_btn: Button
var confirm: ConfirmationDialog

var files: PackedStringArray = []   # paths relative to the work folder, with forward slashes
var modified := {}                  # rel -> "modified" | "new"
var current_rel := ""
var current_crlf := true
var dirty := false
var functions: PackedStringArray = []
var _pending := Callable()
var _filter_timer: Timer
var _search_thread: Thread
var _search_cancel := false
var _hits := 0


func _ready() -> void:
	split_offset = 360
	add_child(_build_left())
	add_child(_build_right())
	confirm = ConfirmationDialog.new()
	confirm.confirmed.connect(_on_confirm)
	add_child(confirm)
	_filter_timer = Timer.new()
	_filter_timer.one_shot = true
	_filter_timer.wait_time = 0.25
	_filter_timer.timeout.connect(_fill_tree)
	add_child(_filter_timer)
	_load_functions()


func _build_left() -> Control:
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(300, 0)

	var files_tab := VBoxContainer.new()
	files_tab.name = "Files"
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter by name, e.g. spawn or 08_boat/"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(_on_filter_changed)
	files_tab.add_child(filter_edit)
	changed_only = CheckBox.new()
	changed_only.text = "Changed scripts only"
	changed_only.toggled.connect(_on_changed_only)
	files_tab.add_child(changed_only)
	tree = Tree.new()
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.hide_root = true
	tree.item_activated.connect(_on_tree_activated)
	tree.item_selected.connect(_on_tree_activated)
	files_tab.add_child(tree)
	tabs.add_child(files_tab)

	var search_tab := VBoxContainer.new()
	search_tab.name = "Search"
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "Text in any script (press Enter), e.g. D_SetPlayerHealthLossMultiplier"
	search_edit.clear_button_enabled = true
	search_edit.text_submitted.connect(_start_search)
	search_tab.add_child(search_edit)
	results_label = Label.new()
	results_label.modulate = Color(1, 1, 1, 0.6)
	search_tab.add_child(results_label)
	results = Tree.new()
	results.hide_root = true
	results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results.item_selected.connect(_on_result)
	search_tab.add_child(results)
	tabs.add_child(search_tab)
	return tabs


func _build_right() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := HBoxContainer.new()
	path_label = Label.new()
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_label.clip_text = true
	path_label.text = "Pick a script on the left."
	bar.add_child(path_label)
	save_btn = _button(bar, "Save", "Save this script (Ctrl+S)", save_current)
	revert_btn = _button(bar, "Revert", "Throw away unsaved edits", _revert)
	build_btn = _button(bar, "Build", "Save, recompile changed scripts and rebuild the bundles", _build)
	install_btn = _button(bar, "Build + Install", "Build, then copy the bundles into the game (originals are backed up)", _build_install)
	v.add_child(bar)

	editor = CodeEdit.new()
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.gutters_draw_line_numbers = true
	editor.indent_use_spaces = true
	editor.indent_size = 4
	editor.auto_brace_completion_enabled = true
	editor.code_completion_enabled = true
	editor.highlight_current_line = true
	editor.draw_tabs = false
	editor.minimap_draw = true
	editor.add_theme_font_override("font", _mono())
	editor.add_theme_font_size_override("font_size", 14)
	editor.syntax_highlighter = _highlighter()
	editor.text_changed.connect(_on_text_changed)
	editor.code_completion_requested.connect(_on_completion)
	editor.editable = false
	v.add_child(editor)

	var hint := Label.new()
	hint.text = "Ctrl+Space: function names.  Function arguments: search how the game's own scripts call it (Search tab)."
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.add_theme_font_size_override("font_size", 12)
	v.add_child(hint)
	_update_buttons()
	return v


func _button(bar: HBoxContainer, text: String, hint: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = hint
	b.pressed.connect(cb)
	bar.add_child(b)
	return b


static func _mono() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New", "monospace"])
	return f


func _highlighter() -> CodeHighlighter:
	var h := CodeHighlighter.new()
	h.number_color = Color("b5cea8")
	h.symbol_color = Color("a0a8b4")
	h.function_color = Color("dcdcaa")
	h.member_variable_color = Color("d4d4d4")
	for kw in ["if", "else", "while", "return"]:
		h.add_keyword_color(kw, Color("c586c0"))
	for ty in ["int", "Float", "String", "Character", "Point", "Quaternion"]:
		h.add_keyword_color(ty, Color("4ec9b0"))
	for me in ["Me", "Player"]:
		h.add_keyword_color(me, Color("9cdcfe"))
	h.add_color_region("\"", "\"", Color("ce9178"))
	h.add_color_region("//", "", Color("6a9955"), true)
	h.add_color_region("/*", "*/", Color("6a9955"))
	return h


func _load_functions() -> void:
	var csv: String = app.runner.exe_path.get_base_dir().path_join("functiontable.csv")
	if not FileAccess.file_exists(csv):
		return
	var seen := {}
	for l in FileAccess.get_file_as_string(csv).split("\n"):
		var name := l.get_slice(",", 0).strip_edges()
		if name != "" and not seen.has(name):
			seen[name] = true
			functions.append(name)
	functions.sort()


# ---- section hooks -------------------------------------------------------------------------

func on_show() -> void:
	if files.is_empty():
		reload_tree()
	else:
		_refresh_modified()


func on_busy(b: bool) -> void:
	build_btn.disabled = b
	install_btn.disabled = b


func reload_tree() -> void:
	files.clear()
	var work: String = app.work_dir()
	if not app.is_extracted():
		tree.clear()
		var root := tree.create_item()
		var it := tree.create_item(root)
		it.set_text(0, "No scripts yet: use Extract scripts in the Game section.")
		return
	_scan(work, "src")
	var iso := work.path_join("isolated")
	if DirAccess.dir_exists_absolute(iso):
		for b in DirAccess.get_directories_at(iso):
			_scan(work, "isolated/" + b + "/src")
	files.sort()
	_fill_tree()
	_refresh_modified()


func _scan(work: String, rel_dir: String) -> void:
	var abs_dir := work.path_join(rel_dir)
	for f in DirAccess.get_files_at(abs_dir):
		if f.get_extension().to_lower() == "hfs":
			files.append(rel_dir + "/" + f)
	for d in DirAccess.get_directories_at(abs_dir):
		_scan(work, rel_dir + "/" + d)


func _refresh_modified() -> void:
	if not app.is_extracted():
		return
	if app.runner.busy:
		get_tree().create_timer(0.5).timeout.connect(_refresh_modified, CONNECT_ONE_SHOT)
		return
	app.runner.run(PackedStringArray(["status"]) + app.work_args(), _on_status, true)


func _on_status(_code: int, out: String) -> void:
	modified.clear()
	for l in out.split("\n"):
		var kind := ""
		if l.begins_with("  modified"):
			kind = "modified"
		elif l.begins_with("  new"):
			kind = "new"
		if kind != "":
			var rel := l.substr(11).strip_edges()
			var br := rel.find("  [")
			if br > 0:
				rel = rel.substr(0, br)
			modified[rel.replace("\\", "/")] = kind
	_fill_tree()
	if current_rel != "":
		_fill_tree_selection()


# ---- tree ----------------------------------------------------------------------------------

func _on_filter_changed(_t: String) -> void:
	_filter_timer.start()


func _on_changed_only(_on: bool) -> void:
	_fill_tree()


func _fill_tree() -> void:
	tree.clear()
	var root := tree.create_item()
	var needle := filter_edit.text.strip_edges().to_lower().replace("\\", "/")
	var folders := {}
	var shown := 0
	var expand := needle != "" or changed_only.button_pressed
	for rel in files:
		if needle != "" and not rel.to_lower().contains(needle):
			continue
		if changed_only.button_pressed and not modified.has(rel):
			continue
		var parent := root
		var parts := rel.split("/")
		var acc := ""
		for i in parts.size() - 1:
			acc += parts[i] + "/"
			if not folders.has(acc):
				var fi := tree.create_item(parent)
				fi.set_text(0, parts[i])
				fi.set_selectable(0, false)
				fi.collapsed = not expand and i >= 1
				fi.set_custom_color(0, Color("a0a8b4"))
				folders[acc] = fi
			parent = folders[acc]
		var it := tree.create_item(parent)
		var mark := ""
		if modified.has(rel):
			mark = "  ●" if modified[rel] == "modified" else "  + new"
			it.set_custom_color(0, Color("e0b060"))
		it.set_text(0, parts[parts.size() - 1] + mark)
		it.set_metadata(0, rel)
		it.set_tooltip_text(0, rel)
		shown += 1
		if rel == current_rel:
			it.select(0)
	if shown == 0:
		var it := tree.create_item(root)
		it.set_text(0, "No matching scripts.")


func _on_tree_activated() -> void:
	var it := tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	var rel: String = it.get_metadata(0)
	if rel != current_rel:
		open_file(rel)


# ---- editor --------------------------------------------------------------------------------

func open_file(rel: String, line := 0) -> void:
	rel = rel.replace("\\", "/")
	if dirty and rel != current_rel:
		_ask("Discard unsaved changes to %s?" % current_rel.get_file(), "Discard", _open_now.bind(rel, line))
		return
	_open_now(rel, line)


func _open_now(rel: String, line: int) -> void:
	if files.is_empty():
		reload_tree()
	var path: String = app.work_dir().path_join(rel)
	if not FileAccess.file_exists(path):
		app.log_line("Script not found: " + path, true)
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	var text := TextCodec.decode_1252(bytes)
	current_crlf = text.contains("\r\n")
	editor.text = text.replace("\r\n", "\n")
	editor.clear_undo_history()
	editor.editable = true
	current_rel = rel
	dirty = false
	if line > 0:
		editor.set_caret_line(line - 1)
		editor.set_caret_column(0)
		editor.select(line - 1, 0, line - 1, editor.get_line(line - 1).length())
		editor.center_viewport_to_caret()
	else:
		editor.set_caret_line(0)
		editor.scroll_vertical = 0
	_update_buttons()
	_fill_tree_selection()


func _fill_tree_selection() -> void:
	var it := tree.get_root()
	while it != null:
		if it.get_metadata(0) == current_rel:
			var parent := it.get_parent()
			while parent != null:
				parent.collapsed = false
				parent = parent.get_parent()
			it.select(0)
			tree.scroll_to_item(it, true)
			return
		it = it.get_next_in_tree()


func _on_text_changed() -> void:
	if not dirty:
		dirty = true
		_update_buttons()


func _update_buttons() -> void:
	var name := current_rel if current_rel != "" else "Pick a script on the left."
	path_label.text = name + ("  (unsaved)" if dirty else "")
	save_btn.disabled = not dirty
	revert_btn.disabled = not dirty


func save_current() -> bool:
	if current_rel == "" or not dirty:
		return true
	var text := editor.text
	if current_crlf:
		text = text.replace("\n", "\r\n")
	var err := TextCodec.write_file(app.work_dir().path_join(current_rel), text)
	if err != OK:
		app.log_line("Could not save %s (error %d)" % [current_rel, err], true)
		return false
	dirty = false
	_update_buttons()
	app.log_line("Saved " + current_rel)
	_refresh_modified()
	return true


## Saves unsaved edits; returns false if that failed.
func save_if_dirty() -> bool:
	return save_current()


func _revert() -> void:
	_open_now(current_rel, editor.get_caret_line() + 1)


func _build() -> void:
	if save_current():
		app.runner.run(PackedStringArray(["build"]) + app.work_args(), _after_build)


func _after_build(code: int, _out: String) -> void:
	_refresh_modified()
	if code == 0:
		app.log_line("Build finished. Install from here or the Game section.")


func _build_install() -> void:
	if not save_current():
		return
	_ask("Build and copy the script bundles into the game?\nThe originals are backed up first; Restore in the Game section puts them back.", "Build + Install", _do_build_install)


func _do_build_install() -> void:
	app.runner.run(PackedStringArray(["build"]) + app.work_args(), _after_build_then_install)


func _after_build_then_install(code: int, _out: String) -> void:
	if code != 0:
		app.log_line("Build failed; nothing installed.", true)
		_refresh_modified()
		return
	app.runner.run(PackedStringArray(["install"]) + app.work_args() + app.game_args(), _after_install)


func _after_install(_code: int, _out: String) -> void:
	_refresh_modified()
	app.refresh_status()
	app.log_line("Installed. Start a New Game to see script changes (loading a save keeps the old scripts).")


func _on_completion() -> void:
	var word := _word_before_caret()
	for f in functions:
		if word == "" or f.to_lower().begins_with(word.to_lower()):
			editor.add_code_completion_option(CodeEdit.KIND_FUNCTION, f, f + "(")
	editor.update_code_completion_options(true)


func _word_before_caret() -> String:
	var line := editor.get_line(editor.get_caret_line())
	var col := editor.get_caret_column()
	var start := col
	while start > 0 and (line[start - 1] == "_" or line[start - 1].is_valid_identifier() or line[start - 1].is_valid_int()):
		start -= 1
	return line.substr(start, col - start)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.ctrl_pressed and event.keycode == KEY_S:
		save_current()
		get_viewport().set_input_as_handled()


func _ask(text: String, ok: String, action: Callable) -> void:
	confirm.dialog_text = text
	confirm.ok_button_text = ok
	_pending = action
	confirm.popup_centered()


func _on_confirm() -> void:
	if _pending.is_valid():
		_pending.call()


# ---- search in files -----------------------------------------------------------------------

## Show the Search tab and search for this text.
func search_for(text: String) -> void:
	search_edit.text = text
	(search_edit.get_parent().get_parent() as TabContainer).current_tab = 1
	_start_search(text)


func _start_search(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	if files.is_empty():
		reload_tree()
	_stop_search()
	results.clear()
	results.create_item()
	_hits = 0
	results_label.text = "Searching…"
	_search_cancel = false
	_search_thread = Thread.new()
	_search_thread.start(_search_worker.bind(text.to_lower(), files.duplicate(), app.work_dir()))


func _search_worker(needle: String, list: PackedStringArray, work: String) -> void:
	var found := 0
	for rel in list:
		if _search_cancel or found >= MAX_RESULTS:
			break
		# scripts are Windows-1252; a byte-wise read avoids UTF-8 errors (only the shown line is decoded properly)
		var bytes := FileAccess.get_file_as_bytes(work.path_join(rel))
		var text := bytes.get_string_from_ascii()
		if not text.to_lower().contains(needle):
			continue
		var n := 0
		var batch := []
		for l in text.split("
"):
			n += 1
			if l.to_lower().contains(needle):
				batch.append([rel, n, l.strip_edges()])
				found += 1
		if not batch.is_empty():
			call_deferred("_add_results", batch)
	call_deferred("_search_done", found)


func _add_results(batch: Array) -> void:
	for r in batch:
		var it := results.create_item(results.get_root())
		it.set_text(0, "%s:%d   %s" % [r[0].trim_prefix("src/"), r[1], r[2]])
		it.set_metadata(0, [r[0], r[1]])
		it.set_tooltip_text(0, r[2])
	_hits += batch.size()
	results_label.text = "%d match(es) so far…" % _hits


func _search_done(found: int) -> void:
	if _search_thread:
		_search_thread.wait_to_finish()
		_search_thread = null
	results_label.text = "%d match(es)%s" % [found, " (stopped at %d)" % MAX_RESULTS if found >= MAX_RESULTS else ""]


func _stop_search() -> void:
	if _search_thread:
		_search_cancel = true
		_search_thread.wait_to_finish()
		_search_thread = null


func _on_result() -> void:
	var it := results.get_selected()
	if it:
		var m = it.get_metadata(0)
		open_file(m[0], m[1])


func _exit_tree() -> void:
	_stop_search()
