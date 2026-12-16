## View > Measure on the Levels screen, like the ruler of Godot's 3D view and other level editors: click two places
## on the level to see how far apart they are, in metres and in the game's centimetres, and how much of it is across
## and how much is up. A third click starts again. Points are in the view's metres (Y up).
extends Node3D

const PropEditor := preload("res://src/UI/MainScreens/LevelViewer/PropEditor.gd")
const COLOR := Color(1.0, 0.85, 0.2)

var points: Array[Vector3] = []
var _line: MeshInstance3D
var _label: Label3D
var _mat: StandardMaterial3D


func _init() -> void:
	name = "Ruler"
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = COLOR
	_mat.no_depth_test = true   # seen through walls, as the two points may be in different rooms
	_mat.render_priority = 2
	_line = MeshInstance3D.new()
	_line.material_override = _mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0012
	_label.font_size = 28
	_label.outline_size = 10
	_label.modulate = COLOR
	_label.render_priority = 3
	_label.visible = false
	add_child(_label)


## A place clicked on the level: the first or the second end, or a new first end after two. Returns what to show.
func pick(at: Vector3) -> String:
	if points.size() >= 2:
		points.clear()
	points.append(at)
	_draw()
	return text()


func clear() -> void:
	points.clear()
	_draw()


## What the ruler says now.
func text() -> String:
	match points.size():
		0:
			return "Measure: click a place on the level, then another. Esc stops measuring."
		1:
			var c := PropEditor.to_game(points[0]) * 100.0
			return "Measure: from %s. Click the other end." % _cm(c)
	return describe(PropEditor.to_game(points[0]) * 100.0, PropEditor.to_game(points[1]) * 100.0)


## How far apart two points of the game (centimetres, Z up) are: "4.32 m (432 cm): 4.10 m across, 1.35 m up".
static func describe(a_cm: Vector3, b_cm: Vector3) -> String:
	var d := b_cm - a_cm
	var across := Vector2(d.x, d.y).length()
	var up := d.z
	return "%.2f m (%d cm): %.2f m across, %.2f m %s" % [d.length() / 100.0, roundi(d.length()), across / 100.0,
		absf(up) / 100.0, "up" if up >= 0.0 else "down"]


static func _cm(c: Vector3) -> String:
	return "%d, %d, %d cm" % [roundi(c.x), roundi(c.y), roundi(c.z)]


func _draw() -> void:
	var im := ImmediateMesh.new()
	if not points.is_empty():
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		for p: Vector3 in points:
			# a small cross at each end
			for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				im.surface_add_vertex(p - axis * 0.15)
				im.surface_add_vertex(p + axis * 0.15)
		if points.size() == 2:
			im.surface_add_vertex(points[0])
			im.surface_add_vertex(points[1])
			# the rise, straight up from the lower end, so across and up read apart
			var low := points[0] if points[0].y <= points[1].y else points[1]
			var high := points[1] if low == points[0] else points[0]
			var corner := Vector3(high.x, low.y, high.z)
			if absf(high.y - low.y) > 0.05:
				im.surface_add_vertex(low)
				im.surface_add_vertex(corner)
				im.surface_add_vertex(corner)
				im.surface_add_vertex(high)
		im.surface_end()
	_line.mesh = im
	_label.visible = points.size() == 2
	if points.size() == 2:
		_label.text = describe(PropEditor.to_game(points[0]) * 100.0, PropEditor.to_game(points[1]) * 100.0).get_slice(":", 0)
		_label.position = (points[0] + points[1]) / 2.0 + Vector3(0, 0.25, 0)
