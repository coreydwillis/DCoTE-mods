## The Models screen: the objects of each level's archive (props, doors, machinery, characters in their default
## pose), one at a time, in 3D. View only. dcotemod converts an object to glTF once (dcotemod model export) into the
## app's cache folder; Export glTF... saves a copy for Blender.
extends HSplitContainer

const CONTROLS := "Orbit: middle mouse\nPan: Shift + middle mouse\nZoom: mouse wheel\nFly: hold the right mouse button, W A S D Q E\nFrame the model: F"
## Bump when dcotemod converts models differently, so old conversions are not shown.
const CACHE_VERSION := "v9"
const ViewerCamera := preload("res://src/UI/MainScreens/LevelViewer/ViewerCamera.gd")
const Links := preload("res://src/Classes/Links.gd")

var _loaded := false
var _archives: PackedStringArray = []
var _last_stats: Array = []      # the open object's numbers, to show the Inspector again
var _moves := {}                 # level -> {prop id: [x, y, z metres, turn degrees]} (dcotemod model moves)
var _contents := {}              # archive -> [[group, id, label, detail], ...] once read
var _items := {}                 # archive -> {object id: [[id, label, triangles, tip], ...]} (dcotemod model items)
var _archive := ""
var _object := ""                # the id dcotemod model export takes: "5" for a prop
var _model: Node3D
var _object_label := ""
var _shown: Array[MeshInstance3D] = []   # the parts with a texture: what framing fits

const KINDS := ["Everything", "Props", "Characters", "Weapons", "Items", "Ammunition"]
const ANY := ""
## common.xbd: the objects every level shares, found by looking at them. Its group in the list says what it holds.
const COMMON := "common"
const COMMON_TITLE := "Weapons and Shared Objects"
const COMMON_NAMES := {
	"0": ["Player's Arm", "Jack's arm and hand as the player sees them"],
	"1": ["Weapons (in Hand)", "Every gun and melee weapon as the player holds it, with the hands that hold them"],
	"2": ["Weapons and Items (Other)", "More weapon parts and items the player can carry, with their effects"],
	"3": ["Health Screen Body", "The injured body, wounds and medical kits of the inventory's health screen"],
	"4": ["Empty Marker 4", "A point with no mesh (the game places something here)"],
	"5": ["Empty Marker 5", "A point with no mesh (the game places something here)"],
	"6": ["Ammunition Box", "The ammunition box the player picks up"],
}
## The group each common object is listed in, and what the kind filter calls it.
const COMMON_GROUPS := {"0": "Player", "1": "Weapons", "2": "Items", "3": "Player", "4": "Markers", "5": "Markers", "6": "Ammunition"}
## What one item of each common object is called (the files name none): "Weapon 3".
const COMMON_ITEM_WORDS := {"0": "Part", "1": "Weapon", "2": "Item", "6": "Ammunition"}
## Names for common's items, by item id: the files name none, so these were given by looking at each one (with the
## weapon names of the game's Weapons settings in mind). An item not listed keeps its number.
const COMMON_ITEM_NAMES := {
	"1.64": "Colt Revolver", "1.98": "Lightning Gun", "1.169": "Colt 1911 Pistol", "1.185": "Tommy Gun",
	"1.203": "Knife", "1.205": "Double-Barrelled Shotgun", "1.221": "Crowbar",
	"1.274": "Bullet 1", "1.275": "Bullet 2", "1.277": "Bullet 3", "1.279": "Bullet 4",
	"2.3": "Bottle", "2.7": "Welding Kit", "2.13": "Rat", "2.20": "Tommy Gun (Pickup)", "2.28": "Springfield Rifle (Pickup)",
	"2.36": "Knife (Pickup)", "2.38": "Crowbar (Pickup)", "2.43": "Colt 1911 Pistol (Pickup)",
}
## Words in the sound files' names for each kind of weapon, for the weapon sounds in the Inspector.
const WEAPON_SOUND_WORDS := ["gun", "shot", "rifle", "revolver", "pistol", "colt", "tommy", "thompson", "reload",
	"ammo", "bullet", "knife", "axe", "crowbar", "nightstick", "dynamite"]

