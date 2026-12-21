## Check for Problems on the Levels screen (#90): what in a level is likely to break it, each with where to look.
## The checks that read only the scripts are here, so a test can run them without a level open. The Levels screen
## adds the ones that need the level drawn (a spawn with no floor under it).
extends RefCounted

const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const ScriptRefs := preload("res://src/UI/MainScreens/LevelViewer/ScriptRefs.gd")

## How far above what is under it a spawn can be before it is listed (cm). A character the game starts in the air
## has no place on the walk mesh, and the game crashes when it moves.
const AIR_CM := 50.0
## How far a game script point a path or a trigger uses can be moved before it is listed (cm).
const MOVED_CM := 1000.0
## The kinds of script point that other script logic leans on: a scripted walk, a distance trigger, a point stored for
## other scripts, a point handed to another script.
const MOVED_KINDS := {"path": "a scripted walk goes here", "distance": "something happens when the player or a character comes near it",
	"stored": "other scripts read it by name", "script": "another script is handed it"}

static var _rx_run := RegEx.create_from_string("(?i)\\bRunScript\\w*\\((?:\\s*\\w+\\s*,)?\\s*\"([^\"]+\\.hfs)\"")


## A row of the list: what is wrong (text), what to do (why), and where to look: main (a thing made with Add, whose
## marker the row selects) or rel and line (a script line, which the row opens).
static func row(text: String, why: String, main := "", rel := "", line := 0) -> Dictionary:
	return {"text": text, "why": why, "main": main, "rel": rel, "line": line}


## Things made with Add that won't happen in the game: nothing starts them, or the line that starts them is turned
## off. groups: LevelMade.groups(work, level).
static func added(groups: Array) -> Array:
	var r := []
	for g: Dictionary in groups:
		var main := String(g["main"])
		var what := String(g.get("what", main.get_file()))
		var starts: Array = g.get("starts", [])
		if starts.is_empty():
			r.append(row("%s: nothing starts it" % what,
				"No line in the level's scripts starts %s, so it never happens in the game. Remove it and add it again." % main.get_file(), main))
			continue
		var on := starts.filter(func(s: Array) -> bool: return not String(s[2]).strip_edges().begins_with("//"))
		if on.is_empty():
			r.append(row("%s: the line that starts it is turned off" % what,
				"%s line %d is a comment, so it never happens in the game. Open the line and take out the // to turn it on." % [String(starts[0][0]).get_file(), int(starts[0][1])],
				main, String(starts[0][0]), int(starts[0][1])))
	return r


## Lines the Studio wrote that start a script that is no longer there: the game stops the script with that line.
## texts: rel -> the script's text, for every script of the level.
static func missing_scripts(work: String, texts: Dictionary) -> Array:
	var r := []
	var rels := texts.keys()
	rels.sort()
	for rel: String in rels:
		var lines := String(texts[rel]).replace("\r\n", "\n").split("\n")
		for i in lines.size():
			var t := lines[i]
			if not t.contains(LevelMade.MARK) or t.strip_edges().begins_with("//"):
				continue
			for m in _rx_run.search_all(t):
				var name := m.get_string(1)
				if LevelMade.script_file(work, name) == "":
					r.append(row("%s line %d starts %s, which is missing" % [rel.get_file(), i + 1, name.get_file()],
						"The script was deleted or renamed. Remove what Add made for it, or take the line out.", "", rel, i + 1))
	return r


## Every script of the level: rel -> text (an open script as the editor has it).
static func level_texts(work: String, level: String) -> Dictionary:
	var all := {}
	for folder: String in ScriptMarkers.folders_for(work, level):
		LevelMade._read_all(work, folder, all)
	return all


## Script lines that name something removed from the level. names: the game's names of what was removed.
static func removed(work: String, level: String, names: PackedStringArray, text_of := Callable()) -> Array:
	var r := []
	for h: Dictionary in ScriptRefs.find(work, level, names, text_of):
		var how: String = {ScriptRefs.ACT: "acts on it", ScriptRefs.SET: "sets a variable from it", ScriptRefs.CHECK: "tests it"}[h["kind"]]
		r.append(row("%s line %d names %s, which you removed (%s)" % [String(h["rel"]).get_file(), h["line"], h["name"], how],
			"The game still has it, shrunk to nothing. A script that waits for it (a door to open, an item to pick up) can wait forever. Bring it back, or turn the line off.",
			"", h["rel"], h["line"]))
	return r


## A spawn made with Add whose point is in the air. gap_cm: how far above what is under it (INF: nothing under it).
static func air(g: Dictionary, gap_cm: float) -> Array:
	if gap_cm <= AIR_CM:
		return []
	var what := String(g.get("what", String(g["main"]).get_file()))
	if gap_cm == INF:
		return [row("%s: nothing under it" % what,
			"The spawn's point has no floor under it. The game crashes when this character moves. Drag the marker onto a floor.", String(g["main"]))]
	return [row("%s: %.1f m above the floor" % [what, gap_cm / 100.0],
		"A character started in the air has no place on the walk mesh, and the game crashes when it moves. Drag the marker down onto the floor.", String(g["main"]))]


## A point of the game's scripts moved far from where the game has it, when other script logic leans on it.
## kind: its marker kind; pos, orig: where it is now and where the game has it (cm); rel, line: its script line.
static func moved(label: String, kind: String, pos: Vector3, orig: Vector3, rel: String, line: int) -> Array:
	if not MOVED_KINDS.has(kind) or pos.distance_to(orig) <= MOVED_CM:
		return []
	var r := row("%s: moved %.0f m from where the game has it" % [label, pos.distance_to(orig) / 100.0],
		"In the game's scripts %s. Far from the place the level was made for, a walk can go through walls or a trigger can be out of reach. Pick it and click Put Back in the Inspector if the move wasn't meant." % MOVED_KINDS[kind],
		"", rel, line)
	r["orig"] = orig
	return [r]


## Things made with Add that this version of the Studio would write differently (LevelMade.stale_reason): an older
## Studio wrote them, before a fix, or their scripts were changed by hand. The row's fix writes them again.
static func stale(work: String, level: String, groups: Array) -> Array:
	var r := []
	for g: Dictionary in groups:
		var why := LevelMade.stale_reason(work, level, g)
		if why == "":
			continue
		var what := String(g.get("what", String(g["main"]).get_file()))
		var p := row("%s: written by an older Studio (%s)" % [what, why],
			"This version of the Studio writes it differently: an older version wrote it, and a fix may have changed it since, or its scripts were changed by hand. Write Again writes it as this version does, with the same settings and place (changes made by hand to its scripts are lost).",
			String(g["main"]))
		p["fix"] = "write"
		r.append(p)
	return r

