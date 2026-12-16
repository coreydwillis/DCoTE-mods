## View > Level Logic: how the level's scripts fit together, and what of it reaches every player in multiplayer
## (dcotemod level logic LEVEL --json). A tree of the gaps (what only one player's game does), the scripts with what
## starts each and which games run it, the globals with where they are set and read, what the scripts do by kind, the
## level changes and sub-levels, the level's objects that start scripts, the events with who raises and answers each,
## and the characters and models the scripts add. Double-click a row to open its script at that line.
class_name LevelLogicPanel
extends AcceptDialog

const FILTERS := [
	["Everything", "Every script, global and call the report has"],
	["Gaps only", "Only what one player's game does and the others never see: where multiplayer needs to share more"],
	["One player's game", "Only scripts and calls that run in the game of the player who set them off (a use point, a volume)"],
]
const SHARED := Color(0.45, 0.9, 0.5)
const PARTLY := Color(0.95, 0.8, 0.35)
const ONE := Color(1.0, 0.55, 0.45)
const MUTED := Color(0.7, 0.7, 0.7)
const CATEGORIES := {
	"door": "Doors", "pickup": "Pickups", "inventory": "Inventory", "character": "Characters", "death": "Deaths",
	"player": "The player", "cutscene": "Cutscenes", "trigger": "Triggers", "event": "Events", "level": "Level changes",
	"save": "Saves", "journal": "Journal", "scenery": "Scenery and physics", "world": "World state",
	"oneshot": "One-time world actions", "sound": "Sounds",
}

var level := ""
var data := {}
var tree: Tree
var summary: Label
var filter: OptionButton
var search: LineEdit
## run(args, on_done(code, out)): how the report is read (the Levels screen's queue); set before show_level
var runner := Callable()


func _init() -> void:
	title = "Level Logic"
	ok_button_text = "Close"
	size = Vector2i(980, 640)
	min_size = Vector2i(560, 360)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(summary)
	var bar := HBoxContainer.new()
	box.add_child(bar)
	filter = OptionButton.new()
	for i in FILTERS.size():
		filter.add_item(FILTERS[i][0], i)
		filter.set_item_tooltip(i, FILTERS[i][1])
	filter.item_selected.connect(func(_i: int) -> void: refill())
	bar.add_child(filter)
	search = LineEdit.new()
	search.placeholder_text = "Filter by script, global, object or call"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_t: String) -> void: refill())
	bar.add_child(search)
	var again := Button.new()
	again.text = "Read Again"
	again.tooltip_text = "Reads the level's scripts again, with your latest saved changes"
	again.pressed.connect(func() -> void: show_level(level))
	bar.add_child(again)
	var help := Button.new()
	help.text = "?"
	help.tooltip_text = "What this shows and how multiplayer uses it"
	help.pressed.connect(func() -> void: OS.shell_open("https://github.com/coreydwillis/DCoTE-mods/blob/main/docs/multiplayer-script-logic.md"))
	bar.add_child(help)
	tree = Tree.new()
	tree.columns = 3
	tree.column_titles_visible = true
	tree.set_column_title(0, "What")
	tree.set_column_title(1, "In multiplayer")
	tree.set_column_title(2, "Where")
	tree.set_column_expand_ratio(0, 3)
	tree.set_column_expand_ratio(1, 2)
	tree.set_column_expand_ratio(2, 2)
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.item_activated.connect(_on_activated)
	box.add_child(tree)


## Reads the report for lv and shows it.
func show_level(lv: String) -> void:
	level = lv
	title = "Level Logic: %s" % lv
	summary.text = "Reading the scripts of %s..." % lv
	tree.clear()
	if not runner.is_valid():
		return
	runner.call(PackedStringArray(["level", "logic", lv, "--json"]) + Global.work_args(), func(code: int, out: String) -> void:
		if lv != level:
			return
		var parsed: Variant = JSON.parse_string(_json_line(out)) if code == 0 else null
		if parsed is Dictionary:
			set_data(parsed)
		else:
			summary.text = "The level's logic could not be read. The Log has what dcotemod said."
			Global.log_failure(out))


## The report's JSON: the last line that starts with {, as other lines may be progress.
static func _json_line(out: String) -> String:
	var lines := out.strip_edges().split("\n")
	for i in range(lines.size() - 1, -1, -1):
		if lines[i].strip_edges().begins_with("{"):
			return lines[i]
	return ""


func set_data(d: Dictionary) -> void:
	data = d
	refill()


## Whether a call is a gap: done in one player's game, not shared, and not only that player's own business.
static func is_gap(e: Dictionary) -> bool:
	return String(e.get("runs", "")) == "player" and not (String(e.get("sync", "")) in ["shared", "local"])


static func runs_text(runs: String) -> String:
	match runs:
		"all": return "Every game"
		"player": return "One player's game"
		"engine": return "Each game where its event happens"
	return "Not known"


