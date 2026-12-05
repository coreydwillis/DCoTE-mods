## The Placement main screen: where each prop of a level sits, on a map seen from above, and moving or turning it.
## A prop here is one of the level's objects (dcotemod model list), which is often a group: all the doors of a
## floor, or a room's furniture. Moves go into a copy of the level in the game's mods folder (dcotemod model move);
## the game's own files are not changed.
extends VBoxContainer

const CHANGED_COLOR := Color("ffd07b")

var _levels: PackedStringArray = []
var _level := ""
## [{"id": "2" or "2.546", "group": "2", "is_group": bool, "mid": Vector3, "size": Vector3, "shapes": int}] for the
## open level, in metres (Z up): each group (dcotemod model list) and then its items
var _props: Array = []
var _moves := {}       # level -> {"id": [x, y, z, turn]}
var _selected := ""
var _pending_pick := ""   # asked for before the levels were listed
var _groups := {}      # group id -> how many items
var _queue: Array = []

var level_option: OptionButton
var moved_only: CheckBox
var count_label: Label
var tree: Tree
var map: Map
var spins := {}        # "x" "y" "z" "turn" -> SpinBox
var apply_button: Button
var reset_button: Button


func _ready() -> void:
	add_to_group("placement_screen")
	var sc := Global.ui_scale()
	var head := HBoxContainer.new()
	add_child(head)
	var l := Label.new()
	l.text = "Level"
	head.add_child(l)
	level_option = OptionButton.new()
	level_option.custom_minimum_size.x = 180 * sc
	level_option.item_selected.connect(func(i: int) -> void: open_level(level_option.get_item_text(i)))
	head.add_child(level_option)
	moved_only = CheckBox.new()
	moved_only.text = "Moved Only"
	moved_only.tooltip_text = "Only the props you moved, in this level"
	moved_only.toggled.connect(func(_on: bool) -> void: _fill_tree())
	head.add_child(moved_only)
	count_label = Label.new()
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.modulate = Color(1, 1, 1, 0.7)
	head.add_child(count_label)
	var reset_all := Button.new()
	reset_all.text = "Put Back All"
	reset_all.tooltip_text = "Undo every move in this level"
	reset_all.pressed.connect(func() -> void:
		Global.confirm.call("Put every moved prop of %s back where the game has it?" % _level, "Put Back",
			func() -> void: _move(PackedStringArray(["model", "move", _level, "--all"]))))
	head.add_child(reset_all)

	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	tree = Tree.new()
	tree.columns = 4
	tree.hide_root = true
	tree.column_titles_visible = true
	for c in 4:
		tree.set_column_title(c, ["Prop", "Middle (m)", "Size (m)", "Moved"][c])
	tree.set_column_expand(0, false)
	tree.set_column_custom_minimum_width(0, int(90 * sc))
	tree.custom_minimum_size.x = 250 * sc
	tree.item_selected.connect(func() -> void: _select(tree.get_selected().get_metadata(0)))
	tree.item_activated.connect(_open_in_models)
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	split.add_child(left)
	left.add_child(tree)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	map = Map.new()
	map.screen = self
	map.clip_contents = true
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = Vector2(240, 200) * sc
	map.tooltip_text = "The level from above (X right, Y up). Click an item to pick it; a picked group lights up all its items. Amber: moved, with a line from where the game has it"
	right.add_child(map)
	var edit := GridContainer.new()
	edit.columns = 4
	left.add_child(edit)
	for k: String in ["x", "y", "z", "turn"]:
		var lab := Label.new()
		lab.text = {"x": "X", "y": "Y", "z": "Z (up)", "turn": "Turn"}[k]
		edit.add_child(lab)
		var s := SpinBox.new()
		s.min_value = -2000 if k != "turn" else 0
		s.max_value = 2000 if k != "turn" else 359
		s.step = 0.05 if k != "turn" else 1
		s.suffix = "m" if k != "turn" else "°"
		s.allow_greater = k == "turn"
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.tooltip_text = "How far the prop is moved from where the game has it" if k != "turn" else "How far it is turned about its middle, around the up axis"
		edit.add_child(s)
		spins[k] = s
	apply_button = Button.new()
	apply_button.text = "Apply"
	apply_button.tooltip_text = "Write the move into the level's copy in the mods folder"
	apply_button.pressed.connect(_apply)
	reset_button = Button.new()
	reset_button.text = "Put Back"
	reset_button.tooltip_text = "Where the game has it"
	reset_button.pressed.connect(func() -> void: _move(PackedStringArray(["model", "move", _level, _selected, "--reset"])))
	edit.add_child(Control.new())
	edit.add_child(apply_button)
	edit.add_child(Control.new())
	edit.add_child(reset_button)
	_set_editable(false)
	visibility_changed.connect(func() -> void: if visible and _levels.is_empty(): _load_levels())


