## The Scripts main screen, laid out like Godot's script editor: File / Edit / Search / Go To menus,
## the open scripts on the left, the code on the right, the find bar under it and the caret position below.
## Scripts are Windows-1252 text; each keeps its own line endings.
extends VBoxContainer

enum FileMenu { SAVE, SAVE_ALL, RELOAD, CLOSE, CLOSE_ALL, SHOW_IN_FILESYSTEM, COPY_PATH }
enum EditMenu { UNDO, REDO, CUT, COPY, PASTE, SELECT_ALL, TOGGLE_COMMENT, DUPLICATE, COMPLETE }
enum SearchMenu { FIND, FIND_NEXT, FIND_PREVIOUS, REPLACE, FIND_IN_FILES, SEARCH_FUNCTIONS }
enum GotoMenu { GOTO_LINE, NEXT_CHANGE, PREVIOUS_CHANGE, NEXT_PROBLEM, PREVIOUS_PROBLEM }

const MAX_RESULTS := 2000
const SCRIPT_ICON := preload("res://assets/graphics/icons/godot/Script.svg")
const ScriptDiff := preload("res://src/UI/MainScreens/ScriptEditor/ScriptDiff.gd")
const ScriptProblems := preload("res://src/UI/MainScreens/ScriptEditor/ScriptProblems.gd")
const ScriptSnippets := preload("res://src/UI/MainScreens/ScriptEditor/ScriptSnippets.gd")

## Open scripts: rel -> {"editor": CodeEdit, "crlf": bool, "dirty": bool}
var docs := {}
var order: PackedStringArray = []
var current := ""
var functions: PackedStringArray = []
var _search_thread: Thread
var context: HBoxContainer   # the links of the caret's line (ScriptContext)
var _search_cancel := false
var _diff_timer: Timer          # compares the edited scripts with the game's a moment after typing stops
var _diff_pending := {}          # rel -> true: compare again when the timer fires
var _originals_running := false
var _peek: PopupPanel            # a change's game lines, from a click on its bar
var _changes_label: Label        # "3 changes", beside the caret position
var _problems_button: Button     # "2 errors, 1 warning": goes to the next
var _funcs := {}                 # the function table's names
var _sigs := {}                  # how the game's scripts call each function (dcotemod functions --signatures)
var _sigs_running := false

@onready var script_list: ItemList = %ScriptList
@onready var script_filter: LineEdit = %ScriptFilter
@onready var editors: TabContainer = %Editors
@onready var find_bar: VBoxContainer = %FindBar
@onready var find_edit: LineEdit = %FindEdit
@onready var replace_row: HBoxContainer = %Replace
@onready var replace_edit: LineEdit = %ReplaceEdit
@onready var matches_label: Label = %Matches
@onready var match_case: CheckBox = %MatchCase
@onready var whole_words: CheckBox = %WholeWords
@onready var file_status: Label = %FileStatus
@onready var caret_label: Label = %CaretPosition


func _ready() -> void:
	add_to_group("script_editor")
	_setup_menus()
	context = preload("res://src/UI/MainScreens/ScriptEditor/ScriptContext.gd").new()
	context.editor = self
	context.visible = false
	var bar := file_status.get_parent()
	file_status.clip_text = true
	file_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	file_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_changes_label = Label.new()
	_changes_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_changes_label.add_theme_color_override("font_color", ScriptDiff.CHANGED_COLOR.lightened(0.25))
	bar.add_child(_changes_label)
	bar.move_child(_changes_label, caret_label.get_index())
	_problems_button = Button.new()
	_problems_button.flat = true
	_problems_button.focus_mode = Control.FOCUS_NONE
	_problems_button.visible = false
	_problems_button.pressed.connect(goto_problem.bind(1))
	bar.add_child(_problems_button)
	bar.move_child(_problems_button, _changes_label.get_index())
	bar.get_parent().add_child(context)
	bar.get_parent().move_child(context, bar.get_index())
	Global.save_all_scripts = save_all
	Global.script_open_requested.connect(open_script)
	Global.script_status_changed.connect(_update_status)
	Global.script_status_changed.connect(_open_changed)
	Global.script_status_changed.connect(_fill_list)
	Global.project_changed.connect(func() -> void:
		_opened_changed = false
		_sigs = {})
	script_list.item_selected.connect(func(i: int) -> void: _show(script_list.get_item_metadata(i)))
	script_list.item_clicked.connect(_on_list_clicked)
	script_filter.text_changed.connect(func(_t: String) -> void: _fill_list())
	find_edit.text_changed.connect(func(_t: String) -> void: _find(true, true))
	find_edit.text_submitted.connect(func(_t: String) -> void: _find(true))
	replace_edit.text_submitted.connect(func(_t: String) -> void: _replace_one())
	match_case.toggled.connect(func(_on: bool) -> void: _find(true, true))
	whole_words.toggled.connect(func(_on: bool) -> void: _find(true, true))
	%Next.pressed.connect(_find.bind(true))
	%Previous.pressed.connect(_find.bind(false))
	%CloseFind.pressed.connect(_hide_find)
	%ReplaceOne.pressed.connect(_replace_one)
	%ReplaceAll.pressed.connect(_replace_all)
	%OnlineDocs.pressed.connect(func() -> void: OS.shell_open(Global.DOCS_URL + "/scripting.md"))
	%FunctionHelp.pressed.connect(_show_function_dialog)
	%GotoLineDialog.confirmed.connect(func() -> void: _goto_line(int(%LineNumber.value)))
	%FindInFilesDialog.confirmed.connect(func() -> void: find_in_files(%FilesFind.text, %FilesMatchCase.button_pressed))
	%FilesFind.text_submitted.connect(_on_files_find_submitted)
	%FunctionFilter.text_changed.connect(func(_t: String) -> void: _fill_functions())
	%FunctionDialog.confirmed.connect(_find_function_uses)
	%FunctionList.item_activated.connect(_on_function_activated)
	Global.settings_changed.connect(_on_settings_changed)
	Global.script_status_changed.connect(_find_bases)
	_diff_timer = Timer.new()
	_diff_timer.one_shot = true
	_diff_timer.wait_time = 0.3
	_diff_timer.timeout.connect(func() -> void:
		for rel: String in _diff_pending:
			if docs.has(rel):
				docs[rel]["diff"].update()
				docs[rel]["problems"].update(_funcs, _sigs)
		_diff_pending.clear()
		_update_status())
	add_child(_diff_timer)
	_load_functions()
	_update_status()


func _on_files_find_submitted(_t: String) -> void:
	%FindInFilesDialog.hide()
	find_in_files(%FilesFind.text, %FilesMatchCase.button_pressed)


func _on_function_activated(_i: int) -> void:
	%FunctionDialog.hide()
	_find_function_uses()


func _on_settings_changed(key: String) -> void:
	if key == "dcotemod":
		_load_functions()
	elif key.begins_with("script_"):
		for rel in docs:
			apply_editor_settings(docs[rel]["editor"])
			if key == "script_show_changes":
				docs[rel]["diff"].update()
			if key == "script_check":
				docs[rel]["problems"].update(_funcs, _sigs)
		_update_status()


