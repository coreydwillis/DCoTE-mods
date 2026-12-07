## The Sounds main screen: a table of the game's sounds with a description of each (your note, the subtitle of
## a voice line, or the scripts and sound banks that use it). Selecting one shows it in the Inspector, where it
## can be played, replaced, restored or given a note; double-click plays it.
extends VBoxContainer

const SoundColumns := preload("res://src/Classes/SoundColumns.gd")
const CATEGORIES := ["SFX", "Voice", "Music"]
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const CHANGED_COLOR := Color("ffd07b")
const NOTE_COLOR := Color("8fd4ff")       # your own notes
const DIM_COLOR := Color(1, 1, 1, 0.55)   # where it is used, when there is no text

var all_sounds: PackedStringArray = []  # relative to Pc Sound
var replaced := {}
var selected := ""
var _loaded := false
var speaker_filter: OptionButton   # voice lines: who says it
var level_filter: OptionButton     # the level folder, or for sound effects the levels whose sound bank holds it
var source_filter: OptionButton    # played by a script, or by the engine only

var sort_by_order := false   # click the Order column's title to sort by it
var _pending := {}   # filter values chosen before the lists were filled

enum Source { ANY, SCRIPT, ENGINE }
const ANY := ""        # the "all" entry of the speaker and level filters
const UNKNOWN := "?"   # voice lines with no known speaker

@onready var category: OptionButton = %Category
@onready var filter_edit: LineEdit = %Filter
@onready var replaced_only: CheckBox = %ReplacedOnly
@onready var list: Tree = %List
@onready var count_label: Label = %Count


func _ready() -> void:
	add_to_group("sounds_screen")
	for c in CATEGORIES:
		category.add_item(c)
	sort_by_order = Global.cmd_arg("sound-sort") == "order"   # --sound-sort=order (testing)
	_set_columns(false)
	speaker_filter = _add_filter("Only the lines of this character. Inferred speakers count too")
	level_filter = _add_filter("Voice and music: the level folder. Sound effects: the levels whose sound bank holds it")
	source_filter = _add_filter("Whether a script plays it, or only the game engine")
	source_filter.add_item("Any Source", Source.ANY)
	source_filter.add_item("Played by a Script", Source.SCRIPT)
	source_filter.add_item("Engine Only", Source.ENGINE)
	category.item_selected.connect(func(_i: int) -> void: _load())
	filter_edit.text_changed.connect(func(_t: String) -> void: %FilterTimer.start())
	%FilterTimer.timeout.connect(_fill)
	replaced_only.toggled.connect(func(on: bool) -> void:
		# the replaced sounds may all be in another category: show that one
		var cat: String = CATEGORIES[category.selected]
		if on and not replaced.is_empty() and not replaced.keys().any(func(r: String) -> bool: return r.begins_with(cat + "/")):
			var other := CATEGORIES.find(String(replaced.keys()[0]).get_slice("/", 0))
			if other >= 0:
				category.select(other)
				_load()
				return
		_fill())
	list.item_selected.connect(_on_selected)
	list.item_activated.connect(_on_activated)
	list.column_titles_visible = true
	list.column_title_clicked.connect(_on_title_clicked)
	%Play.pressed.connect(_on_activated)
	%Stop.pressed.connect(Global.stop_sound)
	Global.sounds_changed.connect(_load)
	Global.sound_info_changed.connect(_on_info_changed)
	Global.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(_on_visibility_changed)


## A drop-down filter after the text filter; changing it refills the list.
func _add_filter(tooltip: String) -> OptionButton:
	var o := OptionButton.new()
	o.tooltip_text = tooltip
	o.fit_to_longest_item = false
	o.custom_minimum_size.x = 120
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.clip_text = true
	o.item_selected.connect(func(_i: int) -> void: _fill())
	%Filters.add_child(o)
	%Filters.move_child(o, replaced_only.get_index())   # in the order they are added, before Replaced Only
	return o


func _on_info_changed() -> void:
	_update_filters()
	_fill()


## Fills the Speaker and Level filters from the sounds of the current category, keeping what was chosen.
func _update_filters() -> void:
	var voice: bool = CATEGORIES[category.selected] == "Voice"
	speaker_filter.visible = voice
	var speakers := {}
	var levels := {}
	var unknown := 0
	for rel in all_sounds:
		var info: Dictionary = Global.sound_info.get(rel, {})
		if voice:
			var sp: String = info.get("speaker", "")
			if sp == "":
				unknown += 1
			for n in sp.split(", ", false):
				speakers[n] = speakers.get(n, 0) + 1
		for l in _levels_of(rel, info):
			levels[l] = levels.get(l, 0) + 1
	var names := speakers.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return speakers[a] > speakers[b] or (speakers[a] == speakers[b] and a.naturalnocasecmp_to(b) < 0))
	var sp_items := [["All Speakers", ANY]]
	for n in names:
		sp_items.append(["%s (%d)" % [n, speakers[n]], n])
	if unknown > 0:
		sp_items.append(["Unknown (%d)" % unknown, UNKNOWN])
	_set_items(speaker_filter, sp_items)
	var lv := levels.keys()
	lv.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var lv_items := [["All Levels", ANY]]
	for l in lv:
		lv_items.append(["%s (%d)" % [l, levels[l]], l])
	_set_items(level_filter, lv_items)


