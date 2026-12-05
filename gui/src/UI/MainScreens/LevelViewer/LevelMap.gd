## The level seen from above, in a corner of the Levels viewer: each prop item's footprint, the picked one bright
## (a picked group shows all its items), moved ones amber with a line from where the game has them, and where the
## camera is and which way it looks. Click an item to pick it; double-click to go there. Wheel: zoom, drag: move.
## Hovering it shows a small strip on its inner edge: which corner it sits in, smaller, larger, and hide.
extends Control

signal corner_requested(corner: int)   ## 0 top left, 1 top right, 2 bottom left, 3 bottom right
signal size_requested(step: int)       ## -1 smaller, 1 larger
signal hide_requested

const CORNERS := ["Top Left", "Top Right", "Bottom Left", "Bottom Right"]
const ARROWS := ["↖", "↗", "↙", "↘"]

const CHANGED_COLOR := Color("ffd07b")

var editor   # PropEditor
var _rects := []              # [Rect2 on screen, id]
var _centre := Vector2.ZERO   # the level point in the middle of the map (game X, Y in metres)
var _scale := 0.0             # pixels per metre; 0 until fitted
var _fit_level := ""
var _drag_from := Vector2.ZERO
var _dragging := false
var corner := 3
var _strip: PanelContainer
var _corner_button: MenuButton
var _smaller: Button
var _larger: Button
var _last_width := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "The level from above. Click an item to pick it, double-click to go there; wheel: zoom, drag: move"
	_build_strip()
	resized.connect(_on_resized)


## The strip of map controls, shown while the mouse is over the map.
func _build_strip() -> void:
	_strip = PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	bg.set_corner_radius_all(4)
	bg.content_margin_left = 2
	bg.content_margin_right = 2
	_strip.add_theme_stylebox_override("panel", bg)
	_strip.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	_strip.add_child(row)
	_corner_button = MenuButton.new()
	_corner_button.flat = true
	_corner_button.tooltip_text = "Which corner of the view the map sits in"
	var pm := _corner_button.get_popup()
	for i in CORNERS.size():
		pm.add_radio_check_item("%s  %s" % [ARROWS[i], CORNERS[i]], i)
	pm.id_pressed.connect(func(id: int) -> void: corner_requested.emit(id))
	row.add_child(_corner_button)
	_smaller = _strip_button(row, "−", "Smaller map", func() -> void: size_requested.emit(-1))
	_larger = _strip_button(row, "+", "Larger map", func() -> void: size_requested.emit(1))
	_strip_button(row, "×", "Hide the map (Map in the toolbar, or View > Map, shows it again)", func() -> void: hide_requested.emit())
	add_child(_strip)
	set_corner(corner, true, true)


func _strip_button(row: Control, text: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.pressed.connect(action)
	row.add_child(b)
	return b


## Shows where the map is, and whether it can grow or shrink; the strip sits on the map's edge nearest the middle
## of the view, so it is never against the window's edge.
func set_corner(c: int, can_shrink: bool, can_grow: bool) -> void:
	corner = c
	_corner_button.text = ARROWS[c]
	var pm := _corner_button.get_popup()
	for i in CORNERS.size():
		pm.set_item_checked(i, i == c)
	_smaller.disabled = not can_shrink
	_larger.disabled = not can_grow
	_place_strip()


func _place_strip() -> void:
	if _strip == null:
		return
	_strip.reset_size()
	var top := corner >= 2   # a map at the bottom has its strip along its top
	var left := corner % 2 == 1   # a map on the right has its strip at its left
	_strip.position = Vector2(4 if left else size.x - _strip.size.x - 4, 4 if top else size.y - _strip.size.y - 4)


## A larger or smaller map shows the same part of the level.
func _on_resized() -> void:
	if _scale > 0 and _last_width > 0:
		_scale *= size.x / _last_width
	_last_width = size.x
	_place_strip()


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
		var over := get_global_rect().has_point(get_global_mouse_position()) or _corner_button.get_popup().visible 			or Global.cmd_arg("map-strip") != ""   # --map-strip=1: always show it (testing)
		if over != _strip.visible:
			_strip.visible = over
			_place_strip()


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
