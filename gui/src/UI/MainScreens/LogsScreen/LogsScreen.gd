## The Logs screen (Logic > Logs): the game's log from the DCoTE Launcher (GameLog), read live while the game runs,
## a kept copy of each earlier run, and when the game crashed, a report on top: where it crashed, the scripts
## that ran last (the ones this project changed are marked, and open in the Script editor), and the files it read
## from the mods folder last. Windows' own error reports for the game are a button away, for a crash the log
## missed (logging off, or the DCoTE Launcher not installed).
extends VBoxContainer

const GameLog := preload("res://src/UI/MainScreens/LogsScreen/GameLog.gd")

const CHANGED_COLOR := Color("ffd07b")
const KIND_COLORS := [Color(1, 1, 1, 0.55), Color("8fc7ff"), Color(1, 1, 1, 0.92), Color("ff8a80")]
const MAX_ROWS := 4000
const LIVE := 0

enum Show { ALL, SCRIPT, MODS, PATCH, CRASH }

var run_option: OptionButton
var show_option: OptionButton
var filter_edit: LineEdit
var logging_button: Button
var status_label: Label
var crash_panel: PanelContainer
var crash_text: RichTextLabel
var list: Tree

var _runs := []          # "" (this run, live) or a kept copy's path, by run_option index
var all_runs: CheckBox   # off: only the runs started from this project
var _run_project := ""   # the project folder of the run going now (started from the Studio)
var _lines := []         # [kind, text]
var _crash := {}
var _read_at := 0        # how far the live log has been read
var _live_mtime := 0
var _in_crash := false
var _restarted := false
var _poll: Timer
var _filter_timer: Timer
var _wer_thread: Thread
var _script_re := RegEx.create_from_string(GameLog.SCRIPT_RE)


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var bar := HFlowContainer.new()   # wraps onto a second row in a narrow window
	add_child(bar)
	run_option = OptionButton.new()
	run_option.tooltip_text = "This run's log, read live while the game runs, or a copy of an earlier run (the game writes its log again on every start; the Studio keeps the last %d)" % GameLog.KEEP
	run_option.item_selected.connect(func(_i: int) -> void: _load())
	bar.add_child(run_option)
	all_runs = CheckBox.new()
	all_runs.text = "All Runs"
	all_runs.tooltip_text = "Also list runs started from other projects or outside the Studio. Off: only the runs this project started with Run"
	all_runs.toggled.connect(func(_on: bool) -> void:
		_refresh_runs()
		_load())
	bar.add_child(all_runs)
	show_option = OptionButton.new()
	show_option.tooltip_text = "Which lines to show"
	for t in ["Everything", "Script Trace", "Mod Files", "DCoTE Launcher", "Crash Report"]:
		show_option.add_item(t)
	show_option.item_selected.connect(func(_i: int) -> void: _fill())
	bar.add_child(show_option)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Search the log"
	filter_edit.clear_button_enabled = true
	filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_edit.custom_minimum_size.x = 140
	bar.add_child(filter_edit)
	_filter_timer = Timer.new()
	_filter_timer.one_shot = true
	_filter_timer.wait_time = 0.25
	_filter_timer.timeout.connect(_fill)
	add_child(_filter_timer)
	filter_edit.text_changed.connect(func(_t: String) -> void: _filter_timer.start())
	_button(bar, "Reload", preload("res://assets/graphics/icons/godot/Reload.svg"), "Read the log again", func() -> void:
		_refresh_runs()
		_load())
	_button(bar, "Copy", preload("res://assets/graphics/icons/godot/ActionCopy.svg"), "Copy the lines shown (and the crash report) to the clipboard, to paste in a bug report", _copy)
	_button(bar, "Show in Folder", preload("res://assets/graphics/icons/godot/Folder.svg"), "Show the log file", _show_file)
	var wer := _button(bar, "Windows Reports", preload("res://assets/graphics/icons/godot/StatusError.svg"), "Windows' own error reports for the game's crashes: where it crashed, even with logging off", _windows_reports)
	wer.visible = OS.has_feature("windows")   # read from Windows' event log
	logging_button = _button(bar, "Turn On Logging", preload("res://assets/graphics/icons/godot/StatusWarning.svg"), "Set [Debug] Log=1 in the DCoTE Launcher's CoCHD.ini, so the game writes its log (and a crash report) from its next start", func() -> void:
		if GameLog.set_logging(true):
			Global.log_message("The game's log is on (CoCHD.ini [Debug] Log=1): it is written from the game's next start.", Global.LogKind.SUCCESS)
		else:
			Global.log_error("Could not change " + GameLog.ini_path())
		_update_status())
	status_label = Label.new()
	status_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(status_label)

	crash_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.45, 0.1, 0.1, 0.25)
	sb.border_color = Color("ff8a80")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	crash_panel.add_theme_stylebox_override("panel", sb)
	crash_panel.visible = false
	crash_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crash_panel.size_flags_stretch_ratio = 0.7
	var split := VSplitContainer.new()   # the crash report over the lines, each as tall as dragged
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(crash_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = int(120 * Global.ui_scale())
	crash_panel.add_child(scroll)
	crash_text = RichTextLabel.new()
	crash_text.bbcode_enabled = true
	crash_text.fit_content = true
	crash_text.selection_enabled = true
	crash_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crash_text.meta_clicked.connect(_on_meta)
	scroll.add_child(crash_text)

	list = Tree.new()
	list.columns = 2
	list.hide_root = true
	list.select_mode = Tree.SELECT_ROW
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.set_column_expand(0, false)
	list.set_column_custom_minimum_width(0, int(70 * Global.ui_scale()))
	list.item_activated.connect(_on_activated)
	list.custom_minimum_size.y = int(120 * Global.ui_scale())
	split.add_child(list)

	_poll = Timer.new()
	_poll.wait_time = 1.0
	_poll.timeout.connect(_on_poll)
	add_child(_poll)
	_poll.start()
	Workflow.game_running_changed.connect(_on_game_running)
	Global.settings_changed.connect(func(k: String) -> void:
		if k in ["game", "work"]:
			GameLog.forget_scripts()
			_refresh_runs()
			_load())
	Global.project_changed.connect(GameLog.forget_scripts)
	Global.script_status_changed.connect(func() -> void:
		if visible:
			_fill()
			_show_crash())
	visibility_changed.connect(func() -> void:
		if visible:
			_refresh_runs()
			_load())
	_start.call_deferred()


func _button(bar: Container, text: String, icon: Texture2D, tip: String, on: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.tooltip_text = tip
	b.pressed.connect(on)
	bar.add_child(b)
	return b


## At start: keep a copy of the log of a run since the Studio last looked (the game started outside it).
func _start() -> void:
	if not Workflow.game_running:
		GameLog.keep_copy()
	_refresh_runs()
	if Global.cmd_arg("section") == "Logs" or visible:
		_load()
	# testing aids: --logs=on turns logging on; --logs=windows prints Windows' reports; --logs=copy prints the report
	match Global.cmd_arg("logs"):
		"on":
			print("LOGS set_logging ", GameLog.set_logging(true), " now ", GameLog.logging())
		"windows":
			_windows_reports()
		"copy":
			print("LOGS REPORT\n", _report(false))


func _refresh_runs() -> void:
	var was: String = _runs[run_option.selected] if run_option.selected >= 0 and run_option.selected < _runs.size() else ""
	run_option.clear()
	_runs = [""]
	var live := "This Run (Live)" if Workflow.game_running else "Latest Run"
	if not Workflow.game_running and Global.has_project:
		var owner_ := GameLog.live_owner()
		if owner_[0] and owner_[1] != Global.work_dir():
			live += "  (not this project's)" if owner_[1] != "" else "  (started outside the Studio)"
	run_option.add_item(live)
	var mine := Global.work_dir() if Global.has_project else ""
	for p: String in GameLog.saved():
		if mine != "" and not all_runs.button_pressed and GameLog.project_of(p) != mine:
			continue   # another project's run, or one started outside the Studio
		_runs.append(p)
		run_option.add_item(GameLog.label_of(p))
	var i := _runs.find(was)
	run_option.select(maxi(i, 0))


func _update_status() -> void:
	var state := GameLog.logging()
	logging_button.visible = state == "off"
	var path: String = _runs[run_option.selected] if run_option.selected > 0 else GameLog.log_path()
	var s := ""
	if Global.game_dir() == "":
		s = "Set the game's folder in Project Settings to read its log."
	elif state == "":
		s = "The DCoTE Launcher is not installed, so the game writes no log: Windows Reports can still show where it crashed."
	elif run_option.selected == LIVE and not FileAccess.file_exists(path):
		s = "No log yet." + ("" if state == "on" else " Logging is off: Turn On Logging, then start the game.")
	else:
		var crashes := "  ·  It crashed" if not _crash.is_empty() else ""
		s = "%s  ·  %d lines%s%s" % [ProjectSettings.globalize_path(path), _lines.size(), crashes,
			"  ·  Reading live while the game runs" if run_option.selected == LIVE and Workflow.game_running else ""]
		if state == "off" and run_option.selected == LIVE:
			s += "  ·  Logging is off now: the next run writes no log"
	status_label.text = s
	status_label.tooltip_text = s


## Reads the chosen run from the start.
func _load() -> void:
	_lines = []
	_crash = {}
	_read_at = 0
	_in_crash = false
	if run_option.selected > 0:
		var p: String = _runs[run_option.selected]
		var parsed := GameLog.parse(GameLog.decode(FileAccess.get_file_as_bytes(p)))
		_lines = parsed["lines"]
		_crash = parsed["crash"]
	else:
		_read_more()
		_crash = GameLog.crash_of(_lines)
	_fill()
	_show_crash()
	_update_status()


## Reads what the game added to its log since last time (all of it again when it started over).
func _read_more() -> bool:
	var path := GameLog.log_path()
	if Global.game_dir() == "" or not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var n := f.get_length()
	_live_mtime = FileAccess.get_modified_time(path)
	if n < _read_at:   # a new run: the log was written again
		_lines = []
		_read_at = 0
		_in_crash = false
		_restarted = true
	if n == _read_at:
		return false
	f.seek(_read_at)
	var bytes := f.get_buffer(n - _read_at)
	var cut := bytes.rfind(10)   # only whole lines: the rest is read next time
	if cut < 0:
		return false
	bytes = bytes.slice(0, cut + 1)
	_read_at += bytes.size()
	for l in GameLog.decode(bytes).split("\n"):
		if l == "":
			continue
		var k := GameLog.kind_of(l, _in_crash)
		if l.begins_with("CRASH:"):
			_in_crash = true
		elif k != GameLog.Kind.CRASH:
			_in_crash = false
		_lines.append([k, l])
	return true


func _on_poll() -> void:
	if not visible or run_option.selected != LIVE or Global.game_dir() == "":
		return
	var before := _lines.size()
	_restarted = false
	if _read_more():
		_crash = GameLog.crash_of(_lines)
		if _restarted or _filtered():
			_fill()
		else:
			_append(before)
		_show_crash()
		_update_status()


func _filtered() -> bool:
	return show_option.selected != Show.ALL or filter_edit.text.strip_edges() != ""


func _shown(e: Array) -> bool:
	var k: int = e[0]
	match show_option.selected:
		Show.SCRIPT:
			if k != GameLog.Kind.SCRIPT:
				return false
		Show.MODS:
			if k != GameLog.Kind.MODS:
				return false
		Show.PATCH:
			if k != GameLog.Kind.PATCH:
				return false
		Show.CRASH:
			if k != GameLog.Kind.CRASH:
				return false
	var needle := filter_edit.text.strip_edges()
	return needle == "" or String(e[1]).containsn(needle)


func _fill() -> void:
	list.clear()
	list.create_item()
	var rows := []
	for e: Array in _lines:
		if _shown(e):
			rows.append(e)
	if rows.size() > MAX_ROWS:
		var it := list.create_item()
		it.set_text(1, "(%d earlier lines not shown: search to find them)" % (rows.size() - MAX_ROWS))
		it.set_custom_color(1, KIND_COLORS[0])
		rows = rows.slice(rows.size() - MAX_ROWS)
	for e: Array in rows:
		_row(e)
	_scroll_end.call_deferred()


func _append(from: int) -> void:
	for i in range(from, _lines.size()):
		_row(_lines[i])
	_scroll_end.call_deferred()


func _row(e: Array) -> void:
	var it := list.create_item()
	var k: int = e[0]
	var t: String = e[1]
	it.set_text(0, GameLog.KIND_NAMES[k])
	it.set_custom_color(0, KIND_COLORS[k])
	it.set_text(1, t)
	it.set_custom_color(1, KIND_COLORS[k] if k != GameLog.Kind.PATCH else Color(1, 1, 1, 0.7))
	var m := _script_re.search(t)
	if m:
		var rel := GameLog.script_for(m.get_string(1))
		if rel != "":
			it.set_metadata(1, rel)
			var changed := Global.modified.has(rel)
			it.set_tooltip_text(1, "%s%s\nDouble-click to open it" % [rel, "  (changed in this project)" if changed else ""])
			if changed:
				it.set_custom_color(1, CHANGED_COLOR)


func _scroll_end() -> void:
	var last := list.get_root().get_child(list.get_root().get_child_count() - 1) if list.get_root() and list.get_root().get_child_count() > 0 else null
	if last:
		list.scroll_to_item(last)


func _on_activated() -> void:
	var it := list.get_selected()
	if it and it.get_metadata(1) is String:
		Global.open_script(it.get_metadata(1))


func _on_meta(meta: Variant) -> void:
	var s := String(meta)
	if s.begins_with("s:"):
		Global.open_script(s.substr(2))
	elif s.begins_with("m:"):
		Global.show_in_file_manager(Global.game_dir().path_join("mods").path_join(s.substr(2)))
	elif s == "trace":
		show_option.select(Show.CRASH)
		_fill()


static func _esc(t: String) -> String:
	return t.replace("[", "[lb]")


# ---- the crash report ---------------------------------------------------------------------------

func _show_crash() -> void:
	crash_panel.visible = not _crash.is_empty()
	if _crash.is_empty():
		return
	crash_text.text = _report(true)


## The crash report: bbcode with links when rich, plain text for the clipboard.
func _report(rich: bool) -> String:
	var c := _crash
	var b := PackedStringArray()
	var bold := func(t: String) -> String: return "[b]%s[/b]" % t if rich else t
	var esc := func(t: String) -> String: return _esc(t) if rich else t
	var what: String = c.get("what", "")
	b.append("%s: exception %s%s" % [bold.call("The game crashed"), c.get("code", "?"), (", " + what) if what != "" else ""])
	var w := GameLog.where(c)
	if w != "":
		b.append("Where: %s (%s+%s)." % [w, esc.call(String(c.get("module", ""))), c.get("offset", "")])
	if c.has("access"):
		var a := "It was %s." % esc.call(String(c["access"]))
		if GameLog.null_access(c):
			a += " That address is near zero: something the game looked up was not there (a character, object, point or file a script names, or one a mod removed)."
		b.append(a)
	var scripts: Array = c.get("scripts", [])
	var changed_any := false
	if not scripts.is_empty():
		b.append("")
		b.append(bold.call("Scripts that ran last") + " (the last one is the likeliest):")
		for n: String in scripts:
			var rel := GameLog.script_for(n)
			var line := "  %s.hfs" % n
			if rel == "":
				line += "  (not in this project)"
			else:
				var changed := Global.modified.has(rel)
				changed_any = changed_any or changed
				if rich:
					line = "  [url=s:%s]%s[/url]" % [rel, _esc(rel)]
					if changed:
						line = "  [color=#%s][url=s:%s]%s[/url]  changed in this project[/color]" % [CHANGED_COLOR.to_html(false), rel, _esc(rel)]
				else:
					line = "  %s%s" % [rel, "  (changed in this project)" if changed else ""]
			if n == c.get("last_script", ""):
				line += "  ← last"
			b.append(line)
	var mods: Array = c.get("mods", [])
	if not mods.is_empty():
		b.append("")
		b.append(bold.call("Files it read from the mods folder last") + " (the last one is the newest):")
		for f: String in mods.slice(maxi(0, mods.size() - 6)):
			b.append(("  [url=m:%s]%s[/url]" % [f, _esc(f)]) if rich else "  " + f)
	b.append("")
	var last: String = c.get("last_script", "")
	var last_rel := GameLog.script_for(last) if last != "" else ""
	if last_rel != "" and Global.modified.has(last_rel):
		b.append("Look first at %s: this project changed it, and it was the last script to start. Check the names it uses (characters, objects, points, sounds) and any line you added." % (last + ".hfs"))
	elif changed_any:
		b.append("This project changed some of the scripts that ran just before: look at those first.")
	elif scripts.is_empty() and mods.any(func(f: String) -> bool: return f.get_extension().to_lower() == "bat"):
		b.append("The log doesn't say which scripts ran, but the game loaded this project's scripts from the mods folder (%s) just before. Look first at what this project added or changed in that level: new characters and the lines that start them. Try the run again with Restore Originals on Home, then put the changes back one at a time." % ", ".join(mods.filter(func(f: String) -> bool: return f.get_extension().to_lower() == "bat")))
	elif not mods.is_empty():
		b.append("None of the scripts that ran last was changed in this project: the files it read from the mods folder may be the cause. Try the run again with Restore Originals on Home, then put the changes back one at a time.")
	else:
		b.append("Nothing changed in this project ran just before: it may be the game's own bug. Try the run again to see if it happens at the same place.")
	if rich:
		b.append("[url=trace]Show the last lines before the crash[/url]")
	return "\n".join(b)


# ---- the game starting and stopping -------------------------------------------------------------

func _on_game_running(running: bool) -> void:
	_refresh_runs()
	if running:
		_run_project = Global.work_dir() if Global.has_project else ""
		_read_at = 0
		if visible and run_option.selected == LIVE:
			_load()
		return
	# it stopped: read the rest, keep a copy, and say so if it crashed
	await get_tree().create_timer(1.5).timeout
	var copy := GameLog.keep_copy(_run_project)
	_refresh_runs()
	if run_option.selected == LIVE:
		_load()
	if copy == "" or not copy.ends_with("_crash.log"):
		return
	var c := GameLog.crash_of(GameLog.parse(GameLog.decode(FileAccess.get_file_as_bytes(copy)))["lines"])
	var last: String = c.get("last_script", "")
	Global.log_error("The game crashed (exception %s)%s. The Logs screen has what was running." % [c.get("code", "?"), (", last script " + last + ".hfs") if last != "" else ""])
	Global.confirm.call("The game crashed%s.\nOpen Logs to see what was running and what this project changed?" % ((" while " + last + ".hfs was running") if last != "" else ""), "Open Logs", func() -> void:
		Global.main_screen_requested.emit("Logs")
		run_option.select(LIVE)
		_load())


# ---- buttons ------------------------------------------------------------------------------------

func _copy() -> void:
	var out := PackedStringArray()
	if not _crash.is_empty():
		out.append(_report(false))
		out.append("")
	for e: Array in _lines:
		if _shown(e):
			out.append(e[1])
	DisplayServer.clipboard_set("\n".join(out))
	Global.log_message("Copied %d log lines." % (out.size()), Global.LogKind.SUCCESS)


func _show_file() -> void:
	var p: String = _runs[run_option.selected] if run_option.selected > 0 else GameLog.log_path()
	if run_option.selected <= 0 and not FileAccess.file_exists(p):
		p = GameLog.ini_path()
	Global.show_in_file_manager(ProjectSettings.globalize_path(p))


## Windows' error reports (Event Viewer > Application, "Application Error") for the game's program.
func _windows_reports() -> void:
	if _wer_thread and _wer_thread.is_alive():
		return
	if _wer_thread:
		_wer_thread.wait_to_finish()
	Global.log_message("Reading Windows' error reports for %s..." % Global.GAME_EXE.get_file())
	_wer_thread = Thread.new()
	_wer_thread.start(_read_windows_reports)


func _read_windows_reports() -> void:
	var ps := "$ErrorActionPreference='SilentlyContinue'; Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='Application Error'} -MaxEvents 400 | Where-Object { $_.Properties[0].Value -like 'CoCMainWin32*' } | Select-Object -First 10 | ForEach-Object { '{0}|{1}|{2}|{3}' -f $_.TimeCreated.ToString('yyyy-MM-dd HH:mm'), $_.Properties[3].Value, $_.Properties[6].Value, $_.Properties[7].Value }"
	var out := []
	OS.execute(Global.windows_program("WindowsPowerShell/v1.0/powershell.exe"), ["-NoProfile", "-NonInteractive", "-Command", ps], out, true)
	_show_windows_reports.call_deferred(String(out[0]) if not out.is_empty() else "")


func _show_windows_reports(text: String) -> void:
	if Global.cmd_arg("logs") == "windows":
		print("LOGS WINDOWS ", text.strip_edges().split("\n").size(), " lines: ", text.strip_edges().left(300))
	var rows := PackedStringArray()
	for l in text.split("\n"):
		var p := l.strip_edges().split("|")
		if p.size() < 4:
			continue
		var code := p[2].trim_prefix("0x").to_upper()
		var what: String = GameLog.CODES.get(code, "")
		var w := GameLog.where({"module": p[1]})
		rows.append("%s   exception %s%s, %s at +%s" % [p[0], code, (" (" + what.get_slice(":", 0) + ")") if what != "" else "", w, p[3].trim_prefix("0x").to_upper()])
	var d := AcceptDialog.new()
	d.title = "Windows Error Reports for the Game"
	d.dialog_text = ("Windows recorded these crashes of the game, newest first:\n\n%s\n\nThey say where it crashed, not which script was running: turn on the game's log for that." % "\n".join(rows)) if not rows.is_empty() else "Windows recorded no crash of the game (Event Viewer > Windows Logs > Application, Application Error)."
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered(Vector2i(int(640 * Global.ui_scale()), 0))


func _exit_tree() -> void:
	if _wer_thread:
		_wer_thread.wait_to_finish()
