## The Models screen: the objects of each level's archive (props, doors, machinery, characters in their default
## pose), one at a time, in 3D. View only. dcotemod converts an object to glTF once (dcotemod model export) into the
## app's cache folder; Export glTF... saves a copy for Blender.
extends HSplitContainer

const ViewerCamera := preload("res://src/UI/MainScreens/LevelViewer/ViewerCamera.gd")

var _loaded := false
var _archive := ""
var _object := -1
var _model: Node3D
var _shown: Array[MeshInstance3D] = []   # the parts with a texture: what framing fits

var archives: ItemList
var objects: ItemList
var viewport_container: SubViewportContainer
var viewport: SubViewport
var camera: ViewerCamera
var world_root: Node3D
var overlay: Label
var status_label: Label
var export_button: Button
var _file_dialog: FileDialog


func _ready() -> void:
	split_offset = 300
	var left := VSplitContainer.new()
	left.custom_minimum_size.x = 240
	add_child(left)
	archives = _list(left, "Archives (one per level)")
	archives.item_selected.connect(func(i: int) -> void: _open_archive(archives.get_item_text(i)))
	objects = _list(left, "Objects")
	objects.item_selected.connect(func(i: int) -> void: _open_object(int(objects.get_item_metadata(i))))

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
	overlay = Label.new()
	overlay.text = "Middle mouse: orbit, Shift + middle: pan, wheel: zoom\nRight mouse: look, W A S D Q E: move, F: frame"
	overlay.position = Vector2(8, 8)
	overlay.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	viewport_container.add_child(overlay)
	status_label = Label.new()
	status_label.theme_type_variation = &"DimLabel"
	status_label.text = "Pick an archive, then an object."
	right.add_child(status_label)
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


func _list(parent: Control, title: String) -> ItemList:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var l := Label.new()
	l.text = title
	l.theme_type_variation = &"DimLabel"
	box.add_child(l)
	var list := ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(list)
	return list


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
		archives.clear()
		if code != 0:
			_loaded = false
			status_label.text = "Could not list the archives. See the Output panel."
			return
		for l in out.split("\n", false):
			if l.strip_edges() != "" and not l.begins_with("Note"):
				archives.add_item(l.strip_edges())
		var wanted := Global.cmd_arg("model")   # --model=<archive>:<n> (testing)
		if wanted != "":
			_open_archive(wanted.get_slice(":", 0), int(wanted.get_slice(":", 1))))


func _open_archive(name: String, then_object := -1) -> void:
	_archive = name
	for i in archives.item_count:
		if archives.get_item_text(i) == name:
			archives.select(i)
	objects.clear()
	status_label.text = "Reading %s..." % name
	_run(PackedStringArray(["model", "list", name]), func(code: int, out: String) -> void:
		if code != 0:
			status_label.text = "Could not read %s. See the Output panel." % name
			return
		for l in out.split("\n", false):
			if l.begins_with("Note"):
				continue
			# "  3     12 nodes     4 shapes (4 normal)     812 triangles"
			var n := l.strip_edges().get_slice(" ", 0)
			if not n.is_valid_int():
				continue
			var rest := l.strip_edges().substr(n.length()).strip_edges()
			var i := objects.add_item("%s   %s" % [n, rest.replace("  ", " ")])
			objects.set_item_metadata(i, int(n))
		status_label.text = "%s: %d object(s). Pick one." % [name, objects.item_count]
		if then_object >= 0:
			for i in objects.item_count:
				if int(objects.get_item_metadata(i)) == then_object:
					objects.select(i)
			_open_object(then_object))


func _cache_path(n: int) -> String:
	return ProjectSettings.globalize_path("user://cache/models/%s_%d.glb" % [_archive, n])


func _open_object(n: int) -> void:
	_object = n
	var path := _cache_path(n)
	if FileAccess.file_exists(path):
		_load(path)
		return
	status_label.text = "Converting object %d..." % n
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_run(PackedStringArray(["model", "export", _archive, str(n), "--out", path]), func(code: int, _out: String) -> void:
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
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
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
				elif not _shown.has(mi):
					_shown.append(mi)
	export_button.disabled = false
	status_label.text = "%s, object %d: %d triangles." % [_archive, _object, tris]
	await get_tree().process_frame
	_frame()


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
	_file_dialog.current_file = "%s_%d.glb" % [_archive, _object]
	_file_dialog.popup_centered_ratio(0.6)


func _on_export_file(path: String) -> void:
	if DirAccess.copy_absolute(_cache_path(_object), path) == OK:
		Global.log_message("Saved " + path, Global.LogKind.SUCCESS)
	else:
		Global.log_error("Could not save " + path)
