## The Settings main screen: the settings XMLs built into the game's exe (weapons, ammo, AI, the player...),
## organized by how they are used. Changes are kept in the work folder's settings.json; Project > Export Mod Pack
## puts them in a mod pack, which the Complete Launcher writes into the game when it starts it.
extends VBoxContainer

const EDITS_FILE := "settings.json"
const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")
const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
const GROUPS := ["@Player", "@Combat", "@Interface", "@Display", "@Effects", "@Startup", "@Game", "@Runtime", "@Diagnostics"]
const CATEGORIES := ["Game Settings", "Graphics Settings", "Engine Settings", "Developer Settings"]
const GRAPHICS := ["@Display", "@Effects", "BloodSettings"]
const ENGINE := ["@Runtime", "PoolSizes", "MemoryLayout", "LanguageRemap", "Category0", "Category1", "Category2"]
const DEVELOPER := ["@Diagnostics", "DebugUser", "DebugScripts", "DebugCulling"]
const DISPLAY_FIELDS := ["Application/FullScreen", "Application/FullScreenWidth", "Application/FullScreenHeight",
	"Application/FullScreenBitDepth", "Application/AntiAlias", "Application/SafeAreaEnabled",
	"Application/WinWindowed", "Application/WinWidth", "Application/WinHeight"]
const BOOLEAN_FIELDS := ["Player/GodMode", "Application/FullScreen", "Application/WinWindowed",
	"Application/RumbleDisabled", "Application/AllowDebugMenu", "StartupLoading/SkipMenu"]
const LEVEL_FIELDS := ["StartupLoading/GameStartLevel", "StartupLoading/DebugLevel", "StartupLoading/MenuDebugLevel"]
const SPEED_FIELDS := ["Player/MoveSpeedCrawl", "Player/MoveSpeedWalk", "Player/MoveSpeedRun", "Player/MoveSpeedJump"]
const BODIES := "__bodies"
const GROUP_HELP := {
	"@Player": "Movement, health, stealth and how Jack handles weapons.",
	"@Combat": "Weapon accuracy, sanity and combat behavior.",
	"@Interface": "Subtitles, dialogue timing and interface sound.",
	"@Display": "Window size, fullscreen, display bit depth and anti-aliasing defaults stored by the game.",
	"@Effects": "Rendering values for tracer appearance and the distance at which scenery impacts are culled.",
	"@Startup": "Starting levels, intro videos and loading screens.",
	"@Game": "Stamina, controller vibration and general gameplay behavior.",
	"@Runtime": "Engine initialization, asset loading lists and implementation values.",
	"@Diagnostics": "Debug rendering overlays, profiling streams, logging and free-camera controls.",
	BODIES: "Choose how long bodies remain after death."
}

## Bodies After Death: not an XML of the game (none holds it) but the first entry of the list. The game fades a
## character out a few seconds after it dies; the choice is kept in the project file (bodies_keep) and written into
## every level as a script that keeps the bodies (LevelMade.apply_bodies). keep: -1 the game's way, 0 never, else s.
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
	"PoolSizes": "Capacity of preallocated engine pools such as animation players, effects and objects",
	"MemoryLayout": "Engine memory allocations and budgets",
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
var _level_choices: Array[Dictionary] = []
var _data_game := ""
var _loading_game := ""
var _load_error := ""
var _reader := DcoteRunner.new()
var _writing_bodies := false
var _test_bodies_started := false

signal values_loaded

@onready var xml_list: ItemList = %XmlList
@onready var filter_edit: LineEdit = %Filter
@onready var changed_only: CheckBox = %ChangedOnly
@onready var tree: Tree = %Values
@onready var status_label: Label = %Status


