## A character's picture for a Lore page, from its model in your copy of the game, posed (dcotemod model export
## --pose) and lit by one strong lamp. Its style comes from the page (LoreDb.portrait_style): a police mug shot (from
## the front, head and shoulders, against a height chart) for those jailed and the villains; a photographer's
## portrait against a plain backdrop for other people; a dark and misty backdrop for gods and things of myth. Each can
## also turn slowly instead. In the Lore page's newspaper look it is printed in sepia. It also shows the idols and
## carvings of a page (LoreData.STATUES), cut from their room in the level, turning against the dark backdrop.
extends VBoxContainer

const CACHE_VERSION := "v11"   # the Models screen's (ModelsScreen.CACHE_VERSION): the same converted files
const INCH := 0.0254
## The game's people are drawn a little over life size: the chart reads a model's height times this, so the man you
## play stands about six feet in his hat.
const LIFE := 0.88

static var _models := {}        # character name (lower case) -> [[archive, id, label], ...]
static var _listed := false
static var _listing := false
static var _waiting: Array[Callable] = []

var mug := true                 # the still picture (a mug shot in that style); false: turning
var style := "studio"           # mugshot, studio or mystery (LoreDb.portrait_style)
var pose := "attention"         # the pose the model is exported in (CharacterPoses in dcotemod)
var _lamp: OmniLight3D          # the one strong light, placed for the style
var _env: Environment
const POSE_CACHE := "p3"        # bump when the poses change, so the posed models are made again
var newspaper := true           # sepia, on the page's paper
var _frame: Control             # draws the backdrop: the height chart or the studio's grey
var _vpc: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _turn: Node3D
var _shown: Node3D
var _height := 0.0              # the shown model's height (its feet at 0)
var _placard: Label
var _caption: Label
var _mode: Button
var _name := ""
var _want := ""
var _statues: Array = []        # the statues shown (LoreData.STATUES values); empty: a character
var _statue_at := 0
var _picker: HBoxContainer      # the previous and next statue
var _picker_label: Label
var _middle := -1.0             # a statue's middle height (the turning view looks there); -1: half its height
var _across := 0.0             # a statue's width as it turns (the view fits it); 0: a character


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_frame = Control.new()
	_frame.custom_minimum_size = Vector2(200, 260)
	_frame.clip_contents = true
	_frame.draw.connect(_draw_backdrop)
	_frame.resized.connect(_place_camera)
	add_child(_frame)
	_vpc = SubViewportContainer.new()
	_vpc.stretch = true
	_vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_vpc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vpc.add_child(_vp)
	_turn = Node3D.new()
	_vp.add_child(_turn)
	_cam = Camera3D.new()
	_vp.add_child(_cam)
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_lamp = OmniLight3D.new()
	_lamp.shadow_enabled = true
	_vp.add_child(_lamp)
	_placard = Label.new()
	_placard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placard.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_placard.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_placard.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_placard.offset_bottom = -8
	_placard.add_theme_font_size_override("font_size", 12)
	_placard.add_theme_color_override("font_color", Color("f2efe6"))
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	plate.content_margin_left = 8
	plate.content_margin_right = 8
	plate.content_margin_top = 2
	plate.content_margin_bottom = 2
	_placard.add_theme_stylebox_override("normal", plate)
	_frame.add_child(_placard)
	_caption = Label.new()
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.custom_minimum_size.x = 180
	add_child(_caption)
	_mode = Button.new()
	_mode.toggle_mode = true
	_mode.text = "Turning Portrait"
	_mode.tooltip_text = "Show the character turning slowly instead of the still picture"
	_mode.toggled.connect(func(on: bool) -> void:
		mug = not on
		Global.set_kept("lore", "portrait_turning", on)
		_place_camera())
	_mode.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_mode)
	mug = not bool(Global.get_kept("lore", "portrait_turning", false))
	if Global.cmd_arg("lore-turn") != "":   # --lore-turn=<radians>: the turning view, held at that turn (testing)
		mug = false
	_mode.set_pressed_no_signal(not mug)
	_picker = HBoxContainer.new()
	_picker.alignment = BoxContainer.ALIGNMENT_CENTER
	var prev := Button.new()
	prev.text = "<"
	prev.tooltip_text = "The previous statue"
	prev.pressed.connect(func() -> void: _show_statue(_statue_at - 1))
	_picker.add_child(prev)
	_picker_label = Label.new()
	_picker.add_child(_picker_label)
	var next := Button.new()
	next.text = ">"
	next.tooltip_text = "The next statue"
	next.pressed.connect(func() -> void: _show_statue(_statue_at + 1))
	_picker.add_child(next)
	_picker.visible = false
	add_child(_picker)


