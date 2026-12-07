## A small turning 3D picture of an object, for the Add dialogs: a copy of a prop the Levels viewer already shows
## (textured as there), or a character or object converted from the game's archive (cached as the Models screen
## caches it). Unshaded, as the game bakes its lighting; surfaces without a texture hidden, as in the viewers.
extends SubViewportContainer

const CACHE_VERSION := "v10"   # the Models screen's (ModelsScreen.CACHE_VERSION): the same converted files

var _vp: SubViewport
var _cam: Camera3D
var _turn: Node3D
var _label: Label
var _shown: Node3D
var _want := ""   # the archive object last asked for: a slow conversion of an older one is dropped
var _yaw := 0.0


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(260, 260)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.14, 0.16)
	_vp.add_child(env)
	_turn = Node3D.new()
	_vp.add_child(_turn)
	_cam = Camera3D.new()
	_cam.fov = 40
	_vp.add_child(_cam)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.theme_type_variation = &"DimLabel"
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	tooltip_text = "A preview of what you picked"
	show_text("Pick something to see it here")


func _process(delta: float) -> void:
	if _shown:
		_yaw += delta * 0.6
		_turn.rotation.y = _yaw


func show_text(t: String) -> void:
	_clear()
	_label.text = t


func _clear() -> void:
	if _shown:
		_shown.queue_free()
		_shown = null
	_label.text = ""


## Shows a copy of a node of the Levels viewer (a prop's pivot): its meshes, where they are relative to it.
func show_node(n: Node3D) -> void:
	_want = ""
	_clear()
	if n == null:
		show_text("Nothing to show")
		return
	var root := Node3D.new()
	var inv := n.global_transform.affine_inverse()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh

		for s in mi.get_surface_override_material_count():
			c.set_surface_override_material(s, mi.get_surface_override_material(s))
		c.transform = inv * mi.global_transform
		root.add_child(c)
	if root.get_child_count() == 0:
		root.free()
		show_text("It has nothing to draw")
		return
	_show(root)


## Shows an object of a game archive (a level name or "common"; id: "c3" for a character, "12" for an object),
## converting it first with run (args, on_done) when it isn't cached.
func show_model(archive: String, id: String, run: Callable) -> void:
	var path := ProjectSettings.globalize_path("user://cache/models/%s/%s_%s.glb" % [CACHE_VERSION, archive, id])
	_want = path
	if FileAccess.file_exists(path):
		_load(path)
		return
	show_text("Converting...")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	run.call(PackedStringArray(["model", "export", archive, id, "--out", path]) + Global.game_args(), func(code: int, _out: String) -> void:
		if not is_instance_valid(self) or _want != path:
			return
		if code == 0 and FileAccess.file_exists(path):
			_load(path)
		else:
			show_text("No preview: converting it failed"))


func _load(path: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var scene: Node3D = doc.generate_scene(state) if doc.append_from_file(path, state) == OK else null
	if scene == null:
		show_text("No preview: it could not be read")
		return
	_clear()
	_show(scene)


func _show(root: Node3D) -> void:
	_shown = root
	_turn.add_child(root)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := (mi.get_surface_override_material(s) if mi.get_surface_override_material(s) else mi.mesh.surface_get_material(s)) as BaseMaterial3D
			if m == null:
				continue
			m = m.duplicate()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if m.albedo_texture == null:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.0
			mi.set_surface_override_material(s, m)
	_frame.call_deferred()


## Fits the camera to the biggest group of textured parts near each other (a character's skinned body is converted at
## the origin, its rigid parts where it stands), turning about its middle.
func _frame() -> void:
	if _shown == null:
		return
	var boxes: Array[AABB] = []
	for mi: MeshInstance3D in _shown.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			boxes.append(_turn.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb())
	if boxes.is_empty():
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
	_shown.position = -box.get_center()
	var r := maxf(box.size.length() * 0.5, 0.05)
	# the field of view across the narrower side, so a wide object fits a tall preview too
	_cam.keep_aspect = Camera3D.KEEP_WIDTH if size.x < size.y else Camera3D.KEEP_HEIGHT
	var dist := r / sin(deg_to_rad(_cam.fov * 0.5)) * 1.05
	_cam.position = Vector3(0, r * 0.35, dist)
	_cam.look_at(Vector3.ZERO)
	_cam.near = maxf(dist * 0.01, 0.01)
	_cam.far = dist * 4.0 + r * 4.0
