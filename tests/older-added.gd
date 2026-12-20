extends SceneTree
## Run with Godot --headless --path gui --script ../tests/older-added.gd.
## Checks that Check for Problems finds things made with Add that this version of the Studio would write differently
## (#37): a script line an older Studio didn't write, and a level started in fewer places than now, and that Write
## Again (LevelMade.change with the same settings) brings each up to date. No game files are needed.

var LevelMade: GDScript
var LevelProblems: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _write(work: String, rel: String, lines: Array) -> void:
	DirAccess.make_dir_recursive_absolute(work.path_join(rel).get_base_dir())
	var f := FileAccess.open(work.path_join(rel), FileAccess.WRITE)
	f.store_string("\r\n".join(lines) + "\r\n")
	f.close()


func _read(work: String, rel: String) -> String:
	return FileAccess.get_file_as_string(work.path_join(rel))


func _group(work: String) -> Dictionary:
	var gs: Array = LevelMade.groups(work, "01_HOUSE")
	return gs[0] if gs.size() == 1 else {}


func _test() -> void:
	LevelMade = load("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
	LevelProblems = load("res://src/UI/MainScreens/LevelViewer/LevelProblems.gd")
	var work := ProjectSettings.globalize_path("user://older-added-test")
	_rm(work)
	var main := "src/scripts/01_house/house1.hfs"
	# two ways out once the loading screen has closed: the start line goes before each
	_write(work, main, ["Character cOne;", "int nDone;", "cOne = AddCharacter(\"One\", ptOne, 0F, \"01_HOUSE/one.hfs\");",
		"D_CloseLoadingScreen();", "if (nDone == 1)", "{", "    Exit();", "}", "Exit();"])
	var r: Dictionary = LevelMade.add(work, "01_HOUSE", {"kind": "stored", "name": "Hideout"}, Vector3(10, 20, 30))
	if r.has("error"):
		return _fail("Adding a named point: " + String(r["error"]))
	var g := _group(work)
	if g.is_empty() or (g["starts"] as Array).size() != 2:
		return _fail("The named point should be started before both Exit() lines, got %s." % [g.get("starts")])
	if LevelMade.stale_reason(work, "01_HOUSE", g) != "":
		return _fail("Just written, it is up to date, not: " + LevelMade.stale_reason(work, "01_HOUSE", g))
	if not LevelProblems.stale(work, "01_HOUSE", [g]).is_empty():
		return _fail("Check for Problems should list nothing for it.")

	# an older Studio wrote no Print line
	var rel := String(g["main"])
	_write(work, rel, Array(_read(work, rel).replace("\r", "").split("\n")).filter(func(l: String) -> bool: return not l.begins_with("Print(")))
	g = _group(work)
	var why: String = LevelMade.stale_reason(work, "01_HOUSE", g)
	if not why.contains("differs"):
		return _fail("A script without the Print line should differ, got '%s'." % why)
	var rows: Array = LevelProblems.stale(work, "01_HOUSE", [g])
	if rows.size() != 1 or String(rows[0]["fix"]) != "write" or String(rows[0]["main"]) != rel or not String(rows[0]["text"]).contains("older Studio"):
		return _fail("Check for Problems should list it with Write Again, got %s." % [rows])
	if not LevelMade.change(work, "01_HOUSE", g, (g["settings"] as Dictionary).duplicate(true)).is_empty():
		return _fail("Writing it again failed.")
	g = _group(work)
	if LevelMade.stale_reason(work, "01_HOUSE", g) != "" or not _read(work, rel).contains("Print("):
		return _fail("Written again, it should be up to date.")

	# an older Studio started it only at the end, not before every Exit()
	var lines := _read(work, main).replace("\r", "").split("\n")
	var first := -1
	for i in lines.size():
		if lines[i].contains(LevelMade.MARK):
			first = i
			break
	lines.remove_at(first)
	_write(work, main, Array(lines).slice(0, lines.size() - 1))
	g = _group(work)
	if (g["starts"] as Array).size() != 1 or not LevelMade.stale_reason(work, "01_HOUSE", g).contains("fewer places"):
		return _fail("Started in one place of two, it should be listed, got '%s'." % LevelMade.stale_reason(work, "01_HOUSE", g))
	LevelMade.change(work, "01_HOUSE", g, (g["settings"] as Dictionary).duplicate(true))
	g = _group(work)
	if (g["starts"] as Array).size() != 2 or LevelMade.stale_reason(work, "01_HOUSE", g) != "":
		return _fail("Written again, it should be started in both places.")

	# one made before the Studio kept its settings can't be written again: not listed
	_write(work, "src/scripts/01_house/dcote/oldone.hfs", [LevelMade.HEADER % "something", "Exit();"])
	for og: Dictionary in LevelMade.groups(work, "01_HOUSE"):
		if String(og["main"]).ends_with("oldone.hfs") and LevelMade.stale_reason(work, "01_HOUSE", og) != "":
			return _fail("A thing with no settings can't be written again, so it should not be listed.")
	_rm(work)
	print("PASS older-added")
	quit(0)


func _rm(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _fail(msg: String) -> void:
	printerr("FAIL older-added: " + msg)
	quit(1)
