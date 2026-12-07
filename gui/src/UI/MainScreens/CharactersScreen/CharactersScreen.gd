## The Characters main screen: pick a character and see everything that belongs to it in one place: the model
## (turning, in 3D), the levels it appears in and its variants, its textures, its voice lines and the scripts that
## name it. Each item links to the screen that edits it.
extends HSplitContainer

const ModelsScreen := preload("res://src/UI/MainScreens/ModelsScreen/ModelsScreen.gd")
const Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const Links := preload("res://src/Classes/Links.gd")
const ViewControls := preload("res://src/Classes/ViewControls.gd")
const ViewerCamera := preload("res://src/UI/MainScreens/LevelViewer/ViewerCamera.gd")
## a weapon's name in the scripts -> words its sounds' descriptions and files use
const WEAPON_WORDS := {"shotgundouble": ["shotgun"], "tommygun": ["tommy", "thompson", "machine gun"], "springfieldrifle": ["rifle", "springfield"],
	"coltrevolver": ["revolver"], "coltsemi": ["colt", "pistol"], "knife": ["knife"], "axe": ["axe"], "nightstick": ["nightstick", "baton"],
	"torch": ["torch"], "claws": ["claw"], "deeponestaff": ["staff"], "whistle": ["whistle"], "fist": ["punch"]}
const CHANGED_COLOR := Color("ffd07b")
const THUMB := 72

## base name -> {"variants": [[archive, id, label, tris, detail], ...]}
var _chars := {}
## base name -> [[file, id, level, label], ...] from the texture index
var _tex := {}
var _loaded := false
var _current := ""
var _variant: Array = []
var _model: Node3D
var _replaced := {}   # "file|id" -> true
## base name -> the names the scripts give characters that use its models (AddCharacter): many story characters
## have no model of their own (one uses the Inmate's, another a Marine's), so the list finds them by these too
var _aliases := {}
var _aliases_work := ""

var filter_edit: LineEdit
var char_list: ItemList
var title_label: Label
var status_label: Label
var variants: Tree
var viewport: SubViewport
var camera: ViewerCamera
var world_root: Node3D
var spin: Node3D
var tabs: TabContainer
var tex_list: ItemList
var voice_list: ItemList
var script_list: ItemList
var sfx_list: ItemList
var spawn_list: ItemList
var _weapons := {}   # weapons the picked character's spawns are given (AddWeapon in their start scripts)

# Picking a character searched every script on disk twice (5000 files), freezing the screen each time. The scripts'
# text is read once per project into memory, and each character's search runs on a worker thread.
var _texts := {}          # work-relative path -> the script's text
var _texts_work := ""     # the work folder _texts was read from ("" : read again)
var _texts_lock := Mutex.new()
var _scan_id := 0         # the latest search: older results are dropped

# The model view: Turntable (the model turns), fixed views, and a free camera (drag to orbit, right or middle drag
# to pan, wheel to zoom). Dragging in any view switches to the free camera.
const VIEWS := ["Turntable", "Front", "Face Close-Up", "Three Quarter", "Side", "Back", "Top", "Free Camera"]
var view_menu: OptionButton
var _view := 0
var _box := AABB()        # the framed part of the model, centred on the origin
var _yaw := 0.0
var _pitch := 0.0
var _dist := 3.0
var _target := Vector3.ZERO
var _dragging := 0        # the mouse button held over the view