func _ready() -> void:
	add_to_group("settings_screen")
	add_child(_reader)
	_reader.line.connect(func(message: String, is_error: bool) -> void:
		if is_error:
			Global.log_error(message))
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
	filter_edit.text_changed.connect(_on_search_changed)
	%FilterTimer.timeout.connect(_fill_list)
	changed_only.toggled.connect(func(_on: bool) -> void: _fill_list())
	for category: String in CATEGORIES:
		%Category.add_item(category)
	%Category.item_selected.connect(_select_category)
	tree.item_edited.connect(_on_item_edited)
	tree.item_selected.connect(_inspect)
	for choice: Array in BODY_KEEPS:
		%BodyPolicy.add_item(choice[1])
	%BodyPolicy.item_selected.connect(func(i: int) -> void: set_bodies_keep(int(BODY_KEEPS[i][0])))
	%ResetValue.pressed.connect(_reset_selected)
	%ResetXml.pressed.connect(_reset_xml)
	%Reload.pressed.connect(_load)
	Global.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(_on_visibility_changed)
	Global.busy_changed.connect(func(_busy: bool) -> void: _update_editing())
	Global.project_changed.connect(_update_editing)
	_update_editing()


func _on_visibility_changed() -> void:
	if is_visible_in_tree() and not _loaded:
		_load()


func _on_settings_changed(key: String) -> void:
	if key == "game" or key == "work":
		_read_edits()
		if _loaded and _data_game == Global.game_dir():
			_read_level_choices()
			_fill_list()
			return
		_loaded = false
		values.clear()
		_level_choices.clear()
		if _data_game != Global.game_dir():
			_load_error = ""
			status_label.tooltip_text = ""
		_fill_list()
		if is_visible_in_tree():
			_load()


func _on_search_changed(query: String) -> void:
	if query.strip_edges().is_empty():
		%FilterTimer.stop()
		_fill_list()
	else:
		%FilterTimer.start()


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
	if Global.is_busy() or not Global.has_project or Global.explore:
		return
	_writing_bodies = true
	Global.set_settings_saving(true)
	var started := Time.get_ticks_msec()
	var work := Global.work_dir()
	var levels := LevelMade.game_levels(work)
	var previous := bodies_keep()
	var errs := []
	for i in levels.size():
		var level: String = levels[i]
		status_label.text = "Saving Bodies After Death · %d/%d · %s" % [i + 1, levels.size(), level]
		Global.progress_changed.emit(i + 1, levels.size(), "Saving Bodies After Death")
		await get_tree().process_frame
		for error: String in LevelMade.set_bodies(work, level, keep):
			errs.append("%s: %s" % [level, error])
		if not errs.is_empty():
			status_label.text = "Restoring the previous Bodies After Death setting…"
			for j in range(i, -1, -1):
				await get_tree().process_frame
				for error: String in LevelMade.set_bodies(work, levels[j], previous):
					errs.append("%s (restore): %s" % [levels[j], error])
			break
	if errs.is_empty():
		Global.set_project_value("bodies_keep", keep)
		Global.log_message("Saved Bodies After Death for %d levels in %d ms. Build to apply the change." % [levels.size(), Time.get_ticks_msec() - started], Global.LogKind.SCRIPT)
	else:
		Global.log_error("Bodies after death: " + "; ".join(errs))
		Global.alert("Some levels could not be updated. See Output for the affected levels.", "Bodies After Death")
	_writing_bodies = false
	Global.set_settings_saving(false)
	Global.refresh_script_status()
	get_tree().call_group("home_screen", "refresh")
	_refresh_list_counts()
	if current == BODIES:
		_fill()


func _load() -> void:
	if _loading_game != "":
		return
	if Global.cmd_arg("bodies") != "" and not _test_bodies_started:   # --bodies=<seconds, 0 never, -1 the game's way>
		_test_bodies_started = true
		current = BODIES
		await set_bodies_keep(int(Global.cmd_arg("bodies")))
		_fill_list()
		var work := Global.work_dir()
		for lv: String in LevelMade.game_levels(work):
			var g := LevelMade.bodies_of(LevelMade.groups(work, lv))
			print("test bodies %s: %s %s" % [lv, str(g.get("files", [])), str((g.get("settings", {}) as Dictionary).get("keep", "-"))])
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	var game := Global.game_dir()
	_loading_game = game
	_load_error = ""
	status_label.tooltip_text = ""
	_read_edits()
	_update_editing()
	_update_status()
	# This command only reads the original executable. It can load the sidebar while the project builds.
	_reader.exe_path = Global.runner.exe_path
	if not _reader.run(PackedStringArray(["xml", "values", "--all", "--original", "--game", game]), _on_values.bind(game), true):
		_on_values(-1, "Could not start dcotemod. See Output.", game)


