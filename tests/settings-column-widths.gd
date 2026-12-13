extends SceneTree
## Run with Godot --headless --path gui --script ../tests/settings-column-widths.gd.

var surface := SubViewport.new()


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	root.get_node("Global").has_project = true
	surface.size = Vector2i(1280, 800)
	root.add_child(surface)
	surface.notify_mouse_entered()
	var tabs := TabContainer.new()
	surface.add_child(tabs)
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game = load("res://src/UI/MainScreens/SettingsScreen/SettingsScreen.tscn").instantiate()
	var difficulty = load("res://src/UI/MainScreens/DifficultyScreen/DifficultyScreen.tscn").instantiate()
	game._loaded = true
	difficulty._loaded = true
	tabs.add_child(game)
	tabs.add_child(difficulty)
	await process_frame
	await process_frame
	var tuning = tabs.get_child(2)
	tuning._loaded = true
	for i in 3:
		tabs.current_tab = i
		await process_frame
		var table: Tree = [game.tree, difficulty.tree, tuning._tree][i]
		var row := table.create_item(table.create_item())
		row.set_text(0, "Game Start Level")
		row.set_text(1, "Dreams of the Asylum")
		await process_frame
		if not await _verify_resize(table):
			quit(1)
			return
	print("PASS header resizing, reset, horizontal scrolling and row selection in all three Settings tabs")
	quit()


func _verify_resize(table: Tree) -> bool:
	var header: Rect2 = table._header_rect()
	var origin := table.get_global_rect().position
	var edge: float = table._divider_positions()[1]
	var start := origin + Vector2(edge - 2, header.get_center().y)
	var old_width := table.get_column_width(1)
	_mouse_motion(start, false)
	if table.mouse_default_cursor_shape != Control.CURSOR_HSIZE:
		printerr("The column divider did not get a resize cursor in ", table.get_path(),
			" at ", start, " (table ", table.get_global_rect(), ", header ", header,
			", hovered ", surface.gui_get_hovered_control(), ", hit ", table._divider_at(start - origin), ").")
		return false
	_mouse_button(start, true)
	var finish := start + Vector2(65, 0)
	_mouse_motion(finish, true)
	_mouse_button(finish, false)
	if table.get_column_width(1) != old_width + 65:
		printerr("The column did not follow the drag.")
		return false

	edge = table._divider_positions()[1]
	start.x = origin.x + edge - 2
	_mouse_button(start, true, true)
	_mouse_button(start, false)
	if not table.is_column_expanding(1) or table.get_column_width(1) != old_width:
		printerr("Double-click did not restore the automatic column width.")
		return false

	# Grow the first column far enough to need a scrollbar and verify hit testing after scrolling.
	start.x = origin.x + table._divider_positions()[0] - 2
	_mouse_button(start, true)
	finish = start + Vector2(table.size.x, 0)
	_mouse_motion(finish, true)
	_mouse_button(finish, false)
	await process_frame
	await process_frame
	var scrollbar: HScrollBar
	for child in table.get_children(true):
		if child is HScrollBar:
			scrollbar = child
			break
	if not scrollbar or not scrollbar.is_visible_in_tree():
		printerr("Wide columns should be horizontally scrollable.")
		return false
	scrollbar.value = scrollbar.max_value - scrollbar.page
	await process_frame
	var last := table.columns - 1
	var edge_at_scroll: float = table._divider_positions()[last]
	var divider := Vector2(minf(edge_at_scroll, table._header_rect().end.x) - 2, header.get_center().y)
	if table._divider_at(divider) != last:
		printerr("The last divider is inaccessible after horizontal scrolling.")
		return false

	scrollbar.value = 0
	var row := table.get_root().get_first_child()
	var row_center := origin + Vector2(40, header.end.y + 12)
	_mouse_button(row_center, true)
	_mouse_button(row_center, false)
	if table.get_selected() != row:
		printerr("Clicking a row after dragging a divider should still select it.")
		return false
	return true


func _mouse_button(at: Vector2, pressed: bool, double_click := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.double_click = double_click
	surface.push_input(event, true)


func _mouse_motion(at: Vector2, dragging: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if dragging else 0
	surface.push_input(event, true)