func _ready() -> void:
	add_to_group("characters_screen")
	var sc := 1.0   # sizes are in the window's own units: the window scales them (content_scale_factor)
	# ---- left: the characters
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 210 * sc
	add_child(left)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter characters"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill_chars())
	left.add_child(filter_edit)
	char_list = ItemList.new()
	char_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	char_list.item_selected.connect(func(i: int) -> void: show_character(char_list.get_item_metadata(i)))
	left.add_child(char_list)
	# ---- right: the character
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", int(22 * sc))
	title_label.text = "Characters"
	right.add_child(title_label)
	status_label = Label.new()
	status_label.modulate = Color(1, 1, 1, 0.7)
	right.add_child(status_label)
	var split := VSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(split)
	var top := HSplitContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.custom_minimum_size.y = 220 * sc
	split.add_child(top)
	var view_box := VBoxContainer.new()
	view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(view_box)
	var bar := HBoxContainer.new()
	view_box.add_child(bar)
	var vl := Label.new()
	vl.text = "View"
	bar.add_child(vl)
	view_menu = OptionButton.new()
	for v: String in VIEWS:
		view_menu.add_item(v)
	view_menu.tooltip_text = "How the model is shown. In the view, as in Levels: middle (or left) drag orbits, Shift + middle drag pans, the wheel zooms, hold the right button and W A S D Q E to fly, F to start over"
	view_menu.item_selected.connect(_set_view)
	bar.add_child(view_menu)
	bar.add_child(ViewControls.toggle())
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.custom_minimum_size = Vector2(160, 160) * sc
	vpc.tooltip_text = "The model of the variant picked on the right. As in Levels: middle (or left) drag orbits, Shift + middle drag pans, the wheel zooms, hold the right button and W A S D Q E to fly, F to start over. Double-click a variant to open it in the Models screen"
	vpc.gui_input.connect(_view_input)
	view_box.add_child(vpc)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	vpc.add_child(viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.12, 0.13)
	viewport.add_child(env)
	spin = Node3D.new()
	viewport.add_child(spin)
	world_root = Node3D.new()
	spin.add_child(world_root)
	camera = ViewerCamera.new()   # the Levels and Models screens' camera, so the free camera's controls are the same
	camera.look_speed = Global.get_number("levels_mouse_look", 1.0)
	viewport.add_child(camera)
	vpc.add_child(ViewControls.overlay(ViewControls.HELP.replace("Middle mouse: orbit", "Middle (or left) mouse: orbit")))
	vpc.mouse_exited.connect(func() -> void: camera.release())
	vpc.focus_mode = Control.FOCUS_CLICK
	variants = Tree.new()
	variants.columns = 3
	variants.hide_root = true
	variants.column_titles_visible = true
	variants.set_column_title(0, "Level")
	variants.set_column_title(1, "Variant")
	variants.set_column_title(2, "Triangles")
	variants.set_column_expand(2, false)
	variants.set_column_custom_minimum_width(0, int(130 * sc))
	variants.set_column_clip_content(0, true)
	variants.set_column_custom_minimum_width(2, int(90 * sc))
	variants.custom_minimum_size.x = 330 * sc
	variants.item_selected.connect(_on_variant_selected)
	variants.item_activated.connect(func() -> void: _open_in_models())
	top.add_child(variants)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size.y = 160 * sc
	split.add_child(tabs)
	tex_list = ItemList.new()
	tex_list.name = "Textures"
	tex_list.max_columns = 0
	tex_list.icon_mode = ItemList.ICON_MODE_TOP
	tex_list.fixed_icon_size = Vector2i(THUMB, THUMB) * sc
	tex_list.fixed_column_width = int((THUMB + 70) * sc)
	tex_list.max_text_lines = 2
	tex_list.same_column_width = true
	tex_list.tooltip_text = "Double-click to open the texture in the Textures screen, to replace it"
	tex_list.item_activated.connect(_open_texture)
	tabs.add_child(tex_list)
	voice_list = ItemList.new()
	voice_list.name = "Voice Lines"
	voice_list.tooltip_text = "Double-click to play. The Sounds screen replaces them"
	voice_list.tooltip_text = "Click for its links in the Inspector (play, replace, record, the scripts, the Sounds screen). Double-click to play"
	voice_list.item_activated.connect(func(i: int) -> void: Global.play_sound(voice_list.get_item_metadata(i)))
	voice_list.item_selected.connect(func(i: int) -> void: Global.select("sound", voice_list.get_item_metadata(i), self))
	tabs.add_child(voice_list)
	sfx_list = ItemList.new()
	sfx_list.name = "Sound Effects"
	sfx_list.tooltip_text = "Sounds the character's scripts play and the sounds of its weapons. Click for its links in the Inspector; double-click to play"
	sfx_list.item_activated.connect(func(i: int) -> void: Global.play_sound(sfx_list.get_item_metadata(i)))
	sfx_list.item_selected.connect(func(i: int) -> void: Global.select("sound", sfx_list.get_item_metadata(i), self))
	tabs.add_child(sfx_list)
	spawn_list = ItemList.new()
	spawn_list.name = "Spawns"
	spawn_list.tooltip_text = "Where the scripts put this character in the levels. Double-click to see the spot in the Levels screen; click for its links in the Inspector"
	spawn_list.item_activated.connect(func(i: int) -> void:
		var m: Array = spawn_list.get_item_metadata(i)
		Links.open_point(m[0], m[1]))
	spawn_list.item_selected.connect(func(i: int) -> void: _inspect_spawn(spawn_list.get_item_metadata(i)))
	tabs.add_child(spawn_list)
	script_list = ItemList.new()
	script_list.name = "Scripts"
	script_list.item_activated.connect(func(i: int) -> void:
		var m: Array = script_list.get_item_metadata(i)
		Global.open_script(m[0], m[1]))
	tabs.add_child(script_list)
	tabs.move_child(script_list, 2)   # Textures, Voice Lines, Scripts, Sound Effects, Spawns
	visibility_changed.connect(func() -> void: if visible and not _loaded: _load())
	Global.textures_changed.connect(func(_r: String) -> void: if _current != "": _load_changed(true))
	Global.project_changed.connect(func() -> void:
		_loaded = false
		_texts_work = "")
	Global.script_status_changed.connect(func() -> void: _texts_work = "")   # a script was saved or extracted again


func _process(delta: float) -> void:
	if _view == 0 and is_visible_in_tree() and _model != null:
		spin.rotate_y(delta * 0.5)


