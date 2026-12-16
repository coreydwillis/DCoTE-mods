extends RefCounted
## Which dcotemod the Studio runs. A dcotemod path chosen in Project Settings is saved, and the Studio kept running it
## after an update: the new Studio then asked that older dcotemod for commands it didn't have ("Unknown command").
## So the saved one is used only while it is there and no older than the Studio, or when the one that came with the
## Studio isn't current either.

const UpdateCheck := preload("res://src/Classes/UpdateCheck.gd")


## saved: the path in Project Settings ("" for none). bundled: the one that came with the Studio. mine: the Studio's
## version. version_of(path) gives a dcotemod's version ("" if it doesn't run), exists(path) whether a file is there.
## Returns {path, note, forget}: the dcotemod to run, a line for the Output panel ("" for none), and whether to clear
## the saved path so that Project Settings follow the one that came with the Studio from now on.
static func pick(saved: String, bundled: String, mine: String, version_of: Callable, exists: Callable) -> Dictionary:
	if saved == "" or same_path(saved, bundled):
		return {"path": bundled, "note": "", "forget": false}
	if not exists.call(saved):
		return {"path": bundled, "forget": true,
			"note": "The dcotemod chosen in Project Settings (%s) is gone, so Mod Studio uses the one that came with it." % saved}
	var v: String = version_of.call(saved)
	if v != "" and not UpdateCheck.is_newer(mine, v):
		return {"path": saved, "note": "", "forget": false}   # current, or newer: a build being tested
	var was := ("is version %s, older than this Mod Studio (%s)" % [v, mine]) if v != "" else "doesn't run"
	if exists.call(bundled):
		var vb: String = version_of.call(bundled)
		if vb != "" and not UpdateCheck.is_newer(mine, vb):
			return {"path": bundled, "forget": true,
				"note": "The dcotemod chosen in Project Settings (%s) %s, so Mod Studio uses the one that came with it." % [saved, was]}
	return {"path": saved, "forget": false,
		"note": "The dcotemod chosen in Project Settings (%s) %s. Some tasks will fail until you choose a current one in Project > Project Settings." % [saved, was]}


## A dcotemod's version from its "version" line ("dcotemod 0.7.7 (DCoTE-mods; ...)"), or "" if it doesn't run.
static func version_of(path: String) -> String:
	var out := []
	if OS.execute(path, PackedStringArray(["version"]), out, true) != 0 or out.is_empty():
		return ""
	var words := String(out[0]).strip_edges().split(" ", false)
	return words[1] if words.size() > 1 and words[1].left(1).is_valid_int() else ""


static func same_path(a: String, b: String) -> bool:
	a = a.replace("\\", "/").simplify_path()
	b = b.replace("\\", "/").simplify_path()
	return a.nocasecmp_to(b) == 0 if OS.has_feature("windows") else a == b
