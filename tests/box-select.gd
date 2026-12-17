extends SceneTree
## Run with Godot --headless --path gui --script ../tests/box-select.gd.
## Checks box selection on the Levels screen (#91): with the select tool (Q), dragging on empty space selects the
## props inside the box, Shift adds to the selection, a hidden prop or a group with items is left out, Escape drops
## the box, and the other tools don't draw one. The Levels screen is stood in for by a small made-up one.

var PropEditor: GDScript
var Gizmo: GDScript

const FAKE_VIEWER := """
extends Node
var viewport_container := Control.new()
func _bounds(node: Node3D) -> AABB:
	return AABB(node.global_position - Vector3.ONE * 0.2, Vector3.ONE * 0.4) if node.is_visible_in_tree() else AABB()
func _sync_selection_buttons(_id: String) -> void:
	pass
"""


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	PropEditor = load("res://src/UI/MainScreens/LevelViewer/PropEditor.gd")
	Gizmo = load("res://src/UI/MainScreens/LevelViewer/Gizmo.gd")
	var fake := GDScript.new()
	fake.source_code = FAKE_VIEWER
	fake.reload()
	var viewer: Node = fake.new()
	root.add_child(viewer)
	viewer.add_child(viewer.viewport_container)
	var world := Node3D.new()
	root.add_child(world)
	# a camera high above, looking straight down
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 20, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.current = true
	var at := {"1.0": Vector3(-3, 0, 0), "1.1": Vector3(-1, 0, 0), "2.0": Vector3(1, 0, 0), "2.1": Vector3(3, 0, 0),
		"1": Vector3(-2, 0, 0), "hidden.0": Vector3(-2, 0, 0.5)}
	var pivots := {}
	for id: String in at:
		var n := Node3D.new()
		world.add_child(n)
		n.position = at[id]
		pivots[id] = n
	(pivots["hidden.0"] as Node3D).visible = false
	var editor: Node = PropEditor.new(viewer, cam, world)
	root.add_child(editor)
	editor.pivots = pivots
	editor.groups = {"1": 2}   # group 1 has items, so the box takes its items, not the group
	editor.gizmo.mode = Gizmo.Mode.SELECT
	await process_frame

	# a box around the two left items (x -3 and -1) but not the right ones
	var a: Vector2 = cam.unproject_position(Vector3(-4, 0, -1))
	var b: Vector2 = cam.unproject_position(Vector3(0, 0, 1))
	_drag(editor, a, b, false)
	var sel: Array = editor.selection()
	sel.sort()
	if sel != ["1.0", "1.1"]:
		return _fail("A box around the two left items should select them alone, not %s." % [sel])
	if editor._box == null or editor._box.visible:
		return _fail("The box should be drawn while dragging and gone after the release.")

	# Shift adds the right ones
	_drag(editor, cam.unproject_position(Vector3(0.5, 0, -1)), cam.unproject_position(Vector3(4, 0, 1)), true)
	sel = editor.selection()
	sel.sort()
	if sel != ["1.0", "1.1", "2.0", "2.1"]:
		return _fail("Shift and a box should add to the selection, not give %s." % [sel])

	# without Shift, a box replaces the selection
	_drag(editor, cam.unproject_position(Vector3(2.5, 0, -1)), cam.unproject_position(Vector3(4, 0, 1)), false)
	if editor.selection() != ["2.1"]:
		return _fail("A box without Shift should replace the selection, not give %s." % [editor.selection()])

	# Escape drops a box being dragged, and the selection stays
	_press(editor, a)
	_move(editor, b)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	editor.handle_input(esc)
	if editor._box.visible or editor.selection() != ["2.1"]:
		return _fail("Escape should drop the box and keep the selection.")
	_release(editor, b, false)
	if editor.selection() != ["2.1"]:
		return _fail("The release after Escape should not select, not give %s." % [editor.selection()])

	# the move tool draws no box
	editor.gizmo.mode = Gizmo.Mode.MOVE
	editor.select("")
	_drag(editor, a, b, false)
	if not editor.selection().is_empty() or editor._box.visible:
		return _fail("Only the select tool should draw a box.")
	print("PASS box-select")
	quit(0)


func _press(editor: Node, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	editor.handle_input(e)


func _move(editor: Node, to: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = to
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	editor.handle_input(m)


func _release(editor: Node, at: Vector2, shift: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.position = at
	e.shift_pressed = shift
	editor.handle_input(e)


func _drag(editor: Node, from: Vector2, to: Vector2, shift: bool) -> void:
	_press(editor, from)
	_move(editor, (from + to) / 2)
	_move(editor, to)
	_release(editor, to, shift)


func _fail(why: String) -> void:
	printerr("FAIL box-select: " + why)
	quit(1)