var filter_edit: LineEdit
var level_filter: OptionButton
var kind_filter: OptionButton
var character_filter: OptionButton
var _pending := {}               # filter values asked for before the lists were filled: "level"/"character" -> value
var tree: Tree
var viewport_container: SubViewportContainer
var viewport: SubViewport
var camera: ViewerCamera
var world_root: Node3D
var overlay: Label
var status_label: Label
var export_button: Button
var _file_dialog: FileDialog


func _ready() -> void:
	add_to_group("models_screen")
	Global.textures_changed.connect(_on_textures_changed)
	split_offset = 0
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 260
	add_child(left)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter Models"
	filter_edit.tooltip_text = "Matches a level, a character's name or an object number"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill_tree())
	left.add_child(filter_edit)
	level_filter = _option(left, "Only this level")
	kind_filter = _option(left, "Props, characters or both")
	for k in KINDS:
		kind_filter.add_item(k)
	character_filter = _option(left, "Only this character, in every level that has it")
	tree = Tree.new()
	tree.hide_root = true
	tree.columns = 2
	tree.set_column_expand(1, false)
	tree.set_column_custom_minimum_width(1, 70)
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.item_selected.connect(_on_tree_selected)
	left.add_child(tree)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var bar := HBoxContainer.new()
	right.add_child(bar)
	var frame := Button.new()
	frame.text = "Frame (F)"
	frame.tooltip_text = "Fit the object in view"
	frame.pressed.connect(_frame)
	bar.add_child(frame)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	export_button = Button.new()
	export_button.text = "Export glTF..."
	export_button.tooltip_text = "Save the object as a .glb file for Blender (it is the game's art: keep it on your own PC)"
	export_button.disabled = true
	export_button.pressed.connect(_export)
	bar.add_child(export_button)

	viewport_container = SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_container.focus_mode = Control.FOCUS_CLICK
	right.add_child(viewport_container)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport_container.add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	viewport.add_child(we)
	world_root = Node3D.new()
	viewport.add_child(world_root)
	camera = ViewerCamera.new()
	camera.near = 0.02
	camera.far = 2000.0
	viewport.add_child(camera)
	var bottom := HBoxContainer.new()
	right.add_child(bottom)
	status_label = Label.new()
	status_label.theme_type_variation = &"DimLabel"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	status_label.text = "Open a level on the left and pick a prop or character."
	bottom.add_child(status_label)
	overlay = Label.new()
	overlay.theme_type_variation = &"DimLabel"
	overlay.text = "Controls (hover)"
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.tooltip_text = CONTROLS
	bottom.add_child(overlay)
	viewport_container.tooltip_text = CONTROLS
	viewport_container.gui_input.connect(_on_viewport_input)
	viewport_container.mouse_exited.connect(func() -> void: camera.release())

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.filters = PackedStringArray(["*.glb ; glTF binary"])
	_file_dialog.file_selected.connect(_on_export_file)
	add_child(_file_dialog)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load_archives())


func _on_viewport_input(event: InputEvent) -> void:
	# a click in the view takes the keyboard from the tree, so W, A, S, D, Q and E fly the camera instead of
	# jumping the tree to the next name that starts with that letter (as the Levels screen does)
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		viewport_container.grab_focus()
	if event is InputEventKey and event.pressed and event.keycode == KEY_F:
		_frame()
		return
	if camera.handle_input(event):
		viewport_container.accept_event()


func _run(args: PackedStringArray, on_done: Callable) -> void:
	while Global.is_busy():
		await Global.busy_changed
	Global.run(args + Global.game_args(), on_done, true)


func _option(parent: Control, tip: String) -> OptionButton:
	var o := OptionButton.new()
	o.tooltip_text = tip
	o.fit_to_longest_item = false
	o.item_selected.connect(func(_i: int) -> void: _fill_tree())
	parent.add_child(o)
	return o


