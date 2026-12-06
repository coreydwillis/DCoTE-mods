## The level seen from above, in a corner of the Levels viewer: each prop item's footprint, the picked one bright
## (a picked group shows all its items), moved ones amber with a line from where the game has them, and where the
## camera is and which way it looks. Click an item to pick it; double-click to go there. Wheel: zoom, drag: move.
## Hovering it shows a small strip on its inner edge: which corner it sits in, zoom out and in, fit, and hide. Its
## inner corner and edges (the ones facing the middle of the view) drag to resize it.
extends Control

signal corner_requested(corner: int)   ## 0 top left, 1 top right, 2 bottom left, 3 bottom right
signal size_dragged(new_size: Vector2)   ## the map was resized by dragging (pixels), on release
signal hide_requested

const CORNERS := ["Top Left", "Top Right", "Bottom Left", "Bottom Right"]
const ARROWS := ["↖", "↗", "↙", "↘"]

const CHANGED_COLOR := Color("ffd07b")

var editor   # PropEditor
var _centre := Vector2.ZERO   # the level point in the middle of the map (game X, Y in metres)
var _scale := 0.0             # pixels per metre; 0 until fitted
var _fit_level := ""
var _drag_from := Vector2.ZERO
var _dragging := false
var corner := 3
var _strip: PanelContainer
var _corner_button: MenuButton
var _resize := Vector2i.ZERO   # while dragging an edge: which way each side moves (-1 the left or top edge, 1 the right or bottom, 0 not)
var _resize_from := Vector2.ZERO   # the mouse where the drag started (on screen)
var _resize_rect := Rect2()        # the map where the drag started
var _hover_grip := false

# Drawing every item each frame cost most of the frame rate on big levels: the items are drawn only when something
# changes (selection, moves, the level, zoom, size), and the camera marker, which moves every frame, has a layer of
# its own that redraws when the camera moves.
var _cam_layer: Control
var _cam_seen := Transform3D()
var _hooked = null           # the editor whose signals redraw the map
# Dense levels (the streets) have many thousands of items: their footprints are built once into two meshes in level
# metres (large items, and small ones shown only when zoomed in), drawn with one call each and a transform, so panning
# and zooming cost nothing per item. Only the picked items are drawn one by one.
var _items_cache := []        # the items (not groups), largest first
var _mesh_big: ArrayMesh
var _mesh_small: ArrayMesh
var _mesh_level := ""
var _mesh_count := -1
var _mesh_dirty := true

const SMALL := 1.0            # items under this many metres each way are small: drawn only when zoomed in
const SMALL_SCALE := 6.0      # pixels per metre from which the small items show

const GRIP := 9.0      # how near the inner edge the mouse resizes (pixels)
const MIN_SIZE := Vector2(160, 120)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cam_layer = Control.new()
	_cam_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cam_layer.draw.connect(_draw_camera)
	add_child(_cam_layer)
	tooltip_text = "The level from above. Click an item to pick it, double-click to go there; wheel: zoom, drag: move. Drag its inner corner or edges to resize it"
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
	_strip_button(row, "−", "Zoom out (or the mouse wheel)", func() -> void: zoom(1 / 1.4))
	_strip_button(row, "+", "Zoom in (or the mouse wheel)", func() -> void: zoom(1.4))
	_strip_button(row, "Fit", "Zoom to show the whole level", func() -> void:
		fit()
		queue_redraw())
	_strip_button(row, "×", "Hide the map (Map in the toolbar, or View > Map, shows it again)", func() -> void: hide_requested.emit())
	add_child(_strip)
	set_corner(corner)