static func _shortcut(action: String) -> Shortcut:
	var ev := InputEventAction.new()
	ev.action = action
	var s := Shortcut.new()
	s.events = [ev]
	return s


func _menu_item(m: PopupMenu, text: String, id: int, action := "") -> void:
	if action == "":
		m.add_item(text, id)
	else:
		m.add_shortcut(_shortcut(action), id)
		m.set_item_text(m.get_item_index(id), text)


func _setup_menus() -> void:
	for m: PopupMenu in [%File, %Edit, %Search, get_node("%Go To")]:
		Global.drop_below(m, m.get_parent() as Control)
	var f: PopupMenu = %File
	_menu_item(f, "Save", FileMenu.SAVE, "save_script")
	_menu_item(f, "Save All", FileMenu.SAVE_ALL, "save_all_scripts")
	_menu_item(f, "Reload from Disk", FileMenu.RELOAD)
	f.add_separator()
	_menu_item(f, "Show in FileSystem", FileMenu.SHOW_IN_FILESYSTEM)
	_menu_item(f, "Copy Script Path", FileMenu.COPY_PATH)
	f.add_separator()
	_menu_item(f, "Close", FileMenu.CLOSE, "close_script")
	_menu_item(f, "Close All", FileMenu.CLOSE_ALL)
	f.id_pressed.connect(_on_file_menu)

	# Undo, copy and so on are shown with their usual keys; the code editor handles those keys itself.
	var e: PopupMenu = %Edit
	e.add_item("Undo", EditMenu.UNDO, KEY_MASK_CTRL | KEY_Z)
	e.add_item("Redo", EditMenu.REDO, KEY_MASK_CTRL | KEY_Y)
	e.add_separator()
	e.add_item("Cut", EditMenu.CUT, KEY_MASK_CTRL | KEY_X)
	e.add_item("Copy", EditMenu.COPY, KEY_MASK_CTRL | KEY_C)
	e.add_item("Paste", EditMenu.PASTE, KEY_MASK_CTRL | KEY_V)
	e.add_separator()
	e.add_item("Select All", EditMenu.SELECT_ALL, KEY_MASK_CTRL | KEY_A)
	e.add_item("Duplicate Lines", EditMenu.DUPLICATE, KEY_MASK_CTRL | KEY_MASK_SHIFT | KEY_D)
	_menu_item(e, "Toggle Comment", EditMenu.TOGGLE_COMMENT, "toggle_comment")
	e.add_separator()
	e.add_item("Complete Function Name", EditMenu.COMPLETE, KEY_MASK_CTRL | KEY_SPACE)
	e.id_pressed.connect(_on_edit_menu)
	# checks to put around the selected lines, so a killed character or a removed door doesn't break the script
	var snip := PopupMenu.new()
	for i in ScriptSnippets.SNIPPETS.size():
		var sn: Array = ScriptSnippets.SNIPPETS[i]
		if sn[0] == "-":
			snip.add_separator()
		else:
			snip.add_item(sn[0], i)
			snip.set_item_tooltip(snip.get_item_index(i), sn[1])
	snip.id_pressed.connect(insert_snippet)
	e.add_separator()
	e.add_submenu_node_item("Insert Safety Check", snip)
	e.set_item_tooltip(e.get_item_count() - 1, "Put a check around the selected lines (or the caret's line): only if a character is alive, a door is open, once only, a wait with a time limit. See docs/safety.md")
	# first-person shots: the player's own view, turned and zoomed by script, as the game's scripted moments do it
	var cam := PopupMenu.new()
	for i in ScriptSnippets.CAMERA.size():
		var sn: Array = ScriptSnippets.CAMERA[i]
		if sn[0] == "-":
			cam.add_separator()
		else:
			cam.add_item(sn[0], ScriptSnippets.CAMERA_IDS + i)
			cam.set_item_tooltip(cam.get_item_index(ScriptSnippets.CAMERA_IDS + i), sn[1])
	cam.id_pressed.connect(insert_snippet)
	e.add_submenu_node_item("Insert Camera Shot", cam)
	e.set_item_tooltip(e.get_item_count() - 1, "First-person shots around the selected lines: take the player's control away, turn the view to a point, zoom, then give it back. See docs/scripting.md")
	# common events: lower sanity, hurt the player, give an item, lock a door, written as the game's scripts call them
	var ev := PopupMenu.new()
	for i in ScriptSnippets.EVENTS.size():
		var sn: Array = ScriptSnippets.EVENTS[i]
		if sn[0] == "-":
			ev.add_separator()
		else:
			ev.add_item(sn[0], ScriptSnippets.EVENT_IDS + i)
			ev.set_item_tooltip(ev.get_item_index(ScriptSnippets.EVENT_IDS + i), sn[1])
	ev.id_pressed.connect(insert_snippet)
	e.add_submenu_node_item("Insert Common Event", ev)
	e.set_item_tooltip(e.get_item_count() - 1, "Add a line after the caret: lower sanity, hurt or kill the player, give or take an item or weapon, lock a door, shake the camera, save, change level. See docs/scripting.md")

	var s: PopupMenu = %Search
	_menu_item(s, "Find...", SearchMenu.FIND, "find")
	_menu_item(s, "Find Next", SearchMenu.FIND_NEXT, "find_next")
	_menu_item(s, "Find Previous", SearchMenu.FIND_PREVIOUS, "find_previous")
	_menu_item(s, "Replace...", SearchMenu.REPLACE, "replace")
	s.add_separator()
	_menu_item(s, "Find in Files...", SearchMenu.FIND_IN_FILES, "find_in_files")
	_menu_item(s, "Search Functions...", SearchMenu.SEARCH_FUNCTIONS)
	s.id_pressed.connect(_on_search_menu)

	var g: PopupMenu = get_node("%Go To")
	_menu_item(g, "Go to Line...", GotoMenu.GOTO_LINE, "goto_line")
	g.add_separator()
	g.add_item("Next Change", GotoMenu.NEXT_CHANGE, KEY_MASK_ALT | KEY_F5)
	g.add_item("Previous Change", GotoMenu.PREVIOUS_CHANGE, KEY_MASK_ALT | KEY_MASK_SHIFT | KEY_F5)
	g.add_separator()
	g.add_item("Next Problem", GotoMenu.NEXT_PROBLEM, KEY_F8)
	g.add_item("Previous Problem", GotoMenu.PREVIOUS_PROBLEM, KEY_MASK_SHIFT | KEY_F8)
	g.set_item_tooltip(g.get_item_index(GotoMenu.NEXT_CHANGE), "The next place where this script differs from the game's")
	g.id_pressed.connect(_on_goto_menu)