## Every level's props and characters in one call (dcotemod model list --all), so the filters can search them all.
func _load_archives() -> void:
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_loaded = true
	status_label.text = "Reading the levels..."
	_run(PackedStringArray(["model", "list", "--all"]), func(code: int, out: String) -> void:
		_archives.clear()
		_contents.clear()
		if code != 0:
			_loaded = false
			status_label.text = "Could not list the levels. See the Output panel."
			return
		for l in out.split("\n", false):
			var tab := l.find("\t")
			if tab < 0:
				if l.strip_edges() != "" and not l.begins_with("Note"):
					_archives.append(l.strip_edges())
					_contents[l.strip_edges()] = []
				continue
			var a := l.left(tab)
			var e := _parse(l.substr(tab + 1))
			if not e.is_empty() and a == COMMON and COMMON_NAMES.has(e[1]):
				e[0] = COMMON_GROUPS.get(e[1], "Objects")
				e[2] = COMMON_NAMES[e[1]][0]
				e[4] = COMMON_NAMES[e[1]][1] + "\n" + e[4]
			if not e.is_empty() and _contents.has(a):
				_contents[a].append(e)
		for a in _contents:
			(_contents[a] as Array).sort_custom(func(x: Array, y: Array) -> bool: return _group_rank(x[0]) < _group_rank(y[0]) if x[0] != y[0] else x[1].naturalnocasecmp_to(y[1]) < 0)
		_fill_lists()
		_fill_tree()
		_load_moves()
		status_label.text = "Open a level on the left and pick a prop or character."
		# common's items first: an object with items is shown spread out
		if _contents.has(COMMON):
			_load_items(COMMON, _open_asked)
		else:
			_open_asked())


## Opens what was asked for before the lists were read (another screen's link, or a test's --model).
func _open_asked() -> void:
	if _pending.has("object"):
		var o: Array = _pending["object"]
		_pending.erase("object")
		show_object(o[0], o[1], o[2] if o.size() > 2 else "")
	var wanted := Global.cmd_arg("model")   # --model=<archive>:<id> (testing)
	if wanted != "":
		show_object(wanted.get_slice(":", 0), wanted.get_slice(":", 1))
	if Global.cmd_arg("model-character") != "":
		filter_character(Global.cmd_arg("model-character"))
	if Global.cmd_arg("model-shots") != "":   # --model-shots=<folder>: a picture of each item of common (testing)
		_model_shots.call_deferred(Global.cmd_arg("model-shots"))


## The items of an archive's objects (the weapons and pickups common.xbd keeps on top of each other), as rows under
## their object in the list.
func _load_items(a: String, then: Callable) -> void:
	_run(PackedStringArray(["model", "items", a]), func(code: int, out: String) -> void:
		if code != 0:
			then.call()
			return
		var by := {}
		var counts := {}
		for l in out.split("\n", false):
			var f := l.split("\t")
			if f.size() < 3 or not f[0].contains("."):
				continue
			var obj := f[0].get_slice(".", 0)
			var rest := f[0].ends_with(".rest")
			var word: String = COMMON_ITEM_WORDS.get(obj, "Item") if a == COMMON else "Item"
			counts[obj] = counts.get(obj, 0) + (0 if rest else 1)
			var label := "Everything Else" if rest else "%s %d" % [word, counts[obj]]
			if a == COMMON and COMMON_ITEM_NAMES.has(f[0]):
				label = COMMON_ITEM_NAMES[f[0]]
			var tip := ("What the object has besides its items (hands, arms, holders)" if rest
				else "One %s of object %s, on its own (node %s)" % [word.to_lower(), obj, f[3] if f.size() > 3 else "?"])
			if not by.has(obj):
				by[obj] = []
			by[obj].append([f[0], label, _thousands(int(f[1])), tip + "\nSize: %s m" % f[2].replace(",", " x ")])
		_items[a] = by
		_fill_tree()
		then.call(), )


## The order of the list's groups: a level's props, then its characters; common's weapons first.
static func _group_rank(g: String) -> int:
	var i := ["Props", "Characters", "Weapons", "Items", "Ammunition", "Player", "Markers"].find(g)
	return i if i >= 0 else 99


