extends SceneTree
## Run with Godot --headless --path gui --script ../tests/level-logic-panel.gd.
## Checks that View > Level Logic shows a report of dcotemod level logic: the gaps first, the scripts with which games
## run them, the globals, and that the filters keep only what they say. The report here is made up for the test.

var LogicPanel: GDScript


func _initialize() -> void:
	_test.call_deferred()


func _report() -> Dictionary:
	var json := """{"level":"99_TEST","notes":[],
	"scripts":[
	 {"key":"99_test/button.hfs","path":"src/gamescripts/99_test/button.hfs","runs":"player","why":"BUTTON_A starts it when a player uses it",
	  "starts":[{"how":"object","by":"BUTTON_A","line":0,"detail":"usepoint, used","event":1}]},
	 {"key":"99_test/setup.hfs","path":"src/scripts/99_test/setup.hfs","runs":"all","why":"the level's start","starts":[]}],
	"hooks":[{"object":"BUTTON_A","kind":"USEPOINT","event":1,"when":"used","script":"gamescripts\\\\99_test\\\\button.hfs","place":[100,200,50]}],
	"globals":[{"name":"nButtons","type":"Int","array":false,"persistent":false,"oneplayer":true,
	  "sets":[{"script":"src/gamescripts/99_test/button.hfs","line":4},{"script":"src/scripts/99_test/setup.hfs","line":5}],
	  "reads":[{"script":"src/gamescripts/99_test/button.hfs","line":2}]}],
	"effects":[
	 {"category":"door","sync":"shared","function":"D_SetDoorLocked","script":"src/scripts/99_test/setup.hfs","line":6,"text":"D_SetDoorLocked(szDoor, 1)","target":"TEST_DOOR_01","runs":"all"},
	 {"category":"cutscene","sync":"own","function":"D_PlayDobCutScene","script":"src/gamescripts/99_test/button.hfs","line":7,"text":"D_PlayDobCutScene(\\"TEST_END\\")","target":"TEST_END","runs":"player"},
	 {"category":"level","sync":"own","function":"D_LoadLevel","script":"src/gamescripts/99_test/button.hfs","line":8,"text":"D_LoadLevel(\\"98_NEXT\\")","target":"98_NEXT","runs":"player"}]}"""
	return JSON.parse_string(json)


func _test() -> void:
	LogicPanel = load("res://src/UI/MainScreens/LevelViewer/LevelLogicPanel.gd")
	var p: AcceptDialog = LogicPanel.new()
	root.add_child(p)
	var data := _report()
	if data.is_empty():
		return _fail("the made-up report does not parse")
	p.set_data(data)
	var tree: Tree = p.tree
	var top := tree.get_root().get_children()
	if top.size() != 6 or not top[0].get_text(0).begins_with("Gaps"):
		return _fail("six sections with the gaps first: %s" % top.map(func(t: TreeItem) -> String: return t.get_text(0)))
	var gaps: Array = top[0].get_children().map(func(t: TreeItem) -> String: return t.get_text(0))
	if gaps != ["Global nButtons changes in one game", "D_PlayDobCutScene(\"TEST_END\")", "D_LoadLevel(\"98_NEXT\")"]:
		return _fail("the gaps: %s" % [gaps])
	var gap_open: Dictionary = top[0].get_child(1).get_metadata(0)
	if gap_open.get("script") != "src/gamescripts/99_test/button.hfs" or int(gap_open.get("line")) != 7:
		return _fail("a gap opens its script at its line: %s" % gap_open)
	var button: TreeItem = top[1].get_child(0)
	if button.get_text(0) != "gamescripts/99_test/button.hfs" or button.get_text(1) != "One player's game":
		return _fail("the button's script runs in one player's game: %s, %s" % [button.get_text(0), button.get_text(1)])
	if not button.get_child(0).get_text(0).contains("BUTTON_A"):
		return _fail("the button's script shows the object that starts it")
	var g: TreeItem = top[2].get_child(0)
	if g.get_text(1) != "Differs between players" or g.get_child_count() != 3:
		return _fail("nButtons differs between players, set twice and read once")
	# Gaps only: just the gaps section
	p.filter.select(1)
	p.refill()
	if tree.get_root().get_child_count() != 1:
		return _fail("Gaps only shows only the gaps")
	# One player's game: the setup script and the door it locks are left out
	p.filter.select(2)
	p.refill()
	top = tree.get_root().get_children()
	if top[1].get_child_count() != 1 or top[3].get_child_count() != 2:
		return _fail("One player's game keeps the button's script and its two calls")
	# the search keeps matching rows
	p.filter.select(0)
	p.search.text = "98_next"
	p.refill()
	top = tree.get_root().get_children()
	if top[0].get_child_count() != 1 or top[4].get_child_count() != 1:
		return _fail("searching 98_next keeps the level change")
	print("PASS")
	quit(0)


func _fail(why: String) -> void:
	printerr("FAIL: " + why)
	quit(1)