## The still picture is for characters; statues always turn.
func _still() -> bool:
	return mug and _statues.is_empty()


func _mugshot() -> bool:
	return _still() and style == "mugshot"


func _process(delta: float) -> void:
	if _shown and not _still() and is_visible_in_tree():
		if Global.cmd_arg("lore-turn") != "":
			_turn.rotation.y = float(Global.cmd_arg("lore-turn"))
			return
		_turn.rotate_y(delta * 0.45)


## Shows a character by its name on the Characters screen, preferring a model of one of the levels given, in a
## style (mugshot, studio, mystery) and a pose (attention, clasped, behind, akimbo).
func show_character(name: String, levels: Array = [], a_style := "studio", a_pose := "attention") -> void:
	_name = name
	style = a_style
	pose = a_pose if Global.cmd_arg("lore-pose") == "" else Global.cmd_arg("lore-pose")   # --lore-pose=<name> (testing)
	_statues = []
	_middle = -1.0
	_across = 0.0
	_picker.visible = false
	_mode.visible = true
	_placard.text = name.to_upper()
	_caption.text = "Reading the game's characters..."
	_list_models(func() -> void:
		if _name != name or not is_instance_valid(self):
			return
		var vs: Array = _models.get(name.to_lower(), [])
		if vs.is_empty():
			_caption.text = "No model of %s in the game." % name
			return
		var pick: Array = vs[0]
		for v: Array in vs:   # a level the page names, and the plain model before a variant
			var in_level := levels.any(func(l: String) -> bool: return String(v[0]).nocasecmp_to(l) == 0)
			if in_level and (not levels.any(func(l: String) -> bool: return String(pick[0]).nocasecmp_to(l) == 0) or String(v[2]) == name):
				pick = v
		_caption.text = "%s, from %s." % [name, String(pick[0]).capitalize()]
		_load(pick[0], pick[1]))


## Shows a page's statues (LoreData.STATUES values), the first of them; more than one gets a picker. key names them,
## so the page knows whether they are already shown.
func show_statues(key: String, list: Array) -> void:
	_name = key
	_statues = list
	style = "mystery"
	_mode.visible = false
	_picker.visible = list.size() > 1
	_show_statue(int(Global.cmd_arg("lore-statue")) if Global.cmd_arg("lore-statue") != "" else 0)   # --lore-statue=<n> (testing)


func _show_statue(i: int) -> void:
	if _statues.is_empty():
		return
	_statue_at = posmod(i, _statues.size())
	var st: Dictionary = _statues[_statue_at]
	_picker_label.text = "%d of %d" % [_statue_at + 1, _statues.size()]
	var level := String(st["level"])
	var room := int(st["room"])
	var path := ProjectSettings.globalize_path("user://cache/lore/statues/%s_room%d.glb" % [level, room])
	var want := "%s#%d.%d" % [path, int(st["texture"]), int(st.get("part", -1))]
	_want = want
	var done := func() -> void:
		_caption.text = String(st.get("caption", st.get("title", "")))
		_show_carving(path, int(st["texture"]), int(st.get("part", -1)))
	if FileAccess.file_exists(path):
		done.call()
		return
	_caption.text = "Developing the picture (the room is converted once)..."
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	while Global.is_busy():
		await Global.busy_changed
	if _want != want:
		return
	Global.run(PackedStringArray(["level", "export", level, "--rooms", str(room), "--no-objects", "--out", path]) + Global.game_args(),
		func(code: int, _out: String) -> void:
			if not is_instance_valid(self) or _want != want:
				return
			if code == 0 and FileAccess.file_exists(path):
				done.call()
			else:
				_caption.text = "No picture: converting the room failed.", true)