## One line of dcotemod model list: [group, id, label, triangles, detail], or [] for a note.
func _parse(line: String) -> Array:
	# "  3     12 nodes     4 shapes (4 normal)     812 triangles", or for a character
	# "c2    Cultist Variant #1  38 bones  2 parts  2410 triangles"
	var t := line.strip_edges()
	var id := t.get_slice(" ", 0)
	var tris := 0
	var m := RegEx.create_from_string("(\\d+) triangles").search(t)
	if m:
		tris = int(m.get_string(1))
	if id.is_valid_int():
		return ["Props", id, "Object " + id, _thousands(tris), t.substr(id.length()).strip_edges()]
	if id.begins_with("c") and id.substr(1).is_valid_int():
		var rest := t.substr(id.length()).strip_edges()
		var name := rest.split("  ", false)[0] if rest != "" else "Character " + id.substr(1)
		return ["Characters", id, name, _thousands(tris), rest]
	return []


## What the list calls an archive: a level's name, or for common.xbd what it holds.
static func archive_title(a: String) -> String:
	return COMMON_TITLE if a == COMMON else a


## A character's name without its variant ("Cultist Variant #1" -> "Cultist"), for the Character filter.
static func character_name(label: String) -> String:
	var n := label
	for cut in [" Variant", " #", " - "]:
		var k := n.find(cut)
		if k > 0:
			n = n.left(k)
	return n.strip_edges()


func _fill_lists() -> void:
	var lv := [["All Levels", ANY]]
	for a in _archives:
		lv.append(["%s (%d)" % [archive_title(a), _contents[a].size()], a])
	_set_items(level_filter, lv, "level")
	var names := {}
	for a in _archives:
		for e in _contents[a]:
			if e[0] == "Characters":
				var n := character_name(e[2])
				names[n] = names.get(n, 0) + 1
	var keys := names.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return x.naturalnocasecmp_to(y) < 0)
	var ch := [["All Characters", ANY]]
	for n in keys:
		ch.append(["%s (%d)" % [n, names[n]], n])
	_set_items(character_filter, ch, "character")


func _set_items(o: OptionButton, items: Array, which: String) -> void:
	var keep: String = o.get_item_metadata(o.selected) if o.selected >= 0 else ANY
	if _pending.has(which):
		keep = _pending[which]
		_pending.erase(which)
	o.clear()
	var sel := 0
	for i in items.size():
		o.add_item(items[i][0])
		o.set_item_metadata(i, items[i][1])
		if items[i][1] == keep:
			sel = i
	o.select(sel)


func _selected(o: OptionButton) -> String:
	return o.get_item_metadata(o.selected) if o.selected >= 0 and o.get_item_metadata(o.selected) != null else ANY


## Sets a filter from another screen: which is "level" or "character" (a name as the Character list shows it, or a
## speaker such as "Player (Jack)"). Clears the others so the result is not hidden.
func choose_filter(which: String, value: String) -> void:
	if which == "character":
		value = "Jack" if value.begins_with("Player") else character_name(value)
	filter_edit.text = ""
	kind_filter.select(KINDS.find("Characters") if which == "character" else 0)
	if which == "character":
		_choose(level_filter, ANY)
	else:
		_choose(character_filter, ANY)
	var o := character_filter if which == "character" else level_filter
	if not _choose(o, value):
		_pending[which] = value
	_fill_tree()
	if not _loaded:
		_load_archives()


func _choose(o: OptionButton, value: String) -> bool:
	for i in o.item_count:
		if o.get_item_metadata(i) == value:
			o.select(i)
			return true
	if value == ANY and o.item_count > 0:
		o.select(0)
	return value == ANY


func filter_character(name: String) -> void:
	choose_filter("character", name)


func filter_level(archive: String) -> void:
	choose_filter("level", archive)


