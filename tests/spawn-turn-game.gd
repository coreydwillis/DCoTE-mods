extends SceneTree
## Run with Godot --headless --path gui --script ../tests/spawn-turn-game.gd.
## Checks how a character or the player that the game's own scripts put somewhere is turned (ScriptMarkers.turn_edit):
## a line is written after the one that puts them there when nothing turns them, a line that turns them already is
## changed instead, every line is in the game's form PointAtLocation(character, point, time, mode) (any other count
## stops the game with "Function arguments incorrect"), and each change reads back as the way asked for. Made-up
## script lines stand in for the game's.

var Markers: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	Markers = load("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
	var rel := "src/scripts/99_test/guard.hfs"
	var note: String = Markers.TURN_NOTE

	# a character another script puts somewhere by its variable, that nothing turns: a line goes after that one
	var a := PackedStringArray(["Point ptA;", "Character c;", "ptA = MakePoint(100F, 200F, 0F);",
		"c = AddCharacter(\"Guard\", \"Guard01\", \"guard_start.hfs\");", "    TeleportToPositionEx(c, ptA);", "Wait(1F);"])
	var r: Dictionary = Markers.turn_edit(a, rel, "100 200 0", 90.0)
	if r.has("error"):
		return _fail("A character nothing turns should get a line: " + String(r["error"]))
	var e: Dictionary = r["edit"]
	var east: String = "    Point ptDcoteFace1; ptDcoteFace1 = MakePoint(200F, 200F, 0F); PointAtLocation(c, ptDcoteFace1, 0.5F, 2); " + note
	if e["how"] != "insert" or int(e["line"]) != 6 or e["new"] != east:
		return _fail("c should be turned toward 1 m east on a line after line 5, not %s." % [e])
	a.insert(5, e["new"])
	if absf(_faces(a, rel, "100 200 0") - 90.0) > 0.5:
		return _fail("After the new line it should read as facing 90, not %s." % _faces(a, rel, "100 200 0"))
	# turned again: that line is changed, not a second one written
	e = Markers.turn_edit(a, rel, "100 200 0", 180.0)["edit"]
	if e["how"] != "replace" or int(e["line"]) != 6 or e["new"] != east.replace("MakePoint(200F, 200F, 0F)", "MakePoint(100F, 100F, 0F)"):
		return _fail("Turning it again should change line 6, not %s." % [e])
	a[5] = e["new"]
	if absf(_faces(a, rel, "100 200 0") - 180.0) > 0.5:
		return _fail("It should read as facing 180, not %s." % _faces(a, rel, "100 200 0"))
	if absf(float(Markers.turn_edit(a, rel, "100 200 0", 0.0)["face"]) - 180.0) > 0.5:
		return _fail("The way it faces now should be 180.")
	# the line Mod Studio 0.7.8 wrote (two values, which crashed the game) is written again
	for old: String in ["PointAtLocation(c, ptDcoteFace1);"]:
		a[5] = "    Point ptDcoteFace1; ptDcoteFace1 = MakePoint(200F, 200F, 0F); %s %s" % [old, note]
		e = Markers.turn_edit(a, rel, "100 200 0", 270.0)["edit"]
		if e["how"] != "replace" or e["new"] != east.replace("MakePoint(200F, 200F, 0F)", "MakePoint(0F, 200F, 0F)"):
			return _fail("%s should become the four-value form, not %s." % [old, e])

	# a character's own start script that turns it by an angle: that line becomes PointAtLocation, comment kept
	var b := PackedStringArray(["ptB = MakePoint(0F, 0F, 50F);", "TeleportToPosition(ptB);", "\tPointAtAngle(Me, 45F, 0F, 0); // looks at the door"])
	e = Markers.turn_edit(b, rel, "0 0 50", 270.0)["edit"]
	if e["how"] != "replace" or int(e["line"]) != 3 or e["new"] != "\tPoint ptDcoteFace1; ptDcoteFace1 = MakePoint(-100F, 0F, 50F); PointAtLocation(Me, ptDcoteFace1, 0.5F, 2); // looks at the door " + note:
		return _fail("PointAtAngle on line 3 should become PointAtLocation(Me, ...) toward 1 m west, not %s." % [e])
	b[2] = e["new"]
	if absf(_faces(b, rel, "0 0 50") - 270.0) > 0.5:
		return _fail("It should read as facing 270, not %s." % _faces(b, rel, "0 0 50"))
	# the game's own PointAtLocation keeps its time and mode
	var g := PackedStringArray(["ptG = MakePoint(0F, 0F, 0F);", "TeleportToPosition(ptG);", "PointAtLocation(Me, ptLook, 3F, 0);"])
	e = Markers.turn_edit(g, rel, "0 0 0", 90.0)["edit"]
	if e["new"] != "Point ptDcoteFace1; ptDcoteFace1 = MakePoint(100F, 0F, 0F); PointAtLocation(Me, ptDcoteFace1, 3F, 0); " + note:
		return _fail("The game's PointAtLocation should keep 3F, 0, not %s." % [e])
	# Me nothing turns, in its own start script
	var s := PackedStringArray(["ptS1 = MakePoint(0F, 0F, 0F);", "TeleportToPosition(ptS1);"])
	e = Markers.turn_edit(s, rel, "0 0 0", 0.0)["edit"]
	if e["how"] != "insert" or e["new"] != "Point ptDcoteFace1; ptDcoteFace1 = MakePoint(0F, 100F, 0F); PointAtLocation(Me, ptDcoteFace1, 0.5F, 2); " + note:
		return _fail("Me should be turned with PointAtLocation(Me, ...), not %s." % [e])

	# facing another character: the game's PointAtCharacter(cop, Player, ...) line turns the cop toward the point
	var c := PackedStringArray(["ptC = MakePoint(10F, 10F, 0F);", "TeleportToPositionEx(cop, ptC);", "PointAtCharacter(cop, Player, 86400F, 0); // the cop looks at you"])
	e = Markers.turn_edit(c, rel, "10 10 0", 0.0)["edit"]
	if e["how"] != "replace" or e["new"] != "Point ptDcoteFace1; ptDcoteFace1 = MakePoint(10F, 110F, 0F); PointAtLocation(cop, ptDcoteFace1, 0.5F, 2); // the cop looks at you " + note:
		return _fail("PointAtCharacter for another character should become PointAtLocation(cop, ...), not %s." % [e])

	# put there inside a condition with no braces: a line after it would run every time, so it isn't turned
	var d := PackedStringArray(["ptD = MakePoint(5F, 5F, 0F);", "if (nState == 2)", "    TeleportToPosition(ptD);"])
	if not Markers.turn_edit(d, rel, "5 5 0", 90.0).has("error"):
		return _fail("A spawn inside a condition with no braces should not be turned.")
	d = PackedStringArray(["ptD = MakePoint(5F, 5F, 0F);", "if (nState == 2) {", "    TeleportToPosition(ptD);", "}"])
	if Markers.turn_edit(d, rel, "5 5 0", 90.0).has("error"):
		return _fail("A spawn inside a condition with braces should be turned.")

	# the player: turned only by a line that turns them already, which keeps its own call
	var p := PackedStringArray(["ptS = MakePoint(0F, 0F, 0F);", "D_PsSetStartPosition(ptS);"])
	if not Markers.turn_edit(p, rel, "0 0 0", 90.0).has("error"):
		return _fail("The player with no line that turns them should not be turned.")
	p = PackedStringArray(["ptS = MakePoint(0F, 0F, 0F);", "ptL = MakePoint(0F, 500F, 0F);", "D_PsSetStartPosition(ptS);", "D_PsSetLookAtPosition(ptL);"])
	e = Markers.turn_edit(p, rel, "0 0 0", 90.0)["edit"]
	if e["new"] != "Point ptDcoteFace1; ptDcoteFace1 = MakePoint(100F, 0F, 0F); D_PsSetLookAtPosition(ptDcoteFace1); " + note:
		return _fail("The player's look line should keep its call and look 1 m east, not %s." % [e])
	# a line Mod Studio 0.7.7 wrote, with the point passed straight into the call (the game crashed on it): turning
	# it again writes the point in a variable, and no markers come from the turn's own point
	var q := PackedStringArray(["Point ptQ;", "ptQ = MakePoint(0F, 0F, 0F);", "TeleportToPosition(ptQ);",
		"PointAtLocation(MakePoint(0F, 100F, 0F)); " + note])
	e = Markers.turn_edit(q, rel, "0 0 0", 90.0)["edit"]
	if e["new"] != "Point ptDcoteFace1; ptDcoteFace1 = MakePoint(100F, 0F, 0F); PointAtLocation(Me, ptDcoteFace1, 0.5F, 2); " + note:
		return _fail("A 0.7.7 turn should be written again with the point in a variable, not %s." % [e])
	q[3] = e["new"]
	if absf(_faces(q, rel, "0 0 0") - 90.0) > 0.5 or Markers.points_of(q, rel).size() != 1:
		return _fail("It should read as facing 90 with one marker, not %s and %d." % [_faces(q, rel, "0 0 0"), Markers.points_of(q, rel).size()])
	# another point name when the script uses ptDcoteFace1 already
	var w := PackedStringArray(["Point ptDcoteFace1;", "ptW = MakePoint(7F, 7F, 0F);", "TeleportToPosition(ptW);"])
	if not String(Markers.turn_edit(w, rel, "7 7 0", 0.0)["edit"]["new"]).begins_with("Point ptDcoteFace2;"):
		return _fail("A script that uses ptDcoteFace1 should get ptDcoteFace2.")
	print("PASS A spawn of the game's scripts turns: a line in the game's form is written or changed, and reads back")
	quit()


## The way the one put at a place faces, in degrees, as the markers read it; -1 when no arrow can be drawn.
func _faces(lines: PackedStringArray, rel: String, at: String) -> float:
	for q: Dictionary in Markers.points_of(lines, rel):
		var pq: Vector3 = q["pos"]
		if "%d %d %d" % [roundi(pq.x), roundi(pq.y), roundi(pq.z)] == at and q["kind"] in ["character", "player"]:
			var fd: Dictionary = Markers.face_direction(q)
			return Markers.dir_deg(fd["dir"]) if fd.has("dir") and fd.get("sure", false) else -1.0
	return -1.0


func _fail(reason: String) -> void:
	printerr(reason)
	quit(1)