static func sync_text(sync: String) -> String:
	match sync:
		"shared": return "Shared"
		"partly": return "Partly shared"
		"local": return "That player's own"
	return "Not shared"


static func event_text(runs: String) -> String:
	match runs:
		"player": return "Answered in one player's game"
		"all": return "Answered in every game"
		"engine": return "Raised by the game in each game"
	return "Not known"


static func _where(script: String, line: int) -> String:
	var short := script.trim_prefix("src/")
	return "%s:%d" % [short, line] if line > 0 else short


func _matches(texts: Array) -> bool:
	var q := search.text.strip_edges().to_lower() if search != null else ""
	if q == "":
		return true
	for t: Variant in texts:
		if String(t).to_lower().contains(q):
			return true
	return false


func _row(parent: TreeItem, what: String, mp: String, where: String, color := Color(0, 0, 0, 0), open := {}) -> TreeItem:
	var it := tree.create_item(parent)
	it.set_text(0, what)
	it.set_tooltip_text(0, what)
	it.set_text(1, mp)
	it.set_text(2, where)
	it.set_tooltip_text(2, where)
	if color.a > 0:
		it.set_custom_color(1, color)
	if not open.is_empty():
		it.set_metadata(0, open)
	return it


func _section(text: String) -> TreeItem:
	var it := tree.create_item(tree.get_root())
	it.set_text(0, text)
	it.set_selectable(0, false)
	it.set_selectable(1, false)
	it.set_selectable(2, false)
	return it


static func _color(sync: String, runs: String) -> Color:
	if sync == "shared":
		return SHARED
	if sync == "local":
		return MUTED
	if runs == "player":
		return ONE if sync != "partly" else PARTLY
	return MUTED