func _strip_button(row: Control, text: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.pressed.connect(action)
	row.add_child(b)
	return b


## Shows which corner the map is in. The strip sits on the map's edge nearest the middle of the view, so it is never
## against the window's edge, at its outer end, away from the resize corner.
func set_corner(c: int) -> void:
	corner = c
	_corner_button.text = ARROWS[c]
	var pm := _corner_button.get_popup()
	for i in CORNERS.size():
		pm.set_item_checked(i, i == c)
	_place_strip()


## Zooms about the middle of the map.
func zoom(by: float) -> void:
	if _scale > 0:
		_scale = clampf(_scale * by, 0.05, 400.0)
	queue_redraw()


func _place_strip() -> void:
	if _strip == null:
		return
	_strip.reset_size()
	var top := corner >= 2   # a map at the bottom has its strip along its top
	var left := corner % 2 == 0   # at the outer end of that edge: the left for a map on the left
	_strip.position = Vector2(4 if left else size.x - _strip.size.x - 4, 4 if top else size.y - _strip.size.y - 4)


## A larger map shows more of the level at the same zoom.
func _on_resized() -> void:
	queue_redraw()
	_place_strip()


## Which way each side moves when dragging at p (on the map): the inner edges only, the corner both.
func _grip_at(p: Vector2) -> Vector2i:
	var right := corner % 2 == 1   # a map on the right resizes from its left edge
	var bottom := corner >= 2
	var gx := 0
	var gy := 0
	if (p.x <= GRIP if right else p.x >= size.x - GRIP):
		gx = -1 if right else 1
	if (p.y <= GRIP if bottom else p.y >= size.y - GRIP):
		gy = -1 if bottom else 1
	# the corner grip is larger than the edges
	var cx := 0.0 if right else size.x
	var cy := 0.0 if bottom else size.y
	if absf(p.x - cx) <= GRIP * 2 and absf(p.y - cy) <= GRIP * 2:
		gx = -1 if right else 1
		gy = -1 if bottom else 1
	return Vector2i(gx, gy)


func _cursor_for(g: Vector2i) -> Control.CursorShape:
	if g.x != 0 and g.y != 0:
		return Control.CURSOR_FDIAGSIZE if g.x == g.y else Control.CURSOR_BDIAGSIZE
	if g.x != 0:
		return Control.CURSOR_HSIZE
	if g.y != 0:
		return Control.CURSOR_VSIZE
	return Control.CURSOR_ARROW


func _items() -> Array:
	if _mesh_dirty or _mesh_level != editor.level or _mesh_count != editor.props.size():
		_build_meshes()
	return _items_cache


## The footprints of every item, in level metres: fills and outlines, large and small apart.
func _build_meshes() -> void:
	_mesh_dirty = false
	_mesh_level = editor.level
	_mesh_count = editor.props.size()
	_items_cache = editor.props.filter(func(p: Dictionary) -> bool: return not p["is_group"])
	_items_cache.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["size"].x * a["size"].y > b["size"].x * b["size"].y)
	var parts := {true: [[], [], [], []], false: [[], [], [], []]}   # fill points, fill colours, line points, line colours
	var moves: Dictionary = editor.level_moves()
	for p: Dictionary in _items_cache:
		var mid: Vector3 = p["mid"]
		var sz: Vector3 = p["size"]
		var half := Vector2(maxf(sz.x, 0.05), maxf(sz.y, 0.05)) / 2
		var a := Vector2(mid.x, mid.y) - half
		var b := Vector2(mid.x, mid.y) + half
		var moved: bool = moves.has(p["id"]) or moves.has(p["group"])
		var col := CHANGED_COLOR if moved else Color(0.55, 0.7, 0.95)
		var small := sz.x < SMALL and sz.y < SMALL and not moved
		var w: Array = parts[small]
		var c1 := Vector2(b.x, a.y)
		var c3 := Vector2(a.x, b.y)
		var fill := Color(col, 0.025)
		var fp: Array = w[0]
		var fc: Array = w[1]
		var lp: Array = w[2]
		var lc: Array = w[3]
		fp.append_array([a, c1, b, a, b, c3])
		for i in 6:
			fc.append(fill)
		var line := Color(col, 0.7 if moved else 0.28)
		lp.append_array([a, c1, c1, b, b, c3, c3, a])
		for i in 8:
			lc.append(line)
	_mesh_big = _make_mesh(parts[false])
	_mesh_small = _make_mesh(parts[true])