func _on_goto_menu(id: int) -> void:
	if id == GotoMenu.NEXT_CHANGE:
		goto_change(1)
	elif id == GotoMenu.PREVIOUS_CHANGE:
		goto_change(-1)
	elif id == GotoMenu.NEXT_PROBLEM:
		goto_problem(1)
	elif id == GotoMenu.PREVIOUS_PROBLEM:
		goto_problem(-1)
	else:
		_show_goto()


# ---- opening and showing ------------------------------------------------------------------------

## Opens a script (path relative to the work folder) and selects a line (1-based; 0 keeps the caret).
func open_script(rel: String, line := 0) -> void:
	rel = rel.replace("\\", "/")
	if not docs.has(rel) and not _load(rel):
		return
	_show(rel)
	if line > 0:
		var ed := _editor()
		var l := clampi(line - 1, 0, ed.get_line_count() - 1)
		ed.set_caret_line(l)
		ed.set_caret_column(0)
		var at := -1 if _found_text == "" else ed.get_line(l).to_lower().find(_found_text.to_lower())
		if at >= 0:   # from Find in Files: the match is selected and every match in the script is lit
			ed.select(l, at, l, at + _found_text.length())
			_light_matches(_found_text)
		else:
			ed.select(l, 0, l, ed.get_line(l).length())
		ed.center_viewport_to_caret.call_deferred()
	_editor().grab_focus.call_deferred()


## What Find in Files last looked for: the scripts opened from its results show its matches.
var _found_text := ""


## Lights every match of text in the open script, with the find bar showing it and its count (Esc hides them).
func _light_matches(text: String) -> void:
	var ed := _editor()
	if ed == null:
		return
	find_edit.text = text
	find_bar.visible = true
	replace_row.visible = false
	ed.set_search_text(text)
	ed.set_search_flags(_flags())
	ed.queue_redraw()
	_count_matches()


var _opened_changed := false


## Once per project, after the first status check: opens the scripts changed since extracting, so the work
## in progress is there when the Scripts tab is shown.
func _open_changed() -> void:
	if _opened_changed or not Global.script_status_known:
		return
	_opened_changed = true
	var rels := Global.modified.keys()
	rels.sort()
	for rel: String in rels:
		if not docs.has(rel):
			_load(rel)
	if current == "" and rels.size() > 0 and docs.has(rels[0]):
		_show(rels[0])


func _load(rel: String) -> bool:
	var path := Global.work_dir().path_join(rel)
	if not FileAccess.file_exists(path):
		Global.log_error("Script not found: " + path)
		return false
	var text := TextCodec.decode_1252(FileAccess.get_file_as_bytes(path))
	var ed := _new_editor()
	ed.text = text.replace("\r\n", "\n")
	ed.clear_undo_history()
	ed.name = "Doc%d" % editors.get_child_count()
	editors.add_child(ed)
	ed.text_changed.connect(_on_text_changed.bind(rel))
	ed.caret_changed.connect(_update_caret)
	ed.caret_changed.connect(func() -> void: context.queue_refresh())
	ed.code_completion_requested.connect(_on_completion.bind(ed))
	var diff := ScriptDiff.new(ed)
	diff.on_click = _show_change.bind(rel)
	var problems := ScriptProblems.new(ed)
	docs[rel] = {"editor": ed, "crlf": text.contains("\r\n"), "dirty": false, "diff": diff, "problems": problems}
	_load_signatures()
	problems.update(_funcs, _sigs)
	order.append(rel)
	_find_base(rel)
	_fill_list()
	return true


func _new_editor() -> CodeEdit:
	var ed := CodeEdit.new()
	ed.gutters_draw_line_numbers = true
	ed.gutters_zero_pad_line_numbers = false
	ed.indent_use_spaces = true
	ed.indent_size = 4
	ed.auto_brace_completion_enabled = true
	ed.code_completion_enabled = true
	ed.highlight_current_line = true
	ed.highlight_all_occurrences = true
	ed.minimap_draw = true
	ed.scroll_past_end_of_file = true
	ed.caret_blink = true
	ed.add_comment_delimiter("//", "", true)
	ed.add_string_delimiter("\"", "\"")
	ed.syntax_highlighter = _highlighter()
	apply_editor_settings(ed)
	return ed


## Editor Settings > Scripts: font size, indent, minimap, wrapping, brackets, whitespace.
static func apply_editor_settings(ed: CodeEdit) -> void:
	var size := int(Global.get_number("script_font_size", 14))
	if size >= 8 and size != 14:
		ed.add_theme_font_size_override("font_size", size)
	else:
		ed.remove_theme_font_size_override("font_size")   # the interface's own (14)
	ed.indent_size = clampi(int(Global.get_number("script_indent", 4)), 1, 8)
	ed.minimap_draw = Global.get_flag("script_minimap", true)
	ed.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY if Global.get_flag("script_wrap", false) else TextEdit.LINE_WRAPPING_NONE
	ed.auto_brace_completion_enabled = Global.get_flag("script_braces", true)
	ed.draw_tabs = Global.get_flag("script_whitespace", false)
	ed.draw_spaces = ed.draw_tabs


## Colours close to Godot's default script theme.
static func _highlighter() -> CodeHighlighter:
	var h := CodeHighlighter.new()
	h.number_color = Color("a1ffe0")
	h.symbol_color = Color("abc9ff")
	h.function_color = Color("57b3ff")
	h.member_variable_color = Color("bce0ff")
	for kw in ["if", "else", "while", "return"]:
		h.add_keyword_color(kw, Color("ff8ccc"))
	for ty in ["int", "Float", "String", "Character", "Point", "Quaternion", "void"]:
		h.add_keyword_color(ty, Color("42ffc2"))
	for me in ["Me", "Player"]:
		h.add_keyword_color(me, Color("ff7085"))
	h.add_color_region("\"", "\"", Color("ffeda1"))
	h.add_color_region("//", "", Color("cdcfd2", 0.5), true)
	h.add_color_region("/*", "*/", Color("cdcfd2", 0.5))
	return h


func _show(rel: String) -> void:
	if not docs.has(rel):
		return
	current = rel
	editors.current_tab = docs[rel]["editor"].get_index()
	_fill_list()
	_update_status()
	_update_caret()
	context.queue_refresh()
	Global.select("script", rel, self)


func _editor() -> CodeEdit:
	return docs[current]["editor"] if docs.has(current) else null


