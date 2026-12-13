## The Tuning Tables tab of the Difficulty screen: the curves in common.xbd that the game reads numbers through (fall
## damage, recoil, aiming, stamina, bleeding, gamma, camera shakes), from "dcotemod table". Pick one to see the game's
## curve and yours; change it by scaling and shifting its outputs or by giving points of your own. The change goes
## into the mods folder's copy of common.xbd at once, and Export Mod Pack carries it.
class_name TablesPanel
extends HSplitContainer

const GAME_COLOR := Color(1, 1, 1, 0.35)
const MINE_COLOR := Color("ffd07b")
const SettingsTable := preload("res://src/UI/MainScreens/SettingsScreen/SettingsTable.gd")

var _rows := []        # "table list --all --json"
var _current := {}     # "table get --json" of the selected table
var _loaded := false

var _filter: LineEdit
var _named: CheckBox
var _tree: Tree
var _title: Label
var _graph: Control
var _hover := -1.0     # input under the mouse, or -1
var _scale: SpinBox
var _add: SpinBox
var _points: LineEdit
var _apply: Button
var _reset: Button
var _info: Label
var _status: Label


func _ready() -> void:
	split_offset = 360
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 260
	add_child(left)
	var bar := HBoxContainer.new()
	left.add_child(bar)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filter Tuning Tables"
	_filter.clear_button_enabled = true
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.text_changed.connect(func(_t: String) -> void: _fill())
	bar.add_child(_filter)
	_named = CheckBox.new()
	_named.text = "Named Only"
	_named.button_pressed = true
	_named.tooltip_text = "Only the tables whose use is known. The others are listed by number"
	_named.toggled.connect(func(_on: bool) -> void: _fill())
	bar.add_child(_named)
	_tree = SettingsTable.new()
	_tree.columns = 3
	_tree.column_titles_visible = true
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.set_column_title(0, "Table")
	_tree.set_column_title(1, "Input")
	_tree.set_column_title(2, "Output")
	_tree.set_column_expand_ratio(0, 3)
	for i in 3:
		_tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.item_selected.connect(_on_selected)
	left.add_child(_tree)
	_status = Label.new()
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(_status)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_title = Label.new()
	_title.text = "Pick a table"
	right.add_child(_title)
	_graph = Control.new()
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph.custom_minimum_size = Vector2(240, 160)
	_graph.clip_contents = true
	_graph.draw.connect(_draw_graph)
	_graph.mouse_exited.connect(func() -> void:
		_hover = -1.0
		_graph.queue_redraw())
	_graph.gui_input.connect(_on_graph_input)
	right.add_child(_graph)
	var edit := HBoxContainer.new()
	right.add_child(edit)
	edit.add_child(_label("Scale"))
	_scale = _spin(-100, 100, 0.01, 1, "Multiply every output by this (1: as it is)")
	edit.add_child(_scale)
	edit.add_child(_label("Add"))
	_add = _spin(-100000, 100000, 0.001, 0, "Add this to every output, after scaling")
	edit.add_child(_add)
	edit.add_child(_label("Points"))
	_points = LineEdit.new()
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_points.placeholder_text = "the game's curve, or input:output,... e.g. 700:0,1000:0.3"
	_points.tooltip_text = "Your own curve: input:output pairs, joined by straight lines (flat beyond the first and last).\nEmpty: the game's curve. Click the graph to add a point there."
	edit.add_child(_points)
	_apply = Button.new()
	_apply.text = "Apply"
	_apply.tooltip_text = "Write the change into the mods folder's copy of common.xbd"
	_apply.pressed.connect(_on_apply)
	edit.add_child(_apply)
	_reset = Button.new()
	_reset.text = "Reset"
	_reset.tooltip_text = "Put the game's table back"
	_reset.pressed.connect(_on_reset)
	edit.add_child(_reset)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.modulate = Color(1, 1, 1, 0.7)
	_info.text = "Tuning tables are curves: the game looks a number up in one (a fall's speed, how long you have fired, your stamina) and gets another back (damage, kick, steadiness). Changes go into <game>\\mods at once; the game reads them with the Complete Launcher. Not yet checked in the game."
	right.add_child(_info)
	_set_editing(false)

	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load())
	Global.settings_changed.connect(func(key: String) -> void:
		if key == "game":
			_loaded = false
			if is_visible_in_tree():
				_load())
	Global.explore_changed.connect(func(_on: bool) -> void: _set_editing(not _current.is_empty()))
	Global.busy_changed.connect(func(_busy: bool) -> void: _set_editing(not _current.is_empty()))