## The tree: a row per level with its props and characters, as the filters allow.
func _fill_tree() -> void:
	tree.clear()
	var root := tree.create_item()
	var f := filter_edit.text.strip_edges()
	var want_level := _selected(level_filter)
	var want_kind: String = KINDS[kind_filter.selected] if kind_filter.selected > 0 else ""
	var want_char := _selected(character_filter)
	var narrowed := f != "" or want_kind != "" or want_char != ANY
	var shown := 0
	for a in _archives:
		if want_level != ANY and a != want_level:
			continue
		var level_matches := f != "" and (a.containsn(f) or archive_title(a).containsn(f))
		var rows: Array = []
		for e in _contents.get(a, []):
			if want_kind != "" and e[0] != want_kind:
				continue
			if want_char != ANY and (e[0] != "Characters" or character_name(e[2]) != want_char):
				continue
			if f != "" and not level_matches and not (e[2].containsn(f) or e[1] == f):
				continue
			rows.append(e)
		if narrowed and rows.is_empty():
			continue
		var level := tree.create_item(root)
		level.set_text(0, archive_title(a))
		if a == COMMON:
			level.set_tooltip_text(0, "common.xbd: the objects every level shares (weapons, the player's arm, pickups)")
		level.set_text(1, str(rows.size()))
		level.set_custom_color(1, Color(1, 1, 1, 0.5))
		level.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
		level.set_metadata(0, {"archive": a})
		level.collapsed = not (a == _archive or (narrowed and not level_matches) or want_level != ANY)
		var groups := {}
		for e in rows:
			if not groups.has(e[0]):
				var g := tree.create_item(level)
				g.set_selectable(0, false)
				g.set_selectable(1, false)
				g.set_custom_color(0, Color(1, 1, 1, 0.55))
				groups[e[0]] = [g, 0]
			groups[e[0]][1] += 1
			shown += 1
			var it := tree.create_item(groups[e[0]][0])
			it.set_text(0, e[2])
			it.set_text(1, e[3])
			it.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
			it.set_custom_color(1, Color(1, 1, 1, 0.5))
			it.set_tooltip_text(0, e[4])
			it.set_tooltip_text(1, e[4])
			it.set_metadata(0, {"archive": a, "id": e[1], "label": e[2]})
			if a == _archive and e[1] == _object:
				it.select(0)
			var items: Array = _items.get(a, {}).get(e[1], [])
			if not items.is_empty():
				it.set_tooltip_text(0, "%s\n\nShown with its %d items side by side: open one to see it alone" % [e[4], items.size()])
				it.collapsed = not (a == _archive and _object.get_slice(".", 0) == e[1])
			for ie: Array in items:
				var c := tree.create_item(it)
				c.set_text(0, ie[1])
				c.set_text(1, ie[2])
				c.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
				c.set_custom_color(1, Color(1, 1, 1, 0.5))
				c.set_tooltip_text(0, ie[3])
				c.set_metadata(0, {"archive": a, "id": ie[0], "label": "%s, %s" % [e[2], ie[1]]})
				if a == _archive and ie[0] == _object:
					c.select(0)
		for g: String in groups:
			(groups[g][0] as TreeItem).set_text(0, "%s (%d)" % [g, groups[g][1]])
	if narrowed and _loaded:
		status_label.text = "%d match%s." % [shown, "" if shown == 1 else "es"]


func _on_tree_selected() -> void:
	var it := tree.get_selected()
	if it == null or not (it.get_metadata(0) is Dictionary):
		return
	var m: Dictionary = it.get_metadata(0)
	if m.has("id"):
		_archive = m["archive"]
		_open_object(m["id"], m["label"])
	else:
		it.collapsed = not it.collapsed


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## Opens one object of an archive (the Textures screen's Used By list).
## title: a friendly name the link that led here knows (a prop has none of its own), or "".
func show_object(archive: String, id: String, title := "") -> void:
	if not _loaded:
		_pending["object"] = [archive, id, title]
		_load_archives()
		return
	_archive = archive
	_object = id
	# show it whatever the filters were: only its level
	filter_edit.text = ""
	kind_filter.select(0)
	_choose(character_filter, ANY)
	_choose(level_filter, archive)
	_fill_tree()
	for e in _contents.get(archive, []):
		if e[1] == id:
			_open_object(id, title if title != "" else e[2])
		for ie: Array in _items.get(archive, {}).get(e[1], []):
			if ie[0] == id:
				_open_object(id, title if title != "" else "%s, %s" % [e[2], ie[1]])


## A texture changed: drop the conversions that may show it, and convert the open object again.
func _on_textures_changed(rel: String) -> void:
	var file := rel.get_file().to_lower()
	var all := file == "common.pc.xbd"
	var archive := file.trim_suffix(".pc.xbd") if file.ends_with(".pc.xbd") else rel.replace("\\", "/").get_base_dir().get_file().to_lower()
	var dir := ProjectSettings.globalize_path("user://cache/models/" + CACHE_VERSION)
	for f in DirAccess.get_files_at(dir):
		if all or f.to_lower().begins_with(archive + "_"):
			DirAccess.remove_absolute(dir.path_join(f))
	if _object != "" and (all or _archive.to_lower() == archive):
		_open_object(_object, _object_label)