## Shows the parts of a room drawn with one of the level's textures (the glb names them level_<id>), and hides the rest.
## part: when the texture draws two figures standing apart (a pair of idols), 0 or 1 shows one of them; -1 both.
func _show_carving(path: String, texture: int, part := -1) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var scene: Node3D = doc.generate_scene(state) if doc.append_from_file(path, state) == OK else null
	if _shown:
		_shown.queue_free()
		_shown = null
	if scene == null:
		_caption.text = "No picture: the room could not be read."
		return
	_shown = scene
	_turn.rotation = Vector3.ZERO
	_turn.add_child(scene)
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hidden.albedo_color = Color(0, 0, 0, 0)
	var image := "level_%d" % texture
	var kept: Array = []                  # [mesh instance, surface, its material]
	var points := PackedVector3Array()    # the kept parts' corners, in the scene
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m == null or m.albedo_texture == null or m.albedo_texture.resource_name != image:
				mi.set_surface_override_material(s, hidden)
				continue
			kept.append([mi, s, m])
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				points.append(xf * v)
	if points.is_empty():
		_caption.text = "No picture: the carving is not in that room."
		_height = 0.0
		_place_camera()
		return
	var box := _bounds(points)
	if part >= 0:
		# the widest gap across the floor parts the two figures
		var axis := 0 if box.size.x >= box.size.z else 2
		var at: Array = []
		for p in points:
			at.append(p[axis])
		at.sort()
		var cut := 0.0
		var gap := 0.0
		for k in range(1, at.size()):
			if at[k] - at[k - 1] > gap:
				gap = at[k] - at[k - 1]
				cut = (at[k] + at[k - 1]) * 0.5
		if gap > box.size[axis] * 0.2:
			var mine := PackedVector3Array()
			for p in points:
				if (p[axis] > cut) == (part == 1):
					mine.append(p)
			box = _bounds(mine)
	var keep := box.grow(maxf(box.size.length() * 0.02, 0.01))
	for k: Array in kept:
		var mi: MeshInstance3D = k[0]
		var m: BaseMaterial3D = k[2]
		var local := mi.global_transform.affine_inverse() * keep
		var sm := ShaderMaterial.new()
		sm.shader = _carving_shader()
		sm.set_shader_parameter("tex", m.albedo_texture)
		sm.set_shader_parameter("uv_scale", m.uv1_scale)
		sm.set_shader_parameter("uv_offset", m.uv1_offset)
		sm.set_shader_parameter("keep_low", local.position)
		sm.set_shader_parameter("keep_high", local.end)
		mi.set_surface_override_material(int(k[1]), sm)
	scene.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)   # on the floor, turning about its middle
	_height = maxf(box.size.y, 0.1)
	_across = Vector2(box.size.x, box.size.z).length()
	_middle = box.size.y * 0.5
	_place_camera()


## The exported models carry no normals, which the lamp needs: smooth ones, made from the triangles. Vertices at the
## same place (split at a texture seam) share theirs, so no seam shows.
static func _with_normals(mesh: Mesh) -> Mesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var sums := {}   # a position (rounded) -> the sum of its faces' normals
		var keys := PackedStringArray()
		keys.resize(verts.size())
		for v in verts.size():
			keys[v] = "%.3f,%.3f,%.3f" % [verts[v].x, verts[v].y, verts[v].z]
		for t in range(0, idx.size() - 2, 3):
			var a := verts[idx[t]]
			var n := (verts[idx[t + 2]] - a).cross(verts[idx[t + 1]] - a)   # Godot's front faces wind clockwise
			for k in 3:
				var key := keys[idx[t + k]]
				sums[key] = sums.get(key, Vector3.ZERO) + n
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		for v in verts.size():
			var n: Vector3 = sums.get(keys[v], Vector3.UP)
			normals[v] = n.normalized() if n.length_squared() > 0.0 else Vector3.UP
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


