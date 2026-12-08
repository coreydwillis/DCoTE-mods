## The Settings main screen: the settings XMLs built into the game's exe (weapons, ammo, AI, the player...),
## every value editable. Changes are kept in the work folder's settings.json; Project > Export Mod Pack
## puts them in a mod pack, which the Complete Launcher writes into the game when it starts it.
extends HSplitContainer

const EDITS_FILE := "settings.json"
const CHANGED_COLOR := Color("ffd07b")
const XML_ICON := preload("res://assets/graphics/icons/godot/TextFile.svg")
const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")
const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")

## Bodies After Death: not an XML of the game (none holds it) but the first entry of the list. The game fades a
## character out a few seconds after it dies; the choice is kept in the project file (bodies_keep) and written into
## every level as a script that keeps the bodies (LevelMade.apply_bodies). keep: -1 the game's way, 0 never, else s.
const BODIES := "__bodies"
const BODY_KEEPS := [[-1, "Fade Out"], [60, "Stay 1 Minute"], [300, "Stay 5 Minutes"], [900, "Stay 15 Minutes"], [0, "Never Fade"]]
const BODIES_ABOUT := "When a character dies, the game fades its body out a few seconds later. This keeps the bodies of every level's characters (and your spawns) where they fall, for a time or for good. It adds a script to each playable level that sets a body visible again while the game fades it. Bodies the game's own scripts fade out in a scene are left alone. A saved game shows the bodies again after loading."

## What each XML holds, for the list's tooltips.
const ABOUT := {
	"settings": "Player (GodMode, health), field of view, weapon timing, AI ranges, debug switches",
	"Weapons": "Damage, magazine size, pellets and NPC range of each weapon",
	"Inventory": "Every inventory item: how many Jack can carry (Max_Quantity), its text and icon",
	"BonusItem": "Ammo and medical kits found in the levels: how much each pickup gives",
	"AICharacterTypeSettings": "Enemy and NPC types: health, size, senses, speeds, attacks",
	"AISpeedSettings": "How fast each AI character type walks, runs and turns",
	"AITacticsSettings": "How AI groups take cover, flank and retreat",
	"MythosRanking": "Mythos encounters and the sanity they cost",
	"Levels": "The levels: their files, names and start settings",
	"Cinematics": "The cut scenes",
	"Journal": "Journal settings",
	"BloodSettings": "Blood effects",
	"DebugUser": "Developer debug settings",
	"DebugScripts": "Developer test scripts (GiveAllWeapons and others)",
	"DebugCulling": "Developer culling switches",
	"Materials": "Surface materials: footstep and impact sounds and effects",
	"SoundData": "Sound categories and volumes",
	"MusicData": "Music tracks and when they play",
	"PoolSizes": "How many of each object the engine keeps ready",
	"MemoryLayout": "Engine memory budgets (change with care)",
	"AnimSettings": "Animation blending",
	"LanguageRemap": "Text language mapping",
	"Category0": "Physics categories",
	"Category1": "Physics categories",
	"Category2": "Physics categories",
}

## What the list on the left calls each XML: plain words, the file's name in the tooltip.
const NAMES := {
	"settings": "Player and Game", "Weapons": "Weapons", "Inventory": "Inventory Items", "BonusItem": "Ammo and Medkit Pickups",
	"AICharacterTypeSettings": "Enemies and NPCs", "AISpeedSettings": "AI Speeds", "AITacticsSettings": "AI Tactics",
	"MythosRanking": "Mythos and Sanity", "Levels": "Levels", "Cinematics": "Cut Scenes", "Journal": "Journal",
	"BloodSettings": "Blood", "DebugUser": "Debug (Developer)", "DebugScripts": "Debug Scripts (Developer)",
	"DebugCulling": "Debug Culling (Developer)", "Materials": "Surface Materials", "SoundData": "Sound Volumes",
	"MusicData": "Music", "PoolSizes": "Object Pools", "MemoryLayout": "Memory Budgets", "AnimSettings": "Animation",
	"LanguageRemap": "Languages", "Category0": "Physics Categories 1", "Category1": "Physics Categories 2",
	"Category2": "Physics Categories 3",
}

## xml name -> Array of [path, game value, note]
var values := {}
## xml name -> {path: value} (only values that differ from the game's)
var edits := {}
var current := ""
var _loaded := false
var _filling := false

@onready var xml_list: ItemList = %XmlList
@onready var filter_edit: LineEdit = %Filter
@onready var changed_only: CheckBox = %ChangedOnly
@onready var tree: Tree = %Values
@onready var status_label: Label = %Status