func _set_editable(on: bool) -> void:
	for s: SpinBox in spins.values():
		s.editable = on
	apply_button.disabled = not on
	reset_button.disabled = not on


func _run(args: PackedStringArray, on_done: Callable) -> void:
	_queue.append([args + Global.game_args(), on_done])
	_next()


func _next() -> void:
	if _queue.is_empty():
		return
	if Global.is_busy():
		get_tree().create_timer(0.2).timeout.connect(_next, CONNECT_ONE_SHOT)
		return
	var job: Array = _queue.pop_front()
	var done: Callable = job[1]
	if not Global.run(job[0], func(code: int, out: String) -> void:
			done.call(code, out)
			_next(), true):
		_queue.push_front(job)
		get_tree().create_timer(0.2).timeout.connect(_next, CONNECT_ONE_SHOT)


# ---- loading -----------------------------------------------------------------------------------

func _load_levels() -> void:
	if not Global.is_game_valid():
		count_label.text = "Set the game folder first (Project > Project Settings)."
		return
	count_label.text = "Reading the levels..."
	_run(PackedStringArray(["model", "list"]), func(code: int, out: String) -> void:
		_levels.clear()
		level_option.clear()
		if code == 0:
			for line in out.split("\n", false):
				var n := line.strip_edges()
				if n != "" and not n.begins_with("Note"):
					_levels.append(n)
					level_option.add_item(n)
		_load_moves(func() -> void:
			_mark_levels()
			var wanted := Global.cmd_arg("placement-level")   # --placement-level=<LEVEL> (testing)
			open_level(wanted if wanted != "" else (_level if _level != "" else (_levels[0] if not _levels.is_empty() else "")), Global.cmd_arg("placement-pick") if Global.cmd_arg("placement-pick") != "" else _pending_pick)))


func _load_moves(then: Callable) -> void:
	_run(PackedStringArray(["model", "moves", "--json"]), func(code: int, out: String) -> void:
		var j = JSON.parse_string(out.strip_edges()) if code == 0 else null
		_moves = j if j is Dictionary else {}
		then.call())


func _mark_levels() -> void:
	for i in level_option.item_count:
		var n := level_option.get_item_text(i).get_slice("  ", 0)
		var k: int = (_moves.get(n, {}) as Dictionary).size()
		level_option.set_item_text(i, n + ("  (%d moved)" % k if k > 0 else ""))