## Fills the tree from data, by the filter and the search.
func refill() -> void:
	tree.clear()
	tree.create_item()
	if data.is_empty():
		return
	var mode := filter.selected if filter != null else 0
	var scripts: Array = data.get("scripts", [])
	var globals: Array = data.get("globals", [])
	var effects: Array = data.get("effects", [])
	var hooks: Array = data.get("hooks", [])
	var gaps := effects.filter(func(e: Dictionary) -> bool: return is_gap(e))
	var one_globals := globals.filter(func(g: Dictionary) -> bool: return bool(g.get("oneplayer", false)))
	var notes: Array = data.get("notes", [])
	summary.text = "%d scripts, %d script hooks on the level's objects, %d globals. %d things only one player's game does, and %d globals that differ between players." % [
		scripts.size(), hooks.size(), globals.size(), gaps.size(), one_globals.size()]
	if not notes.is_empty():
		summary.text += " " + " ".join(PackedStringArray(notes))

	# the gaps first: what multiplayer needs to share
	var sec := _section("Gaps: what only one player's game does")
	for g: Dictionary in one_globals:
		var sets: Array = g.get("sets", [])
		var first: Dictionary = sets[0] if not sets.is_empty() else {}
		if _matches([g["name"]]):
			_row(sec, "Global %s changes in one game" % g["name"], "Not shared", _where(first.get("script", ""), int(first.get("line", 0))),
				ONE, first)
	for e: Dictionary in gaps:
		if _matches([e["text"], e["script"], e.get("target", "")]):
			_row(sec, e["text"], "%s, %s" % [sync_text(e["sync"]), String(CATEGORIES.get(e["category"], e["category"])).to_lower()],
				_where(e["script"], int(e["line"])), _color(e["sync"], e["runs"]), {"script": e["script"], "line": e["line"]})
	if sec.get_child_count() == 0:
		_row(sec, "None found", "", "")
	if mode == 1:
		return

	sec = _section("Scripts: what starts each, and which games run it")
	for s: Dictionary in scripts:
		if mode == 2 and s["runs"] != "player":
			continue
		var starts: Array = s.get("starts", [])
		var words := [s["path"]]
		for st: Dictionary in starts:
			words.append(st["by"])
		if not _matches(words):
			continue
		var it := _row(sec, String(s["path"]).trim_prefix("src/"), runs_text(s["runs"]), "", _color("", s["runs"]), {"script": s["path"], "line": 0})
		it.set_tooltip_text(1, s.get("why", ""))
		it.collapsed = true
		for st: Dictionary in starts:
			if st["how"] == "object":
				_row(it, "The level's %s (%s)" % [st["by"], st["detail"]], "", "")
			else:
				_row(it, st["detail"], "", _where(st["by"], int(st["line"])), Color(0, 0, 0, 0), {"script": st["by"], "line": st["line"]})
		if starts.is_empty():
			_row(it, "Nothing names it: the level's start, or a name made at run time", "", "")

	sec = _section("Globals (not shared between players yet)")
	for g: Dictionary in globals:
		if mode == 2 and not bool(g.get("oneplayer", false)):
			continue
		if not _matches([g["name"]]):
			continue
		var kind := String(g["type"]) + (" array" if g.get("array", false) else "") + (", kept between levels" if g.get("persistent", false) else "") \
			+ (", how far the player got" if g.get("progress", false) else "")
		var it := _row(sec, "%s (%s)" % [g["name"], kind], "Differs between players" if g.get("oneplayer", false) else "Same in every game",
			"", ONE if g.get("oneplayer", false) else MUTED)
		it.collapsed = true
		for r: Dictionary in g.get("sets", []):
			_row(it, "Set", "", _where(r["script"], int(r["line"])), Color(0, 0, 0, 0), r)
		for r: Dictionary in g.get("reads", []):
			_row(it, "Read", "", _where(r["script"], int(r["line"])), Color(0, 0, 0, 0), r)

	sec = _section("What the scripts do, by kind")
	var by := {}
	for e: Dictionary in effects:
		if mode == 2 and e["runs"] != "player":
			continue
		if not _matches([e["text"], e["script"], e.get("target", "")]):
			continue
		var cat := String(e["category"])
		if not by.has(cat):
			by[cat] = _row(sec, String(CATEGORIES.get(cat, cat)), "", "")
			(by[cat] as TreeItem).collapsed = true
		_row(by[cat], e["text"], "%s; %s" % [sync_text(e["sync"]), runs_text(e["runs"]).to_lower()], _where(e["script"], int(e["line"])),
			_color(e["sync"], e["runs"]), {"script": e["script"], "line": e["line"]})

	sec = _section("Level changes")
	for sub: Variant in data.get("sublevels", []):
		if _matches([sub]):
			_row(sec, "Sub-level %s" % sub, "", "")
	for e: Dictionary in effects:
		if e["category"] != "level" or (mode == 2 and e["runs"] != "player"):
			continue
		var target := String(e.get("target", ""))
		_row(sec, "%s %s" % [e["function"], target if target != "" else "(a name made at run time)"], runs_text(e["runs"]),
			_where(e["script"], int(e["line"])), _color(e["sync"], e["runs"]), {"script": e["script"], "line": e["line"]})
	if sec.get_child_count() == 0:
		_row(sec, "None in these scripts", "", "")

	sec = _section("The level's objects that start scripts")
	for h: Dictionary in hooks:
		if not _matches([h["object"], h["script"]]):
			continue
		var player := String(h.get("runs", "player")) == "player"
		if mode == 2 and not player:
			continue
		_row(sec, "%s, %s: %s" % [h["object"], h["when"], h["script"]], "One player's game" if player else "Not known", "",
			ONE if player else MUTED, {"script": "src/" + String(h["script"]).replace("\\", "/"), "line": 0})

	sec = _section("Events: who raises each, and the scripts that answer it")
	for ev: Dictionary in data.get("events", []):
		var eruns := String(ev.get("runs", ""))
		if mode == 2 and eruns != "player":
			continue
		var raisers: Array = ev.get("raisers", [])
		var answers: Array = ev.get("answers", [])
		var words := [ev["name"]]
		for a: Dictionary in answers:
			words.append(a["answer"])
		if not _matches(words):
			continue
		var it := _row(sec, String(ev["name"]), event_text(eruns), "", _color("", eruns))
		it.collapsed = true
		for x: Dictionary in raisers:
			_row(it, "Raised", "", _where(x["script"], int(x["line"])), Color(0, 0, 0, 0), x)
		if raisers.is_empty():
			_row(it, "No script here raises it: the game does", "", "")
		for a: Dictionary in answers:
			_row(it, "Answered by %s" % a["answer"], "", _where(a["script"], int(a["line"])), Color(0, 0, 0, 0),
				{"script": a["script"], "line": a["line"]})
	if sec.get_child_count() == 0:
		_row(sec, "None in these scripts", "", "")

	sec = _section("Characters and models the scripts add")
	for sp: Dictionary in data.get("spawns", []):
		if mode == 2 and sp["runs"] != "player":
			continue
		if not _matches([sp["name"], sp["model"], sp["start"], sp["script"]]):
			continue
		var what := "%s %s (%s%s)" % [sp["function"], sp["name"], sp["model"], (", starts " + String(sp["start"])) if String(sp["start"]) != "" else ""]
		_row(sec, what, runs_text(sp["runs"]), _where(sp["script"], int(sp["line"])), _color("", sp["runs"]),
			{"script": sp["script"], "line": sp["line"]})
	if sec.get_child_count() == 0:
		_row(sec, "None in these scripts", "", "")


func _on_activated() -> void:
	var it := tree.get_selected()
	if it == null:
		return
	var m: Variant = it.get_metadata(0)
	if m is Dictionary and String((m as Dictionary).get("script", "")) != "":
		Global.open_script(String(m["script"]), int((m as Dictionary).get("line", 0)))