## A view from the View menu: the turntable, a fixed view or the free camera.
func _set_view(i: int) -> void:
	_view = i
	if view_menu.selected != i:
		view_menu.select(i)
	if _box.size == Vector3.ZERO:
		return
	var h := _box.size.y
	var r := maxf(_box.size.length() * 0.5, 0.3)
	var far := r / tan(deg_to_rad(20.0)) * 1.1
	_target = Vector3.ZERO
	if i != 7:
		spin.rotation = Vector3.ZERO
	match VIEWS[i]:
		"Turntable", "Front":
			_yaw = 0.0
			_pitch = -0.1
			_dist = far
		"Face Close-Up":
			# the head: near the top of the body, about a tenth of its height
			_target = Vector3(0, h * 0.5 - h * 0.08, 0)
			_yaw = 0.0
			_pitch = 0.0
			_dist = maxf(h * 0.18, 0.15) / tan(deg_to_rad(20.0))
		"Three Quarter":
			_yaw = deg_to_rad(40.0)
			_pitch = -0.15
			_dist = far
		"Side":
			_yaw = deg_to_rad(90.0)
			_pitch = 0.0
			_dist = far
		"Back":
			_yaw = PI
			_pitch = -0.1
			_dist = far
		"Top":
			_yaw = 0.0
			_pitch = deg_to_rad(-89.0)
			_dist = far
	_place_camera()


func _place_camera() -> void:
	camera.fov = 40.0
	var dir := Vector3(sin(_yaw) * cos(_pitch), -sin(_pitch), cos(_yaw) * cos(_pitch))
	camera.position = _target + dir * _dist
	camera.look_at(_target, Vector3.UP if absf(_pitch) < 1.5 else Vector3.FORWARD)
	camera.near = maxf(_dist * 0.01, 0.01)
	# the free camera goes on from here, orbiting the model
	camera.orbit_distance = _dist
	camera.fly_speed = clampf(_dist * 0.3, 0.25, 20.0)
	camera._sync_angles()


## The Levels screen's controls: middle drag orbits, Shift + middle drag pans, the wheel zooms, the right button held
## looks around and W A S D Q E fly; F frames the model again. Left drag orbits too. Any of these makes it the free camera.
func _view_input(event: InputEvent) -> void:
	if _box.size == Vector3.ZERO:
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		# the keys fly the camera: take them from a list, which would jump to names starting with W, A, S or D
		var f := get_viewport().gui_get_focus_owner()
		if f:
			f.release_focus()
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		# left drag orbits as the middle button does
		_dragging = MOUSE_BUTTON_LEFT if mb.pressed else 0
		if mb.pressed:
			_to_free()
		camera.handle_input(_as_middle(mb))
		return
	if mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_to_free()
	camera.handle_input(event)


static func _as_middle(mb: InputEventMouseButton) -> InputEventMouseButton:
	var m := mb.duplicate() as InputEventMouseButton
	m.button_index = MOUSE_BUTTON_MIDDLE
	m.shift_pressed = false
	return m


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_F and is_visible_in_tree() and _box.size != Vector3.ZERO \
			and get_viewport().gui_get_focus_owner() == null:
		_set_view(0)


## The free camera, from where the camera is now (the turntable's turn folded into the camera's angle).
func _to_free() -> void:
	if _view == 7:
		return
	if _view == 0:
		# the turntable's turn moves into the camera, so the model stays as it is on screen
		camera.global_transform = Transform3D(Basis(Vector3.UP, -spin.rotation.y), Vector3.ZERO) * camera.global_transform
		spin.rotation = Vector3.ZERO
		camera._sync_angles()
	_view = 7
	view_menu.select(7)


var _queue: Array = []   # [args, on_done] waiting for dcotemod to be free


## Runs dcotemod, or queues the run while it is busy (picking a character starts several at once).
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

func _load() -> void:
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_loaded = true
	status_label.text = "Reading the characters of every level..."
	_run(PackedStringArray(["model", "list", "--all"]), _on_models)


func _on_models(code: int, out: String) -> void:
	_chars.clear()
	if code != 0:
		_loaded = false
		status_label.text = "Could not list the levels. See the Output panel."
		return
	var tri_re := RegEx.create_from_string("(\\d+) triangles")
	for l in out.split("\n", false):
		var tab := l.find("\t")
		if tab < 0:
			continue
		var archive := l.left(tab)
		var t := l.substr(tab + 1).strip_edges()
		var id := t.get_slice(" ", 0)
		if not (id.begins_with("c") and id.substr(1).is_valid_int()):
			continue
		var rest := t.substr(id.length()).strip_edges()
		var label := rest.split("  ", false)[0] if rest != "" else "Character " + id.substr(1)
		var m := tri_re.search(t)
		var base := ModelsScreen.character_name(label)
		if not _chars.has(base):
			_chars[base] = {"variants": []}
		_chars[base]["variants"].append([archive, id, label, int(m.get_string(1)) if m else 0, rest])
	_run(PackedStringArray(["texture", "index"]), _on_index)