func _ready() -> void:
	add_to_group("settings_screen")
	tree.set_column_title(0, "Setting")
	tree.set_column_title(1, "Value")
	tree.set_column_title(2, "Game Value")
	tree.set_column_title(3, "What It Does")
	tree.set_column_expand_ratio(0, 3)
	tree.set_column_expand_ratio(1, 1)
	tree.set_column_expand_ratio(2, 1)
	tree.set_column_expand_ratio(3, 3)
	tree.set_column_clip_content(3, true)
	for i in 4:
		tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
	xml_list.item_selected.connect(_on_xml_selected)
	filter_edit.text_changed.connect(func(_t: String) -> void: %FilterTimer.start())
	%FilterTimer.timeout.connect(_fill)
	changed_only.toggled.connect(func(_on: bool) -> void: _fill_list())
	tree.item_edited.connect(_on_item_edited)
	tree.item_selected.connect(_inspect)
	%ResetValue.pressed.connect(_reset_selected)
	%ResetXml.pressed.connect(_reset_xml)
	%Reload.pressed.connect(_load)
	Global.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(_on_visibility_changed)


func _on_visibility_changed() -> void:
	if is_visible_in_tree() and not _loaded:
		_load()


func _on_settings_changed(key: String) -> void:
	if key == "game" or key == "work":
		_loaded = false
		if is_visible_in_tree():
			_load()


func edits_path() -> String:
	return Global.work_dir().path_join(EDITS_FILE)


## Number of changed values in all XMLs.
func change_count() -> int:
	if not _loaded:
		_read_edits()   # the screen has not been opened yet: count what the work folder holds
	var n := 1 if bodies_keep() >= 0 else 0
	for x in edits:
		n += edits[x].size()
	return n


static func bodies_keep() -> int:
	return int(Global.project_value("bodies_keep", -1)) if Global.has_project else -1


static func _bodies_index(keep: int) -> int:
	for i in BODY_KEEPS.size():
		if int(BODY_KEEPS[i][0]) == keep:
			return i
	return 0


## Sets Bodies After Death for the project and writes it into every level.
func set_bodies_keep(keep: int) -> void:
	Global.set_project_value("bodies_keep", keep)
	status_label.text = "Writing Bodies After Death into the levels' scripts..."
	var errs := LevelMade.apply_bodies(Global.work_dir(), keep, true)
	if errs.is_empty():
		Global.log_message("Bodies after death: %s (then fade), in every level. Build to try it in the game." % BODY_KEEPS[_bodies_index(keep)][1].to_lower() if keep > 0 else "Bodies after death: %s, in every level. Build to try it in the game." % BODY_KEEPS[_bodies_index(keep)][1].to_lower(), Global.LogKind.SCRIPT)
	else:
		Global.log_error("Bodies after death: " + "; ".join(errs))
	Global.refresh_script_status()
	get_tree().call_group("home_screen", "refresh")
	_refresh_list_counts()
	if current == BODIES:
		_fill()


func _load() -> void:
	if Global.cmd_arg("bodies") != "" and not _loaded:   # --bodies=<seconds, 0 never, -1 the game's way>: Bodies After Death (testing)
		current = BODIES
		set_bodies_keep(int(Global.cmd_arg("bodies")))
		_fill_list()
		var work := Global.work_dir()
		for lv: String in LevelMade.game_levels(work):
			var g := LevelMade.bodies_of(LevelMade.groups(work, lv))
			print("test bodies %s: %s %s" % [lv, str(g.get("files", [])), str((g.get("settings", {}) as Dictionary).get("keep", "-"))])
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_loaded = true
	_read_edits()
	status_label.text = "Reading the settings from the game's exe..."
	if not await Global.run_when_free(PackedStringArray(["xml", "values", "--all", "--original"]) + Global.game_args(), _on_values, true):
		_loaded = false


func _on_values(code: int, out: String) -> void:
	if code != 0:
		var why := out.strip_edges().get_slice("\n", 0).strip_edges().trim_prefix("ERROR:").strip_edges()
		if why.contains("not the version the settings table is for"):
			status_label.text = "This game's exe is not the GOG release: Settings can't read it."
		else:
			status_label.text = "Could not read the settings from the game's exe" + (": " + why if why != "" else ". See Output.")
		status_label.tooltip_text = "The Settings screen reads CoCMainWin32.exe in %s. It needs the GOG release's exe." % Global.native_path(Global.game_dir())
		Global.log_failure(out)
		_loaded = false
		return
	values.clear()
	for line in out.split("\n", false):
		var p := line.trim_suffix("\r").split("\t")
		if p.size() < 3:
			continue
		if not values.has(p[0]):
			values[p[0]] = []
		values[p[0]].append([p[1], p[2], p[3] if p.size() > 3 else ""])
	_fill_list()



