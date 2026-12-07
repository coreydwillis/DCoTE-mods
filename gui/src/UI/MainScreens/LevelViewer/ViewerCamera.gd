## The viewer's camera, driven like the Godot editor's 3D viewport: hold the right mouse button to look around and
## move with W A S D (Q and E down and up, Shift faster), the wheel changes the fly speed while looking; the middle
## mouse button orbits around the point in front, Shift + middle pans, the wheel alone zooms. As there, Numpad 5 swaps
## perspective and orthographic, and Numpad 1, 3 and 7 look from the front, the side and the top (Ctrl: the other side),
## orthographic until you orbit away.
extends Camera3D

signal speed_changed(speed: float)

var fly_speed := 8.0
var look_speed := 1.0   # Editor Settings > Mouse Look Speed
var orbit_distance := 10.0
var draw_distance := 0.0   # View > Quality: metres, 0 for as far as the level goes
var _looking := false
var _orbiting := false
var _panning := false
var _yaw := 0.0
var _pitch := 0.0
var _auto_ortho := false   # orthographic because an axis view asked for it: orbiting goes back to perspective


func _ready() -> void:
	_sync_angles()


func _sync_angles() -> void:
	var e := global_transform.basis.get_euler()
	_pitch = e.x
	_yaw = e.y


## Looks at the box from a three-quarter view, far enough to fit it.
func frame(box: AABB) -> void:
	var radius := maxf(box.size.length() * 0.5, 0.5)
	orbit_distance = radius / tan(deg_to_rad(fov * 0.5)) * 1.1
	var dir := Vector3(0.6, 0.55, 0.6).normalized()
	global_position = box.get_center() + dir * orbit_distance
	look_at(box.get_center())
	_sync_angles()
	fly_speed = clampf(radius * 0.25, 1.0, 40.0)
	speed_changed.emit(fly_speed)
	far = far_for()


## How far it draws: View > Quality's draw distance, else far enough for the level.
## Perspective or orthographic. The orthographic view shows as much as the perspective one does at the orbit point.
func use_orthographic(on: bool) -> void:
	_auto_ortho = false
	if on == (projection == PROJECTION_ORTHOGONAL):
		return
	if on:
		size = maxf(orbit_distance * 2.0 * tan(deg_to_rad(fov * 0.5)), 0.1)
		projection = PROJECTION_ORTHOGONAL
	else:
		projection = PROJECTION_PERSPECTIVE


func is_orthographic() -> bool:
	return projection == PROJECTION_ORTHOGONAL


## Looks along an axis at the orbit point, orthographic: "top", "bottom", "front", "back", "right" or "left".
func view_axis(which: String) -> void:
	var pivot := global_position - global_transform.basis.z * orbit_distance
	match which:
		"top": _pitch = -PI / 2; _yaw = 0.0
		"bottom": _pitch = PI / 2; _yaw = 0.0
		"front": _pitch = 0.0; _yaw = 0.0
		"back": _pitch = 0.0; _yaw = PI
		"right": _pitch = 0.0; _yaw = PI / 2
		"left": _pitch = 0.0; _yaw = -PI / 2
	global_transform.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
	global_position = pivot + global_transform.basis.z * orbit_distance
	use_orthographic(true)
	_auto_ortho = true


func far_for() -> float:
	return draw_distance if draw_distance > 0.0 else maxf(1000.0, orbit_distance * 8.0)


## Where the camera is, to keep between runs: [x, y, z, yaw, pitch, fly speed, orbit distance].
func view_state() -> Array:
	var p := global_position
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(_yaw, 0.001), snappedf(_pitch, 0.001),
		snappedf(fly_speed, 0.01), snappedf(orbit_distance, 0.01)]


func set_view_state(st: Array) -> void:
	global_position = Vector3(st[0], st[1], st[2])
	_yaw = st[3]
	_pitch = st[4]
	global_transform.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
	fly_speed = st[5]
	orbit_distance = st[6]
	speed_changed.emit(fly_speed)


func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_RIGHT:
				_looking = mb.pressed
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking else Input.MOUSE_MODE_VISIBLE
				return true
			MOUSE_BUTTON_MIDDLE:
				_orbiting = mb.pressed and not mb.shift_pressed
				_panning = mb.pressed and mb.shift_pressed
				return true
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if not mb.pressed:
					return true
				var up := mb.button_index == MOUSE_BUTTON_WHEEL_UP
				if _looking:
					fly_speed = clampf(fly_speed * (1.2 if up else 1.0 / 1.2), 0.25, 500.0)
					speed_changed.emit(fly_speed)
				elif is_orthographic():
					size = clampf(size * (1.0 / 1.15 if up else 1.15), 0.1, 20000.0)
					orbit_distance = size / (2.0 * tan(deg_to_rad(fov * 0.5)))
				else:
					var step := orbit_distance * 0.15 * (1.0 if up else -1.0)
					global_position -= global_transform.basis.z * step
					orbit_distance = maxf(orbit_distance - step, 0.5)
				return true
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _looking:
			_yaw -= mm.relative.x * 0.004 * look_speed
			_pitch = clampf(_pitch - mm.relative.y * 0.004 * look_speed, -1.55, 1.55)
			global_transform.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
			return true
		if _orbiting:
			if _auto_ortho:
				use_orthographic(false)   # as in Godot: an axis view turns back into perspective when you orbit
			var pivot := global_position - global_transform.basis.z * orbit_distance
			_yaw -= mm.relative.x * 0.006
			_pitch = clampf(_pitch - mm.relative.y * 0.006, -1.55, 1.55)
			global_transform.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
			global_position = pivot + global_transform.basis.z * orbit_distance
			return true
		if _panning:
			var k := (size / 700.0) if is_orthographic() else orbit_distance * 0.0015
			global_position += (-global_transform.basis.x * mm.relative.x + global_transform.basis.y * mm.relative.y) * k
			return true
	return false


func release() -> void:
	_looking = false
	_orbiting = false
	_panning = false
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if not _looking:
		return
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir -= global_transform.basis.z
	if Input.is_key_pressed(KEY_S): dir += global_transform.basis.z
	if Input.is_key_pressed(KEY_A): dir -= global_transform.basis.x
	if Input.is_key_pressed(KEY_D): dir += global_transform.basis.x
	if Input.is_key_pressed(KEY_E): dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q): dir -= Vector3.UP
	if dir != Vector3.ZERO:
		var speed := fly_speed * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		global_position += dir.normalized() * speed * delta
