## The Models screen: the objects of each level's archive (props, doors, machinery, characters in their default
## pose), one at a time, in 3D. View only. dcotemod converts an object to glTF once (dcotemod model export) into the
## app's cache folder; Export glTF... saves a copy for Blender.
extends HSplitContainer

const CONTROLS := "Orbit: middle mouse\nPan: Shift + middle mouse\nZoom: mouse wheel\nFly: hold the right mouse button, W A S D Q E\nFrame the model: F"
## Bump when dcotemod converts models differently, so old conversions are not shown.
const CACHE_VERSION := "v2"
const ViewerCamera := preload("res://src/UI/MainScreens/LevelViewer/ViewerCamera.gd")

var _loaded := false
var _archives: PackedStringArray = []
var _contents := {}              # archive -> [[group, id, label, detail], ...] once read
var _archive := ""
var _object := ""                # the id dcotemod model export takes: "5" for a prop
var _model: Node3D
var _object_label := ""
var _shown: Array[MeshInstance3D] = []   # the parts with a texture: what framing fits

var filter_edit: LineEdit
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
	left.custom_minimum_size.x = 220
	add_child(left)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter Levels"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill_tree())
	left.add_child(filter_edit)
	tree = Tree.new()
	tree.hide_root = true
	tree.columns = 2
	tree.set_column_expand(1, false)
	tree.set_column_custom_minimum_width(1, 70)
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.item_selected.connect(_on_tree_selected)
	tree.item_collapsed.connect(_on_tree_collapsed)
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
	if event is InputEventKey and event.pressed and event.keycode == KEY_F:
		_frame()
		return
	if camera.handle_input(event):
		viewport_container.accept_event()


func _run(args: PackedStringArray, on_done: Callable) -> void:
	while Global.is_busy():
		await Global.busy_changed
	Global.run(args + Global.game_args(), on_done, true)


func _load_archives() -> void:
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_loaded = true
	_run(PackedStringArray(["model", "list"]), func(code: int, out: String) -> void:
		_archives.clear()
		if code != 0:
			_loaded = false
			status_label.text = "Could not list the levels. See the Output panel."
			return
		for l in out.split("\n", false):
			if l.strip_edges() != "" and not l.begins_with("Note"):
				_archives.append(l.strip_edges())
		_fill_tree()
		var wanted := Global.cmd_arg("model")   # --model=<archive>:<id> (testing)
		if wanted != "":
			_read_archive(wanted.get_slice(":", 0), wanted.get_slice(":", 1)))


## The tree: a row per level; under it, once read, its props and characters.
func _fill_tree() -> void:
	tree.clear()
	var root := tree.create_item()
	var f := filter_edit.text.strip_edges()
	for a in _archives:
		if f != "" and not a.containsn(f):
			continue
		var level := tree.create_item(root)
		level.set_text(0, a)
		level.set_metadata(0, {"archive": a})
		if not _contents.has(a):
			tree.create_item(level).set_text(0, "Reading...")   # gives it an arrow; read on first expand
			level.collapsed = true
			continue
		level.collapsed = a != _archive
		var groups := {}
		for e in _contents[a]:
			if not groups.has(e[0]):
				var g := tree.create_item(level)
				g.set_selectable(0, false)
				g.set_selectable(1, false)
				g.set_custom_color(0, Color(1, 1, 1, 0.55))
				groups[e[0]] = g
			var it := tree.create_item(groups[e[0]])
			it.set_text(0, e[2])
			it.set_text(1, e[3])
			it.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
			it.set_custom_color(1, Color(1, 1, 1, 0.5))
			it.set_tooltip_text(0, e[4])
			it.set_tooltip_text(1, e[4])
			it.set_metadata(0, {"archive": a, "id": e[1], "label": e[2]})
			if a == _archive and e[1] == _object:
				it.select(0)
		for g: String in groups:
			var n := 0
			for e in _contents[a]:
				if e[0] == g:
					n += 1
			(groups[g] as TreeItem).set_text(0, "%s (%d)" % [g, n])


func _on_tree_collapsed(item: TreeItem) -> void:
	var m = item.get_metadata(0)
	if not item.collapsed and m is Dictionary and not m.has("id") and not _contents.has(m["archive"]):
		_read_archive(m["archive"])


func _on_tree_selected() -> void:
	var it := tree.get_selected()
	if it == null or not (it.get_metadata(0) is Dictionary):
		return
	var m: Dictionary = it.get_metadata(0)
	if m.has("id"):
		_archive = m["archive"]
		_open_object(m["id"], m["label"])
	elif not _contents.has(m["archive"]):
		_read_archive(m["archive"])
	else:
		it.collapsed = not it.collapsed


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## Reads what an archive holds (dcotemod model list <archive>) into the tree, then opens then_id if given.
func _read_archive(archive: String, then_id := "") -> void:
	status_label.text = "Reading %s..." % archive
	_run(PackedStringArray(["model", "list", archive]), func(code: int, out: String) -> void:
		if code != 0:
			status_label.text = "Could not read %s. See the Output panel." % archive
			return
		var entries: Array = []
		for l in out.split("\n", false):
			# "  3     12 nodes     4 shapes (4 normal)     812 triangles", or for a character
			# "  c2    Cultist Variant #1     38 bones     2 shapes     2410 triangles"
			var t := l.strip_edges()
			var id := t.get_slice(" ", 0)
			var tris := 0
			var m := RegEx.create_from_string("(\\d+) triangles").search(t)
			if m:
				tris = int(m.get_string(1))
			if id.is_valid_int():
				entries.append(["Props", id, "Object " + id, _thousands(tris), t.substr(id.length()).strip_edges()])
			elif id.begins_with("c") and id.substr(1).is_valid_int():
				var rest := t.substr(id.length()).strip_edges()
				var name := rest.split("  ", false)[0] if rest != "" else "Character " + id.substr(1)
				entries.append(["Characters", id, name, _thousands(tris), rest])
		entries.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] if x[0] != y[0] else x[1].naturalnocasecmp_to(y[1]) < 0)
		_contents[archive] = entries
		if then_id != "":
			_archive = archive
			_object = then_id
		elif _archive == "":
			_archive = archive
		_fill_tree()
		for level in tree.get_root().get_children():
			if level.get_text(0) == archive:
				level.collapsed = false
		status_label.text = "%s: %d props and characters. Pick one." % [archive, entries.size()]
		if then_id != "":
			for e in entries:
				if e[1] == then_id:
					_open_object(then_id, e[2]))


## Opens one object of an archive (the Textures screen's Used By list).
func show_object(archive: String, id: String) -> void:
	_read_archive(archive, id)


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
	_run(PackedStringArray(["model", "export", _archive, id, "--out", path]), func(code: int, _out: String) -> void:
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
	if character:
		var name := _object_label
		var speaker := "Player (Jack)" if name.begins_with("Jack") else name
		var archive := _archive
		sections.append({"name": "Character", "buttons": [
			["Voice Lines of " + speaker, func() -> void: Global.sound_filter_requested.emit("speaker", speaker),
				"The Sounds screen, filtered to this character's lines (named characters only)"],
			["Textures in " + archive, func() -> void:
				Global.main_screen_requested.emit("Textures")
				get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % archive, 1),
				"This level's character textures (skins and normal maps)"]]})
	Global.inspect_info({"title": _object_label, "sections": sections})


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
	for a in boxes:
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