func _fill_list() -> void:
	script_list.clear()
	var needle := script_filter.text.strip_edges()
	for rel in order:
		if needle != "" and not rel.containsn(needle):
			continue
		var name := rel.get_file() + ("(*)" if docs[rel]["dirty"] else "")
		var i := script_list.add_item(name, SCRIPT_ICON)
		script_list.set_item_metadata(i, rel)
		script_list.set_item_tooltip(i, rel)
		var mark: String = Global.modified.get(rel, "")
		if mark != "":
			script_list.set_item_custom_fg_color(i, Color("ffd07b"))
			script_list.set_item_tooltip(i, rel + ("
Changed since extracting" if mark == "modified" else "
New script"))
		if rel == current:
			script_list.select(i)


func _on_list_clicked(index: int, _pos: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_MIDDLE:
		close_script(script_list.get_item_metadata(index))


func _on_text_changed(rel: String) -> void:
	_diff_pending[rel] = true
	_diff_timer.start()
	if not docs[rel]["dirty"]:
		docs[rel]["dirty"] = true
		_fill_list()
		_update_status()
	if find_bar.visible and rel == current:
		_count_matches()


func _update_status() -> void:
	if not docs.has(current):
		file_status.text = ""
		caret_label.text = ""
		_changes_label.text = ""
		return
	var d: Dictionary = docs[current]
	var parts := PackedStringArray([current])
	var mark: String = Global.modified.get(current, "")
	if d["dirty"]:
		parts.append("unsaved")
	elif mark != "":
		parts.append("changed since extracting" if mark == "modified" else "new script")
	var pr: ScriptProblems = d["problems"]
	var ne := pr.errors()
	var nw := pr.warnings()
	_problems_button.visible = ne + nw > 0
	if ne + nw > 0:
		var t := PackedStringArray()
		if ne:
			t.append("%d error%s" % [ne, "" if ne == 1 else "s"])
		if nw:
			t.append("%d warning%s" % [nw, "" if nw == 1 else "s"])
		_problems_button.text = ", ".join(t)
		_problems_button.add_theme_color_override("font_color", ScriptProblems.ERROR_COLOR if ne else ScriptProblems.WARNING_COLOR)
		_problems_button.tooltip_text = "Things that are out of the script language's rules, or that the game's scripts never do. Click (or F8) for the next one; hover the underlined code for what is wrong"
	var diff: ScriptDiff = d["diff"]
	_changes_label.text = ""
	if diff.has_base and Global.get_setting("script_show_changes", "true") != "false" and not diff.hunks.is_empty():
		_changes_label.text = "%d change%s   " % [diff.hunks.size(), "" if diff.hunks.size() == 1 else "s"]
		_changes_label.tooltip_text = "From the game's script: %s. Go To > Next Change (Alt+F5) steps through them; click a coloured bar beside the line numbers to see the game's lines" % diff.summary()
	file_status.tooltip_text = "   |   ".join(parts + PackedStringArray(["Windows-1252", "CRLF" if d["crlf"] else "LF"]))
	parts.append("Windows-1252")
	parts.append("CRLF" if d["crlf"] else "LF")
	file_status.text = "   |   ".join(parts)


func _update_caret() -> void:
	var ed := _editor()
	if ed:
		caret_label.text = "%d : %d" % [ed.get_caret_line() + 1, ed.get_caret_column() + 1]


# ---- problems --------------------------------------------------------------------------------------

## How the game's scripts call each function, for checking calls: made once per project from the extracted
## scripts (dcotemod functions --signatures, a couple of seconds) and kept in the work folder.
func _load_signatures() -> void:
	if not _sigs.is_empty() or _sigs_running or not Global.is_extracted():
		return
	var f := Global.work_dir().path_join(".dcotemod/signatures.json")
	if FileAccess.file_exists(f):
		var j = JSON.parse_string(FileAccess.get_file_as_string(f))
		if j is Dictionary:
			_sigs = j
			_check_all()
			return
	_sigs_running = true
	var ok := Global.run(PackedStringArray(["functions", "--signatures"]) + Global.work_args(), func(code: int, out: String) -> void:
		_sigs_running = false
		var j = JSON.parse_string(out.strip_edges()) if code == 0 else null
		if j is Dictionary:
			_sigs = j
			DirAccess.make_dir_recursive_absolute(f.get_base_dir())
			var fa := FileAccess.open(f, FileAccess.WRITE)
			if fa:
				fa.store_string(out.strip_edges())
			_check_all(), true)
	if not ok:
		_sigs_running = false
		get_tree().create_timer(0.5).timeout.connect(_load_signatures)


func _check_all() -> void:
	for rel: String in docs:
		docs[rel]["problems"].update(_funcs, _sigs)
	_update_status()
	if Global.cmd_arg("lint-test") != "":
		_lint_test.call_deferred()
	if Global.cmd_arg("snippet-test") != "":
		_snippet_test.call_deferred()


var _lint_tested := false


## --lint-test=1 (testing): puts a line with each kind of mistake in the open script (unsaved), prints what is found
## and goes to the first.
func _lint_test() -> void:
	if _lint_tested or not docs.has(current):
		return
	_lint_tested = true
	var ed := _editor()
	var bad := ["NoSuchFunction(1);", "nUndeclared = 3;", "D_SetGlobalInt(\"x\");", "Wait(2.5);", "D_SetGlobalInt(\"x\", 1)",
		"GetCharacterByName(5);", "for (nVar764 = 0; nVar764 < 3; nVar764++)", "if (nVar764 = 1)", "nVar764 = \"text\";", "{"]
	ed.insert_text("\n".join(bad) + "\n", 18, 0)
	var pr: ScriptProblems = docs[current]["problems"]
	pr.update(_funcs, _sigs)
	for p: Dictionary in pr.problems:
		print("test lint: line %d %d-%d %s %s" % [p["line"] + 1, p["from"], p["to"], "E" if p["error"] else "W", p["text"]])
	ed.set_caret_line(0)
	goto_problem(1)
	_update_status()


var _snippet_tested := false


## --snippet-test=<i>[,<line>] (testing): puts safety snippet i around a line (unsaved), types a name over its
## fields, prints the result and what the checker finds in it.
func _snippet_test() -> void:
	if _snippet_tested:
		return
	if not docs.has(current):   # the signatures can load before --open has opened the script: try again
		get_tree().create_timer(0.5).timeout.connect(_snippet_test)
		return
	_snippet_tested = true
	var ed := _editor()
	var arg := Global.cmd_arg("snippet-test").split(",")
	var line := int(arg[1]) - 1 if arg.size() > 1 else 20
	ed.deselect()
	ed.set_caret_line(line)
	var before := ed.get_line_count()
	var pr: ScriptProblems = docs[current]["problems"]
	pr.update(_funcs, _sigs)
	var had := pr.problems.size()
	insert_snippet(int(arg[0]))
	print("test snippet: %d carets, selected '%s'" % [ed.get_caret_count(), ed.get_selected_text()])
	ed.insert_text_at_caret("TEST_NAME")
	ed.remove_secondary_carets()
	for l in ed.get_line_count():
		if l < 12 or (l >= line - 1 and l <= line + ed.get_line_count() - before + 1):
			print("test snippet: %3d|%s" % [l + 1, ed.get_line(l).replace("\"", "'")])
	pr.update(_funcs, _sigs)
	print("test snippet: problems before %d, after %d" % [had, pr.problems.size()])
	for p: Dictionary in pr.problems:
		print("test snippet problem: line %d %s" % [p["line"] + 1, p["text"]])
	_update_status()


## Moves the caret to the next (1) or previous (-1) problem in the open script, and says what it is.
func goto_problem(step: int) -> void:
	var ed := _editor()
	if ed == null:
		return
	var pr: ScriptProblems = docs[current]["problems"]
	if pr.problems.is_empty():
		Global.log_message("%s has no problems." % current.get_file())
		return
	var line := ed.get_caret_line()
	var col := ed.get_caret_column()
	var list: Array = pr.problems
	var pick: Dictionary = list[0] if step > 0 else list[-1]
	if step > 0:
		for p: Dictionary in list:
			if p["line"] > line or (p["line"] == line and p["from"] > col):
				pick = p
				break
	else:
		for k in range(list.size() - 1, -1, -1):
			var p: Dictionary = list[k]
			if p["line"] < line or (p["line"] == line and p["from"] < col):
				pick = p
				break
	ed.deselect()
	ed.set_caret_line(pick["line"])
	ed.set_caret_column(pick["from"])
	ed.center_viewport_to_caret()
	_update_caret()
	Global.log_message("%s %d: %s" % ["Error on line" if pick["error"] else "Warning on line", pick["line"] + 1, pick["text"]],
		Global.LogKind.SCRIPT)   # a note about the script, not something that went wrong in the Studio


# ---- what changed from the game's script ---------------------------------------------------------

## The game's own text of an open script, to compare with: the script on disk while it is unchanged, nothing for a
## new script, else the game's copy (dcotemod originals, for every changed script at once).
func _find_base(rel: String) -> void:
	if not Global.script_status_known or not docs.has(rel):
		return
	var diff: ScriptDiff = docs[rel]["diff"]
	if diff.has_base:
		return
	match Global.modified.get(rel, ""):
		"":
			diff.set_base(TextCodec.decode_1252(FileAccess.get_file_as_bytes(Global.work_dir().path_join(rel))))
		"new":
			diff.set_base("")
		_:
			var f := _originals_dir().path_join(rel)
			if FileAccess.file_exists(f):   # the game's text does not change: one written before still holds
				diff.set_base(TextCodec.decode_1252(FileAccess.get_file_as_bytes(f)))
			else:
				_run_originals()
	_update_status()
	if Global.cmd_arg("diff-test") != "":
		_diff_test.call_deferred()


var _diff_tested := false


## --diff-test=1 (testing): in the open script, adds two lines near the top and takes one out lower down (unsaved),
## prints the changes, goes to the next one and opens its panel; --diff-test=revert also puts each back in turn.
func _diff_test() -> void:
	if _diff_tested or not docs.has(current) or not docs[current]["diff"].has_base:
		return
	_diff_tested = true
	var ed := _editor()
	var diff: ScriptDiff = docs[current]["diff"]
	print("test diff base: ", diff.hunks, " ", diff.summary())
	ed.insert_text("// added one
// added two
", 3, 0)
	ed.remove_text(20, 0, 21, 0)
	diff.update()
	print("test diff edited: ", diff.hunks, " ", diff.summary())
	ed.set_caret_line(0)
	goto_change(1)
	print("test diff next change at line ", ed.get_caret_line() + 1)
	if Global.cmd_arg("diff-test") == "revert":
		while not diff.hunks.is_empty():
			diff.revert(0)
		print("test diff reverted: ", diff.hunks, " same as the game: ", ed.text.split("\n") == diff.base)
		ed.undo()
		diff.update()
		print("test diff undo: ", diff.hunks)
	_update_status()
	await get_tree().process_frame
	_show_change(diff.hunks.size() - 1, current)   # the last: a changed line, with the game's text
	await get_tree().create_timer(0.5).timeout
	print("test diff panel: ", _peek.visible, " ", _peek.position, " ", _peek.size, " embedded ", _peek.is_embedded())
	if Global.cmd_arg("screenshot") != "":
		_peek.get_texture().get_image().save_png(Global.cmd_arg("screenshot").get_basename() + "_peek.png")


func _find_bases() -> void:
	for rel: String in docs:
		_find_base(rel)


func _originals_dir() -> String:
	return Global.work_dir().path_join(".dcotemod/originals")


func _run_originals() -> void:
	if _originals_running:
		return
	_originals_running = true
	var ok := Global.run(PackedStringArray(["originals", "--out", _originals_dir()]) + Global.work_args(), func(_code: int, _o: String) -> void:
		_originals_running = false
		for rel: String in docs:
			var diff: ScriptDiff = docs[rel]["diff"]
			var f := _originals_dir().path_join(rel)
			if not diff.has_base and Global.modified.get(rel, "") == "modified" and FileAccess.file_exists(f):
				diff.set_base(TextCodec.decode_1252(FileAccess.get_file_as_bytes(f)))
		_update_status()
		if Global.cmd_arg("diff-test") != "":
			_diff_test.call_deferred(), true)
	if not ok:
		_originals_running = false
		get_tree().create_timer(0.5).timeout.connect(_find_bases)   # dcotemod is busy: ask again shortly


## Moves the caret to the next (1) or previous (-1) change in the open script.
func goto_change(step: int) -> void:
	var ed := _editor()
	if ed == null:
		return
	var diff: ScriptDiff = docs[current]["diff"]
	if diff.hunks.is_empty():
		Global.log_message("%s has no changes from the game's script." % current.get_file())
		return
	var line := ed.get_caret_line()
	var pick := -1
	if step > 0:
		for i in diff.hunks.size():
			if diff.hunks[i][2] > line:
				pick = i
				break
		if pick < 0:
			pick = 0   # round to the first
	else:
		for i in range(diff.hunks.size() - 1, -1, -1):
			if diff.hunks[i][2] + maxi(diff.hunks[i][3], 1) - 1 < line:
				pick = i
				break
		if pick < 0:
			pick = diff.hunks.size() - 1
	var to := mini(diff.hunks[pick][2], ed.get_line_count() - 1)
	ed.deselect()
	ed.set_caret_line(to)
	ed.set_caret_column(0)
	ed.center_viewport_to_caret()
	_update_caret()


## A change's game lines in a small panel by its bar, with Put Back and the next and previous change.
func _show_change(i: int, rel: String) -> void:
	if not docs.has(rel):
		return
	var diff: ScriptDiff = docs[rel]["diff"]
	if i < 0 or i >= diff.hunks.size():
		return
	if _peek:
		_peek.queue_free()
	var ed: CodeEdit = docs[rel]["editor"]
	var h: Array = diff.hunks[i]
	var sc := Global.ui_scale()
	_peek = PopupPanel.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(6 * sc))
	_peek.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = ("Change %d of %d: " % [i + 1, diff.hunks.size()]) + (
		"%d line%s added" % [h[3], "" if h[3] == 1 else "s"] if h[1] == 0
		else "%d line%s removed" % [h[1], "" if h[1] == 1 else "s"] if h[3] == 0
		else "%d line%s changed (the game had %d)" % [h[3], "" if h[3] == 1 else "s", h[1]])
	head.add_child(title)
	for b: Array in [["Previous", -1], ["Next", 1]]:
		var nb := Button.new()
		nb.text = b[0]
		nb.flat = true
		nb.disabled = diff.hunks.size() < 2
		var to: int = (i + b[1] + diff.hunks.size()) % diff.hunks.size()
		nb.pressed.connect(func() -> void:
			ed.set_caret_line(mini(diff.hunks[to][2], ed.get_line_count() - 1))
			ed.center_viewport_to_caret()
			_show_change.call_deferred(to, rel))
		head.add_child(nb)
	var old := diff.old_lines(i)
	var view := TextEdit.new()
	view.editable = false
	view.text = "\n".join(old) if not old.is_empty() else "(the game has no lines here: these were added)"
	view.add_theme_font_override("font", ed.get_theme_font("font"))
	view.add_theme_font_size_override("font_size", ed.get_theme_font_size("font_size"))
	view.add_theme_color_override("font_readonly_color", Color(1, 0.82, 0.8) if not old.is_empty() else Color(1, 1, 1, 0.5))
	var ro := StyleBoxFlat.new()
	ro.bg_color = Color(ScriptDiff.REMOVED_COLOR, 0.12) if not old.is_empty() else Color(0, 0, 0, 0.2)
	ro.set_content_margin_all(6 * sc)
	view.add_theme_stylebox_override("read_only", ro)
	var line_h := ed.get_line_height()
	view.custom_minimum_size = Vector2(minf(ed.size.x * 0.8, 900 * sc), clampf((maxi(old.size(), 1) + 1) * line_h + 12 * sc, 40 * sc, 320 * sc))
	box.add_child(view)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var back := Button.new()
	back.text = "Remove the Added Lines" if old.is_empty() else "Put Back the Game's Lines"
	back.tooltip_text = "Undo this change only (Ctrl+Z brings it back)"
	back.pressed.connect(func() -> void:
		diff.revert(i)
		_peek.hide())
	row.add_child(back)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: _peek.hide())
	row.add_child(close)
	add_child(_peek)
	# under the change's last line, beside the code
	var last := mini(h[2] + maxi(h[3], 1) - 1, ed.get_line_count() - 1)
	var at := ed.get_rect_at_line_column(last, 0)
	var origin := ed.get_screen_transform() * Vector2(ed.get_total_gutter_width(), at.end.y + 2)
	_peek.popup(Rect2i(Vector2i(origin), Vector2i.ZERO))


# ---- saving and closing -------------------------------------------------------------------------

func save_script(rel: String) -> bool:
	if not docs.has(rel) or not docs[rel]["dirty"]:
		return true
	var d: Dictionary = docs[rel]
	var text: String = d["editor"].text
	if d["crlf"]:
		text = text.replace("\n", "\r\n")
	var err := TextCodec.write_file(Global.work_dir().path_join(rel), text)
	if err != OK:
		Global.log_error("Could not save %s (%s)" % [rel, error_string(err)])
		return false
	d["dirty"] = false
	Global.log_message("Saved " + rel)
	_fill_list()
	_update_status()
	Global.refresh_script_status()
	return true


## Saves every open script; false if any could not be saved.
## Sets the point of the MakePoint on a script line (centimetres), for a marker moved in the Levels viewer. An open
## script is changed in its editor (and saved, unless it had unsaved changes of yours); a closed one on disk.
## Returns an error, or "".
func set_point(rel: String, line: int, pos: Vector3) -> String:
	rel = rel.replace("\\", "/")
	if not docs.has(rel):
		return preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd").set_point(Global.work_dir().path_join(rel), line, pos)
	var ed: CodeEdit = docs[rel]["editor"]
	if line < 1 or line > ed.get_line_count():
		return "%s has no line %d" % [rel.get_file(), line]
	var text := ed.get_line(line - 1)
	var Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
	var m: RegExMatch = Markers._rx_make.search(text)
	if m == null:
		return "line %d of %s has no MakePoint any more" % [line, rel.get_file()]
	var was_dirty: bool = docs[rel]["dirty"]
	ed.set_line(line - 1, text.substr(0, m.get_start()) + Markers.made_point(m, pos) + text.substr(m.get_end()))
	if not was_dirty:
		save_script.call_deferred(rel)   # after text_changed, which TextEdit sends deferred, marks it changed
	return ""


## Puts a line into a script before line index at (0: the top), in the open editor when the script is open (saved
## unless it had unsaved changes), else in the file. Returns "" or what went wrong.
func insert_line(rel: String, at: int, text: String) -> String:
	rel = rel.replace("\\", "/")
	if not docs.has(rel):
		return preload("res://src/UI/MainScreens/LevelViewer/LevelAdd.gd").insert_line_in_file(Global.work_dir().path_join(rel), at, text)
	var ed: CodeEdit = docs[rel]["editor"]
	var was_dirty: bool = docs[rel]["dirty"]
	ed.insert_line_at(clampi(at, 0, ed.get_line_count() - 1), text)
	if not was_dirty:
		save_script.call_deferred(rel)   # after text_changed, which TextEdit sends deferred, marks it changed
	return ""


## Takes one line out of a script (old: what it must still be), in the open editor when the script is open (saved
## unless it had unsaved changes), else in the file. Returns "" or what went wrong.
func remove_line(rel: String, line: int, old: String) -> String:
	rel = rel.replace("\\", "/")
	if not docs.has(rel):
		return preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd").remove_line_in_file(Global.work_dir().path_join(rel), line, old)
	var ed: CodeEdit = docs[rel]["editor"]
	if line < 1 or line > ed.get_line_count() or ed.get_line(line - 1) != old:
		return "line %d of %s has changed" % [line, rel.get_file()]
	var was_dirty: bool = docs[rel]["dirty"]
	ed.remove_line_at(line - 1)
	if not was_dirty:
		save_script.call_deferred(rel)   # after text_changed, which TextEdit sends deferred, marks it changed
	return ""


## Writes a whole script (a script the Studio made, written again): in the open editor when it is open there (and
## saved), else the file. Not when the open one has unsaved changes. Returns "" or what went wrong.
func set_script_text(rel: String, text: String) -> String:
	rel = rel.replace("\\", "/")
	if not docs.has(rel):
		return "" if TextCodec.write_file(Global.work_dir().path_join(rel), text) == OK else "could not write " + rel.get_file()
	if docs[rel]["dirty"]:
		return "%s is open on the Scripts screen with changes not saved: save or close it first" % rel.get_file()
	var ed: CodeEdit = docs[rel]["editor"]
	ed.text = text.replace("\r\n", "\n")
	docs[rel]["dirty"] = true
	save_script.call_deferred(rel)
	return ""


## The text of a script open in the editor, or "" when it isn't open.
func open_text(rel: String) -> String:
	rel = rel.replace("\\", "/")
	return (docs[rel]["editor"] as CodeEdit).text if docs.has(rel) else ""


## Changes one line of a script (old: what it must still be), in the open editor when the script is open (saved
## unless it had unsaved changes), else in the file. Returns "" or what went wrong.
func replace_line(rel: String, line: int, old: String, new: String) -> String:
	rel = rel.replace("\\", "/")
	if not docs.has(rel):
		return preload("res://src/UI/MainScreens/LevelViewer/ScriptRefs.gd").replace_line_in_file(Global.work_dir().path_join(rel), line, old, new)
	var ed: CodeEdit = docs[rel]["editor"]
	if line < 1 or line > ed.get_line_count() or ed.get_line(line - 1) != old:
		return "line %d of %s has changed" % [line, rel.get_file()]
	var was_dirty: bool = docs[rel]["dirty"]
	ed.set_line(line - 1, new)
	if not was_dirty:
		save_script.call_deferred(rel)   # after text_changed, which TextEdit sends deferred, marks it changed
	return ""


func save_all() -> bool:
	var ok := true
	for rel in order:
		ok = save_script(rel) and ok
	return ok


func has_unsaved() -> bool:
	for rel in order:
		if docs[rel]["dirty"]:
			return true
	return false


## Closes every open script without asking (unsaved changes are lost): when leaving a project.
func close_all() -> void:
	for rel in order.duplicate():
		close_script(rel, true)


func close_script(rel: String, force := false) -> void:
	if not docs.has(rel):
		return
	if docs[rel]["dirty"] and not force:
		Global.confirm.call("Close and discard the unsaved changes to %s?" % rel.get_file(), "Discard", close_script.bind(rel, true))
		return
	docs[rel]["editor"].queue_free()
	docs.erase(rel)
	var i := order.find(rel)
	order.remove_at(i)
	current = ""
	if not order.is_empty():
		_show(order[mini(i, order.size() - 1)])
	else:
		editors.current_tab = 0
		_fill_list()
		_update_status()


func _reload(rel: String) -> void:
	if not docs.has(rel):
		return
	var line: int = docs[rel]["editor"].get_caret_line() + 1
	docs[rel]["editor"].queue_free()
	docs.erase(rel)
	order.remove_at(order.find(rel))
	open_script(rel, line)


func _on_file_menu(id: int) -> void:
	match id:
		FileMenu.SAVE:
			save_script(current)
		FileMenu.SAVE_ALL:
			save_all()
		FileMenu.RELOAD:
			if docs.has(current):
				if docs[current]["dirty"]:
					Global.confirm.call("Reload %s from disk and lose the unsaved changes?" % current.get_file(), "Reload", _reload.bind(current))
				else:
					_reload(current)
		FileMenu.CLOSE:
			close_script(current)
		FileMenu.CLOSE_ALL:
			for rel in order.duplicate():
				close_script(rel)
		FileMenu.SHOW_IN_FILESYSTEM:
			if current != "":
				get_tree().call_group("filesystem_dock", "reveal", "script", current)
		FileMenu.COPY_PATH:
			if current != "":
				DisplayServer.clipboard_set(Global.native_path(Global.work_dir().path_join(current)))


## Puts safety snippet i around the selected lines of the open script.
func insert_snippet(i: int) -> void:
	var ed := _editor()
	if ed == null:
		return
	var list: Array = ScriptSnippets.SNIPPETS
	var k := i
	if i >= ScriptSnippets.EVENT_IDS:
		list = ScriptSnippets.EVENTS
		k = i - ScriptSnippets.EVENT_IDS
	elif i >= ScriptSnippets.CAMERA_IDS:
		list = ScriptSnippets.CAMERA
		k = i - ScriptSnippets.CAMERA_IDS
	ScriptSnippets.insert_from(ed, list, k)
	ed.grab_focus()
	Global.log_message("Inserted \"%s\": type over the selected words (Esc leaves one caret)." % list[k][0], Global.LogKind.SCRIPT)


func _on_edit_menu(id: int) -> void:
	var ed := _editor()
	if ed == null:
		return
	match id:
		EditMenu.UNDO:
			ed.undo()
		EditMenu.REDO:
			ed.redo()
		EditMenu.CUT:
			ed.cut()
		EditMenu.COPY:
			ed.copy()
		EditMenu.PASTE:
			ed.paste()
		EditMenu.SELECT_ALL:
			ed.select_all()
		EditMenu.DUPLICATE:
			ed.duplicate_lines()
		EditMenu.TOGGLE_COMMENT:
			_toggle_comment(ed)
		EditMenu.COMPLETE:
			ed.request_code_completion(true)
	ed.grab_focus()


func _toggle_comment(ed: CodeEdit) -> void:
	var from := ed.get_caret_line()
	var to := from
	if ed.has_selection():
		from = ed.get_selection_from_line()
		to = ed.get_selection_to_line()
	var all_commented := true
	for l in range(from, to + 1):
		if ed.get_line(l).strip_edges() != "" and not ed.get_line(l).strip_edges().begins_with("//"):
			all_commented = false
	ed.begin_complex_operation()
	for l in range(from, to + 1):
		var t := ed.get_line(l)
		if all_commented:
			var i := t.find("//")
			if i >= 0:
				ed.set_line(l, t.substr(0, i) + t.substr(i + 2))
		elif t.strip_edges() != "":
			ed.set_line(l, "//" + t)
	ed.end_complex_operation()


# ---- find and replace in the open script --------------------------------------------------------

func _on_search_menu(id: int) -> void:
	match id:
		SearchMenu.FIND:
			_show_find(false)
		SearchMenu.REPLACE:
			_show_find(true)
		SearchMenu.FIND_NEXT:
			_find(true)
		SearchMenu.FIND_PREVIOUS:
			_find(false)
		SearchMenu.FIND_IN_FILES:
			var ed := _editor()
			if ed and ed.has_selection() and ed.get_selection_from_line() == ed.get_selection_to_line():
				%FilesFind.text = ed.get_selected_text()
			%FindInFilesDialog.popup_centered()
			%FilesFind.grab_focus()
			%FilesFind.select_all()
		SearchMenu.SEARCH_FUNCTIONS:
			_show_function_dialog()


func _show_find(with_replace: bool) -> void:
	var ed := _editor()
	if ed == null:
		return
	if ed.has_selection() and ed.get_selection_from_line() == ed.get_selection_to_line():
		find_edit.text = ed.get_selected_text()
	find_bar.visible = true
	replace_row.visible = with_replace
	find_edit.grab_focus()
	find_edit.select_all()
	_count_matches()


func _hide_find() -> void:
	find_bar.visible = false
	_found_text = ""
	var ed := _editor()
	if ed:
		ed.set_search_text("")
		ed.queue_redraw()
		ed.grab_focus()


func _flags() -> int:
	var f := 0
	if match_case.button_pressed:
		f |= TextEdit.SEARCH_MATCH_CASE
	if whole_words.button_pressed:
		f |= TextEdit.SEARCH_WHOLE_WORDS
	return f


## Selects the next (or previous) match; from_selection_start keeps the current match while typing.
func _find(forward: bool, from_selection_start := false) -> void:
	var ed := _editor()
	var needle := find_edit.text
	if ed == null:
		return
	ed.set_search_text(needle)
	ed.set_search_flags(_flags())
	ed.queue_redraw()
	_count_matches()
	if needle == "":
		return
	var line := ed.get_caret_line()
	var col := ed.get_caret_column()
	if ed.has_selection():
		if from_selection_start or not forward:
			line = ed.get_selection_from_line()
			col = ed.get_selection_from_column()
	var flags := _flags() | (0 if forward else TextEdit.SEARCH_BACKWARDS)
	if not forward:
		col = maxi(col - 1, 0)
	var r := ed.search(needle, flags, line, col)
	if r.x < 0:
		return
	ed.select(r.y, r.x, r.y, r.x + needle.length())
	ed.set_caret_line(r.y, false)
	ed.set_caret_column(r.x + needle.length())
	ed.center_viewport_to_caret()


func _count_matches() -> void:
	var ed := _editor()
	var needle := find_edit.text
	if ed == null or needle == "":
		matches_label.text = ""
		return
	var n := 0
	var line := 0
	var col := 0
	var flags := _flags()
	var seen := {}
	while n < 10000:
		var r := ed.search(needle, flags, line, col)
		if r.x < 0 or seen.has(r):
			break
		seen[r] = true
		n += 1
		line = r.y
		col = r.x + needle.length()
	matches_label.text = "No match" if n == 0 else "%d match%s" % [n, "" if n == 1 else "es"]


func _replace_one() -> void:
	var ed := _editor()
	if ed == null or find_edit.text == "":
		return
	var sel := ed.get_selected_text()
	var same := sel == find_edit.text if match_case.button_pressed else sel.to_lower() == find_edit.text.to_lower()
	if ed.has_selection() and same:
		ed.insert_text_at_caret(replace_edit.text)
	_find(true)


func _replace_all() -> void:
	var ed := _editor()
	if ed == null or find_edit.text == "":
		return
	var needle := find_edit.text
	var n := 0
	ed.begin_complex_operation()
	var line := 0
	var col := 0
	while n < 100000:
		var r := ed.search(needle, _flags(), line, col)
		if r.x < 0 or r.y < line or (r.y == line and r.x < col):
			break
		ed.select(r.y, r.x, r.y, r.x + needle.length())
		ed.insert_text_at_caret(replace_edit.text)
		line = r.y
		col = r.x + replace_edit.text.length()
		n += 1
	ed.end_complex_operation()
	Global.log_message("Replaced %d occurrence(s) in %s." % [n, current.get_file()])
	_count_matches()


func _show_goto() -> void:
	var ed := _editor()
	if ed == null:
		return
	%LineNumber.max_value = ed.get_line_count()
	%LineNumber.value = ed.get_caret_line() + 1
	%GotoLineDialog.popup_centered()
	%LineNumber.get_line_edit().grab_focus()


func _goto_line(line: int) -> void:
	var ed := _editor()
	if ed:
		ed.set_caret_line(line - 1)
		ed.set_caret_column(0)
		ed.center_viewport_to_caret()
		ed.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and find_bar.visible and event.is_action_pressed("ui_cancel"):
		_hide_find()
		get_viewport().set_input_as_handled()


# ---- find in files ------------------------------------------------------------------------------

## Searches every extracted script on a background thread; the results go to the Search Results panel.
func find_in_files(text: String, case_sensitive := false) -> void:
	if text == "":
		return
	if not Global.is_extracted():
		Global.log_error("The game's scripts are still being copied into the project: search when that is done.")
		return
	_stop_search()
	var files: PackedStringArray = get_tree().get_first_node_in_group("filesystem_dock").scripts
	Global.log_message("Searching %d scripts for \"%s\"..." % [files.size(), text])
	_search_cancel = false
	_search_thread = Thread.new()
	_search_thread.start(_search_worker.bind(text, case_sensitive, files.duplicate(), Global.work_dir()))


func _search_worker(needle: String, case_sensitive: bool, files: PackedStringArray, work: String) -> void:
	var found := []
	var lower := needle.to_lower()
	for rel in files:
		if _search_cancel or found.size() >= MAX_RESULTS:
			break
		# Reading bytes as ASCII avoids UTF-8 errors on Windows-1252 text; only the shown line is decoded.
		var bytes := FileAccess.get_file_as_bytes(work.path_join(rel))
		var text := bytes.get_string_from_ascii()
		if not (text.contains(needle) if case_sensitive else text.to_lower().contains(lower)):
			continue
		var n := 0
		for l in text.split("\n"):
			n += 1
			if l.contains(needle) if case_sensitive else l.to_lower().contains(lower):
				found.append([rel, n, l.strip_edges()])
	_search_done.call_deferred(needle, found)


func _search_done(needle: String, found: Array) -> void:
	_stop_search()
	_found_text = needle
	var title := "\"%s\"" % needle
	if found.size() >= MAX_RESULTS:
		title += " (stopped at %d)" % MAX_RESULTS
	Global.search_results_ready.emit(title, found)


func _stop_search() -> void:
	if _search_thread:
		_search_cancel = true
		_search_thread.wait_to_finish()
		_search_thread = null


func _exit_tree() -> void:
	_stop_search()


# ---- function names -----------------------------------------------------------------------------

func _load_functions() -> void:
	functions.clear()
	var csv := Global.runner.exe_path.get_base_dir().path_join("functiontable.csv")
	if not FileAccess.file_exists(csv):
		return
	var seen := {}
	for l in FileAccess.get_file_as_string(csv).split("\n"):
		var name := l.get_slice(",", 0).strip_edges()
		if name != "" and name.is_valid_ascii_identifier() and not seen.has(name):
			seen[name] = true
			functions.append(name)
	functions.sort()
	_funcs = seen


func _on_completion(ed: CodeEdit) -> void:
	var line := ed.get_line(ed.get_caret_line())
	var col := ed.get_caret_column()
	var start := col
	while start > 0 and (line[start - 1] == "_" or line[start - 1].is_valid_ascii_identifier() or line[start - 1].is_valid_int()):
		start -= 1
	var word := line.substr(start, col - start).to_lower()
	for f in functions:
		if word == "" or f.to_lower().begins_with(word):
			ed.add_code_completion_option(CodeEdit.KIND_FUNCTION, f, f + "(")
	ed.update_code_completion_options(true)


func _show_function_dialog() -> void:
	if functions.is_empty():
		Global.log_error("functiontable.csv was not found next to dcotemod.exe.")
	_fill_functions()
	%FunctionDialog.popup_centered()
	%FunctionFilter.grab_focus()


func _fill_functions() -> void:
	var list: ItemList = %FunctionList
	list.clear()
	var needle: String = %FunctionFilter.text.strip_edges()
	for f in functions:
		if needle == "" or f.containsn(needle):
			list.add_item(f)
	if list.item_count > 0:
		list.select(0)


func _find_function_uses() -> void:
	var list: ItemList = %FunctionList
	var sel := list.get_selected_items()
	if sel.is_empty():
		return
	find_in_files(list.get_item_text(sel[0]) + "(", true)
