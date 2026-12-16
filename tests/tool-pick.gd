extends SceneTree
## Run with Godot --headless --path gui --script ../tests/tool-pick.gd.
## Checks which dcotemod the Studio runs when Project Settings name one: an older saved one gives way to the one that
## came with the Studio, a newer or current one is kept, and a gone one is forgotten. The versions here are made up.

var ToolPick: GDScript
var versions := {}   # path: the version a made-up dcotemod there reports ("" if it doesn't run)


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	ToolPick = load("res://src/Classes/ToolPick.gd")
	var bundled := "/studio/dcotemod"
	versions = {bundled: "0.7.8", "/old/dcotemod": "0.7.6", "/dev/dcotemod": "0.8.0", "/same/dcotemod": "0.7.8",
		"/broken/dcotemod": ""}
	var r := _pick("", bundled)
	if r["path"] != bundled or r["note"] != "" or r["forget"]:
		return _fail("no saved path should use the bundled one quietly: %s" % r)
	r = _pick("/old/dcotemod", bundled)
	if r["path"] != bundled or not r["forget"] or not "0.7.6" in r["note"]:
		return _fail("an older saved one should give way to the bundled one: %s" % r)
	r = _pick("/dev/dcotemod", bundled)
	if r["path"] != "/dev/dcotemod" or r["forget"] or r["note"] != "":
		return _fail("a newer saved one should be kept: %s" % r)
	r = _pick("/same/dcotemod", bundled)
	if r["path"] != "/same/dcotemod" or r["forget"]:
		return _fail("a current saved one should be kept: %s" % r)
	r = _pick("/gone/dcotemod", bundled)
	if r["path"] != bundled or not r["forget"]:
		return _fail("a gone saved one should be forgotten: %s" % r)
	r = _pick("/broken/dcotemod", bundled)
	if r["path"] != bundled or not r["forget"]:
		return _fail("a saved one that doesn't run should give way: %s" % r)
	# the bundled one is old too (only the Studio was copied over): keep the choice, say so
	versions[bundled] = "0.7.5"
	r = _pick("/old/dcotemod", bundled)
	if r["path"] != "/old/dcotemod" or r["forget"] or r["note"] == "":
		return _fail("with no current one, keep the saved one and say so: %s" % r)
	if ToolPick.version_of("/no/such/dcotemod") != "":
		return _fail("a missing dcotemod should have no version")
	print("PASS tool-pick")
	quit(0)


func _pick(saved: String, bundled: String) -> Dictionary:
	return ToolPick.pick(saved, bundled, "0.7.8", func(p: String) -> String: return versions.get(p, ""),
		func(p: String) -> bool: return versions.has(p))


func _fail(why: String) -> void:
	printerr("FAIL tool-pick: " + why)
	quit(1)
