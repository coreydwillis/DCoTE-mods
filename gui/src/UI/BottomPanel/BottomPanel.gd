## The bottom panel, like the Godot editor's: tabs along the bottom edge (Output, Search Results),
## clicking the open tab again folds the panel away (Ctrl+J toggles it), the version is shown on the right.
extends Control

signal collapsed_changed(collapsed: bool)

var colors := {
	Global.LogKind.NORMAL: Color("cdcfd2"),
	Global.LogKind.COMMAND: Color("569eff"),
	Global.LogKind.ERROR: Color("ff786b"),
	Global.LogKind.SUCCESS: Color("8eef97"),
	Global.LogKind.SCRIPT: Color("8ab4ff"),
}
const MAX_MESSAGES := 5000

var collapsed := false
var _messages: Array = []  # [text, kind]
var _last_tab := 0

@onready var tabs: TabContainer = %Tabs
@onready var log_view: RichTextLabel = %Log
@onready var filter_edit: LineEdit = %Filter
@onready var results: Tree = %Results
@onready var results_title: Label = %ResultsTitle
@onready var busy_label: Label = %Busy
@onready var progress_bar: ProgressBar = %Progress

## The bar appears only for tasks that take longer than this, so quick checks don't flash it.
const PROGRESS_DELAY := 0.3
var _busy_since := 0


func _ready() -> void:
	%Version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	# the game's music, left of the version (Editor Settings > General > Music Player)
	var music := preload("res://src/UI/BottomPanel/MusicPlayer.gd").new()
	music.name = "MusicPlayer"
	%Version.get_parent().add_child(music)
	%Version.get_parent().move_child(music, %Version.get_index())
	%Clear.pressed.connect(_clear)
	%Copy.pressed.connect(_copy)
	%ClearResults.pressed.connect(_clear_results)
	filter_edit.text_changed.connect(func(_t: String) -> void: _rerender())
	results.item_activated.connect(_on_result)
	results.item_selected.connect(_on_result)
	tabs.tab_changed.connect(_on_tab_changed)
	tabs.tab_clicked.connect(_on_tab_clicked)
	Global.message_logged.connect(_on_message)
	Global.search_results_ready.connect(show_results)
	Global.busy_changed.connect(_on_busy)
	Global.progress_changed.connect(_on_progress)
	# an open panel always shows a tab: the TabContainer (deselect_enabled) can come up with none, which left an
	# empty panel and hid the messages
	_ensure_tab.call_deferred()
	get_tree().create_timer(1.0).timeout.connect(_ensure_tab)
	if Global.cmd_arg("screenshot") != "":   # test runs: the panel's state, to check it shows its tab
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			print("test bottom panel: tab %d collapsed %s messages %d size %s visible %s" % [tabs.current_tab, collapsed, _messages.size(), size, tabs.get_current_tab_control().visible if tabs.get_current_tab_control() else "-"]))


# ---- progress -----------------------------------------------------------------------------------

func _on_busy(busy: bool) -> void:
	if not busy:
		progress_bar.visible = false
		busy_label.text = ""
		return
	# a task whose progress is not known yet: a moving bar
	progress_bar.indeterminate = true
	busy_label.text = "Working..."
	var since := Time.get_ticks_msec()
	_busy_since = since
	await get_tree().create_timer(PROGRESS_DELAY).timeout
	if Global.is_busy() and _busy_since == since:
		progress_bar.visible = true


func _on_progress(done: int, total: int, label: String) -> void:
	if total > 0:
		progress_bar.indeterminate = false
		progress_bar.max_value = total
		progress_bar.value = done
		busy_label.text = "%s  %d%%" % [label, int(done * 100.0 / total)]
	else:
		progress_bar.indeterminate = true
		busy_label.text = label + "..."


func _ensure_tab() -> void:
	if not collapsed and tabs.current_tab < 0:
		tabs.current_tab = clampi(_last_tab, 0, tabs.get_tab_count() - 1)


func toggle() -> void:
	set_collapsed(not collapsed)


func set_collapsed(value: bool) -> void:
	if value == collapsed:
		return
	collapsed = value
	if collapsed:
		if tabs.current_tab >= 0:
			_last_tab = tabs.current_tab
		tabs.current_tab = -1
	elif tabs.current_tab < 0:
		tabs.current_tab = _last_tab
	collapsed_changed.emit(collapsed)


func show_tab(tab_name: String) -> void:
	for i in tabs.get_tab_count():
		if tabs.get_tab_title(i) == tab_name:
			tabs.current_tab = i
	set_collapsed(false)


func _on_tab_changed(tab: int) -> void:
	if tab >= 0:
		_last_tab = tab
		if collapsed:
			collapsed = false
			collapsed_changed.emit(false)


func _on_tab_clicked(_tab: int) -> void:
	# deselect_enabled lets the open tab be clicked again to close the panel.
	if tabs.current_tab < 0 and not collapsed:
		collapsed = true
		collapsed_changed.emit(true)


# ---- Output -------------------------------------------------------------------------------------

func _on_message(text: String, kind: int) -> void:
	_messages.append([text, kind])
	if _messages.size() > MAX_MESSAGES:
		_messages = _messages.slice(_messages.size() - MAX_MESSAGES)
		_rerender()
		return
	if _matches(text):
		_add(text, kind)
	if kind == Global.LogKind.ERROR and (collapsed or tabs.current_tab < 0):
		show_tab("Output")


func _matches(text: String) -> bool:
	return filter_edit.text == "" or text.containsn(filter_edit.text)


func _add(text: String, kind: int) -> void:
	log_view.push_color(colors.get(kind, colors[Global.LogKind.NORMAL]))
	log_view.add_text(text + "\n")
	log_view.pop()


func _rerender() -> void:
	log_view.clear()
	for m in _messages:
		if _matches(m[0]):
			_add(m[0], m[1])


func _clear() -> void:
	_messages.clear()
	log_view.clear()


func _copy() -> void:
	var sel := log_view.get_selected_text()
	DisplayServer.clipboard_set(sel if sel != "" else log_view.get_parsed_text())


# ---- Search Results -----------------------------------------------------------------------------

## results: an Array of [rel, line, text]. Grouped by file like Godot's Find in Files.
func show_results(title: String, items: Array) -> void:
	results.clear()
	var root := results.create_item()
	var files := {}
	for r in items:
		var rel: String = r[0]
		if not files.has(rel):
			var f := results.create_item(root)
			f.set_text(0, rel.trim_prefix("src/"))
			f.set_selectable(0, false)
			f.set_custom_color(0, Color("e0e0e0"))
			files[rel] = f
		var it := results.create_item(files[rel])
		it.set_text(0, "%6d:   %s" % [r[1], r[2]])
		it.set_metadata(0, [rel, r[1]])
		it.set_tooltip_text(0, r[2])
	results_title.text = "%s: %d match(es) in %d file(s)" % [title, items.size(), files.size()]
	show_tab("Search Results")


func _clear_results() -> void:
	results.clear()
	results_title.text = ""


func _on_result() -> void:
	var it := results.get_selected()
	if it and it.get_metadata(0) != null:
		var m: Array = it.get_metadata(0)
		Global.open_script(m[0], m[1])