func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


func _spin(lo: float, hi: float, step: float, v: float, tip: String) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = v
	s.tooltip_text = tip
	s.custom_minimum_size.x = 90
	return s


func _set_editing(on: bool) -> void:
	var can := on and not Global.explore and not Global.is_busy()
	for c: Control in [_scale, _add, _points, _apply, _reset]:
		c.visible = not Global.explore
	_scale.editable = can
	_add.editable = can
	_points.editable = can
	_apply.disabled = not can
	_reset.disabled = not can or not _current.get("changed", false)


func _load() -> void:
	if Global.game_dir() == "":
		_status.text = "Choose the game folder first."
		return
	_loaded = true
	_status.text = "Reading the tables..."
	if not await Global.run_when_free(PackedStringArray(["table", "list", "--all", "--json"]) + Global.game_args(), _on_list, true):
		_loaded = false


func _on_list(code: int, out: String) -> void:
	var start := out.find("[")
	var data = JSON.parse_string(out.substr(start)) if code == 0 and start >= 0 else null
	if not data is Array:
		_status.text = "Could not read the tables: see Output."
		Global.log_failure(out)
		_loaded = false
		return
	_rows = data
	_fill()


func _row_name(r: Dictionary) -> String:
	var names: Array = r.get("names", [])
	return " or ".join(names) if not names.is_empty() else "Table %d" % int(r["index"])


func _fill() -> void:
	var keep := int(_current.get("index", -1))
	_tree.clear()
	var root := _tree.create_item()
	var f := _filter.text.strip_edges().to_lower()
	var shown := 0
	var changed := 0
	for r: Dictionary in _rows:
		if r.get("changed", false):
			changed += 1
		if _named.button_pressed and (r.get("names", []) as Array).is_empty() and not r.get("changed", false):
			continue
		var n := _row_name(r)
		if f != "" and not (n.to_lower().contains(f) or str(int(r["index"])) == f):
			continue
		var it := root.create_child()
		it.set_text(0, "%d  %s" % [int(r["index"]), n])
		it.set_tooltip_text(0, "%s: %d values" % [n, int(r["count"])])
		it.set_text(1, "%s to %s" % [_num(r["low"]), _num(r["high"])])
		it.set_text(2, "%s to %s" % [_num(r["min"]), _num(r["max"])])
		it.set_metadata(0, r)
		Global.mark_changed(it, r.get("changed", false))
		if int(r["index"]) == keep:
			it.select(0)
		shown += 1
	_status.text = "%d of %d tables shown, %d changed." % [shown, _rows.size(), changed]


func _num(v) -> String:
	return String.num(float(v), 4)


func _on_selected() -> void:
	var it := _tree.get_selected()
	if it == null or not it.get_metadata(0) is Dictionary:
		return
	var r: Dictionary = it.get_metadata(0)
	if int(_current.get("index", -1)) == int(r["index"]) and _current.has("values"):
		return
	Global.run(PackedStringArray(["table", "get", str(int(r["index"])), "--json"]) + Global.game_args(), _on_get, true)