func _on_values(code: int, out: String, game: String) -> void:
	_loading_game = ""
	_update_editing()
	if game != Global.game_dir():
		if is_visible_in_tree():
			_load()
		return
	if code != 0:
		var why := out.strip_edges().get_slice("\n", 0).strip_edges().trim_prefix("ERROR:").strip_edges()
		if why.contains("not the version the settings table is for"):
			_load_error = "This game's exe is not the GOG release: Settings can't read it."
		else:
			_load_error = "Could not read the settings from the game's exe" + (": " + why if why != "" else ". See Output.")
		status_label.tooltip_text = "The Settings screen reads CoCMainWin32.exe in %s. It needs the GOG release's exe." % Global.native_path(Global.game_dir())
		_update_status()
		return
	_read_edits()
	values.clear()
	_data_game = game
	_loaded = true
	for line in out.split("\n", false):
		var p := line.trim_suffix("\r").split("\t")
		if p.size() < 3:
			continue
		if not values.has(p[0]):
			values[p[0]] = []
		values[p[0]].append([p[1], p[2], p[3] if p.size() > 3 else ""])
	_read_level_choices()
	_fill_list()
	values_loaded.emit()


func _read_level_choices() -> void:
	var levels := {}
	for row: Array in values.get("Levels", []):
		var path: String = row[0]
		var group := path.get_base_dir()
		if group.contains("/") or (group != "Level" and not group.begins_with("Level[")):
			continue
		if not levels.has(group):
			levels[group] = {}
		levels[group][path.get_file()] = str(edits.get("Levels", {}).get(path, row[1]))
	_level_choices.clear()
	for level: Dictionary in levels.values():
		if not str(level.get("Name", "")).is_empty():
			_level_choices.append(level)


static func _source(section: String) -> String:
	return "settings" if section.begins_with("@") else section


static func _group(path: String) -> String:
	var first := path.get_slice("/", 0)
	if first in ["Streams", "Visualisations", "XboxFlyMode", "WindowsFlyMode"] or path.begins_with("Application/Debug") or path in ["Application/AllowDebugMenu", "Application/LogSanity", "Application/DisplayMemoryStats", "Application/UseTestNormalMap"]:
		return "@Diagnostics"
	if path.begins_with("Application/Tracer") or path == "Application/SceneryImpactCullDist":
		return "@Effects"
	if first == "Player" or first.begins_with("Player"):
		return "@Player"
	if first in ["WeaponAccuracy", "Sanity", "GarethAi"]:
		return "@Combat"
	if first in ["SubTitles", "SayCommandSettings"] or path in ["Application/InterfaceVolume", "Application/InterfaceFadeInTime", "Application/JournalFadeInTime"]:
		return "@Interface"
	if path in DISPLAY_FIELDS or path.begins_with("Application/Window"):
		return "@Display"
	if first in ["StartupLoading", "LoadingScreens", "IntroVideos"]:
		return "@Startup"
	if first == "Application" and path not in ["Application/ReleaseMode", "Application/BlockLoadSoundsAtStartUp"]:
		return "@Game"
	return "@Runtime"


func _rows_for(section: String) -> Array:
	var rows: Array = values.get(_source(section), [])
	return rows.filter(func(row: Array) -> bool: return _group(row[0]) == section) if section.begins_with("@") else rows


static func _matches(row: Array, query: String) -> bool:
	return query.is_empty() or str(row[0]).to_lower().contains(query) or str(row[0]).get_file().capitalize().to_lower().contains(query) or str(row[2]).to_lower().contains(query)


func _update_editing() -> void:
	var locked := Global.is_busy() or _writing_bodies or not Global.has_project or Global.explore
	tree.mouse_filter = Control.MOUSE_FILTER_IGNORE if locked else Control.MOUSE_FILTER_STOP
	tree.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	%ResetValue.disabled = locked or _is_reference(current)
	%ResetXml.disabled = locked or _is_reference(current)
	%Reload.disabled = _loading_game != ""
	%BodyPolicy.disabled = locked


static func _is_reference(section: String) -> bool:
	return section in ENGINE or section in DEVELOPER