func _make_mesh(w: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if w[0].is_empty():
		return m
	for k in [[Mesh.PRIMITIVE_TRIANGLES, 0], [Mesh.PRIMITIVE_LINES, 2]]:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector2Array(w[k[1]])
		arr[Mesh.ARRAY_COLOR] = PackedColorArray(w[k[1] + 1])
		m.add_surface_from_arrays(k[0], arr)
	return m


## Level metres to the map, as a transform (the same as _to_screen).
func _xform() -> Transform2D:
	return Transform2D(Vector2(_scale, 0), Vector2(0, -_scale), size / 2 + Vector2(-_scale * _centre.x, _scale * _centre.y))


## An item's footprint on the map.
func _screen_rect(p: Dictionary) -> Rect2:
	var mid: Vector3 = p["mid"]
	var half := Vector2(p["size"].x, p["size"].y) / 2
	var a := _to_screen(Vector2(mid.x, mid.y) - half)
	var b := _to_screen(Vector2(mid.x, mid.y) + half)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()).grow(1.5)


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
		if editor != null and _hooked != editor:
			_hooked = editor
			editor.selection_changed.connect(func(_id: String) -> void: queue_redraw())
			editor.moves_changed.connect(func() -> void:
				_mesh_dirty = true
				queue_redraw())
			editor.built.connect(func() -> void:
				_mesh_dirty = true
				queue_redraw())
			queue_redraw()
		if editor != null and editor.camera != null:
			var t: Transform3D = editor.camera.global_transform
			if not t.is_equal_approx(_cam_seen):
				_cam_seen = t
				_cam_layer.queue_redraw()   # the camera marker follows the camera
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
	var items := _items()
	var font := get_theme_default_font()
	if items.is_empty():
		draw_string(font, Vector2(10, 22), "Map: no props", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
		return
	if _scale == 0.0 or _fit_level != editor.level:
		fit()
	var xf := _xform()
	draw_mesh(_mesh_big, null, xf)
	if _scale >= SMALL_SCALE:
		draw_mesh(_mesh_small, null, xf)
	# the picked item (or every item of a picked group), and where moved items go
	var sel: String = editor.selected
	var sel_group := sel if sel != "" and not sel.contains(".") else ""
	var view := Rect2(Vector2.ZERO, size)
	var moves: Dictionary = editor.level_moves()
	if sel != "" or not moves.is_empty():
		for p: Dictionary in items:
			var id: String = p["id"]
			var picked: bool = id == sel or (sel_group != "" and p["group"] == sel_group)
			var moved_self := moves.has(id)
			if not picked and not moved_self:
				continue
			var r := _screen_rect(p)
			if not view.intersects(r):
				continue
			if picked:
				var col := CHANGED_COLOR if (moved_self or moves.has(p["group"])) else Color(0.55, 0.7, 0.95)
				draw_rect(r, Color(col, 0.35))
				draw_rect(r, col, false, 2.0)
			if moved_self:
				var mid: Vector3 = p["mid"]
				var m: Array = editor.move_of(id)
				var c := _to_screen(Vector2(mid.x, mid.y))
				var to := _to_screen(Vector2(mid.x + m[0], mid.y + m[1]))
				draw_line(c, to, CHANGED_COLOR, 1.5)
				draw_circle(to, 3.0, CHANGED_COLOR)
	_cam_layer.queue_redraw()
	# a scale bar
	var metres := 1.0
	for m in [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0]:
		if m * _scale <= 80:
			metres = m
	var y := size.y - 9
	draw_line(Vector2(9, y), Vector2(9 + metres * _scale, y), Color(1, 1, 1, 0.6), 2.0)
	draw_string(font, Vector2(14 + metres * _scale, y + 4), "%d m" % metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.55))
	_draw_grip()


