extends SceneTree
## Run with Godot --headless --path gui --script ../tests/level-problems.gd.
## Checks the script checks of Levels > Props > Check for Problems (#90) on a small made-up project: a thing added
## that nothing starts, one whose line is turned off, a line that starts a missing script, a line that names a
## removed object, and spawns in the air. No game files are needed.

var LevelProblems: GDScript
var LevelMade: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _write(work: String, rel: String, lines: Array) -> void:
	DirAccess.make_dir_recursive_absolute(work.path_join(rel).get_base_dir())
	var f := FileAccess.open(work.path_join(rel), FileAccess.WRITE)
	f.store_string("\r\n".join(lines) + "\r\n")
	f.close()


func _made(work: String, rel: String, what: String, kind: String) -> void:
	_write(work, rel, [LevelMade.HEADER % what, LevelMade.settings_line({"kind": kind}), "Exit();"])


func _test() -> void:
	LevelProblems = load("res://src/UI/MainScreens/LevelViewer/LevelProblems.gd")
	LevelMade = load("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
	var work := ProjectSettings.globalize_path("user://level-problems-test")
	_rm(work)
	var lvl := "src/scripts/01_house/"
	_write(work, lvl + "main.hfs", [
		"RunScript(\"01_HOUSE/dcote/visitor1spawn.hfs\", 1F, 3);   // spawn Visitor1 %s" % LevelMade.MARK,
		"// RunScript(\"01_HOUSE/dcote/sound1.hfs\", 1F, 3);   // sound %s" % LevelMade.MARK,
		"RunScript(\"01_HOUSE/dcote/gone.hfs\", 1F, 3);   // spawn Gone %s" % LevelMade.MARK,
		"UseObject(\"DOOR_1\");",
		"RunScript(\"01_HOUSE/notthere.hfs\", 1F, 3);",
		"Exit();"])
	_made(work, lvl + "dcote/visitor1spawn.hfs", "spawn Visitor1", "spawn")
	_made(work, lvl + "dcote/sound1.hfs", "sound Creak", "sound")
	_made(work, lvl + "dcote/lonely.hfs", "sound Lonely", "sound")

	var groups: Array = LevelMade.groups(work, "01_HOUSE")
	if groups.size() != 3:
		return _fail("The project should have 3 things made with Add, not %d." % groups.size())
	var added: Array = LevelProblems.added(groups)
	var texts := added.map(func(p: Dictionary) -> String: return p["text"])
	if texts.size() != 2 or not texts.has("sound Lonely: nothing starts it") or not texts.has("sound Creak: the line that starts it is turned off"):
		return _fail("Added things: expected the unstarted one and the turned-off one, got %s." % [texts])
	for p: Dictionary in added:
		if String(p["main"]) == "":
			return _fail("A row for a thing added should name its main script, to select its marker.")
	var off: Dictionary = added.filter(func(p: Dictionary) -> bool: return String(p["text"]).contains("turned off"))[0]
	if String(off["rel"]).get_file() != "main.hfs" or int(off["line"]) != 2:
		return _fail("The turned-off row should open main.hfs at line 2, not %s:%d." % [off["rel"], off["line"]])

	var missing: Array = LevelProblems.missing_scripts(work, LevelProblems.level_texts(work, "01_HOUSE"))
	if missing.size() != 1 or String(missing[0]["text"]) != "main.hfs line 3 starts gone.hfs, which is missing" or int(missing[0]["line"]) != 3:
		return _fail("Only the Studio's line to the missing gone.hfs should be listed (not the game's own lines), got %s." % [missing.map(func(p: Dictionary) -> String: return p["text"])])

	var removed: Array = LevelProblems.removed(work, "01_HOUSE", PackedStringArray(["DOOR_1"]))
	if removed.size() != 1 or int(removed[0]["line"]) != 4 or not String(removed[0]["text"]).contains("DOOR_1"):
		return _fail("The line naming the removed DOOR_1 should be listed, got %s." % [removed.map(func(p: Dictionary) -> String: return p["text"])])
	if not LevelProblems.removed(work, "01_HOUSE", PackedStringArray()).is_empty():
		return _fail("With nothing removed, no line should be listed.")

	var spawn := {"main": lvl + "dcote/visitor1spawn.hfs", "what": "spawn Visitor1"}
	if not LevelProblems.air(spawn, 20.0).is_empty():
		return _fail("A spawn 20 cm above the floor is fine.")
	var high: Array = LevelProblems.air(spawn, 150.0)
	if high.size() != 1 or String(high[0]["text"]) != "spawn Visitor1: 1.5 m above the floor" or String(high[0]["main"]) != spawn["main"]:
		return _fail("A spawn 1.5 m up should be listed with its marker, got %s." % [high])
	var none: Array = LevelProblems.air(spawn, INF)
	if none.size() != 1 or not String(none[0]["text"]).contains("nothing under it"):
		return _fail("A spawn with nothing under it should be listed, got %s." % [none])
	var orig := Vector3(100, 200, 0)
	if not LevelProblems.moved("Walks here: Police", "path", orig + Vector3(900, 0, 0), orig, lvl + "main.hfs", 4).is_empty():
		return _fail("A walk point moved 9 m is fine.")
	var far: Array = LevelProblems.moved("Walks here: Police", "path", orig + Vector3(1500, 0, 0), orig, lvl + "main.hfs", 4)
	if far.size() != 1 or String(far[0]["text"]) != "Walks here: Police: moved 15 m from where the game has it" or far[0]["orig"] != orig or int(far[0]["line"]) != 4:
		return _fail("A walk point moved 15 m should be listed with where the game has it, got %s." % [far])
	if not LevelProblems.moved("Sound", "sound", orig + Vector3(5000, 0, 0), orig, "", 0).is_empty():
		return _fail("A moved sound leans on no other script logic: not listed.")
	_rm(work)
	print("PASS level-problems")
	quit(0)


func _rm(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _fail(why: String) -> void:
	printerr("FAIL level-problems: " + why)
	quit(1)