## Chooses a filter value (an exact speaker or level name) once the filter lists it. For --sound-speaker and --sound-level.
func choose_filter(which: String, value: String, keep_others := false) -> void:
	if not keep_others:
		_clear_filters()
	_pending[which] = value
	if which == "speaker" and CATEGORIES[category.selected] != "Voice":
		category.select(CATEGORIES.find("Voice"))   # only voice lines have speakers
	_load()


## Every filter back to all: a link from another screen shows what it asked for, whatever was chosen before.
func _clear_filters() -> void:
	filter_edit.text = ""
	_pending.clear()
	replaced_only.set_pressed_no_signal(false)
	for o: OptionButton in [speaker_filter, level_filter, source_filter]:
		if o.item_count > 0:
			o.select(0)


func _set_items(o: OptionButton, items: Array) -> void:
	var keep: String = o.get_item_metadata(o.selected) if o.selected >= 0 else ANY
	var which := "speaker" if o == speaker_filter else "level"
	if _pending.has(which) and items.any(func(it: Array) -> bool: return it[1] == _pending[which]):
		keep = _pending[which]
		_pending.erase(which)
	o.clear()
	var sel := 0
	for i in items.size():
		o.add_item(items[i][0])
		o.set_item_metadata(i, items[i][1])
		if items[i][1] == keep:
			sel = i
	o.select(sel)


## Voice and music: the folder under the category (01_HOUSE). Sound effects: the levels whose sound bank holds it.
static func _levels_of(rel: String, info: Dictionary) -> Array:
	if rel.begins_with("SFX/"):
		return info.get("banks", [])
	var parts := rel.split("/")
	return [parts[1]] if parts.size() > 2 else []


func _filter_value(o: OptionButton) -> String:
	return o.get_item_metadata(o.selected) if o.visible and o.selected >= 0 else ANY


func _on_visibility_changed() -> void:
	if is_visible_in_tree() and not _loaded:
		_load()


func _on_settings_changed(key: String) -> void:
	if key == "game" or key == "work":
		Global.load_sound_info(true)
		_load()


## Selects a sound by path relative to Pc Sound, or by SFX number.
func select_sound(s: String) -> void:
	s = s.replace("\\", "/")
	if s.is_valid_int():
		s = "SFX/" + s + ".ogg"
	var idx := CATEGORIES.find(s.get_slice("/", 0))
	if idx >= 0 and idx != category.selected:
		category.select(idx)
	selected = s
	_clear_filters()
	filter_edit.text = s.get_file().get_basename()
	_load()
	Global.select("sound", s)


func _load() -> void:
	_loaded = true
	Global.load_sound_info()
	all_sounds.clear()
	replaced.clear()
	var root := Global.sound_dir()
	if Global.game_dir() == "" or not DirAccess.dir_exists_absolute(root):
		list.clear()
		count_label.text = "Set the game folder first: Project > Project Settings."
		return
	var cat: String = CATEGORIES[category.selected]
	_scan(root, cat, all_sounds)
	all_sounds.sort()
	var tmp: PackedStringArray = []
	_scan(root.path_join(Global.SOUND_BACKUP), cat, tmp)
	for r in tmp:
		replaced[r] = true
	_update_filters()
	_fill()


func _scan(root: String, rel_dir: String, out: PackedStringArray) -> void:
	var abs_dir := root.path_join(rel_dir)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for f in DirAccess.get_files_at(abs_dir):
		if f.get_extension().to_lower() == "ogg":
			out.append(rel_dir + "/" + f)
	for d in DirAccess.get_directories_at(abs_dir):
		if d != Global.SOUND_BACKUP:
			_scan(root, rel_dir + "/" + d, out)


## Order | Sound | Note | Played By | Levels, with Speaker and Text instead of Note for voice lines. A replaced
## sound's row is coloured (and Replaced Only lists them). Order is where the scripts first use the sound, in level
## order: 1 is the first.
func _set_columns(voice: bool) -> void:
	list.columns = 6 if voice else 5
	var titles := ["Order", "Sound", "Speaker", "Text", "Played By", "Levels"] if voice else ["Order", "Sound", "Note", "Played By", "Levels"]
	# Order and Sound keep their width (0: fixed); the others share what is left
	var ratios := [0, 0, 2, 4, 3, 2] if voice else [0, 0, 2, 3, 2]
	var fixed := {0: 52, 1: 160 if voice else 86}
	if sort_by_order:
		titles[0] = "Order ▲"
	for i in titles.size():
		list.set_column_title(i, titles[i])
		list.set_column_expand(i, ratios[i] > 0)
		if ratios[i] > 0:
			list.set_column_expand_ratio(i, ratios[i])
		list.set_column_custom_minimum_width(i, fixed.get(i, 36))
		list.set_column_clip_content(i, i > 1)
		list.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)