static func _bounds(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	return box


## Draws a carving's texture, unlit from both sides, only inside the box given (in the mesh's own space).
static var _shader: Shader
static func _carving_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform vec3 keep_low;
uniform vec3 keep_high;
varying vec3 local;
void vertex() {
	local = VERTEX;
	UV = UV * uv_scale.xy + uv_offset.xy;
}
void fragment() {
	if (any(lessThan(local, keep_low)) || any(greaterThan(local, keep_high))) {
		discard;
	}
	ALBEDO = texture(tex, UV).rgb;
}
"""
	return _shader


func set_newspaper(on: bool) -> void:
	newspaper = on
	if on:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat g = dot(c.rgb, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(g * 1.06, g * 0.94, g * 0.76, c.a);\n}\n"
		var m := ShaderMaterial.new()
		m.shader = sh
		_vpc.material = m
	else:
		_vpc.material = null
	_caption.add_theme_color_override("font_color", Color("3a3128") if on else Color(1, 1, 1, 0.7))
	_picker_label.add_theme_color_override("font_color", Color("3a3128") if on else Color(1, 1, 1, 0.7))
	_frame.queue_redraw()


## The characters of every level (dcotemod model list --all), read once for all pages.
static func _list_models(then: Callable) -> void:
	if _listed:
		then.call()
		return
	_waiting.append(then)
	if _listing:
		return
	_listing = true
	while Global.is_busy():
		await Global.busy_changed
	Global.run(PackedStringArray(["model", "list", "--all"]) + Global.game_args(), func(code: int, out: String) -> void:
		if code == 0:
			for l in out.split("\n", false):
				var tab := l.find("\t")
				if tab < 0:
					continue
				var t := l.substr(tab + 1).strip_edges()
				var id := t.get_slice(" ", 0)
				if not (id.begins_with("c") and id.substr(1).is_valid_int()):
					continue
				var rest := t.substr(id.length()).strip_edges()
				var label := rest.split("  ", false)[0] if rest != "" else ""
				var base := _base_name(label).to_lower()
				if base == "":
					continue
				if not _models.has(base):
					_models[base] = []
				_models[base].append([l.left(tab), id, _base_name(label) if label.contains(" Variant") else label])
		_listed = code == 0
		_listing = false
		var w := _waiting.duplicate()
		_waiting.clear()
		for c: Callable in w:
			if c.is_valid():
				c.call(), true)


## A model's character name without its variant ("Cultist Variant #2" is a Cultist), as the Models screen names it.
static func _base_name(label: String) -> String:
	var n := label
	for cut in [" Variant", " #", " - "]:
		var k := n.find(cut)
		if k > 0:
			n = n.left(k)
	return n.strip_edges()


func _load(archive: String, id: String) -> void:
	var path := ProjectSettings.globalize_path("user://cache/lore/models/%s_%s/%s_%s_%s.glb" % [CACHE_VERSION, POSE_CACHE, archive, id, pose])
	_want = path
	if FileAccess.file_exists(path):
		_show_file(path)
		return
	_caption.text = "Developing the picture (the model is converted once)..."
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	while Global.is_busy():
		await Global.busy_changed
	if _want != path:
		return
	Global.run(PackedStringArray(["model", "export", archive, id, "--out", path, "--pose", pose]) + Global.game_args(), func(code: int, _out: String) -> void:
		if not is_instance_valid(self) or _want != path:
			return
		if code == 0 and FileAccess.file_exists(path):
			_caption.text = "%s, from %s." % [_name, archive.capitalize()]
			_show_file(path)
		else:
			_caption.text = "No picture: converting the model failed.", true)


func _show_file(path: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var scene: Node3D = doc.generate_scene(state) if doc.append_from_file(path, state) == OK else null
	if _shown:
		_shown.queue_free()
		_shown = null
	if scene == null:
		_caption.text = "No picture: the model could not be read."
		return
	_shown = scene
	_turn.rotation = Vector3.ZERO
	_turn.add_child(scene)
	_seat_head(scene)
	var boxes: Array[AABB] = []
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		mi.mesh = _with_normals(mi.mesh)
		var textured := false
		for s in mi.mesh.get_surface_count():
			var m := (mi.get_surface_override_material(s) if mi.get_surface_override_material(s) else mi.mesh.surface_get_material(s)) as BaseMaterial3D
			if m == null:
				continue
			m = m.duplicate()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			m.roughness = 0.85
			m.metallic_specular = 0.2
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if m.albedo_texture == null:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.0
			else:
				textured = true
			mi.set_surface_override_material(s, m)
		if textured:
			boxes.append(mi.global_transform * mi.get_aabb())
	if boxes.is_empty():
		return
	# the biggest group of parts near each other (a character's body sits at the origin, rigid parts where it stands)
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
	scene.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)   # feet at 0, turning about its middle
	_height = maxf(box.size.y, 0.1)
	_place_camera()


## A character made of a body part ({0}) and a head part ({1}, and the eyes) may store its head above the collar in
## its bind pose (Jacob Marsh, 10 cm): the game's animations bring it down, the still model does not. Lowers the head
## parts so the neck sits a little inside the collar.
func _seat_head(scene: Node3D) -> void:
	var body: MeshInstance3D = null
	var head: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		if mi.name.contains("{0}"):
			body = mi
		elif mi.name.contains("}") or mi.name.to_lower().contains("eye"):
			head.append(mi)
	if body == null or head.is_empty():
		return
	# the collar: the body's top near its middle (a coat's shoulders stand higher)
	var top := -INF
	var mid := (body.global_transform * body.get_aabb()).get_center()
	for s in body.mesh.get_surface_count():
		var verts: PackedVector3Array = body.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var g := body.global_transform * v
			if absf(g.x - mid.x) < 0.07 and absf(g.z - mid.z) < 0.2:
				top = maxf(top, g.y)
	if top == -INF:
		return
	var low := INF
	for mi in head:
		if mi.name.contains("}"):
			low = minf(low, (mi.global_transform * mi.get_aabb()).position.y)
	if low == INF or low < top - 0.02:
		return
	var drop := low - top + 0.04
	for mi in head:
		mi.global_position.y -= drop


## The mug shot: from the front, orthographic so the height chart's lines are true, head and shoulders. The
## portrait: the whole figure in perspective, a little from above.
func _place_camera() -> void:
	if _height <= 0.0:
		_frame.queue_redraw()
		return
	_place_lamp()
	if _mugshot():
		_turn.rotation = Vector3.ZERO
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		_cam.size = _mug_span()
		_cam.position = Vector3(0, _mug_middle(), _height * 3.0)
		_cam.rotation = Vector3.ZERO
		_cam.near = 0.01
		_cam.far = _height * 8.0
	elif _still():
		# a sitter's portrait: three-quarters to the camera, from the knees up, the hat inside the frame
		_turn.rotation = Vector3(0, -0.4, 0)
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.fov = 28
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		var shown := _height * 0.9
		var d := shown * 0.5 / tan(deg_to_rad(14.0))
		var look := _height * 0.56
		_cam.position = Vector3(0, look + _height * 0.06, d)
		_cam.look_at(Vector3(0, look, 0))
		_cam.near = 0.01
		_cam.far = d * 4.0
	else:
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.fov = 32
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		var view := _height * 1.24
		if _across > 0.0 and _frame.size.x > 0.0:
			view = maxf(view, _across * 1.08 * _frame.size.y / _frame.size.x)
		var dist := view * 0.5 / tan(deg_to_rad(16.0))
		var mid := _middle if _middle >= 0.0 else _height * 0.5
		_cam.position = Vector3(0, mid + _height * 0.12, dist)
		_cam.look_at(Vector3(0, mid, 0))
		_cam.near = 0.01
		_cam.far = dist * 4.0
	_placard.visible = _mugshot()
	_frame.queue_redraw()


## One strong lamp: a flash beside the camera for a mug shot, a high key light to the side in the studio, and a low,
## cold light from below for things of myth.
func _place_lamp() -> void:
	var h := maxf(_height, 0.1)
	var big := maxf(h, _across)
	_lamp.omni_range = big * 6.0
	_lamp.omni_attenuation = 1.2
	if _mugshot():
		_lamp.position = Vector3(h * 0.3, h * 1.0, h * 1.2)
		_lamp.light_color = Color(1.0, 0.98, 0.94)
		_lamp.light_energy = 2.2
	elif style == "mystery":
		_lamp.position = Vector3(big * 0.55, h * 0.05, big * 0.7)
		_lamp.light_color = Color(0.72, 0.9, 0.85)
		_lamp.light_energy = 1.7   # stronger washes the lit side flat: the scales read as no texture
	else:
		_lamp.position = Vector3(-h * 0.7, h * 1.15, h * 0.75)
		_lamp.light_color = Color(1.0, 0.9, 0.78)
		_lamp.light_energy = 2.4
	_env.ambient_light_energy = 0.36 if style == "mystery" else 0.42   # the far side keeps its texture


func _mug_span() -> float:
	return _height * 0.46


func _mug_middle() -> float:
	return _height - _mug_span() * 0.5 + _height * 0.05


func _draw_backdrop() -> void:
	var r := Rect2(Vector2.ZERO, _frame.size)
	if style == "mystery":
		_draw_mystery(r)
		return
	if not _mugshot() or _height <= 0.0:
		# a photographer's backdrop: dark at the edges, light behind the sitter
		var top := Color("6f675c") if newspaper else Color("3b4048")
		var mid := Color("b8ad98") if newspaper else Color("6c7480")
		var bottom := Color("4a443b") if newspaper else Color("23262b")
		_frame.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), Vector2(r.end.x, r.size.y * 0.55), Vector2(0, r.size.y * 0.55)]),
			PackedColorArray([top, top, mid, mid]))
		_frame.draw_polygon(PackedVector2Array([Vector2(0, r.size.y * 0.55), Vector2(r.end.x, r.size.y * 0.55), r.end, Vector2(0, r.end.y)]),
			PackedColorArray([mid, mid, bottom, bottom]))
		return
	# a height chart: a line every two inches, a heavier one and the height every six
	var wall := Color("d9d4c7") if newspaper else Color("c9ccd1")
	var ink := Color("3d362d") if newspaper else Color("2b2f36")
	_frame.draw_rect(r, wall)
	var span := _mug_span()
	var middle := _mug_middle()
	var px := r.size.y / span
	var font := ThemeDB.fallback_font
	var step := 2 * INCH / LIFE   # two inches, in the model's units
	var low := int(floor((middle - span * 0.5) / step))
	var high := int(ceil((middle + span * 0.5) / step))
	for k in range(low, high + 1):
		var y := r.size.y * 0.5 - (k * step - middle) * px
		var major := k % 3 == 0
		_frame.draw_line(Vector2(0, y), Vector2(r.size.x, y), Color(ink, 0.55 if major else 0.22), 1.5 if major else 1.0)
		if major:
			var inches := k * 2
			var text := "%d' %d\"" % [inches / 12, inches % 12]
			_frame.draw_string(font, Vector2(4, y - 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ink, 0.8))
			_frame.draw_string(font, Vector2(r.size.x - 40, y - 3), text, HORIZONTAL_ALIGNMENT_RIGHT, 36, 11, Color(ink, 0.8))


## Gods and things of myth: a dark ground, a faint glow behind the figure and bands of mist low down.
func _draw_mystery(r: Rect2) -> void:
	var dark := Color("1c1712") if newspaper else Color("0b1013")
	var glow := Color("8a7a60") if newspaper else Color("2f5a55")
	var mist := Color("b5a689") if newspaper else Color("5f8a86")
	_frame.draw_rect(r, dark)
	var c := Vector2(r.size.x * 0.5, r.size.y * 0.45)
	var reach := maxf(r.size.x, r.size.y) * 0.7
	for k in range(14, 0, -1):
		_frame.draw_circle(c, reach * k / 14.0, Color(glow, 0.05))
	var seed := 7
	for band in 6:
		var y := r.size.y * (0.62 + band * 0.07)
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= r.size.x + 12.0:
			seed = (seed * 1103515245 + 12345) & 0x7fffffff
			pts.append(Vector2(x, y + sin(x * 0.03 + band * 1.7) * 6.0 + float(seed % 7) - 3.0))
			x += 12.0
		_frame.draw_polyline(pts, Color(mist, 0.08 + band * 0.02), 10.0 + band * 3.0, true)