func _on_index(code: int, out: String) -> void:
	_tex.clear()
	if code == 0:
		for l in out.split("\n", false):
			var p := l.strip_edges().split("\t")
			if p.size() < 5 or p[2] != "character":
				continue
			var label := p[4]
			var base := ModelsScreen.character_name(label.substr(label.find(" ") + 1) if label.find(" ") > 0 else label)
			if not _tex.has(base):
				_tex[base] = []
			var e := [p[0], int(p[1]), p[3], label]
			if not _tex[base].any(func(x: Array) -> bool: return x[0] == e[0] and x[1] == e[1]):
				_tex[base].append(e)
	if Global.sound_info.is_empty():
		Global.load_sound_info()
	_fill_chars()
	status_label.text = "%d characters. Pick one on the left." % _chars.size()
	_scan_aliases()
	var wanted := Global.cmd_arg("character")   # --character=<name>[,<name>...] (testing): each in turn, 3 s apart
	if wanted != "":
		var names := wanted.split(",")
		show_character(names[0])
		for k in range(1, names.size()):
			await get_tree().create_timer(3.0).timeout
			show_character(names[k])
		if Global.cmd_arg("char-tab") != "":   # --char-tab=N: that tab, its first item picked (testing)
			tabs.current_tab = int(Global.cmd_arg("char-tab"))
			var l := tabs.get_current_tab_control() as ItemList
			if l and l.item_count > 0:
				l.select(0)
				l.item_selected.emit(0)
	elif _current != "":
		show_character(_current)


