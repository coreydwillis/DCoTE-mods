extends SceneTree
## Run with Godot --headless --path gui --script ../tests/play-from-here.gd.
## Checks the start Levels > Play from Here writes (#89) on a small made-up project: a script that waits a moment,
## moves the player to the point and turns them to face the view's way, started at the end of the level's main
## script, and that taking it out leaves the level's scripts as they were. No game files are needed.

var LevelMade: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _write(work: String, rel: String, lines: Array) -> void:
	DirAccess.make_dir_recursive_absolute(work.path_join(rel).get_base_dir())
	var f := FileAccess.open(work.path_join(rel), FileAccess.WRITE)
	f.store_string("\r\n".join(lines) + "\r\n")
	f.close()


func _read(work: String, rel: String) -> String:
	return FileAccess.get_file_as_string(work.path_join(rel))


func _test() -> void:
	LevelMade = load("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
	var work := ProjectSettings.globalize_path("user://play-from-here-test")
	_rm(work)
	var main := "src/scripts/01_house/house1.hfs"
	_write(work, main, ["Character cOne;", "cOne = AddCharacter(\"One\", ptOne, 0F, \"01_HOUSE/one.hfs\");",
		"D_CloseLoadingScreen();", "Exit();"])
	var before := _read(work, main)

	var at := Vector3(120.5, -340.0, 15.0)
	var look := Vector3(620.5, -340.0, 175.0)
	var s: Dictionary = LevelMade.play_here_settings(look)
	if String(s["kind"]) != "player" or String(s["playhere"]) != "1" or String(s["look"]) != "620.5,-340,175":
		return _fail("Play from Here settings: %s" % [s])
	var r: Dictionary = LevelMade.add(work, "01_HOUSE", s, at)
	if r.has("error"):
		return _fail("Adding the Play from Here start: " + String(r["error"]))
	var made: Array = r["made"]
	if made.size() != 1 or String(made[0]).get_file() != "playfromhere.hfs":
		return _fail("It should write one script, playfromhere.hfs, not %s." % [made])
	var text := _read(work, made[0])
	for want: String in ["Wait(1F);", "ptTo = MakePoint(120.5F, -340F, 15F);", "D_PlayerTeleport(ptTo, 0F, 0F, 0F, 0F);",
			"ptLook = MakePoint(620.5F, -340F, 175F);", "D_PlayerLookAtPoint(ptLook, 0F);"]:
		if not text.contains(want):
			return _fail("playfromhere.hfs lacks %s:\n%s" % [want, text])
	if text.find("Wait(") > text.find("D_PlayerTeleport"):
		return _fail("It should wait before it moves the player.")
	var lines := _read(work, main).split("\r\n")
	var run := -1
	for i in lines.size():
		if lines[i].contains("playfromhere.hfs") and lines[i].contains(LevelMade.MARK):
			run = i
	if run < 0 or not lines[run].contains("Play from Here start") or run < 2:
		return _fail("The main script should start it after the loading screen closes:\n%s" % _read(work, main))

	var gs: Array = LevelMade.play_here_groups(work, "01_HOUSE")
	if gs.size() != 1 or gs[0]["at"] != at:
		return _fail("play_here_groups should find the one start at its point, got %s." % [gs])
	# a thing added by hand is not a Play from Here start, and stays when it is taken out
	var mine: Dictionary = LevelMade.add(work, "01_HOUSE", {"kind": "player"}, Vector3(1, 2, 3))
	if mine.has("error") or LevelMade.play_here_groups(work, "01_HOUSE").size() != 1:
		return _fail("A Player Teleport added by hand should not count as a Play from Here start.")
	var errors: Array = LevelMade.remove_play_here(work, "01_HOUSE")
	if not errors.is_empty():
		return _fail("Taking it out: %s" % [errors])
	if FileAccess.file_exists(work.path_join(made[0])) or not LevelMade.play_here_groups(work, "01_HOUSE").is_empty():
		return _fail("playfromhere.hfs should be gone.")
	if _read(work, main).contains("playfromhere") or not FileAccess.file_exists(work.path_join(String(mine["made"][0]))):
		return _fail("Only the Play from Here start should be taken out:\n%s" % _read(work, main))
	LevelMade.remove(work, LevelMade.groups(work, "01_HOUSE")[0])
	if _read(work, main) != before:
		return _fail("The main script should be as it was:\n%s" % _read(work, main))
	_rm(work)
	print("PASS play-from-here")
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
	printerr("FAIL play-from-here: " + msg)
	quit(1)