static func category_for(section: String) -> int:
	if section in GRAPHICS:
		return 1
	if section in ENGINE:
		return 2
	if section in DEVELOPER:
		return 3
	return 0


func _select_category(index: int) -> void:
	%Category.select(index)
	filter_edit.placeholder_text = "Filter " + CATEGORIES[index]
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


func _save_edits() -> bool:
	var started := Time.get_ticks_msec()
	for x in edits.keys():
		if edits[x].is_empty():
			edits.erase(x)
	DirAccess.make_dir_recursive_absolute(Global.work_dir())
	var path := edits_path()
	var pending := path + ".tmp"
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if f == null:
		_read_edits()
		Global.log_error("Could not save " + path)
		return false
	f.store_string(JSON.stringify(edits, "  ") + "\n")
	var wrote := f.get_error() == OK
	f.close()
	if not wrote or DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.remove_absolute(pending)
		_read_edits()
		Global.log_error("Could not replace " + path)
		return false
	Global.log_message("Saved game settings in %d ms." % (Time.get_ticks_msec() - started))
	_update_status()
	get_tree().call_group("home_screen", "refresh")
	return true


func _fill_list() -> void:
	var keep := current
	xml_list.clear()
	var names := values.keys()
	names.erase("settings")
	names.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b) or (_rank(a) == _rank(b) and a.naturalcasecmp_to(b) < 0))
	names = GROUPS + [BODIES] + names
	var search := filter_edit.text.strip_edges().to_lower()
	var selected := -1
	var first_match := -1
	var selected_matches := false
	for x: String in names:
		if category_for(x) != %Category.selected:
			continue
		var rows := _rows_for(x)
		if x == BODIES:
			if not Global.has_project:
				continue
		elif rows.is_empty():
			continue
		var n := _count(x)
		if changed_only.button_pressed and n == 0:
			continue
		var i := xml_list.add_item(_list_name(x) + ("  (%d)" % n if n > 0 else ""))
		var matches := "bodies after death".contains(search) if x == BODIES else rows.any(func(row: Array) -> bool:
			return _matches(row, search) and (not changed_only.button_pressed or edits.get(_source(x), {}).has(row[0])))
		if matches and first_match < 0:
			first_match = i
		xml_list.set_item_metadata(i, x)
		if x == BODIES:
			xml_list.set_item_tooltip(i, "What happens to the bodies of characters that die, in every level (a script the Studio adds; no XML of the game holds it)")
		else:
			xml_list.set_item_tooltip(i, "%s.xml · %d values" % [_source(x), rows.size()])
		if n > 0:
			Global.mark_changed_item(xml_list, i)
		if x == keep:
			selected = i
			selected_matches = matches
	current = ""
	if xml_list.item_count > 0:
		if not search.is_empty() and not selected_matches and first_match >= 0:
			selected = first_match
		selected = maxi(0, selected)
		xml_list.select(selected)
		current = xml_list.get_item_metadata(selected)
	_fill()


static func _list_name(x: String) -> String:
	if x == BODIES:
		return "Bodies After Death"
	return NAMES.get(x, x.trim_prefix("@").capitalize())


## Changed values of a list entry (Bodies After Death: 1 when not the game's way).
func _count(x: String) -> int:
	if x == BODIES:
		return 1 if bodies_keep() >= 0 else 0
	var saved: Dictionary = edits.get(_source(x), {})
	return saved.keys().filter(func(path: String) -> bool: return _group(path) == x).size() if x.begins_with("@") else saved.size()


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
	%SectionTitle.text = "Game Settings" if current.is_empty() else _list_name(current)
	%SectionHelp.text = GROUP_HELP.get(current, ABOUT.get(current, ""))
	%SectionHelp.visible = not %SectionHelp.text.is_empty()
	_update_editing()
	tree.visible = current != BODIES
	%BodyPolicy.visible = current == BODIES
	if current == BODIES:
		var keep := bodies_keep()
		%BodyPolicy.select(_bodies_index(keep))
		%SectionHelp.text = BODIES_ABOUT
		_filling = false
		_update_status()
		return
	var f := filter_edit.text.strip_edges().to_lower()
	var mine: Dictionary = edits.get(_source(current), {})
	var groups := {}
	for row in _rows_for(current):
		var path: String = row[0]
		var changed := mine.has(path)
		if changed_only.button_pressed and not changed:
			continue
		if not _matches(row, f):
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
		it.set_text(0, parts[parts.size() - 1].capitalize())
		it.set_tooltip_text(0, _source(current) + ": " + path)
		var saved := str(mine.get(path, row[1]))
		it.set_text(1, saved)
		it.set_editable(1, not _is_reference(current))
		if _source(current) == "settings" and path in BOOLEAN_FIELDS:
			it.set_cell_mode(1, TreeItem.CELL_MODE_CHECK)
			it.set_text(1, "")
			it.set_checked(1, saved.to_lower() in ["1", "true"])
		elif _source(current) == "settings" and path in LEVEL_FIELDS and not _level_choices.is_empty():
			_set_level_control(it, path, saved)
		it.set_text(2, row[1])
		it.set_text(3, row[2])
		it.set_tooltip_text(3, row[2])
		it.set_metadata(0, path)
		_mark(it, changed)
	_filling = false
	_update_status()