func _on_get(code: int, out: String) -> void:
	var start := out.find("{")
	var data = JSON.parse_string(out.substr(start)) if code == 0 and start >= 0 else null
	if not data is Dictionary:
		Global.log_failure(out)
		return
	_current = data
	_title.text = "%d  %s  (%d values, input %s to %s)%s" % [int(data["index"]), _row_name(data), int(data["count"]),
		_num(data["low"]), _num(data["high"]), "  changed" if data.get("changed", false) else ""]
	_scale.set_value_no_signal(float(data.get("scale", 1)))
	_add.set_value_no_signal(float(data.get("add", 0)))
	var pts := []
	if data.get("points") is Array:
		for p: Array in data["points"]:
			pts.append("%s:%s" % [_num(p[0]), String.num(float(p[1]), 6)])
	_points.text = ",".join(pts)
	_set_editing(true)
	_graph.queue_redraw()
	_inspect()


func _inspect() -> void:
	if _current.is_empty():
		return
	var game: Array = _current["game"]
	var vals: Array = _current["values"]
	var rows := [["Number", str(int(_current["index"])), "dcotemod table set %d ..." % int(_current["index"])],
		["Values", str(int(_current["count"]))],
		["Input", "%s to %s" % [_num(_current["low"]), _num(_current["high"])]],
		["Game output", "%s to %s" % [_num(game.min()), _num(game.max())]],
		["Output now", "%s to %s" % [_num(vals.min()), _num(vals.max())]],
		["Changed", "Yes" if _current.get("changed", false) else "No"]]
	var names: Array = _current.get("names", [])
	if names.size() > 1:
		rows.append(["Also named", ", ".join(names.slice(1))])
	var buttons := []
	if _current.get("changed", false) and not Global.explore:
		buttons.append(["Reset to the Game's Table", _on_reset, "Put the game's table back"])
	Global.inspect_info({"title": _row_name(_current), "sections": [{"name": "Tuning Table", "rows": rows, "buttons": buttons}]}, self)


## The game's curve (grey) and the one in use now (yellow), with the value under the mouse.
func _draw_graph() -> void:
	var sz := _graph.size
	_graph.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.25))
	if _current.is_empty():
		return
	var game: Array = _current["game"]
	var vals: Array = _current["values"]
	var lo := minf(game.min(), vals.min())
	var hi := maxf(game.max(), vals.max())
	if is_equal_approx(lo, hi):
		hi = lo + 1.0
	var pad := 0.06 * (hi - lo)
	lo -= pad
	hi += pad
	var m := 8.0
	var w := sz.x - 2 * m
	var h := sz.y - 2 * m
	var font := get_theme_default_font()
	var fs := get_theme_default_font_size()
	if lo < 0 and hi > 0:
		var zy := m + h * (1.0 - (0.0 - lo) / (hi - lo))
		_graph.draw_line(Vector2(m, zy), Vector2(m + w, zy), Color(1, 1, 1, 0.12))
	for pair in [[game, GAME_COLOR], [vals, MINE_COLOR]]:
		var arr: Array = pair[0]
		var line := PackedVector2Array()
		var n := arr.size()
		for i in n:
			var x := m + (w * i / float(maxi(n - 1, 1)))
			line.append(Vector2(x, m + h * (1.0 - (float(arr[i]) - lo) / (hi - lo))))
		if line.size() >= 2:
			_graph.draw_polyline(line, pair[1], 2.0 if pair[1] == MINE_COLOR else 1.5, true)
	_graph.draw_string(font, Vector2(m + 2, m + fs), _num(hi), HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(1, 1, 1, 0.5))
	_graph.draw_string(font, Vector2(m + 2, m + h - 2), _num(lo), HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(1, 1, 1, 0.5))
	if _hover >= 0:
		var low := float(_current["low"])
		var high := float(_current["high"])
		var t := (_hover - low) / (high - low)
		var x := m + w * t
		_graph.draw_line(Vector2(x, m), Vector2(x, m + h), Color(1, 1, 1, 0.3))
		var i := clampi(roundi(t * (vals.size() - 1)), 0, vals.size() - 1)
		var txt := "in %s: %s (game %s)" % [_num(_hover), String.num(float(vals[i]), 5), String.num(float(game[i]), 5)]
		_graph.draw_string(font, Vector2(minf(x + 6, sz.x - 220), m + h - fs), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(1, 1, 1, 0.85))