func _cache_path(id: String) -> String:
	return ProjectSettings.globalize_path("user://cache/models/%s/%s_%s.glb" % [CACHE_VERSION, _archive, id])


func _open_object(id: String, label: String) -> void:
	_object = id
	_object_label = label
	var path := _cache_path(id)
	if FileAccess.file_exists(path):
		_load(path)
		return
	status_label.text = "Converting %s..." % label
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var args := PackedStringArray(["model", "export", _archive, id, "--out", path])
	if _items.get(_archive, {}).has(id):
		args.append("--spread")   # its items side by side, not in a pile
	_run(args, func(code: int, _out: String) -> void:
		if code == 0:
			_load(path)
		else:
			status_label.text = "Converting failed. See the Output panel.")


func _load(path: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	var scene: Node3D = doc.generate_scene(state) if err == OK else null
	if _model:
		_model.queue_free()
		_model = null
	if scene == null:
		status_label.text = "Could not load the converted object (error %d)." % err
		export_button.disabled = true
		return
	_model = scene
	world_root.add_child(scene)
	_shown.clear()
	var tris := 0
	var verts := 0
	var meshes := 0
	var textures := {}
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		meshes += 1
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			verts += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			tris += idx.size() / 3
			var m := mesh.surface_get_material(s) as BaseMaterial3D
			if m:
				# the game bakes its lighting: draw the textures as they are
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				# surfaces with no texture are mostly invisible helpers (as in the Levels screen): hide them
				if m.albedo_texture == null:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color.a = 0.0
				else:
					textures[m.albedo_texture] = true
					if not _shown.has(mi):
						_shown.append(mi)
	export_button.disabled = false
	status_label.text = "%s, %s: %s triangles." % [_archive, _object_label, _thousands(tris)]
	await get_tree().process_frame
	_frame()
	_inspect(verts, tris, meshes, textures.size())


## The open object's details in the Inspector, and for a character, links to its voice lines and textures.
func _inspect(verts: int, tris: int, meshes: int, textures: int) -> void:
	_last_stats = [verts, tris, meshes, textures]
	var entry: Array = []
	for e in _contents.get(_archive, []):
		if e[1] == _object:
			entry = e
	var character := _object.begins_with("c")
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in _shown:
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var rows := [["Level", _archive], ["Kind", "Character" if character else "Prop"], ["Id", _object],
		["Vertices", _thousands(verts)], ["Triangles", _thousands(tris)], ["Meshes", str(meshes)],
		["Textures", str(textures), "Different textures drawn (diffuse only)"],
		["Size (m)", "%.2f x %.2f x %.2f" % [box.size.x, box.size.y, box.size.z], "Width x height x depth of the textured parts"]]
	if character and entry.size() > 4:
		var m := RegEx.create_from_string("(\\d+) bones").search(str(entry[4]))
		if m:
			rows.append(["Bones", m.get_string(1)])
	var sections := [{"name": "Model", "rows": rows}]
	var archive := _archive
	var sound_level := RegEx.create_from_string("_PT\\d+$").sub(archive, "")
	var buttons := []
	if character:
		var name := character_name(_object_label)
		var speaker := "Player (Jack)" if name == "Jack" else name
		buttons.append(["Character Page of " + name, func() -> void:
			Global.main_screen_requested.emit("Characters")
			get_tree().call_group("characters_screen", "show_character", name),
			"Everything about this character in one place: every level, textures, voice lines and scripts"])
		buttons.append(["Voice Lines of " + speaker, func() -> void: Global.sound_filter_requested.emit("speaker", speaker),
			"The Sounds screen, filtered to this character's lines (named characters only)"])
		buttons.append(["%s in Every Level" % name, func() -> void: choose_filter("character", name),
			"Filter this list to this character in every level"])
		buttons.append(["Textures of " + name, func() -> void:
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % archive, 1, name),
			"The textures this character uses (skins and normal maps), in %s.pc.xbd" % archive])
	else:
		buttons.append(["Textures of Object " + _object.get_slice(".", 0), func() -> void:
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % archive, 2, "o" + _object.get_slice(".", 0)),
			"The textures this prop uses"])
	if archive == COMMON:
		rows[0] = ["Level", "Shared (common)", "common.xbd and common.pc.xbd: loaded with every level"]
		var name: String = COMMON_NAMES.get(_object.get_slice(".", 0), [""])[0]
		if name.containsn("weapon") or name.containsn("ammunition"):
			sections.append(_weapon_sounds())
		sections.append({"name": "Links", "buttons": buttons})
		Global.inspect_info({"title": _object_label, "sections": sections}, self)
		return
	buttons.append(["Sounds of " + sound_level, func() -> void: Global.sound_filter_requested.emit("level", sound_level),
		"The Sounds screen, filtered to this level's sounds"])
	if not character:
		var obj := _object
		buttons.append(["Move It in the Level", func() -> void:
			Global.main_screen_requested.emit("Levels")
			get_tree().call_group("levels_screen", "open_prop", archive, obj),
			"The level in 3D with this prop picked, to move, turn or scale it"])
		sections.append(_placement_section())
	sections.append({"name": "Links", "buttons": buttons})
	Global.inspect_info({"title": _object_label, "sections": sections}, self)