func _on_title_clicked(column: int, _mouse: int) -> void:
	if column == 0:
		sort_by_order = not sort_by_order
		_set_columns(CATEGORIES[category.selected] == "Voice")
		_fill()


## Sounds the scripts never use go last when sorting by order.
static func _order_of(rel: String) -> int:
	return int(Global.sound_info.get(rel, {}).get("order", 1 << 30))


func _fill() -> void:
	var voice: bool = CATEGORIES[category.selected] == "Voice"
	if list.columns != (6 if voice else 5):
		_set_columns(voice)
	var dc := 3 if voice else 2   # the Note (or Text) column; Played By and Levels follow it
	var want_speaker := _filter_value(speaker_filter)
	var want_level := _filter_value(level_filter)
	var want_source: int = source_filter.get_selected_id()
	list.clear()
	var root := list.create_item()
	var needle := filter_edit.text.strip_edges().to_lower()
	var n := 0
	var sel_item: TreeItem = null
	var rows: Array = Array(all_sounds)
	if sort_by_order:
		rows.sort_custom(func(a: String, b: String) -> bool:
			var oa := _order_of(a)
			var ob := _order_of(b)
			return oa < ob or (oa == ob and a < b))
	for rel in rows:
		var desc := SoundColumns.note(rel)
		var info: Dictionary = Global.sound_info.get(rel, {})
		var speaker: String = info.get("speaker", "")
		if want_speaker != ANY and not (speaker == "" if want_speaker == UNKNOWN else want_speaker in speaker.split(", ")):
			continue
		if want_level != ANY and not want_level in _levels_of(rel, info):
			continue
		if want_source != Source.ANY and (info.has("uses") or info.has("speaker")) != (want_source == Source.SCRIPT):
			continue
		if not SoundColumns.matches(rel, needle):
			continue
		var is_replaced := replaced.has(rel)
		if replaced_only.button_pressed and not is_replaced:
			continue
		var it := list.create_item(root)
		for c in range(2, dc + 3):   # not Sound: it has an icon
			SoundColumns.highlight(list, it, c, _needle_now)
		# voice lines: the file name only (the Level filter and the tooltip give the folder)
		if info.has("order"):
			it.set_text(0, str(int(info["order"])))
			it.set_tooltip_text(0, "Where the scripts first use it, in level order (1 is the first). Click the title to sort")
		it.set_text_alignment(0, HORIZONTAL_ALIGNMENT_RIGHT)
		# without .ogg: every sound is one
		it.set_text(1, (rel.get_file() if voice else rel.substr(rel.find("/") + 1)).trim_suffix(".ogg"))
		it.set_tooltip_text(1, "Pc Sound/" + rel + ("\nReplaced: the original is kept in Pc Sound/" + Global.SOUND_BACKUP if is_replaced else ""))
		it.set_icon(1, SOUND_ICON)
		if voice:
			it.set_text(2, speaker)
			if info.get("speakerInferred", false):
				it.set_custom_color(2, DIM_COLOR)
				it.set_tooltip_text(2, "%s: worked out from the script's folder or the cutscene, so less certain" % speaker)
			else:
				it.set_tooltip_text(2, speaker)
		it.set_text(dc, desc)
		it.set_tooltip_text(dc, desc)
		if Global.sound_notes.has(rel):
			it.set_custom_color(dc, NOTE_COLOR)
		var played := SoundColumns.scripts(rel, needle)
		it.set_text(dc + 1, ", ".join(played))
		it.set_tooltip_text(dc + 1, "Played by %d script(s):\n%s" % [played.size(), "\n".join(played)] if not played.is_empty() else "No script plays it by name (the game engine may)")
		var lv := SoundColumns.levels(rel, needle)
		it.set_text(dc + 2, ", ".join(lv))
		it.set_tooltip_text(dc + 2, ("In the sound banks of: " if rel.begins_with("SFX/") else "Level: ") + ", ".join(lv) if not lv.is_empty() else "")
		if is_replaced:
			Global.mark_changed(it)
		it.set_metadata(0, rel)
		if rel == selected:
			sel_item = it
		n += 1
	if sel_item:
		list.set_block_signals(true)
		sel_item.select(0)
		list.set_block_signals(false)
		list.scroll_to_item(sel_item)
	count_label.text = "%d of %d %s sounds shown, %d replaced" % [n, all_sounds.size(), CATEGORIES[category.selected], replaced.size()]
	count_label.tooltip_text = "The originals of replaced sounds are kept in Pc Sound/%s" % Global.SOUND_BACKUP


func _needle_now() -> String:
	return filter_edit.text.strip_edges().to_lower()


func _on_selected() -> void:
	var it := list.get_selected()
	if it:
		selected = it.get_metadata(0)
		Global.select("sound", selected)
		if Global.get_flag("sound_autoplay", false) and selected != "":   # Editor Settings > Play When Selected
			Global.play_sound(selected)


func _on_activated() -> void:
	_on_selected()
	if selected != "":
		Global.play_sound(selected)
