## The Placement main screen: where each prop of a level sits, on a map seen from above, and moving or turning it.
## A prop here is one of the level's objects (dcotemod model list), which is often a group: all the doors of a
## floor, or a room's furniture. Moves go into a copy of the level in the game's mods folder (dcotemod model move);
## the game's own files are not changed.
extends VBoxContainer

const CHANGED_COLOR := Color("ffd07b")

var _levels: PackedStringArray = []
var _level := ""
## [{"id": int, "mid": Vector3, "size": Vector3, "shapes": int}] for the open level, in metres (Z up)
var _props: Array = []
var _moves := {}       # level -> {"id": [x, y, z, turn]}
var _selected := -1
var _queue: Array = []

var level_option: OptionButton
var moved_only: CheckBox
var count_label: Label
var tree: Tree
var map: Control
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
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = Vector2(240, 200) * sc
	map.tooltip_text = "The level from above (X right, Y up). Click a prop to pick it. Amber: moved, with a line from where the game has it"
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
	reset_button.pressed.connect(func() -> void: _move(PackedStringArray(["model", "move", _level, str(_selected), "--reset"])))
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
			open_level(wanted if wanted != "" else (_level if _level != "" else (_levels[0] if not _levels.is_empty() else "")), int(Global.cmd_arg("placement-pick", "-1")))))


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
func open_level(level: String, pick := -1) -> void:
	if level == "":
		return
	if _levels.is_empty():
		_level = level
		_load_levels()
		return
	_level = level.get_slice("  ", 0).to_upper()
	for i in level_option.item_count:
		if level_option.get_item_text(i).get_slice("  ", 0) == _level:
			level_option.select(i)
	count_label.text = "Reading %s..." % _level
	_run(PackedStringArray(["model", "places", _level]), func(code: int, out: String) -> void:
		_props.clear()
		if code == 0:
			for line in out.split("\n", false):
				var p := line.strip_edges().split("\t")
				if p.size() < 4:
					continue
				_props.append({"id": int(p[0]), "mid": _vec(p[1]), "size": _vec(p[2]), "shapes": int(p[3])})
		_selected = -1
		_fill_tree()
		if pick >= 0:
			_select(pick)
		else:
			_set_editable(false)
			_inspect())


static func _vec(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO


func move_of(id: int) -> Array:
	var m = (_moves.get(_level, {}) as Dictionary).get(str(id))
	return m if m is Array and m.size() >= 4 else [0.0, 0.0, 0.0, 0.0]


func is_moved(id: int) -> bool:
	return (_moves.get(_level, {}) as Dictionary).has(str(id))


static func _fmt(v: Vector3) -> String:
	return "%.1f, %.1f, %.1f" % [v.x, v.y, v.z]


func _fill_tree() -> void:
	tree.clear()
	var root := tree.create_item()
	var n := 0
	for p: Dictionary in _props:
		var moved := is_moved(p["id"])
		if moved_only.button_pressed and not moved:
			continue
		var it := tree.create_item(root)
		it.set_text(0, "Object %d" % p["id"])
		it.set_metadata(0, p["id"])
		it.set_text(1, _fmt(p["mid"]))
		it.set_text(2, _fmt(p["size"]))
		it.set_tooltip_text(0, "Object %d: %d part(s). Double-click to see it in the Models screen" % [p["id"], p["shapes"]])
		if moved:
			var m := move_of(p["id"])
			it.set_text(3, "%.2f, %.2f, %.2f  %d°" % [m[0], m[1], m[2], int(m[3])])
			for c in 4:
				it.set_custom_color(c, CHANGED_COLOR)
		if p["id"] == _selected:
			it.select(0)
		n += 1
	var k: int = (_moves.get(_level, {}) as Dictionary).size()
	count_label.text = "%s: %d props, %d moved." % [_level, _props.size(), k]
	map.queue_redraw()


func _select(id: int) -> void:
	_selected = id
	var m := move_of(id)
	spins["x"].value = m[0]
	spins["y"].value = m[1]
	spins["z"].value = m[2]
	spins["turn"].value = m[3]
	_set_editable(true)
	var it := tree.get_root().get_first_child() if tree.get_root() else null
	while it:
		if it.get_metadata(0) == id and not it.is_selected(0):
			it.select(0)
			tree.scroll_to_item(it)
		it = it.get_next()
	map.queue_redraw()
	_inspect()


func _apply() -> void:
	if _selected < 0:
		return
	var m := move_of(_selected)
	var by := Vector3(spins["x"].value - m[0], spins["y"].value - m[1], spins["z"].value - m[2])
	var turn: float = spins["turn"].value - m[3]
	var args := PackedStringArray(["model", "move", _level, str(_selected)])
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
			if keep >= 0:
				_select(keep)
			get_tree().call_group("models_screen", "_load_moves")
			Global.log_message("%s: the moved copy of the level is in the game's mods folder." % _level)))