## Opens a level's props (from other screens too).
func open_level(level: String, pick: Variant = "") -> void:
	var want := str(pick) if str(pick) != "-1" else ""
	if level == "":
		return
	if _levels.is_empty():
		_level = level
		_pending_pick = want
		_load_levels()
		return
	_level = level.get_slice("  ", 0).to_upper()
	for i in level_option.item_count:
		if level_option.get_item_text(i).get_slice("  ", 0) == _level:
			level_option.select(i)
	count_label.text = "Reading %s..." % _level
	_run(PackedStringArray(["model", "places", _level]), func(code: int, out: String) -> void:
		_props.clear()
		_groups.clear()
		if code == 0:
			for line in out.split("\n", false):
				var p := line.strip_edges().split("\t")
				if p.size() < 4:
					continue
				var id := p[0]
				var e := {"id": id, "group": id.get_slice(".", 0), "is_group": not id.contains("."),
					"mid": _vec(p[1]), "size": _vec(p[2]), "shapes": int(p[3])}
				_props.append(e)
				if e["is_group"]:
					_groups[id] = 0
				else:
					_groups[e["group"]] = _groups.get(e["group"], 0) + 1
		_selected = ""
		_fill_tree()
		if want != "":
			_select(want)
		else:
			_set_editable(false)
			_inspect())


static func _vec(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO


func _level_moves() -> Dictionary:
	return _moves.get(_level, {})


func move_of(id: String) -> Array:
	var m = _level_moves().get(id)
	return m if m is Array and m.size() >= 4 else [0.0, 0.0, 0.0, 0.0]


func is_moved(id: String) -> bool:
	return _level_moves().has(id)


## A group with something moved in it (the whole group or one of its items).
func _group_touched(group: String) -> bool:
	for k: String in _level_moves():
		if k == group or k.begins_with(group + "."):
			return true
	return false


func _entry(id: String) -> Dictionary:
	for p: Dictionary in _props:
		if p["id"] == id:
			return p
	return {}


static func _fmt(v: Vector3) -> String:
	return "%.1f, %.1f, %.1f" % [v.x, v.y, v.z]


func _name(p: Dictionary) -> String:
	return ("Group %s" % p["id"]) if p["is_group"] else ("Item %s" % p["id"])


func _fill_tree() -> void:
	tree.clear()
	var root := tree.create_item()
	var parents := {}
	var shown := 0
	for p: Dictionary in _props:
		var id: String = p["id"]
		var moved := is_moved(id)
		var parent: TreeItem = root
		if p["is_group"]:
			if moved_only.button_pressed and not _group_touched(id):
				continue
		else:
			if moved_only.button_pressed and not moved:
				continue
			parent = parents.get(p["group"], root)
		var it := tree.create_item(parent)
		it.set_text(0, _name(p))
		it.set_metadata(0, id)
		it.set_text(1, _fmt(p["mid"]))
		it.set_text(2, _fmt(p["size"]))
		if p["is_group"]:
			parents[id] = it
			it.set_text(0, "Group %s (%d)" % [id, _groups.get(id, 0)])
			it.set_tooltip_text(0, "Group %s: %d items, %d parts. Moving the group moves all of them. Double-click to see it in the Models screen" % [id, _groups.get(id, 0), p["shapes"]])
			it.collapsed = not (moved_only.button_pressed or _selected.get_slice(".", 0) == id)
		else:
			it.set_tooltip_text(0, "Item %s: %d part(s), in group %s" % [id, p["shapes"], p["group"]])
			shown += 1
		if moved:
			var m := move_of(id)
			it.set_text(3, "%.2f, %.2f, %.2f  %d°" % [m[0], m[1], m[2], int(m[3])])
		if moved or (p["is_group"] and _group_touched(id)):
			for c in 4:
				it.set_custom_color(c, CHANGED_COLOR)
		if id == _selected:
			it.select(0)
	var items := _props.size() - _groups.size()
	count_label.text = "%s: %d items in %d groups, %d moved." % [_level, items, _groups.size(), _level_moves().size()]
	map.queue_redraw()


func _select(id: String) -> void:
	if _entry(id).is_empty():
		return
	_selected = id
	var m := move_of(id)
	spins["x"].value = m[0]
	spins["y"].value = m[1]
	spins["z"].value = m[2]
	spins["turn"].value = m[3]
	_set_editable(true)
	var e := _entry(id)
	map.focus(Vector2(e["mid"].x, e["mid"].y))
	var it := tree.get_root()
	while it:
		if it.get_metadata(0) == id:
			if it.get_parent():
				it.get_parent().collapsed = false
			if not it.is_selected(0):
				it.select(0)
			tree.scroll_to_item(it)
			break
		it = it.get_next_in_tree()
	map.queue_redraw()
	_inspect()


func _apply() -> void:
	if _selected == "":
		return
	var m := move_of(_selected)
	var by := Vector3(spins["x"].value - m[0], spins["y"].value - m[1], spins["z"].value - m[2])
	var turn: float = spins["turn"].value - m[3]
	var args := PackedStringArray(["model", "move", _level, _selected])
	if not by.is_zero_approx():
		args += PackedStringArray(["--by", "%.4f,%.4f,%.4f" % [by.x, by.y, by.z]])
	if not is_zero_approx(turn):
		args += PackedStringArray(["--turn", "%.3f" % turn])
	if args.size() == 4:
		return
	_move(args)


func _move(args: PackedStringArray) -> void:
	var keep := _selected
	_run(args, func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Moving failed. See the Output panel.")
		_load_moves(func() -> void:
			_mark_levels()
			_fill_tree()
			if keep != "":
				_select(keep)
			get_tree().call_group("models_screen", "_load_moves")
			Global.log_message("%s: the moved copy of the level is in the game's mods folder." % _level)))


func _open_in_models() -> void:
	if _selected == "":
		return
	var g := _selected.get_slice(".", 0)
	Global.main_screen_requested.emit("Models")
	get_tree().call_group("models_screen", "show_object", _level, g, "Group %s" % g)


func _inspect() -> void:
	if _level == "":
		return
	var level := _level
	var sections := []
	if _selected != "":
		var p := _entry(_selected)
		var m := move_of(_selected)
		var rows := [["Level", _level], ["Number", _selected, "Group, or group.node for one item (dcotemod model move)"],
			["Parts", str(p.get("shapes", 0))],
			["Middle (m)", _fmt(p.get("mid", Vector3.ZERO)), "Where the game has it (X, Y, Z up)"],
			["Size (m)", _fmt(p.get("size", Vector3.ZERO)), "How far its parts spread"],
			["Moved by", "%.2f, %.2f, %.2f" % [m[0], m[1], m[2]] if is_moved(_selected) else "Not moved"],
			["Turned", "%d°" % int(m[3])]]
		if p.get("is_group", false):
			rows.insert(2, ["Items", str(_groups.get(_selected, 0)), "Moving the group moves all of them"])
		sections.append({"name": "Group" if p.get("is_group", false) else "Item", "rows": rows})
	sections.append({"name": "Links", "buttons": [
		["Open Group in Models", _open_in_models, "The group this belongs to, in 3D, with its textures and export"],
		["View the Level", func() -> void:
			Global.main_screen_requested.emit("Levels")
			get_tree().call_group("levels_screen", "open_level", level),
			"The whole level in 3D (its scenery; moved props show in the game)"],
		["Textures of the Level", func() -> void:
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % level, 0, ""),
			"The textures of this level's characters and props"]]})
	var title := _level
	if _selected != "":
		title = _name(_entry(_selected))
	Global.inspect_info({"title": title, "sections": sections}, self)