## Three short diagonal lines in the inner corner: it drags to resize the map.
## The camera: a dot and the way it looks, on its own layer.
func _draw_camera() -> void:
	if editor == null or editor.camera == null or _scale == 0.0:
		return
	var cam: Camera3D = editor.camera
	var cp: Vector3 = editor.to_game(cam.global_position)
	var fw: Vector3 = editor.to_game(-cam.global_transform.basis.z)
	var at := _to_screen(Vector2(cp.x, cp.y))
	var look := Vector2(fw.x, -fw.y)
	if look.length() > 0.01:
		look = look.normalized()
		var side := look.orthogonal() * 9.0
		_cam_layer.draw_colored_polygon(PackedVector2Array([at, at + look * 26 + side, at + look * 26 - side]), Color(1, 1, 1, 0.18))
	_cam_layer.draw_circle(at, 4.5, Color.WHITE)


func _draw_grip() -> void:
	var right := corner % 2 == 1
	var bottom := corner >= 2
	var c := Vector2(0.0 if right else size.x, 0.0 if bottom else size.y)
	var sx := 1.0 if right else -1.0   # towards the inside of the map
	var sy := 1.0 if bottom else -1.0
	var col := Color(1, 1, 1, 0.8 if (_hover_grip or _resize != Vector2i.ZERO) else 0.3)
	for k in [5.0, 9.0, 13.0]:
		draw_line(c + Vector2(sx * 3, sy * (k + 3)), c + Vector2(sx * (k + 3), sy * 3), col, 1.5)


func _item_at(p: Vector2) -> String:
	var at := _to_level(p)
	var pad := 1.5 / maxf(_scale, 0.001)
	var show_small := _scale >= SMALL_SCALE
	var best := ""
	var area := INF
	for x: Dictionary in _items():
		var sz: Vector3 = x["size"]
		if not show_small and sz.x < SMALL and sz.y < SMALL:
			continue
		var mid: Vector3 = x["mid"]
		if absf(at.x - mid.x) <= sz.x / 2 + pad and absf(at.y - mid.y) <= sz.y / 2 + pad and sz.x * sz.y < area:
			area = sz.x * sz.y
			best = x["id"]
	return best


func _gui_input(event: InputEvent) -> void:
	if _resize_input(event):
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var at := _to_level(mb.position)
		_scale *= 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2
		_centre += at - _to_level(mb.position)   # keep the point under the mouse
		queue_redraw()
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
			queue_redraw()
		accept_event()


## Dragging an inner edge or corner: the map follows the mouse at once (the outer corner stays put), and the size is
## kept (size_dragged) when the button is let go.
func _resize_input(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	var mm := event as InputEventMouseMotion
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and not mb.double_click:
			var g := _grip_at(mb.position)
			if g == Vector2i.ZERO:
				return false
			_resize = g
			_resize_from = mb.global_position
			_resize_rect = Rect2(position, size)
			return true
		if not mb.pressed and _resize != Vector2i.ZERO:
			_resize = Vector2i.ZERO
			size_dragged.emit(size)
			return true
		return false
	if mm == null:
		return false
	if _resize == Vector2i.ZERO:
		if mm.button_mask == 0:
			var g := _grip_at(mm.position)
			mouse_default_cursor_shape = _cursor_for(g)
			if _hover_grip != (g != Vector2i.ZERO):
				queue_redraw()
			_hover_grip = g != Vector2i.ZERO
		return false
	var d := mm.global_position - _resize_from
	var room := get_parent_area_size() - Vector2(20, 20)
	var r := _resize_rect
	var w := clampf(r.size.x + d.x * _resize.x, MIN_SIZE.x, maxf(room.x, MIN_SIZE.x))
	var h := clampf(r.size.y + d.y * _resize.y, MIN_SIZE.y, maxf(room.y, MIN_SIZE.y))
	# the side that does not move stays where it was
	position = Vector2(r.position.x + (r.size.x - w if _resize.x < 0 else 0.0), r.position.y + (r.size.y - h if _resize.y < 0 else 0.0))
	size = Vector2(w, h)
	return true
