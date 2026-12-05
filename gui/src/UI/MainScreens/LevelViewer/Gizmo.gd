## The handles drawn over the selected prop, like the Godot editor's: arrows to move along X, Y (up) and Z and a
## square to slide it over the floor, three rings to turn it (green about the vertical, red and blue to tip it over),
## cubes to scale it. They keep the same
## size on screen and draw over everything. Picking a handle is done in screen space (pick); PropEditor drags it.
## Also draws the orange box around the selection.
extends Node3D

enum Mode { SELECT, MOVE, ROTATE, SCALE }
enum Handle { NONE, X, Y, Z, PLANE, RING, UNIFORM, RING_X, RING_Z }

const AXES := {Handle.X: Vector3.RIGHT, Handle.Y: Vector3.UP, Handle.Z: Vector3.BACK}
## The axis each ring turns about.
const RING_AXES := {Handle.RING: Vector3.UP, Handle.RING_X: Vector3.RIGHT, Handle.RING_Z: Vector3.BACK}
const COLORS := {Handle.X: Color(0.96, 0.25, 0.32), Handle.Y: Color(0.53, 0.84, 0.01), Handle.Z: Color(0.16, 0.55, 0.96),
	Handle.PLANE: Color(0.95, 0.8, 0.3), Handle.RING: Color(0.53, 0.84, 0.01), Handle.UNIFORM: Color(0.9, 0.9, 0.9),
	Handle.RING_X: Color(0.96, 0.25, 0.32), Handle.RING_Z: Color(0.16, 0.55, 0.96)}
const HOVER := Color(1, 0.9, 0.35)
const PIXELS := 95.0   # the length of an arrow on screen

var mode := Mode.MOVE
var hover := Handle.NONE
var active := Handle.NONE   # the one being dragged
var length := 1.0           # an arrow's length in the level, for PIXELS on screen
var box := AABB()           # the selection, in the level
var extra_boxes: Array = []  # the other selected props' boxes (AABB), drawn the same way
var show_handles := true
var move_only := false     # a script marker: it can only be moved, whatever the tool
var axis_scale := false    # a collision shape: Scale has a handle per axis (its length, width and height)
var turn_only := false     # a collision shape: Rotate only turns it about the vertical

var _mesh := ImmediateMesh.new()
var _box_mesh := ImmediateMesh.new()


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 120
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var bmat := mat.duplicate() as StandardMaterial3D
	bmat.render_priority = 110
	var bi := MeshInstance3D.new()
	bi.mesh = _box_mesh
	bi.material_override = bmat
	bi.top_level = true
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bi)


## Keeps the handles PIXELS long on screen and redraws them.
func refresh(camera: Camera3D, view_height: float) -> void:
	var d := maxf((camera.global_position - global_position).length(), 0.05)
	length = PIXELS * 2.0 * d * tan(deg_to_rad(camera.fov * 0.5)) / maxf(view_height, 1.0)
	_draw_handles()
	_draw_box()


func _color(h: Handle) -> Color:
	if h == active or (active == Handle.NONE and h == hover):
		return HOVER
	return COLORS[h]


func _draw_handles() -> void:
	_mesh.clear_surfaces()
	if not visible or not show_handles or mode == Mode.SELECT:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := length
	match Mode.MOVE if move_only else mode:
		Mode.MOVE:
			for h: Handle in [Handle.X, Handle.Y, Handle.Z]:
				var a: Vector3 = AXES[h]
				_prism(a * L * 0.12, a * L * 0.86, L * 0.018, _color(h))
				_cone(a * L * 0.84, a * L * 1.08, L * 0.06, _color(h))
			# the floor square, between X and Z
			var c := _color(Handle.PLANE)
			var q := [Vector3(0.22, 0, 0.22), Vector3(0.42, 0, 0.22), Vector3(0.42, 0, 0.42), Vector3(0.22, 0, 0.42)]
			_quad(q[0] * L, q[1] * L, q[2] * L, q[3] * L, Color(c, 0.75))
		Mode.ROTATE:
			for h: Handle in ([Handle.RING] if turn_only else [Handle.RING_X, Handle.RING_Z, Handle.RING]):
				_ring(L * (0.9 if h == Handle.RING_X else 0.95 if h == Handle.RING_Z else 1.0), L * 0.03, _color(h), RING_AXES[h])
		Mode.SCALE:
			for h: Handle in [Handle.X, Handle.Y, Handle.Z]:
				var a: Vector3 = AXES[h]
				var col: Color = _color(h) if axis_scale else _color(Handle.UNIFORM) if hover == Handle.UNIFORM or active == Handle.UNIFORM else COLORS[h]
				_prism(a * L * 0.12, a * L * 0.9, L * 0.018, col)
				_cube(a * L * 0.95, L * 0.06, col)
			_cube(Vector3.ZERO, L * 0.07, _color(Handle.UNIFORM))
	_mesh.surface_end()


