## The problems ScriptLint finds in one editor, shown as code editors show them: a wavy underline (red for errors,
## amber for warnings), a dot beside the line numbers, the message when the mouse is over the code.
extends RefCounted

const ScriptLint := preload("res://src/UI/MainScreens/ScriptEditor/ScriptLint.gd")

const ERROR_COLOR := Color("f85149")
const WARNING_COLOR := Color("d29922")

var editor: CodeEdit
var problems: Array = []      # ScriptLint's, sorted by line
var _by_line := {}            # line -> [problems]
var _gutter := -1


func _init(ed: CodeEdit) -> void:
	editor = ed
	# left of the line numbers, where editors put breakpoints and problems
	var at := 0
	for g in ed.get_gutter_count():
		if ed.get_gutter_name(g) == "line_numbers":
			at = g
	ed.add_gutter(at)
	_gutter = at
	ed.set_gutter_name(at, "problems")
	ed.set_gutter_type(at, TextEdit.GUTTER_TYPE_CUSTOM)
	ed.set_gutter_width(at, int(12 * Global.ui_scale()))
	ed.set_gutter_custom_draw(at, _draw_gutter)
	ed.draw.connect(_draw_squiggles)
	ed.set_tooltip_request_func(_tooltip)


func update(funcs: Dictionary, sigs: Dictionary) -> void:
	problems = ScriptLint.check(editor.text, funcs, sigs) if Global.get_setting("script_check", "true") != "false" else []
	_by_line.clear()
	for p: Dictionary in problems:
		if not _by_line.has(p["line"]):
			_by_line[p["line"]] = []
		_by_line[p["line"]].append(p)
	editor.queue_redraw()


func errors() -> int:
	return problems.filter(func(p: Dictionary) -> bool: return p["error"]).size()


func warnings() -> int:
	return problems.size() - errors()


func at_line(line: int) -> Array:
	return _by_line.get(line, [])


func _draw_gutter(line: int, _g: int, r: Rect2) -> void:
	var ps: Array = _by_line.get(line, [])
	if ps.is_empty():
		return
	var err := ps.any(func(p: Dictionary) -> bool: return p["error"])
	var c := r.get_center()
	editor.draw_circle(c, minf(r.size.x, r.size.y) * 0.28, ERROR_COLOR if err else WARNING_COLOR)


## A wave under each problem's columns, on the lines in view.
func _draw_squiggles() -> void:
	if problems.is_empty():
		return
	var first := editor.get_first_visible_line()
	var last := editor.get_last_full_visible_line() + 2
	for line: int in _by_line:
		if line < first or line > last or line >= editor.get_line_count():
			continue
		var text := editor.get_line(line)
		for p: Dictionary in _by_line[line]:
			var a: int = clampi(p["from"], 0, maxi(text.length() - 1, 0))
			var b: int = clampi(p["to"] - 1, a, maxi(text.length() - 1, 0))
			var ra := editor.get_rect_at_line_column(line, a)
			var rb := editor.get_rect_at_line_column(line, b + 1 if b + 1 <= text.length() else b)
			if ra.position.x < 0 or rb.position.x < 0:
				continue
			var x0 := float(ra.position.x)
			var x1 := maxf(float(rb.position.x) if b + 1 <= text.length() else float(rb.end.x), x0 + 6)
			var y := float(ra.end.y) - 2
			var pts := PackedVector2Array()
			var step := 3.0 * Global.ui_scale()
			var k := 0
			var x := x0
			while x <= x1:
				pts.append(Vector2(x, y + (step * 0.5 if k % 2 == 0 else -step * 0.5) * 0.6))
				x += step
				k += 1
			if pts.size() >= 2:
				editor.draw_polyline(pts, ERROR_COLOR if p["error"] else WARNING_COLOR, 1.2 * Global.ui_scale(), true)


## The problems under the mouse, for the editor's tooltip (asked when the mouse rests on a word).
func _tooltip(word: String) -> String:
	var at := editor.get_line_column_at_pos(Vector2i(editor.get_local_mouse_position()), false)
	if at.y < 0:
		return word
	var lines := PackedStringArray()
	for p: Dictionary in _by_line.get(at.y, []):
		if at.x >= p["from"] - 1 and at.x <= p["to"]:
			lines.append(("Error: " if p["error"] else "Warning: ") + p["text"])
	return "\n".join(lines) if not lines.is_empty() else ""
