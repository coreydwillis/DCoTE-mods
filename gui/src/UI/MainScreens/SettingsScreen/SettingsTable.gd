extends Tree
## Drag the trailing edge of a header to set that column's width.

const DIVIDER_HIT_WIDTH := 6.0

var _dividers := Control.new()
var _hovered_column := -1
var _drag_column := -1
var _drag_start_x := 0.0
var _drag_start_width := 0
var _default_clipping := {}
var _vertical_scroll: VScrollBar


func _ready() -> void:
	for child in get_children(true):
		if child is VScrollBar:
			_vertical_scroll = child
			break
	_dividers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dividers)
	_dividers.draw.connect(_draw_dividers)
	draw.connect(_dividers.queue_redraw)
	mouse_exited.connect(_show_resize_cursor.bind(-1))
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_drag_column = -1
			_show_resize_cursor(-1))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _drag_column >= 0 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var delta: float = event.position.x - _drag_start_x
			if is_layout_rtl():
				delta = -delta
			if not is_zero_approx(delta) or _default_clipping.has(_drag_column):
				_resize_column(_drag_column, roundi(_drag_start_width + delta))
			accept_event()
			return
		_drag_column = -1
		_show_resize_cursor(_divider_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _drag_column >= 0:
				_drag_column = -1
				_show_resize_cursor(_divider_at(event.position))
				accept_event()
			return
		var column := _divider_at(event.position)
		if column < 0:
			return
		if event.double_click and _default_clipping.has(column):
			set_column_custom_minimum_width(column, 0)
			set_column_clip_content(column, _default_clipping[column])
			set_column_expand(column, true)
			_default_clipping.erase(column)
		_drag_column = column
		_drag_start_x = event.position.x
		_drag_start_width = get_column_width(column)
		_show_resize_cursor(column)
		accept_event()


func _resize_column(column: int, width: int) -> void:
	if not _default_clipping.has(column):
		_default_clipping[column] = is_column_clipping_content(column)
		set_column_clip_content(column, true)
		set_column_expand(column, false)
	set_column_custom_minimum_width(column, maxi(48, width))


func _show_resize_cursor(column: int) -> void:
	_hovered_column = column
	mouse_default_cursor_shape = CURSOR_HSIZE if column >= 0 else CURSOR_ARROW
	_dividers.queue_redraw()


func _header_rect() -> Rect2:
	if not column_titles_visible or get_root() == null:
		return Rect2()
	var panel := get_theme_stylebox("panel")
	var left := panel.get_margin(SIDE_LEFT)
	var right := size.x - panel.get_margin(SIDE_RIGHT)
	var top := panel.get_margin(SIDE_TOP)
	if _vertical_scroll and _vertical_scroll.is_visible_in_tree():
		if is_layout_rtl():
			left = maxf(left, _vertical_scroll.position.x + _vertical_scroll.size.x)
		else:
			right = minf(right, _vertical_scroll.position.x)
	var header_end := get_item_area_rect(get_root()).position.y + get_scroll().y
	return Rect2(left, top, maxf(0.0, right - left), maxf(0.0, header_end - top))


func _divider_positions() -> PackedFloat32Array:
	var positions := PackedFloat32Array()
	var edge := get_theme_stylebox("panel").get_margin(SIDE_LEFT) - get_scroll().x
	var rtl := is_layout_rtl()
	for column in columns:
		edge += get_column_width(column)
		positions.append(size.x - edge if rtl else edge)
	return positions


func _divider_at(at: Vector2) -> int:
	var header := _header_rect()
	if not header.has_point(at):
		return -1
	var positions := _divider_positions()
	for column in positions.size():
		var x := positions[column]
		if x >= header.position.x and x <= header.end.x + 1.0 and absf(x - at.x) <= DIVIDER_HIT_WIDTH:
			return column
	return -1


func _draw_dividers() -> void:
	var header := _header_rect()
	if not header.has_area():
		return
	var positions := _divider_positions()
	var color := get_theme_color("title_button_color")
	for column in positions.size():
		var x := positions[column]
		if x < header.position.x or x > header.end.x + 1.0:
			continue
		x = minf(x, header.end.x - 1.0)
		var line := Color(color, 0.7 if column == _hovered_column or column == _drag_column else 0.22)
		_dividers.draw_line(Vector2(x, header.position.y + 5.0), Vector2(x, header.end.y - 5.0), line)