func _graph_input_at(px: float) -> float:
	var m := 8.0
	var t := clampf((px - m) / maxf(_graph.size.x - 2 * m, 1.0), 0.0, 1.0)
	return float(_current["low"]) + t * (float(_current["high"]) - float(_current["low"]))


func _graph_output_at(py: float) -> float:
	var game: Array = _current["game"]
	var vals: Array = _current["values"]
	var lo := minf(game.min(), vals.min())
	var hi := maxf(game.max(), vals.max())
	if is_equal_approx(lo, hi):
		hi = lo + 1.0
	var pad := 0.06 * (hi - lo)
	lo -= pad
	hi += pad
	var m := 8.0
	var t := clampf((py - m) / maxf(_graph.size.y - 2 * m, 1.0), 0.0, 1.0)
	return hi - t * (hi - lo)


## Moving shows the value there; a click adds a point of your own there (Apply writes it).
func _on_graph_input(e: InputEvent) -> void:
	if _current.is_empty():
		return
	if e is InputEventMouseMotion:
		_hover = _graph_input_at(e.position.x)
		_graph.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not Global.explore:
		var x := _graph_input_at(e.position.x)
		var y := _graph_output_at(e.position.y)
		var pts := _parse_points()
		if pts.is_empty():   # start from the game's curve's two ends, so one click bends it rather than flattens it
			var game: Array = _current["game"]
			pts = [[float(_current["low"]), float(game[0])], [float(_current["high"]), float(game[game.size() - 1])]]
		pts.append([x, y])
		pts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_points.text = ",".join(pts.map(func(p: Array) -> String: return "%s:%s" % [_num(p[0]), String.num(p[1], 6)]))
		Global.log_message("Added the point %s:%s. Apply to use it." % [_num(x), String.num(y, 4)])


func _parse_points() -> Array:
	var r := []
	for part in _points.text.split(",", false):
		var q := part.strip_edges().split(":")
		if q.size() == 2 and q[0].is_valid_float() and q[1].is_valid_float():
			r.append([q[0].to_float(), q[1].to_float()])
	return r


func _on_apply() -> void:
	if _current.is_empty():
		return
	var pts := _points.text.strip_edges()
	if pts != "" and _parse_points().size() != pts.split(",", false).size():
		Global.log_error("Points are input:output pairs separated by commas, such as 700:0,1000:0.3")
		return
	var args := PackedStringArray(["table", "set", str(int(_current["index"])),
		"--scale", String.num(_scale.value, 6), "--add", String.num(_add.value, 6),
		"--points", pts if pts != "" else "game"]) + Global.work_args() + Global.game_args()
	_run(args, "Changed %s." % _row_name(_current))


func _on_reset() -> void:
	if _current.is_empty() or not _current.get("changed", false):
		return
	_run(PackedStringArray(["table", "reset", str(int(_current["index"]))]) + Global.work_args() + Global.game_args(),
		"Put back the game's %s." % _row_name(_current))


func _run(args: PackedStringArray, done: String) -> void:
	if Global.is_busy():
		return
	var index := int(_current["index"])
	Global.run(args, func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
			return
		Global.log_message(done + " It is in the mods folder's copy of common.xbd; Export Mod Pack carries it.")
		_current = {"index": index}
		_after_change(index), true)


## The list and the table again, one run after the other (dcotemod runs one at a time).
func _after_change(index: int) -> void:
	while Global.is_busy():
		await Global.busy_changed
	_load()
	while Global.is_busy():
		await Global.busy_changed
	Global.run(PackedStringArray(["table", "get", str(index), "--json"]) + Global.game_args(), _on_get, true)