func _on_sound_info_in() -> void:
	if _archive == COMMON and _last_stats.size() == 4:
		_inspect(_last_stats[0], _last_stats[1], _last_stats[2], _last_stats[3])


## The weapon sound effects (by their file names): each opens in the Sounds screen.
func _weapon_sounds() -> Dictionary:
	var found: Array[String] = []
	for rel: String in Global.sound_info:
		if not rel.begins_with("SFX/"):
			continue
		# SFX files are mostly numbered: their descriptions (from the game's sound banks and scripts) say what they are
		var n := (rel.get_file().get_basename() + " " + Global.sound_description(rel)).to_lower()
		for w: String in WEAPON_SOUND_WORDS:
			if n.contains(w):
				found.append(rel)
				break
	found.sort_custom(func(x: String, y: String) -> bool: return x.naturalnocasecmp_to(y) < 0)
	var b := []
	for rel in found.slice(0, 60):
		var d := Global.sound_description(rel)
		b.append([rel.get_file().get_basename() + ("  " + d.left(40) if d != "" else ""), Links.open_sound.bind(rel), "Open " + rel + " in the Sounds screen (play, replace or record over it)"])
	if b.is_empty() and Global.sound_info.is_empty():
		# the list of sounds is read once, on first need: show them when it is in
		if not Global.sound_info_changed.is_connected(_on_sound_info_in):
			Global.sound_info_changed.connect(_on_sound_info_in, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		Global.load_sound_info()
		return {"name": "Weapon Sounds", "rows": [["Sounds", "Loading..."]]}
	if b.is_empty():
		return {"name": "Weapon Sounds", "rows": [["Sounds", "None found", "No sound effect's name or description mentions a weapon"]]}
	var note := "%d sound effects whose names or descriptions say gun, shot, reload, knife and so on%s" % [found.size(), " (the first 60)" if found.size() > 60 else ""]
	return {"name": "Weapon Sounds", "rows": [["Found", str(found.size()), note]], "buttons": b}


## Moving the open prop: nudges along each axis (Z is up), a quarter turn, and back to where the game has it. The
## moved copy of the level goes to the game's mods folder (dcotemod model move).
func _placement_section() -> Dictionary:
	var m: Array = _moves.get(_archive.to_upper(), {}).get(_object, [0, 0, 0, 0])
	var rows := [["Moved", "%.2f, %.2f, %.2f m" % [m[0], m[1], m[2]], "From where the game places it: X, Y, Z (up)"],
		["Turned", "%d degrees" % int(m[3])]]
	var step := 0.5
	var b := []
	for axis in [["X", Vector3(1, 0, 0)], ["Y", Vector3(0, 1, 0)], ["Z (up)", Vector3(0, 0, 1)]]:
		var v: Vector3 = axis[1] * step
		b.append(["%s +%.1f m" % [axis[0], step], _move.bind("%s,%s,%s" % [v.x, v.y, v.z], ""), "Move it %.1f m along %s" % [step, axis[0]]])
		b.append(["%s -%.1f m" % [axis[0], step], _move.bind("%s,%s,%s" % [-v.x, -v.y, -v.z], ""), "Move it %.1f m back along %s" % [step, axis[0]]])
	b.append(["Turn 45 degrees", _move.bind("", "45"), "Turn it about its middle (seen from above, anticlockwise)"])
	b.append(["Put It Back", _move.bind("", "", true), "Where the game has it"])
	return {"name": "Placement", "rows": rows, "buttons": b,
		"text": "Moves go in the level's copy in the game's mods folder. Whether its collision moves with it is not known yet."}


func _move(by: String, turn: String, reset := false) -> void:
	var args := PackedStringArray(["model", "move", _archive, _object])
	if reset:
		args.append("--reset")
	if by != "":
		args += PackedStringArray(["--by", by])
	if turn != "":
		args += PackedStringArray(["--turn", turn])
	var archive := _archive
	var id := _object
	_run(args, func(code: int, _out: String) -> void:
		if code != 0:
			status_label.text = "Could not move it. See the Output panel."
			return
		# the conversions of this level are out of date
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://cache/models/%s/%s_%s.glb" % [CACHE_VERSION, archive, id]))
		var lv := Global.work_dir().path_join("viewer")
		for v in DirAccess.get_directories_at(lv):
			for f in DirAccess.get_files_at(lv.path_join(v)):
				if f.get_basename().to_upper() == archive.to_upper():
					DirAccess.remove_absolute(lv.path_join(v).path_join(f))
		get_tree().call_group("home_screen", "refresh")
		_load_moves(func() -> void: _open_object(id, _object_label)))


func _load_moves(then := Callable()) -> void:
	_run(PackedStringArray(["model", "moves", "--json"]), func(code: int, out: String) -> void:
		var j = JSON.parse_string(out.strip_edges()) if code == 0 else null
		_moves = j if j is Dictionary else {}
		if not _last_stats.is_empty() and not then.is_valid():
			_inspect.callv(_last_stats)
		if then.is_valid():
			then.call(), )


func _frame() -> void:
	if _model == null:
		return
	var parts: Array = _shown if not _shown.is_empty() else _model.find_children("*", "MeshInstance3D", true, false)
	var boxes: Array[AABB] = []
	for mi: MeshInstance3D in parts:
		boxes.append(mi.global_transform * mi.get_aabb())
	if boxes.is_empty():
		return
	# an object's parts can sit far apart (a character's skinned body is exported at the origin, its rigid parts
	# where it stands): fit the biggest group of parts that are near each other
	const REACH := 4.0   # metres
	var best: Array[AABB] = []
	if _archive == COMMON:
		best = boxes   # its items laid out side by side
	for a in boxes if best.is_empty() else []:
		var group: Array[AABB] = []
		for b in boxes:
			if a.get_center().distance_to(b.get_center()) <= REACH:
				group.append(b)
		if group.size() > best.size():
			best = group
	var box := best[0]
	for b in best:
		box = box.merge(b)
	camera.frame(box)


func _export() -> void:
	_file_dialog.current_file = "%s_%s.glb" % [_archive, _object_label.to_snake_case() if _object.begins_with("c") else _object]
	_file_dialog.popup_centered_ratio(0.6)


func _on_export_file(path: String) -> void:
	if DirAccess.copy_absolute(_cache_path(_object), path) == OK:
		Global.log_message("Saved " + path, Global.LogKind.SUCCESS)
	else:
		Global.log_error("Could not save " + path)


## --model-shots=<folder> (testing): opens each item of common's objects in turn and saves the view as <id>.png.
func _model_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_archive = COMMON
	for obj: String in _items.get(COMMON, {}):
		for ie: Array in _items[COMMON][obj]:
			var id: String = ie[0]
			status_label.text = ""
			_open_object(id, id)
			var waited := 0
			while not status_label.text.begins_with("common, ") and waited < 1200:
				await get_tree().process_frame
				waited += 1
			for k in 8:
				await get_tree().process_frame
			viewport.get_texture().get_image().save_png(folder.path_join(id.replace(".", "_") + ".png"))
			print("model shot ", id)
	print("model shots done")