func _set_level_control(it: TreeItem, path: String, saved: String) -> void:
	var ids := PackedStringArray()
	var labels := PackedStringArray()
	for entry: Dictionary in _level_choices:
		var id := str(entry["Name"])
		if ids.has(id) or (path == LEVEL_FIELDS[0] and (str(entry.get("HideInRelease", "0")) == "1" or str(entry.get("ID", "")) == "999" or id == "LOADING_SCREEN_DUMMY")):
			continue
		var title := str(entry.get("Display", id)).replace(",", " ").replace(":", " ").strip_edges()
		ids.append(id)
		labels.append(id if title.is_empty() or title == id else "%s (%s)" % [title, id])
	if not ids.has(saved):
		ids.append(saved)
		labels.append("Unset" if saved.is_empty() else saved.replace(",", " ").replace(":", " ") + " (Current)")
	it.set_metadata(1, ids)
	it.set_cell_mode(1, TreeItem.CELL_MODE_RANGE)
	it.set_text(1, ",".join(labels))
	it.set_range(1, ids.find(saved))
	if path == LEVEL_FIELDS[0]:
		it.set_tooltip_text(1, "Used when you choose New Game. Later levels may rely on earlier story state. Reset this value for the original start.")


static func _value(it: TreeItem) -> String:
	if it.get_cell_mode(1) == TreeItem.CELL_MODE_CHECK:
		return "1" if it.is_checked(1) else "0"
	var ids = it.get_metadata(1)
	if ids is PackedStringArray:
		return ids[int(it.get_range(1))]
	return it.get_text(1).strip_edges()


func _mark(it: TreeItem, changed: bool) -> void:
	Global.mark_changed(it, changed)


func _on_item_edited() -> void:
	if _filling or Global.is_busy() or _writing_bodies or not Global.has_project or Global.explore or _is_reference(current):
		return
	var it := tree.get_edited()
	if it == null or it.get_metadata(0) == null:
		return
	var path: String = it.get_metadata(0)
	var v := _value(it)
	var source := _source(current)
	if source == "settings" and path in SPEED_FIELDS and not _valid_movement_speed(v):
		Global.alert("Enter a value from 0.1 to 999.9 with at most one decimal place.", "Movement Speed")
		_fill()
		return
	if not edits.has(source):
		edits[source] = {}
	if v == it.get_text(2):
		edits[source].erase(path)
	else:
		edits[source][path] = v
	if not _save_edits():
		_fill_list()
		return
	if source == "Levels":
		_read_level_choices()
	if changed_only.button_pressed and not edits.get(source, {}).has(path):
		_fill_list()
	else:
		if it.get_cell_mode(1) == TreeItem.CELL_MODE_STRING:
			it.set_text(1, v)
		_mark(it, edits.get(source, {}).has(path))
		_refresh_list_counts()
		_inspect()


