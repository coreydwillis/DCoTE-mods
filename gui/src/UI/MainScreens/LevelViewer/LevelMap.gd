## The level seen from above, in a corner of the Levels viewer: each prop item's footprint, the picked one bright
## (a picked group shows all its items), moved ones amber with a line from where the game has them, and where the
## camera is and which way it looks. Click an item to pick it; double-click to go there. Wheel: zoom, drag: move.
extends Control

const CHANGED_COLOR := Color("ffd07b")

var editor   # PropEditor
var _rects := []              # [Rect2 on screen, id]
var _centre := Vector2.ZERO   # the level point in the middle of the map (game X, Y in metres)
var _scale := 0.0             # pixels per metre; 0 until fitted
var _fit_level := ""
var _drag_from := Vector2.ZERO
var _dragging := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "The level from above. Click an item to pick it, double-click to go there; wheel: zoom, drag: move"


func _items() -> Array:
	return editor.props.filter(func(p: Dictionary) -> bool: return not p["is_group"])


## Fits the bulk of the items (the middle 90% each way, so a few far-off helpers don't shrink the house).
func fit() -> void:
	var items := _items()
	if items.is_empty() or size.x < 10:
		return
	var xs: Array = items.map(func(p: Dictionary) -> float: return p["mid"].x)
	var ys: Array = items.map(func(p: Dictionary) -> float: return p["mid"].y)
	xs.sort()
	ys.sort()
	var a := int(xs.size() * 0.05)
	var b := int(xs.size() * 0.95) - 1
	var lo := Vector2(xs[a], ys[a])
	var hi := Vector2(xs[max(a, b)], ys[max(a, b)])
	var span := (hi - lo).max(Vector2(5, 5)) * 1.15
	_centre = (lo + hi) / 2
	_scale = minf(size.x / span.x, size.y / span.y)
	_fit_level = editor.level


func _to_screen(v: Vector2) -> Vector2:
	return size / 2 + Vector2(v.x - _centre.x, _centre.y - v.y) * _scale


func _to_level(p: Vector2) -> Vector2:
	var d := (p - size / 2) / _scale
	return Vector2(_centre.x + d.x, _centre.y - d.y)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()   # the camera marker follows the camera


func _draw() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.09, 0.88)
	bg.border_color = Color(1, 1, 1, 0.15)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	_rects.clear()
	var items := _items()
	var font := get_theme_default_font()
	if items.is_empty():
		draw_string(font, Vector2(10, 22), "Map: no props", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
		return
	if _scale == 0.0 or _fit_level != editor.level:
		fit()
	var sel: String = editor.selected
	var sel_group := sel if sel != "" and not sel.contains(".") else ""
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["size"].x * a["size"].y > b["size"].x * b["size"].y)
	var view := Rect2(Vector2.ZERO, size)
	for p: Dictionary in items:
		var id: String = p["id"]
		var mid: Vector3 = p["mid"]
		var half := Vector2(p["size"].x, p["size"].y) / 2
		var a := _to_screen(Vector2(mid.x, mid.y) - half)
		var b := _to_screen(Vector2(mid.x, mid.y) + half)
		var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()).grow(1.5)
		if not view.intersects(r):
			continue
		var moved: bool = editor.is_moved(id) or editor.is_moved(p["group"])
		var picked: bool = id == sel or p["group"] == sel_group
		var col := CHANGED_COLOR if moved else Color(0.55, 0.7, 0.95)
		draw_rect(r, Color(col, 0.35 if picked else 0.025))
		draw_rect(r, Color(col, 1.0 if picked else (0.7 if moved else 0.28)), false, 2.0 if picked else 1.0)
		if editor.is_moved(id):
			var m: Array = editor.move_of(id)
			var c := _to_screen(Vector2(mid.x, mid.y))
			var to := _to_screen(Vector2(mid.x + m[0], mid.y + m[1]))
			draw_line(c, to, CHANGED_COLOR, 1.5)
			draw_circle(to, 3.0, CHANGED_COLOR)
		_rects.append([r, id])
	# the camera: a dot and the way it looks
	var cam: Camera3D = editor.camera
	var cp: Vector3 = editor.to_game(cam.global_position)
	var fw: Vector3 = editor.to_game(-cam.global_transform.basis.z)
	var at := _to_screen(Vector2(cp.x, cp.y))
	var look := Vector2(fw.x, -fw.y)
	if look.length() > 0.01:
		look = look.normalized()
		var side := look.orthogonal() * 9.0
		draw_colored_polygon(PackedVector2Array([at, at + look * 26 + side, at + look * 26 - side]), Color(1, 1, 1, 0.18))
	draw_circle(at, 4.5, Color.WHITE)
	# a scale bar
	var metres := 1.0
	for m in [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0]:
		if m * _scale <= 80:
			metres = m
	var y := size.y - 9
	draw_line(Vector2(9, y), Vector2(9 + metres * _scale, y), Color(1, 1, 1, 0.6), 2.0)
	draw_string(font, Vector2(14 + metres * _scale, y + 4), "%d m" % metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.55))


func _item_at(p: Vector2) -> String:
	var best := ""
	var area := INF
	for x: Array in _rects:
		var r: Rect2 = x[0]
		if r.has_point(p) and r.get_area() < area:
			area = r.get_area()
			best = x[1]
	return best


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var at := _to_level(mb.position)
		_scale *= 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2
		_centre += at - _to_level(mb.position)   # keep the point under the mouse
		accept_event()
	elif mb and mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
		var id := _item_at(mb.position)
		if id != "":
			editor.select(id)
			editor.viewer.frame_selected()
		accept_event()
	elif mb and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if mb.pressed:
			_drag_from = mb.position
			_dragging = false
		elif mb.button_index == MOUSE_BUTTON_LEFT and not _dragging:
			var id := _item_at(mb.position)
			if id != "":
				editor.select(id)
		accept_event()
	var mm := event as InputEventMouseMotion
	if mm and mm.button_mask != 0:
		if _dragging or mm.position.distance_to(_drag_from) > 4:
			_dragging = true
			_centre -= Vector2(mm.relative.x, -mm.relative.y) / _scale
		accept_event()