## The level seen from above: each item's footprint, the picked one bright (a picked group shows all its items),
## moved ones amber with a line from where the game has them.
class Map extends Control:
	var screen
	var _rects := []        # [Rect2 on screen, id]
	var _centre := Vector2.ZERO   # the level point in the middle of the map
	var _scale := 0.0       # pixels per metre; 0 until fitted
	var _fit_level := ""
	var _drag_from := Vector2.ZERO
	var _dragging := false

	## Fits the bulk of the items (the middle 90% each way, so a few far-off helpers don't shrink the house).
	func fit() -> void:
		var items: Array = screen._props.filter(func(p: Dictionary) -> bool: return not p["is_group"])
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
		_fit_level = screen._level

	func focus(at: Vector2) -> void:
		if _scale == 0.0 or _fit_level != screen._level:
			fit()
		var r := Rect2(Vector2.ZERO, size).grow(-40)
		if not r.has_point(_to_screen(at)):
			_centre = at
		queue_redraw()

	func _to_screen(v: Vector2) -> Vector2:
		return size / 2 + Vector2(v.x - _centre.x, _centre.y - v.y) * _scale

	func _to_level(p: Vector2) -> Vector2:
		var d := (p - size / 2) / _scale
		return Vector2(_centre.x + d.x, _centre.y - d.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.11))
		_rects.clear()
		var items: Array = screen._props.filter(func(p: Dictionary) -> bool: return not p["is_group"])
		if items.is_empty():
			return
		if _scale == 0.0 or _fit_level != screen._level:
			fit()
		var sel: String = screen._selected
		var sel_group := sel if sel != "" and not sel.contains(".") else ""
		# bigger ones first, so small items draw on top and can be clicked
		items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["size"].x * a["size"].y > b["size"].x * b["size"].y)
		var label := []
		var view := Rect2(Vector2.ZERO, size)
		for p: Dictionary in items:
			var id: String = p["id"]
			var mid: Vector3 = p["mid"]
			var half := Vector2(p["size"].x, p["size"].y) / 2
			var a := _to_screen(Vector2(mid.x, mid.y) - half)
			var b := _to_screen(Vector2(mid.x, mid.y) + half)
			var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()).grow(2)
			if not view.intersects(r):
				continue
			var moved: bool = screen.is_moved(id) or screen.is_moved(p["group"])
			var picked: bool = id == sel or p["group"] == sel_group
			var col := CHANGED_COLOR if moved else Color(0.55, 0.7, 0.95)
			draw_rect(r, Color(col, 0.25 if picked else 0.05))
			draw_rect(r, Color(col, 1.0 if picked else 0.4), false, 2.0 if picked else 1.0)
			var c := _to_screen(Vector2(mid.x, mid.y))
			if screen.is_moved(id):
				var m: Array = screen.move_of(id)
				var to := _to_screen(Vector2(mid.x + m[0], mid.y + m[1]))
				draw_line(c, to, CHANGED_COLOR, 2.0)
				draw_circle(to, 4.0, CHANGED_COLOR)
			if id == sel:
				label = [c, id]
			_rects.append([r, id])
		if not label.is_empty():
			draw_string(get_theme_default_font(), label[0] + Vector2(6, -6), label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		# a scale bar
		var metres := 1.0
		for m in [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0]:
			if m * _scale <= 120:
				metres = m
		var y := size.y - 10
		draw_line(Vector2(10, y), Vector2(10 + metres * _scale, y), Color(1, 1, 1, 0.6), 2.0)
		draw_string(get_theme_default_font(), Vector2(16 + metres * _scale, y + 4), "%d m   %d items. Wheel: zoom, drag: move, double-click: fit" % [metres, items.size()],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.5))

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var at := _to_level(mb.position)
			_scale *= 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2
			_centre += at - _to_level(mb.position)   # keep the point under the mouse
			queue_redraw()
			accept_event()
		elif mb and mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
			fit()
			queue_redraw()
		elif mb and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				_drag_from = mb.position
				_dragging = false
			elif mb.button_index == MOUSE_BUTTON_LEFT and not _dragging:
				# a click: the smallest footprint under the mouse
				var best := ""
				var area := INF
				for x: Array in _rects:
					var r: Rect2 = x[0]
					if r.has_point(mb.position) and r.get_area() < area:
						area = r.get_area()
						best = x[1]
				if best != "":
					screen._select(best)
		var mm := event as InputEventMouseMotion
		if mm and mm.button_mask != 0:
			if _dragging or mm.position.distance_to(_drag_from) > 4:
				_dragging = true
				_centre -= Vector2(mm.relative.x, -mm.relative.y) / _scale
				queue_redraw()
