extends SceneTree
## Run with Godot --headless --path gui --script ../tests/spawn-turn.gd.
## Checks that a spawn made with Add turns with the Turn tool's green ring and with [ and ], that the angle written is
## the one its Faces setting has (0 is +Y, 90 is +X), and that Ctrl+Z turns it back. The Levels screen is stood in for
## by a small made-up one that keeps the Faces setting, so no level or project is needed.

var PropEditor: GDScript
var Gizmo: GDScript

const FAKE_VIEWER := """
extends Node
var face := ""            # the spawn's Faces setting, as its scripts would have it
var previewed := -1.0
var turnable := true
func turnable_spawn(_node: Node3D) -> String:
	return "dcote/test_spawn.hfs" if turnable else ""
func added_face(_main: String) -> float:
	return fposmod(float(face), 360.0) if face.is_valid_float() else 0.0
func set_added_face(_main: String, f: String) -> String:
	var was := face
	face = f
	return was
func preview_face(_node: Node3D, deg: float) -> void:
	previewed = deg
func end_face_preview(_node: Node3D, _redraw: bool) -> void:
	pass
func _bounds(node: Node3D) -> AABB:
	return AABB(node.global_position - Vector3.ONE * 0.2, Vector3.ONE * 0.4)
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
	var world := Node3D.new()
	root.add_child(world)
	# a camera high above the spawn, looking straight down, with the level's -Z (the game's +Y) at the top
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 10, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.current = true
	var spawn := Node3D.new()
	world.add_child(spawn)
	var editor: Node = PropEditor.new(viewer, cam, world)
	root.add_child(editor)
	editor.pivots = {"prop": Node3D.new()}   # the keys are read only with a level open
	editor.marker = spawn
	editor.gizmo.mode = Gizmo.Mode.ROTATE
	editor._update_gizmo()
	await process_frame
	if editor.gizmo.move_only or not editor.gizmo.turn_only:
		return _fail("A spawn made with Add should show the green ring alone with the Turn tool.")
	viewer.turnable = false
	editor._update_gizmo()
	if not editor.gizmo.move_only:
		return _fail("Any other marker should only move, whatever the tool.")
	viewer.turnable = true
	editor._update_gizmo()

	# drag the green ring a quarter turn counterclockwise seen from above: from the +X side to the -Z side (east to
	# north), so a spawn facing 0 degrees (north) turns to face west, 270
	var r: float = editor.gizmo.length
	editor._start_drag(Gizmo.Handle.RING, cam.unproject_position(Vector3(r, 0, 0)))
	editor._drag_to(cam.unproject_position(Vector3(0, 0, -r)), false)
	if absf(viewer.previewed - 270.0) > 0.5:
		return _fail("A quarter turn to the left from 0 should show 270 degrees while dragging, not %s." % viewer.previewed)
	editor._end_drag()
	if viewer.face != "270":
		return _fail("Letting go should write Faces 270, not \"%s\"." % viewer.face)
	# ] turns right by the Turn snap step (15 by default), Shift+] by 1 degree
	editor.handle_input(_key(KEY_BRACKETRIGHT, false))
	if viewer.face != "285":
		return _fail("] should turn 270 to 285, not \"%s\"." % viewer.face)
	editor.handle_input(_key(KEY_BRACKETLEFT, true))
	if viewer.face != "284":
		return _fail("Shift+[ should turn 285 to 284, not \"%s\"." % viewer.face)
	# right past 359 comes round to 0
	viewer.face = "355"
	editor.handle_input(_key(KEY_BRACKETRIGHT, false))
	if viewer.face != "10":
		return _fail("] from 355 should come round to 10, not \"%s\"." % viewer.face)
	# undo goes back step by step, to the game's default (no Faces setting) at the start; redo comes forward again
	editor.undo()
	if viewer.face != "355":
		return _fail("Undo should give back 355, what it faced before the last turn, not \"%s\"." % viewer.face)
	editor.undo()
	editor.undo()
	editor.undo()
	if viewer.face != "":
		return _fail("Undo of every turn should give back the game's default (no setting), not \"%s\"." % viewer.face)
	editor.redo()
	if viewer.face != "270":
		return _fail("Redo should turn it to 270 again, not \"%s\"." % viewer.face)
	print("PASS A spawn made with Add turns with the ring and [ ], and undo turns it back")
	quit()


func _key(code: Key, shift: bool) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.shift_pressed = shift
	k.pressed = true
	return k


func _fail(reason: String) -> void:
	printerr(reason)
	quit(1)