static func _valid_movement_speed(value: String) -> bool:
	var parts := value.split(".")
	return parts.size() <= 2 and parts[0].is_valid_int() and parts[0].length() <= 3 and not parts[0].begins_with("+") and (
		parts.size() == 1 or (parts[1].length() == 1 and parts[1].is_valid_int())) and value.to_float() >= 0.1 and value.to_float() <= 999.9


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
	var changed: bool = edits.get(_source(current), {}).has(path)
	var buttons := []
	if changed and not _is_reference(current):
		buttons.append(["Reset to the Game's Value", _reset_selected, "Put the game's value back"])
	var sections := [{"name": "Setting", "rows": [["Value", _value(it)], ["Game value", it.get_text(2)],
		["Changed", "Yes" if changed else "No"], ["File", _source(current)], ["Path", path]], "buttons": buttons}]
	if it.get_text(3) != "":
		sections.append({"name": "About", "text": it.get_text(3)})
	Global.inspect_info({"title": it.get_text(0), "sections": sections}, self)


func _reset_selected() -> void:
	if %ResetValue.disabled:
		return
	var it := tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	if current == BODIES:
		set_bodies_keep(-1)
		return
	edits.get(_source(current), {}).erase(it.get_metadata(0))
	_save_edits()
	_read_level_choices()
	_fill_list()


func _reset_xml() -> void:
	if %ResetXml.disabled:
		return
	if current == BODIES:
		if bodies_keep() >= 0:
			Global.confirm.call("Restore the game's original body fade behavior?", "Reset Group", set_bodies_keep.bind(-1))
		return
	if _count(current) == 0:
		return
	Global.confirm.call("Restore the game values for %s?" % _list_name(current), "Reset Group", _do_reset_xml.bind(current, Global.work_dir()))


func _do_reset_xml(section: String, work: String) -> void:
	if work != Global.work_dir() or Global.is_busy():
		return
	var source := _source(section)
	if section.begins_with("@"):
		for path in edits.get(source, {}).keys():
			if _group(path) == section:
				edits[source].erase(path)
	else:
		edits.erase(source)
	_save_edits()
	_read_level_choices()
	_fill_list()


func reset_project_settings() -> void:
	if not Global.has_project or Global.is_busy() or Global.explore or Workflow.game_running:
		return
	var work := Global.work_dir()
	Global.confirm.call("Restore all project Game Settings, including Bodies After Death, to the game defaults? Your other scripts, Difficulty edits, and Studio preferences are kept.", "Reset Settings", _reset_project_settings.bind(work))


func _reset_project_settings(work: String) -> void:
	if work != Global.work_dir() or Global.is_busy() or Workflow.game_running:
		return
	edits.clear()
	if not _save_edits():
		return
	var affected := PackedStringArray()
	for level: String in LevelMade.game_levels(work):
		if not LevelMade.bodies_of(LevelMade.groups(work, level)).is_empty():
			affected.append(level)
	await set_bodies_keep(-1)
	if bodies_keep() >= 0:
		return
	_read_level_choices()
	_fill_list()
	if Global.is_game_valid():
		Workflow.invalidate_reset_outputs(not affected.is_empty(), affected)


func _refresh_list_counts() -> void:
	for i in xml_list.item_count:
		var x: String = xml_list.get_item_metadata(i)
		var n := _count(x)
		xml_list.set_item_text(i, _list_name(x) + ("  (%d)" % n if n > 0 else ""))
		Global.mark_changed_item(xml_list, i, n > 0)


func _update_status() -> void:
	var n := change_count()
	if _writing_bodies:
		return
	if _loading_game != "" and values.is_empty():
		status_label.text = "Reading Game Settings from the original game…"
	elif not _load_error.is_empty():
		status_label.text = _load_error
	elif current == BODIES:
		status_label.text = "Bodies After Death applies to every level. %s in all; Build, Run or Install puts it in the game, Export Mod Pack in a pack." % _changes(n)
	elif current.is_empty():
		status_label.text = "No matching settings." if not values.is_empty() else "No settings loaded."
	elif not filter_edit.text.strip_edges().is_empty() and tree.get_root() != null and tree.get_root().get_child_count() == 0:
		status_label.text = "No matches in %s. Clear search to show all its settings." % _list_name(current)
	else:
		status_label.text = "%s across Game Settings." % _changes(n)
		if _is_reference(current):
			status_label.text += " Read-only reference."


static func _changes(n: int) -> String:
	return "No changes" if n == 0 else "1 change" if n == 1 else "%d changes" % n