func _draw_box() -> void:
	_box_mesh.clear_surfaces()
	if not visible or box.size == Vector3.ZERO:
		return
	_box_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var boxes := [box] + extra_boxes
	for bi in boxes.size():
		var b: AABB = boxes[bi]
		var col := Color(1, 0.6, 0.15, 0.9) if bi == 0 else Color(1, 0.8, 0.4, 0.7)
		# the twelve edges, as corner pieces like Godot's selection box
		var p := b.position
		var s := b.size
		for i in 8:
			var corner := p + Vector3(s.x if i & 1 else 0.0, s.y if i & 2 else 0.0, s.z if i & 4 else 0.0)
			for axis in 3:
				var dir := Vector3.ZERO
				dir[axis] = (-1.0 if i & (1 << axis) else 1.0) * s[axis] * 0.25
				_box_mesh.surface_set_color(col)
				_box_mesh.surface_add_vertex(corner)
				_box_mesh.surface_set_color(col)
				_box_mesh.surface_add_vertex(corner + dir)
	_box_mesh.surface_end()


# ---- picking ----------------------------------------------------------------------------------------

## The handle under the mouse (in the viewport's pixels), or NONE.
func pick(camera: Camera3D, at: Vector2) -> Handle:
	if not visible or not show_handles or mode == Mode.SELECT:
		return Handle.NONE
	var o := global_position
	var L := length
	if camera.is_position_behind(o):
		return Handle.NONE
	# the nearest handle within 9 pixels (a lambda can't change the locals here, so a list of candidates)
	var lines := []   # [handle, points in the level]
	match Mode.MOVE if move_only else mode:
		Mode.MOVE:
			var sq := [Vector3(0.22, 0, 0.22), Vector3(0.42, 0, 0.22), Vector3(0.42, 0, 0.42), Vector3(0.22, 0, 0.42)]
			var poly := PackedVector2Array()
			for v: Vector3 in sq:
				poly.append(camera.unproject_position(o + v * L))
			if Geometry2D.is_point_in_polygon(at, poly):
				return Handle.PLANE
			for h: Handle in [Handle.X, Handle.Y, Handle.Z]:
				lines.append([h, [o + AXES[h] * L * 0.12, o + AXES[h] * L * 1.08]])
		Mode.ROTATE:
			for h: Handle in ([Handle.RING] if turn_only else [Handle.RING, Handle.RING_X, Handle.RING_Z]):
				var r := L * (0.9 if h == Handle.RING_X else 0.95 if h == Handle.RING_Z else 1.0)
				var f := _ring_frame(RING_AXES[h])
				var pts := []
				for i in 65:
					var a := TAU * i / 64.0
					pts.append(o + (f[0] * cos(a) + f[1] * sin(a)) * r)
				lines.append([h, pts])
		Mode.SCALE:
			if at.distance_to(camera.unproject_position(o)) < 12:
				return Handle.UNIFORM
			for h: Handle in [Handle.X, Handle.Y, Handle.Z]:
				lines.append([h if axis_scale else Handle.UNIFORM, [o + AXES[h] * L * 0.12, o + AXES[h] * L]])
	var best := Handle.NONE
	var best_d := 9.0
	for line: Array in lines:
		var pts: Array = line[1]
		for i in pts.size() - 1:
			var d := _seg_dist(at, camera.unproject_position(pts[i]), camera.unproject_position(pts[i + 1]))
			if d < best_d:
				best_d = d
				best = line[0]
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ---- shapes -----------------------------------------------------------------------------------------

func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for v in [a, b, c]:
		_mesh.surface_set_color(col)
		_mesh.surface_add_vertex(v)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, d, col)


static func _frame(dir: Vector3) -> Array:
	var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	return [u, dir.cross(u).normalized()]


func _prism(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var f := _frame((b - a).normalized())
	var n := 8
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var o0: Vector3 = (f[0] * cos(t0) + f[1] * sin(t0)) * r
		var o1: Vector3 = (f[0] * cos(t1) + f[1] * sin(t1)) * r
		_quad(a + o0, b + o0, b + o1, a + o1, col)


func _cone(base: Vector3, tip: Vector3, r: float, col: Color) -> void:
	var f := _frame((tip - base).normalized())
	var n := 12
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var o0: Vector3 = (f[0] * cos(t0) + f[1] * sin(t0)) * r
		var o1: Vector3 = (f[0] * cos(t1) + f[1] * sin(t1)) * r
		_tri(base + o0, tip, base + o1, col)
		_tri(base + o0, base + o1, base, col.darkened(0.3))


func _cube(c: Vector3, h: float, col: Color) -> void:
	var v := []
	for i in 8:
		v.append(c + Vector3(h if i & 1 else -h, h if i & 2 else -h, h if i & 4 else -h))
	for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		_quad(v[f[0]], v[f[1]], v[f[2]], v[f[3]], col)


## Two directions across a ring round the axis.
static func _ring_frame(axis: Vector3) -> Array:
	if axis == Vector3.UP:
		return [Vector3.RIGHT, Vector3.BACK]
	if axis == Vector3.RIGHT:
		return [Vector3.UP, Vector3.BACK]
	return [Vector3.RIGHT, Vector3.UP]


## A flat band round the axis, with a short band across it so it shows edge on too.
func _ring(r: float, w: float, col: Color, axis := Vector3.UP) -> void:
	var f := _ring_frame(axis)
	var n := 64
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0: Vector3 = f[0] * cos(a0) + f[1] * sin(a0)
		var d1: Vector3 = f[0] * cos(a1) + f[1] * sin(a1)
		_quad(d0 * (r - w), d1 * (r - w), d1 * (r + w), d0 * (r + w), col)
		_quad(d0 * r + axis * w, d1 * r + axis * w, d1 * r - axis * w, d0 * r - axis * w, Color(col, 0.6))