func _fill_chars() -> void:
	char_list.clear()
	var f := filter_edit.text.strip_edges()
	var names := _chars.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for n: String in names:
		var also: Array = _aliases.get(n, [])
		var as_name := ""   # the script name the filter found it by
		if f != "" and not n.containsn(f):
			var hit: Array = also.filter(func(a: String) -> bool: return a.containsn(f))
			if hit.is_empty():
				continue
			as_name = hit[0]
		var levels := {}
		for v: Array in _chars[n]["variants"]:
			levels[v[0]] = true
		var i := char_list.add_item("%s  (%d)%s" % [n, levels.size(), "  as " + as_name if as_name != "" else ""])
		char_list.set_item_metadata(i, n)
		char_list.set_item_tooltip(i, "%s: %d model(s) in %d level(s)%s" % [n, _chars[n]["variants"].size(), levels.size(),
			"
In the scripts: " + ", ".join(also.slice(0, 12)) + (" and %d more" % (also.size() - 12) if also.size() > 12 else "") if not also.is_empty() else ""])
		if n == _current:
			char_list.select(i)


# ---- one character -----------------------------------------------------------------------------

## Shows a character by its base name ("Cultist"), or by a name the scripts give one ("Henry"); from other
## screens too.
func show_character(name: String) -> void:
	filter_edit.text = ""   # a link from another screen: the list shows the character whatever was searched
	if not _loaded or _chars.is_empty():
		_current = name   # shown when the list is read (_on_index), also when it is being read now
		if not _loaded:
			_load()
		return
	if not _chars.has(name):
		for n: String in _chars:
			if n.nocasecmp_to(name) == 0:
				name = n
	if not _chars.has(name):
		for n: String in _aliases:
			if (_aliases[n] as Array).any(func(a: String) -> bool: return a.nocasecmp_to(name) == 0):
				name = n
	if not _chars.has(name):
		status_label.text = "No character called %s." % name
		return
	_current = name
	_fill_chars()
	title_label.text = name
	var vs: Array = _chars[name]["variants"]
	variants.clear()
	var root := variants.create_item()
	var first: TreeItem = null
	for v: Array in vs:
		var it := variants.create_item(root)
		it.set_text(0, v[0])
		it.set_text(1, String(v[2]).trim_prefix(name).strip_edges() if String(v[2]).begins_with(name + " ") else v[2])
		it.set_text(2, str(v[3]))
		it.set_tooltip_text(1, "%s %s: %s" % [v[0], v[1], v[4]])
		it.set_metadata(0, v)
		if first == null:
			first = it
	_fill_voice(name)
	_scan_character(name)
	_load_changed()
	if first:
		first.select(0)   # loads its model and textures
	else:
		_inspect()


func _on_variant_selected() -> void:
	var it := variants.get_selected()
	if it == null:
		return
	_variant = it.get_metadata(0)
	_show_model(_variant[0], _variant[1])
	_fill_textures()
	_inspect()


func _open_in_models() -> void:
	if _variant.is_empty():
		return
	Global.main_screen_requested.emit("Models")
	get_tree().call_group("models_screen", "show_object", _variant[0], _variant[1], _variant[2])


func _speaker(name: String) -> String:
	return "Player (Jack)" if name == "Jack" else name


func _fill_voice(name: String) -> void:
	voice_list.clear()
	var sp := _speaker(name)
	var rows := []
	for rel: String in Global.sound_info:
		var info: Dictionary = Global.sound_info[rel]
		if (str(info.get("speaker", "")).split(", ", false) as PackedStringArray).has(sp):
			rows.append([float(info.get("order", 1e9)), rel, str(info.get("text", ""))])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for r: Array in rows:
		var text: String = r[2] if r[2] != "" else r[1].get_file()
		var i := voice_list.add_item(text)
		voice_list.set_item_metadata(i, r[1])
		voice_list.set_item_tooltip(i, r[1])
		if Global.is_sound_replaced(r[1]):
			Global.mark_changed_item(voice_list, i)
	tabs.set_tab_title(1, "Voice Lines (%d)" % rows.size())


## The scripts that name the character, where they spawn it, and the sounds they play: searched on a worker thread
## (the scripts' text read once per project), shown when done.
func _scan_character(name: String) -> void:
	_scan_id += 1
	script_list.clear()
	spawn_list.clear()
	sfx_list.clear()
	_weapons.clear()
	if not Global.is_extracted():
		script_list.add_item("Shown once the game's scripts are copied into the project.")
		spawn_list.add_item("Shown once the game's scripts are copied into the project.")
		tabs.set_tab_title(2, "Scripts (0)")
		tabs.set_tab_title(4, "Spawns (0)")
		_script_sounds = {}
		_fill_sfx()
		return
	script_list.add_item("Searching the scripts...")
	spawn_list.add_item("Searching the scripts...")
	var classes := {}
	var crx := RegEx.create_from_string("class (\\d+)")
	for v: Array in _chars[name]["variants"]:
		var m := crx.search(String(v[4]))
		if m:
			classes[int(m.get_string(1))] = true
	WorkerThreadPool.add_task(_scan.bind(_scan_id, name, classes, Global.work_dir()))


## The names the scripts give characters (AddCharacter), by the model they use: read once per project, on a worker
## thread. A model is made in the same level folder (CreateModel(name, class, variant)), so the class finds the
## character on the list. Numbered names (Hybrid12) are kept once, without the number.
func _scan_aliases() -> void:
	var work := Global.work_dir()
	if _aliases_work == work or not DirAccess.dir_exists_absolute(work.path_join("src")):
		return
	_aliases_work = work
	var by_class := {}   # class -> base names
	for n: String in _chars:
		var crx := RegEx.create_from_string("class (\\d+)")
		for v: Array in _chars[n]["variants"]:
			var m := crx.search(String(v[4]))
			if m:
				by_class[int(m.get_string(1))] = by_class.get(int(m.get_string(1)), []) + [n]
	WorkerThreadPool.add_task(_find_aliases.bind(work, by_class))


func _find_aliases(work: String, by_class: Dictionary) -> void:
	var texts := _scripts_text(work)
	var rx_create := RegEx.create_from_string(_rx_create.get_pattern())
	var rx_add := RegEx.create_from_string("AddCharacter\\(\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*)\"")
	var rx_num := RegEx.create_from_string("[\\d_]+$")
	var models := {}   # "level|model name" -> class
	for rel: String in texts:
		var text: String = texts[rel]
		if text.contains("CreateModel("):
			for cm in rx_create.search_all(text):
				models[Markers.level_folder_of(rel).to_lower() + "|" + cm.get_string(1).to_lower()] = int(cm.get_string(2))
	var out := {}   # base name -> {script name: true}
	for rel: String in texts:
		var text: String = texts[rel]
		if not text.contains("AddCharacter("):
			continue
		for am in rx_add.search_all(text):
			var cls: int = models.get(Markers.level_folder_of(rel).to_lower() + "|" + am.get_string(2).to_lower(), -1)
			var who := rx_num.sub(am.get_string(1), "")
			if who == "":
				continue
			for n: String in by_class.get(cls, []):
				if n.replace(" ", "").nocasecmp_to(who) == 0:
					continue
				if not out.has(n):
					out[n] = {}
				out[n][who] = true
	_aliases_done.call_deferred(work, out)


func _aliases_done(work: String, out: Dictionary) -> void:
	if work != Global.work_dir():
		return
	_aliases.clear()
	for n: String in out:
		var names: Array = out[n].keys()
		names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		_aliases[n] = names
	_fill_chars()
	if Global.cmd_arg("character-filter") != "":   # --character-filter=<text>: type it in the filter (testing)
		filter_edit.text = Global.cmd_arg("character-filter")
		_fill_chars()


## The scripts' text, read once per work folder (on the worker thread).
func _scripts_text(work: String) -> Dictionary:
	_texts_lock.lock()
	if _texts_work != work:
		var texts := {}
		for rel: String in _scripts_under(work, ""):
			texts[rel] = TextCodec.decode_1252(FileAccess.get_file_as_bytes(work.path_join(rel)))
		_texts = texts
		_texts_work = work
	var t := _texts
	_texts_lock.unlock()
	return t


## On a worker thread: everything the lists need, as plain data, handed to _scan_done.
func _scan(id: int, name: String, classes: Dictionary, work: String) -> void:
	var texts := _scripts_text(work)
	var out := {"scripts": [], "sounds": {}, "spawns": [], "weapons": {}}
	var re := RegEx.create_from_string("(?i)\\b" + name.replace(" ", "\\s*") + "\\w*")
	var rx_sound := RegEx.create_from_string(_rx_sound.get_pattern())
	var rx_create := RegEx.create_from_string(_rx_create.get_pattern())
	var rx_add := RegEx.create_from_string(_rx_add.get_pattern())
	var rx_weapon := RegEx.create_from_string(_rx_weapon.get_pattern())
	var rels := texts.keys()
	rels.sort()
	for rel: String in rels:
		if id != _scan_id:
			return   # another character was picked
		var text: String = texts[rel]
		var m := re.search(text)
		if m != null:
			out["scripts"].append([rel, text.left(m.get_start()).count("\n") + 1, re.search_all(text).size()])
			for sm in rx_sound.search_all(text):
				var srel := Links.sound_rel(sm.get_string(1))
				if srel.begins_with("SFX/"):
					out["sounds"][srel] = rel
		if classes.is_empty() or not text.contains("AddCharacter("):
			continue
		var models := {}
		for cm in rx_create.search_all(text):
			models[cm.get_string(1)] = int(cm.get_string(2))
		for am in rx_add.search_all(text):
			if not classes.has(int(models.get(am.get_string(2), -1))):
				continue
			var who := am.get_string(1)
			var start := Links.script_path(am.get_string(3))
			var level := Markers.level_folder_of(rel)
			var found := false
			if start != "":
				var st: String = texts.get(start, "")
				for w in rx_weapon.search_all(st):
					out["weapons"][w.get_string(1).to_lower()] = true
				for p: Dictionary in Markers.points_of(st.split("\n"), start):
					if p["kind"] == "character":
						out["spawns"].append([who, level, start, p["pos"], p["line"], rel])
						found = true
						break
			if not found:
				out["spawns"].append([who, level, start, null, 0, rel])
	_scan_done.call_deferred(id, out)


func _scan_done(id: int, out: Dictionary) -> void:
	if id != _scan_id:
		return
	script_list.clear()
	for r: Array in out["scripts"]:
		var rel: String = r[0]
		var i := script_list.add_item("%s  (%d)" % [rel.get_file(), r[2]])
		script_list.set_item_metadata(i, [rel, r[1]])
		script_list.set_item_tooltip(i, "%s\nFirst at line %d. Double-click to open it there" % [rel, r[1]])
		if Global.modified.has(rel):
			Global.mark_changed_item(script_list, i)
	tabs.set_tab_title(2, "Scripts (%d)" % out["scripts"].size())
	_script_sounds = out["sounds"]
	_weapons = out["weapons"]
	spawn_list.clear()
	for r: Array in out["spawns"]:
		var who: String = r[0]
		var level: String = r[1]
		var start: String = r[2]
		var rel: String = r[5]
		if r[3] != null:
			var pos: Vector3 = r[3]
			var i := spawn_list.add_item("%s  in %s  at %.1f, %.1f, %.1f m" % [who, level, pos.x / 100, pos.y / 100, pos.z / 100])
			spawn_list.set_item_metadata(i, [start, pos, who, rel])
			spawn_list.set_item_tooltip(i, "%s is added by %s and starts at this point (%s, line %d). Double-click to see it in the Levels screen" % [who, rel.get_file(), start.get_file(), r[4]])
			if Global.modified.has(start) or Global.modified.has(rel):
				Global.mark_changed_item(spawn_list, i)
		else:
			var i := spawn_list.add_item("%s  in %s  (no fixed start point)" % [who, level])
			spawn_list.set_item_metadata(i, [start if start != "" else rel, Vector3.ZERO, who, rel])
			spawn_list.set_item_tooltip(i, "%s is added by %s; its start script doesn't teleport it to a fixed point" % [who, rel.get_file()])
	tabs.set_tab_title(4, "Spawns (%d)" % out["spawns"].size())
	_fill_sfx()
	_inspect()


static var _rx_sound := RegEx.create_from_string("\"((?i:sound)[\\\\/][^\"]+\\.(?i:wav|ogg))\"")
static var _rx_create := RegEx.create_from_string("CreateModel\\(\\s*\"([^\"]*)\"\\s*,\\s*(\\d+)")
static var _rx_add := RegEx.create_from_string("AddCharacter\\(\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*\\.hfs)\"")
static var _rx_weapon := RegEx.create_from_string("AddWeapon\\(\\s*\\w+\\s*,\\s*\"([^\"]*)\"")
var _script_sounds := {}


## The sound effects the character's scripts play, then the sounds of its weapons (by the words of their
## descriptions and file names).
func _fill_sfx() -> void:
	sfx_list.clear()
	var rows := {}
	for srel: String in _script_sounds:
		rows[srel] = "Played by %s" % String(_script_sounds[srel]).get_file()
	for w: String in _weapons:
		for word: String in WEAPON_WORDS.get(w, [w]):
			for srel: String in Global.sound_info:
				if not srel.begins_with("SFX/") or rows.has(srel):
					continue
				var d := Global.sound_description(srel).to_lower()
				if d.contains(word) or srel.to_lower().contains(word):
					rows[srel] = "Weapon: %s" % w
	var keys := rows.keys()
	keys.sort()
	for srel: String in keys:
		var d := Global.sound_description(srel)
		var i := sfx_list.add_item("%s  %s" % [srel.get_file(), d if d != "" else ""])
		sfx_list.set_item_metadata(i, srel)
		sfx_list.set_item_tooltip(i, "%s\n%s" % [srel, rows[srel]])
		if Global.is_sound_replaced(srel):
			Global.mark_changed_item(sfx_list, i)
	tabs.set_tab_title(3, "Sound Effects (%d)" % keys.size())


## A spawn picked: the Inspector shows where it is, and links to the level, the scripts and the model.
func _inspect_spawn(m: Array) -> void:
	var start: String = m[0]
	var pos: Vector3 = m[1]
	var who: String = m[2]
	var by: String = m[3]
	var buttons := []
	if pos != Vector3.ZERO:
		buttons.append(["Show in Levels", func() -> void: Links.open_point(start, pos), "The level in 3D with this spawn point picked, to move it"])
	buttons.append(["Open %s" % by.get_file(), func() -> void: Global.open_script(by), "The script that adds %s (CreateModel, AddCharacter)" % who])
	if start != by:
		buttons.append(["Open %s" % start.get_file(), func() -> void: Global.open_script(start), "%s's start script: where it goes and what it does first" % who])
	buttons.append(["Open in Models", _open_in_models, "The picked variant in the Models screen"])
	var rows := [["Name", who, "What the scripts call it (GetCharacterByName)"], ["Level", Markers.level_folder_of(by)],
		["Added by", by.get_file()], ["Start script", start.get_file()]]
	if pos != Vector3.ZERO:
		rows.append(["At (m)", "%.2f, %.2f, %.2f" % [pos.x / 100, pos.y / 100, pos.z / 100], "The game's X, Y and Z (up)"])
	if not _weapons.is_empty():
		rows.append(["Weapons", ", ".join(_weapons.keys()), "What this character's start scripts give it (AddWeapon)"])
	Global.inspect_info({"title": who, "sections": [{"name": "Spawn", "rows": rows,
		"text": "Where %s appears when its script runs: when the level starts or when an event fires. Moving the point in the Levels screen rewrites its MakePoint." % who},
		{"name": "Links", "buttons": buttons}]}, self)


func _scripts_under(dir: String, rel: String) -> Array:
	var out := []
	var here := dir.path_join(rel)
	for f in DirAccess.get_files_at(here):
		if f.to_lower().ends_with(".hfs"):
			out.append(rel.path_join(f) if rel != "" else f)
	for d in DirAccess.get_directories_at(here):
		if not d.begins_with("_") and not d.begins_with("."):
			out += _scripts_under(dir, rel.path_join(d) if rel != "" else d)
	return out


## The textures of the picked variant's level, with thumbnails.
func _fill_textures() -> void:
	tex_list.clear()
	var level: String = _variant[0] if not _variant.is_empty() else ""
	var mine: Array = _tex.get(_current, []).filter(func(e: Array) -> bool: return String(e[2]).nocasecmp_to(level) == 0)
	if mine.is_empty():
		mine = _tex.get(_current, [])
	var by_file := {}
	for e: Array in mine:
		var i := tex_list.add_item("%s\n#%d" % [String(e[3]).substr(String(e[3]).find(" ") + 1), e[1]])
		tex_list.set_item_metadata(i, e)
		tex_list.set_item_tooltip(i, "%s #%d (%s)" % [e[0], e[1], e[3]])
		if _replaced.has("%s|%d" % [e[0], e[1]]):
			Global.mark_changed_item(tex_list, i)
		if not by_file.has(e[0]):
			by_file[e[0]] = []
		by_file[e[0]].append(e[1])
	tabs.set_tab_title(0, "Textures (%d)" % mine.size())
	for file: String in by_file:
		var ids: Array = by_file[file]
		var dir := ProjectSettings.globalize_path("user://cache/characters/" + file.get_file().get_basename())
		var missing := ids.filter(func(id: int) -> bool: return not FileAccess.file_exists(dir.path_join("%d.png" % id)))
		if missing.is_empty():
			_set_thumbs(file, dir)
		else:
			DirAccess.make_dir_recursive_absolute(dir)
			_run(PackedStringArray(["texture", "export", file, "--out", dir, "--ids", ",".join(PackedStringArray(missing.map(func(x: int) -> String: return str(x))))]),
				func(_code: int, _out: String) -> void: _set_thumbs(file, dir))


func _set_thumbs(file: String, dir: String) -> void:
	for i in tex_list.item_count:
		var e: Array = tex_list.get_item_metadata(i)
		if e[0] != file:
			continue
		var p := dir.path_join("%d.png" % e[1])
		if FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img:
				tex_list.set_item_icon(i, ImageTexture.create_from_image(img))


func _open_texture(i: int) -> void:
	var e: Array = tex_list.get_item_metadata(i)
	Global.main_screen_requested.emit("Textures")
	get_tree().call_group("textures_screen", "show_file", e[0], 1, _current)


## Which textures are replaced (dcotemod texture changed), to mark them.
func _load_changed(clear := false) -> void:
	_run(PackedStringArray(["texture", "changed"]), func(code: int, out: String) -> void:
		_replaced.clear()
		if code == 0:
			for l in out.split("\n", false):
				var k := l.strip_edges()   # "Resources\Xbox\01_HOUSE.pc.xbd|57"
				if k.contains("|"):
					_replaced[k] = true
		# the cached thumbnails may show the old picture
		var root := ProjectSettings.globalize_path("user://cache/characters")
		if clear and DirAccess.dir_exists_absolute(root):
			for d in DirAccess.get_directories_at(root):
				for f in DirAccess.get_files_at(root.path_join(d)):
					DirAccess.remove_absolute(root.path_join(d).path_join(f))
		if not _variant.is_empty():
			_fill_textures())


# ---- the model ---------------------------------------------------------------------------------

func _show_model(archive: String, id: String) -> void:
	var path := ProjectSettings.globalize_path("user://cache/models/%s/%s_%s.glb" % [ModelsScreen.CACHE_VERSION, archive, id])
	if FileAccess.file_exists(path):
		_load_model(path)
		return
	status_label.text = "Converting the model..."
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_run(PackedStringArray(["model", "export", archive, id, "--out", path]), func(code: int, _out: String) -> void:
		if code == 0:
			_load_model(path)
		else:
			status_label.text = "Converting failed. See the Output panel.")


func _load_model(path: String) -> void:
	if _model:
		_model.queue_free()
		_model = null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		status_label.text = "Could not load the model."
		return
	_model = doc.generate_scene(state)
	# measure the model where it is, not where the last one was moved and turned to
	spin.rotation = Vector3.ZERO
	world_root.position = Vector3.ZERO
	world_root.add_child(_model)
	var boxes: Array[AABB] = []
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var textured := false
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				if m.albedo_texture == null:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color.a = 0.0
				else:
					textured = true
		if textured:
			boxes.append(world_root.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb())
	status_label.text = "%s in %s" % [_variant[2], _variant[0]] if not _variant.is_empty() else ""
	var mine := _model
	_model.visible = false   # hidden until framed, so it does not show off to the side for a frame first
	await get_tree().process_frame
	if mine == _model:   # not replaced by another character meanwhile
		_frame(boxes)
		_model.visible = true


## Fits the biggest group of parts near each other (a character's body sits at the origin, rigid parts where it
## stands), turning about its centre.
func _frame(boxes: Array[AABB]) -> void:
	if boxes.is_empty() or _model == null:
		return
	var best: Array[AABB] = []
	for a in boxes:
		var group: Array[AABB] = []
		for b in boxes:
			if a.get_center().distance_to(b.get_center()) <= 4.0:
				group.append(b)
		if group.size() > best.size():
			best = group
	var box := best[0]
	for b in best:
		box = box.merge(b)
	spin.rotation = Vector3.ZERO
	world_root.position = -box.get_center()
	_box = AABB(box.position - box.get_center(), box.size)
	_set_view(0 if _view == 7 else _view)   # a new model: the free camera starts over from the turntable


# ---- the Inspector -----------------------------------------------------------------------------

func _inspect() -> void:
	if _current == "":
		return
	var vs: Array = _chars[_current]["variants"]
	var levels := {}
	for v: Array in vs:
		levels[v[0]] = true
	var rows := [["Models", str(vs.size()), "Variants over all levels"], ["Levels", str(levels.size())],
		["Textures", str(_tex.get(_current, []).size())], ["Voice lines", str(voice_list.item_count)]]
	if not _variant.is_empty():
		rows.append(["Picked", "%s %s" % [_variant[0], _variant[1]]])
		rows.append(["Triangles", str(_variant[3])])
	var name := _current
	var buttons := [
		["Open in Models", _open_in_models, "The picked variant in the Models screen, with export to glTF"],
		["Voice Lines in Sounds", func() -> void: Global.sound_filter_requested.emit("speaker", _speaker(name)),
			"The Sounds screen, filtered to this character's lines, to play or replace them"],
		["Textures in Textures", func() -> void:
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_file",
				"Resources\\Xbox\\%s.pc.xbd" % (_variant[0] if not _variant.is_empty() else ""), 1, name),
			"The Textures screen, showing this character's textures"],
	]
	# the Lore > Wiki page about this character, if there is one
	var lore: Dictionary = preload("res://src/Classes/LoreDb.gd").for_character(name)
	if not lore.is_empty():
		rows.push_front(["Who", String(lore.get("summary", "")), "From Lore > Wiki"])
		buttons.push_front(["Read in the Wiki: %s" % lore["title"], func() -> void:
			Global.main_screen_requested.emit("Wiki")
			get_tree().call_group("lore_screen", "open", String(lore["id"])), "The Lore > Wiki page, with links to the places and people around them"])
	if not _weapons.is_empty():
		rows.append(["Weapons", ", ".join(_weapons.keys()), "What the character's start scripts give it (AddWeapon)"])
	rows.append(["Spawns", str(spawn_list.item_count), "Where the scripts add it (the Spawns tab)"])
	var models := []
	for v: Array in vs.slice(0, 10):
		var vv := v
		models.append(["%s %s" % [vv[0], vv[1]], func() -> void:
			Global.main_screen_requested.emit("Models")
			get_tree().call_group("models_screen", "show_object", vv[0], vv[1], vv[2]), "%s in the Models screen" % vv[2]])
	Global.inspect_info({"title": _current, "sections": [{"name": "Character", "rows": rows},
		{"name": "Links", "buttons": buttons}, {"name": "Models (%d)" % vs.size(), "buttons": models}]}, self)