func _read_edits() -> void:
	edits.clear()
	if not FileAccess.file_exists(edits_path()):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(edits_path()))
	if data is Dictionary:
		for x in data:
			if data[x] is Dictionary:
				edits[x] = data[x]


func _save_edits() -> void:
	for x in edits.keys():
		if edits[x].is_empty():
			edits.erase(x)
	DirAccess.make_dir_recursive_absolute(Global.work_dir())
	var f := FileAccess.open(edits_path(), FileAccess.WRITE)
	if f == null:
		Global.log_error("Could not save " + edits_path())
		return
	f.store_string(JSON.stringify(edits, "  ") + "\n")
	f.close()
	_update_status()
	get_tree().call_group("home_screen", "refresh")


func _fill_list() -> void:
	var keep := current
	xml_list.clear()
	var names := values.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b) or (_rank(a) == _rank(b) and a.naturalcasecmp_to(b) < 0))
	# Changed Only: only the files with changes, and the first of them when the open one has none
	if Global.has_project:
		names.push_front(BODIES)
	if changed_only.button_pressed and _count(keep) == 0:
		for x: String in names:
			if _count(x) > 0:
				keep = x
				break
	for x: String in names:
		var n := _count(x)
		if changed_only.button_pressed and n == 0:
			continue
		var i := xml_list.add_item(_list_name(x) + ("  (%d)" % n if n > 0 else ""))
		xml_list.set_item_metadata(i, x)
		if x == BODIES:
			xml_list.set_item_tooltip(i, "What happens to the bodies of characters that die, in every level (a script the Studio adds; no XML of the game holds it)")
		else:
			xml_list.set_item_tooltip(i, "%s\n%s.xml, %d values" % [ABOUT.get(x, x), x, values[x].size()])
		if n > 0:
			Global.mark_changed_item(xml_list, i)
		if x == keep or (keep == "" and i == 0):
			xml_list.select(i)
			current = x
	if xml_list.item_count == 0:
		status_label.text = "No settings changed yet."
	_fill()


static func _list_name(x: String) -> String:
	if x == BODIES:
		return "Bodies After Death"
	return NAMES.get(x, x.capitalize())


## Changed values of a list entry (Bodies After Death: 1 when not the game's way).
func _count(x: String) -> int:
	if x == BODIES:
		return 1 if bodies_keep() >= 0 else 0
	return edits.get(x, {}).size()


## The XMLs modders want most come first.
func _rank(x: String) -> int:
	var first := ["settings", "Weapons", "Inventory", "BonusItem", "AICharacterTypeSettings", "AISpeedSettings", "AITacticsSettings", "MythosRanking"]
	var i := first.find(x)
	return i if i >= 0 else first.size()


func _on_xml_selected(i: int) -> void:
	current = xml_list.get_item_metadata(i)
	_fill()


func _fill() -> void:
	_filling = true
	tree.clear()
	var root := tree.create_item()
	if current == BODIES:
		var keep := bodies_keep()
		var it := root.create_child()
		it.set_text(0, "Bodies")
		it.set_metadata(0, "keep")
		it.set_cell_mode(1, TreeItem.CELL_MODE_RANGE)
		it.set_text(1, ",".join(BODY_KEEPS.map(func(k: Array) -> String: return String(k[1]))))
		it.set_range(1, _bodies_index(keep))
		it.set_editable(1, true)
		it.set_text(2, String(BODY_KEEPS[0][1]))
		it.set_text(3, BODIES_ABOUT)
		it.set_tooltip_text(3, BODIES_ABOUT)
		_mark(it, keep >= 0)
		_filling = false
		status_label.text = "Bodies After Death applies to every level. %s in all; Build, Run or Install puts it in the game, Export Mod Pack in a pack." % _changes(change_count())
		return
	var f := filter_edit.text.strip_edges().to_lower()
	var mine: Dictionary = edits.get(current, {})
	var groups := {}
	for row in values.get(current, []):
		var path: String = row[0]
		var changed := mine.has(path)
		if changed_only.button_pressed and not changed:
			continue
		if f != "" and not (path.to_lower().contains(f) or String(row[2]).to_lower().contains(f)):
			continue
		var parent := root
		var parts := path.split("/")
		var prefix := ""
		for k in parts.size() - 1:
			prefix += parts[k] + "/"
			if not groups.has(prefix):
				var g := parent.create_child()
				g.set_text(0, parts[k])
				g.set_icon(0, FOLDER_ICON)
				g.set_selectable(1, false)
				g.set_collapsed(f == "" and not changed_only.button_pressed and k > 0)
				groups[prefix] = g
			parent = groups[prefix]
		var it := parent.create_child()
		it.set_text(0, parts[parts.size() - 1])
		it.set_tooltip_text(0, current + ": " + path)
		it.set_text(1, mine.get(path, row[1]))
		it.set_editable(1, true)
		it.set_text(2, row[1])
		it.set_text(3, row[2])
		it.set_tooltip_text(3, row[2])
		it.set_metadata(0, path)
		_mark(it, changed)
	_filling = false
	_update_status()


