extends SceneTree
## Run with Godot --headless --path gui --script ../tests/spawn-facing.gd.
## Checks that the Levels screen reads which way a placed character faces, and that a spawn's Faces setting writes a
## line it reads back. The script lines here are made up for the test.

# loaded once the autoloads are in, as the scripts use them
var ScriptMarkers: GDScript
var LevelMade: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	ScriptMarkers = load("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
	LevelMade = load("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
	# a point, then a PointAtLocation toward a point 1 m along +Y: faces 0 degrees, from a script line
	var a := PackedStringArray(["Point ptA;", "ptA = MakePoint(100F, 200F, 0F);", "TeleportToPosition(ptA);",
		"Point ptB;", "ptB = MakePoint(100F, 300F, 0F);", "PointAtLocation(Me, ptB, 0.5F, 0);"])
	var placed: Dictionary = _first_placed(ScriptMarkers.points_of(a, "test/a.hfs"))
	var fd: Dictionary = ScriptMarkers.face_direction(placed)
	if fd.is_empty() or not fd["sure"] or absf(ScriptMarkers.dir_deg(fd["dir"])) > 0.01:
		return _fail("PointAtLocation toward +Y should face 0 degrees: %s" % fd)
	# another character turned by angle: drawn as degrees, not sure
	var b := PackedStringArray(["Character cGuest;", "cGuest = GetCharacterByName(\"Guest\");", "Point ptC;",
		"ptC = MakePoint(0F, 0F, 0F);", "TeleportToPositionEx(cGuest, ptC);", "PointAtAngle(cGuest, 90F, 0F, 0);"])
	fd = ScriptMarkers.face_direction(_first_placed(ScriptMarkers.points_of(b, "test/b.hfs")))
	if fd.is_empty() or fd["sure"] or absf(ScriptMarkers.dir_deg(fd["dir"]) - 90.0) > 0.01:
		return _fail("PointAtAngle(c, 90) should read as 90 degrees, not sure: %s" % fd)
	# placed again before any turn: the turn after is for the new place, not the first
	var c := PackedStringArray(["Point ptD;", "ptD = MakePoint(0F, 0F, 0F);", "TeleportToPosition(ptD);",
		"Point ptE;", "ptE = MakePoint(500F, 0F, 0F);", "TeleportToPosition(ptE);", "PointAtAngle(Me, 45F, 0F, 0);"])
	var cs: Array = ScriptMarkers.points_of(c, "test/c.hfs")
	if not (_first_placed(cs).get("face", {}) as Dictionary).is_empty():
		return _fail("A turn after the character is placed again belongs to the second place.")
	# a spawn's Faces setting: the line written is read back as the same direction
	for deg: float in [0.0, 90.0, 225.0]:
		var at := Vector3(1000, -2000, 50)
		var lines := PackedStringArray(["Point ptStart;", "ptStart = %s;" % LevelMade.point(at), "TeleportToPosition(ptStart);"])
		var face: PackedStringArray = LevelMade.face_lines({"face": ScriptMarkers._num(deg)}, at)
		# the game's form, four values: any other count stops the game with "Function arguments incorrect"
		if face[face.size() - 1] != "PointAtLocation(Me, ptDcoteFace, 0.5F, 2);":
			return _fail("Faces should turn Me in the game's four-value form, not %s" % face[face.size() - 1])
		lines.append_array(face)
		var p: Dictionary = _first_placed(ScriptMarkers.points_of(lines, "test/spawn.hfs"))
		fd = ScriptMarkers.face_direction(p)
		if fd.is_empty() or not fd["sure"] or absf(ScriptMarkers.dir_deg(fd["dir"]) - deg) > 0.5:
			return _fail("Faces %s should read back as %s degrees: %s" % [deg, deg, fd])
	if not LevelMade.face_lines({}, Vector3.ZERO).is_empty() or not LevelMade.face_lines({"face": ""}, Vector3.ZERO).is_empty():
		return _fail("The game's default facing should write no line.")
	print("PASS Spawn facing is read from scripts and written by Faces")
	quit()


func _first_placed(points: Array) -> Dictionary:
	for p: Dictionary in points:
		if String(p["kind"]) in ScriptMarkers.FACE_KINDS:
			return p
	return {}


func _fail(reason: String) -> void:
	printerr(reason)
	quit(1)