func _open_in_models() -> void:
	if _selected < 0:
		return
	Global.main_screen_requested.emit("Models")
	get_tree().call_group("models_screen", "show_object", _level, str(_selected), "Object %d" % _selected)


func _inspect() -> void:
	if _level == "":
		return
	var level := _level
	var sections := []
	if _selected >= 0:
		var p: Dictionary = {}
		for x: Dictionary in _props:
			if x["id"] == _selected:
				p = x
		var m := move_of(_selected)
		sections.append({"name": "Prop", "rows": [["Level", _level], ["Object", str(_selected)], ["Parts", str(p.get("shapes", 0))],
			["Middle (m)", _fmt(p.get("mid", Vector3.ZERO)), "Where the game has it (X, Y, Z up)"],
			["Size (m)", _fmt(p.get("size", Vector3.ZERO)), "How far its parts spread; a large one is a group of things"],
			["Moved by", "%.2f, %.2f, %.2f" % [m[0], m[1], m[2]] if is_moved(_selected) else "Not moved"],
			["Turned", "%d°" % int(m[3])]]})
	sections.append({"name": "Links", "buttons": [
		["Open in Models", _open_in_models, "This prop in 3D, with its textures and export"],
		["View the Level", func() -> void:
			Global.main_screen_requested.emit("Levels")
			get_tree().call_group("levels_screen", "open_level", level),
			"The whole level in 3D (its scenery; moved props show in the game)"],
		["Textures of the Level", func() -> void:
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % level, 0, ""),
			"The textures of this level's characters and props"]]})
	Global.inspect_info({"title": ("Object %d" % _selected) if _selected >= 0 else _level, "sections": sections}, self)


## The level seen from above: each prop's footprint, the picked one bright, moved ones amber with a line from
## where the game has them.
class Map extends Control:
	var screen
	var _rects := []   # [Rect2 on screen, id]

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.11))
		_rects.clear()
		var props: Array = screen._props
		if props.is_empty():
			return
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p: Dictionary in props:
			var mid: Vector3 = p["mid"]
			var half := Vector2(p["size"].x, p["size"].y) / 2
			lo = lo.min(Vector2(mid.x, mid.y) - half)
			hi = hi.max(Vector2(mid.x, mid.y) + half)
		var span := (hi - lo).max(Vector2(1, 1))
		var pad := 12.0
		var k := minf((size.x - 2 * pad) / span.x, (size.y - 2 * pad) / span.y)
		var off := (size - span * k) / 2
		var to_screen := func(v: Vector2) -> Vector2: return Vector2(off.x + (v.x - lo.x) * k, size.y - off.y - (v.y - lo.y) * k)
		# big groups first, so small props draw on top and can be clicked
		var order := props.duplicate()
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["size"].x * a["size"].y > b["size"].x * b["size"].y)
		for p: Dictionary in order:
			var id: int = p["id"]
			var mid: Vector3 = p["mid"]
			var half := Vector2(p["size"].x, p["size"].y) / 2
			var a: Vector2 = to_screen.call(Vector2(mid.x, mid.y) - half)
			var b: Vector2 = to_screen.call(Vector2(mid.x, mid.y) + half)
			var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()).grow(2)
			var moved: bool = screen.is_moved(id)
			var picked: bool = id == screen._selected
			var col := CHANGED_COLOR if moved else Color(0.55, 0.7, 0.95)
			draw_rect(r, Color(col, 0.18 if picked else 0.06))
			draw_rect(r, Color(col, 1.0 if picked else 0.45), false, 2.0 if picked else 1.0)
			var c: Vector2 = to_screen.call(Vector2(mid.x, mid.y))
			if moved:
				var m: Array = screen.move_of(id)
				var to: Vector2 = to_screen.call(Vector2(mid.x + m[0], mid.y + m[1]))
				draw_line(c, to, CHANGED_COLOR, 2.0)
				draw_circle(to, 4.0, CHANGED_COLOR)
			draw_circle(c, 3.0, col)
			if picked or r.size.x > 40:
				draw_string(get_theme_default_font(), c + Vector2(5, -5), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
			_rects.append([r, id])
		var lab := "%.0f m across" % span.x
		draw_string(get_theme_default_font(), Vector2(8, size.y - 8), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.5))

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# the smallest footprint under the mouse
			var best := -1
			var area := INF
			for x: Array in _rects:
				var r: Rect2 = x[0]
				if r.has_point(mb.position) and r.get_area() < area:
					area = r.get_area()
					best = x[1]
			if best >= 0:
				screen._select(best)