func _mark(it: TreeItem, changed: bool) -> void:
	Global.mark_changed(it, changed)


func _on_item_edited() -> void:
	if _filling:
		return
	var it := tree.get_edited()
	if it == null or it.get_metadata(0) == null:
		return
	if current == BODIES:
		set_bodies_keep(int(BODY_KEEPS[clampi(int(it.get_range(1)), 0, BODY_KEEPS.size() - 1)][0]))
		return
	var path: String = it.get_metadata(0)
	var v := it.get_text(1).strip_edges()
	it.set_text(1, v)
	if not edits.has(current):
		edits[current] = {}
	if v == it.get_text(2):
		edits[current].erase(path)
	else:
		edits[current][path] = v
	_mark(it, edits[current].has(path))
	_save_edits()
	_refresh_list_counts()


## The selected setting in the Inspector.
func _inspect() -> void:
	var it := tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	if current == BODIES:
		var keep := bodies_keep()
		Global.inspect_info({"title": "Bodies After Death", "sections": [{"name": "Setting", "rows": [
			["Bodies", String(BODY_KEEPS[_bodies_index(keep)][1])], ["Game", String(BODY_KEEPS[0][1])], ["Applies to", "Every playable level"]],
			"buttons": [["Reset to the Game's Way", _reset_selected, "Take the scripts that keep the bodies out of every level"]] if keep >= 0 else []},
			{"name": "About", "text": BODIES_ABOUT}]}, self)
		return
	var path: String = it.get_metadata(0)
	var changed: bool = edits.get(current, {}).has(path)
	var buttons := []
	if changed:
		buttons.append(["Reset to the Game's Value", _reset_selected, "Put the game's value back"])
	var sections := [{"name": "Setting", "rows": [["Value", it.get_text(1)], ["Game value", it.get_text(2)],
		["Changed", "Yes" if changed else "No"], ["File", current], ["Path", path]], "buttons": buttons}]
	if it.get_text(3) != "":
		sections.append({"name": "About", "text": it.get_text(3)})
	Global.inspect_info({"title": it.get_text(0), "sections": sections}, self)


func _reset_selected() -> void:
	var it := tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	if current == BODIES:
		set_bodies_keep(-1)
		return
	edits.get(current, {}).erase(it.get_metadata(0))
	it.set_text(1, it.get_text(2))
	_mark(it, false)
	_save_edits()
	_refresh_list_counts()


func _reset_xml() -> void:
	if current == BODIES:
		if bodies_keep() >= 0:
			set_bodies_keep(-1)
		return
	if edits.get(current, {}).is_empty():
		return
	Global.confirm.call("Put all %d changed values of %s back to the game's?" % [edits[current].size(), current], "Reset", _do_reset_xml)


func _do_reset_xml() -> void:
	edits.erase(current)
	_save_edits()
	_fill_list()


func _refresh_list_counts() -> void:
	for i in xml_list.item_count:
		var x: String = xml_list.get_item_metadata(i)
		var n := _count(x)
		xml_list.set_item_text(i, _list_name(x) + ("  (%d)" % n if n > 0 else ""))
		Global.mark_changed_item(xml_list, i, n > 0)


func _update_status() -> void:
	var n := change_count()
	var count: int = values.get(current, []).size()
	status_label.text = "%d %s in %s. %s in all; Run or Install puts them in the game, Export Mod Pack in a pack." % [
		count, "value" if count == 1 else "values", _list_name(current), _changes(n)]


static func _changes(n: int) -> String:
	return "No changes" if n == 0 else "1 change" if n == 1 else "%d changes" % n
