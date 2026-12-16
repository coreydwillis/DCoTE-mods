## A searchable list of the game's sounds to choose one from: used by the Scripts screen (the sound a call plays)
## and the Levels screen (a new positional sound). Type to filter by file name, description, speaker, the scripts
## that play it or its sound banks; the matching text is highlighted, and a match the short description leaves out
## is shown after it. Click a row to see it under the list, double-click (or Enter) to hear it, and press Choose to
## take it: a double-click never closes the dialog, so a sound is always heard before it is chosen.
## Made in code: SoundPicker.pick(parent, on_pick, start, level).
##
## A level plays only the sounds in its own XACT sound bank (Pc Sound\XACT\<level>\<level>.xap) and the common one:
## the game loads those as the level starts, and a sound from another level's bank is silent. Given a level, the
## list shows those sounds only, unless All Sounds is ticked.
extends ConfirmationDialog

const SoundColumns := preload("res://src/Classes/SoundColumns.gd")
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const PLAY_ICON := preload("res://assets/graphics/icons/godot/Play.svg")
const STOP_ICON := preload("res://assets/graphics/icons/godot/Stop.svg")
const CATEGORIES := ["SFX", "Voice", "Music"]
const NOT_HERE := "the game only plays the sounds of the level's own sound bank (%s) and the common bank, and this sound is in neither. Choose one the sound list shows for this level."
const MAX_ROWS := 3000

var on_pick := Callable()   # (rel under Pc Sound) -> void
var level := ""             # the level a sound is chosen for (Levels > Add), or "" for any
var _filter: LineEdit
var _category: OptionButton
var _all_sounds: CheckBox
var _list: Tree
var _count: Label
var _play: Button           # under the list: plays or stops the selected sound
var _name: Label            # the selected sound's name
var _about: Label           # and what is known of it
var _length_of := ["", 0.0] # [rel, seconds]: the last length read
var _all: PackedStringArray = []
var _needle := ""


## Opens the picker over parent. start: the sound chosen now (Pc Sound path), shown selected. level: only the
## sounds that level can play (with an All Sounds box to show the rest).
static func pick(parent: Node, picked: Callable, start := "", for_level := "") -> void:
	var d := new()
	d.on_pick = picked
	d.level = for_level
	parent.add_child(d)
	d._open(start)


## The sound bank the game loads for a level: the bank whose name the level's starts with, longest first
## (03_STREETS_TWO_PT1 -> 03_STREETS_TWO). "" when none is known.
static func level_bank(lv: String) -> String:
	var name := lv.to_upper()
	var best := ""
	for b: String in _bank_names():
		if (name == b or name.begins_with(b + "_")) and b.length() > best.length():
			best = b
	return best


## Whether the game can play this sound in the level: it is in the level's bank or the common one. True when it
## can't be told (no level, no bank known, the sound descriptions not read yet).
static func plays_in(rel: String, lv: String) -> bool:
	return lv == "" or _in_bank(rel, level_bank(lv))


## bank: the level's sound bank, from level_bank ("" when not known: then any sound).
static func _in_bank(rel: String, bank: String) -> bool:
	if bank == "" or rel == "" or not rel.begins_with("SFX/") or Global.sound_info.is_empty():
		return true   # voices and music are not checked
	var banks: Array = Global.sound_info.get(rel, {}).get("banks", [])
	return bank in banks or "COMMON" in banks


static func _bank_names() -> Array:
	var seen := {}
	for rel: String in Global.sound_info:
		for b in Global.sound_info[rel].get("banks", []):
			seen[String(b)] = true
	return seen.keys()


func _init() -> void:
	title = "Choose a Sound"
	ok_button_text = "Choose"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	_category = OptionButton.new()
	for c in CATEGORIES:
		_category.add_item(c)
	_category.item_selected.connect(func(_i: int) -> void: _scan_all())
	row.add_child(_category)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filter by name, description, speaker, script or sound bank"
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.clear_button_enabled = true
	_filter.text_changed.connect(func(_t: String) -> void: _fill(_selected()))
	row.add_child(_filter)
	_all_sounds = CheckBox.new()
	_all_sounds.text = "All Sounds"
	_all_sounds.visible = false
	_all_sounds.toggled.connect(func(_on: bool) -> void: _fill(_selected()))
	row.add_child(_all_sounds)
	box.add_child(row)
	_list = Tree.new()
	_list.hide_root = true
	_list.column_titles_visible = true
	_list.select_mode = Tree.SELECT_ROW   # a row is one sound: never a single cell
	_list.custom_minimum_size.y = 320
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_activated.connect(_toggle_play)   # double-click or Enter: hear it, the dialog stays open
	_list.item_selected.connect(_show_selected)
	box.add_child(_list)
	_count = Label.new()
	_count.theme_type_variation = &"DimLabel"
	box.add_child(_count)
	# the sound picked: its name, what is known of it, and Play
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"FramedPanel"
	var sel := HBoxContainer.new()
	sel.add_theme_constant_override("separation", 12)
	_play = Button.new()
	_play.custom_minimum_size = Vector2(96, 0)
	_play.tooltip_text = "Hear the selected sound (or double-click its row). Press again to stop"
	_play.pressed.connect(_toggle_play)
	sel.add_child(_play)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 16)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_name)
	_about = Label.new()
	_about.theme_type_variation = &"DimLabel"
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.max_lines_visible = 3
	_about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_about)
	sel.add_child(words)
	panel.add_child(sel)
	box.add_child(panel)
	add_child(box)
	confirmed.connect(_choose)
	# the descriptions and sound banks may still be being read when it opens: filled again once they are
	Global.sound_info_changed.connect(_refill)
	Global.playback_changed.connect(_on_playback)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)


func _open(start: String) -> void:
	var cat := CATEGORIES.find(start.get_slice("/", 0)) if start != "" else 0
	_category.select(maxi(cat, 0))
	var bank := level_bank(level) if level != "" else ""
	if bank != "":
		_all_sounds.tooltip_text = "Off: only the sounds %s can play (its sound bank, %s, and the common one). On: every sound; the others are dimmed, as the game won't play them here" % [level, bank]
		_all_sounds.button_pressed = start != "" and not plays_in(start, level)
	_scan_all(start)
	var scale := get_tree().root.content_scale_factor
	content_scale_factor = scale
	min_size = Vector2i(Vector2(900, 520) * scale)
	var screen := Vector2(DisplayServer.screen_get_usable_rect(get_tree().root.current_screen).size) / scale
	popup_centered(Vector2i(Vector2(minf(1500, screen.x * 0.92), minf(700, screen.y * 0.85)) * scale))
	_filter.grab_focus.call_deferred()
	if Global.cmd_arg("picker-filter") != "":   # testing: type into the filter (--picker-all=1: tick All Sounds)
		_all_sounds.button_pressed = Global.cmd_arg("picker-all") != ""
		_filter.text = Global.cmd_arg("picker-filter")
		_fill()


func _scan_all(start := "") -> void:
	Global.load_sound_info()
	_all.clear()
	_scan(Global.sound_dir(), CATEGORIES[_category.selected])
	_all.sort()
	_fill(start)


func _scan(root: String, rel: String) -> void:
	var dir := root.path_join(rel)
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "ogg":
			_all.append(rel + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		if d != Global.SOUND_BACKUP:
			_scan(root, rel + "/" + d)


## Sound | Note | Played By | Levels, with Speaker and Text instead of Note for voice lines.
func _set_columns(voice: bool) -> void:
	var titles := ["Sound", "Speaker", "Text", "Played By", "Levels"] if voice else ["Sound", "Note", "Played By", "Levels"]
	var ratios := [2, 2, 5, 4, 2] if voice else [2, 3, 5, 2]
	_list.columns = titles.size()
	for c in titles.size():
		_list.set_column_title(c, titles[c])
		_list.set_column_title_alignment(c, HORIZONTAL_ALIGNMENT_LEFT)
		_list.set_column_expand_ratio(c, ratios[c])
		_list.set_column_custom_minimum_width(c, (200 if voice else 130) if c == 0 else 80)
		_list.set_column_clip_content(c, c > 0)


func _fill(select := "") -> void:
	var voice: bool = CATEGORIES[_category.selected] == "Voice"
	_set_columns(voice)
	_list.clear()
	var root := _list.create_item()
	_needle = _filter.text.strip_edges().to_lower()
	var bank := level_bank(level) if level != "" else ""
	_all_sounds.visible = bank != ""
	var only_here := bank != "" and not _all_sounds.button_pressed
	var needle_of := func() -> String: return _needle
	var n := 0
	var here := 0
	for rel in _all:
		var plays := _in_bank(rel, bank)
		if only_here and not plays:
			continue
		here += 1
		if not SoundColumns.matches(rel, _needle):
			continue
		n += 1
		if n > MAX_ROWS:
			continue   # counted, not shown: thousands of rows are slow to build
		var info: Dictionary = Global.sound_info.get(rel, {})
		var played := SoundColumns.scripts(rel, _needle)
		var lv := SoundColumns.levels(rel, _needle)
		var cells := [rel.get_file() if voice else rel.substr(rel.find("/") + 1)]
		if voice:
			cells.append(String(info.get("speaker", "")))
		cells.append(SoundColumns.note(rel))
		cells.append(", ".join(played))
		cells.append(", ".join(lv))
		var it := _list.create_item(root)
		it.set_icon(0, SOUND_ICON)
		for c in cells.size():
			if c > 0:
				SoundColumns.highlight(_list, it, c, needle_of)
			it.set_text(c, cells[c])
			it.set_tooltip_text(c, cells[c])
			if not plays:
				it.set_custom_color(c, Color(1, 1, 1, 0.4))
		it.set_tooltip_text(0, "Pc Sound/" + rel)
		it.set_tooltip_text(cells.size() - 2, "Played by %d script(s):\n%s" % [played.size(), "\n".join(played)] if not played.is_empty() else "No script plays it by name (the game engine may)")
		if not plays:
			it.set_tooltip_text(cells.size() - 1, "Silent in %s: %s" % [level, NOT_HERE % bank])
		it.set_metadata(0, rel)
		if rel == select:
			it.select(0)
			_list.scroll_to_item.call_deferred(it)
	var of := " that %s can play" % level if only_here else ""
	_count.text = "%d of %d sounds%s%s" % [mini(n, MAX_ROWS), here if only_here else _all.size(), of,
		" (type to narrow it down)" if n > MAX_ROWS else ""]
	_show_selected()


func _refill() -> void:
	_fill(_selected())


## The selected sound's path under Pc Sound, or "".
func _selected() -> String:
	var it := _list.get_selected()
	return String(it.get_metadata(0)) if it else ""


## Shows the selected sound under the list, and lets Choose take it only once there is one.
func _show_selected() -> void:
	var rel := _selected()
	get_ok_button().disabled = rel == ""
	get_ok_button().text = "Choose" if rel == "" else "Choose This Sound"
	_play.disabled = rel == ""
	_sync_play()
	if rel == "":
		_name.text = "No sound selected"
		_about.text = "Click a sound to see it here. Double-click it, or press Play, to hear it. Choose takes the selected one."
		return
	_name.text = rel.get_file()
	var bits := PackedStringArray()
	var info: Dictionary = Global.sound_info.get(rel, {})
	if String(info.get("speaker", "")) != "":
		bits.append(String(info["speaker"]))
	var note := SoundColumns.note(rel)
	if note != "":
		bits.append(note)
	var length := _length(rel)
	if length > 0.0:
		bits.append("%.1f s" % length)
	var played := SoundColumns.scripts(rel)
	bits.append("played by %d script%s" % [played.size(), "" if played.size() == 1 else "s"] if not played.is_empty() else "no script plays it by name")
	var lv := SoundColumns.levels(rel)
	if not lv.is_empty():
		bits.append("in " + ", ".join(lv.slice(0, 4)) + (" and %d more" % (lv.size() - 4) if lv.size() > 4 else ""))
	var bank := level_bank(level) if level != "" else ""
	if not _in_bank(rel, bank):
		bits.append("silent in %s: its sound bank doesn't have it" % level)
	_about.text = " · ".join(bits)
	_about.tooltip_text = "Pc Sound/" + rel


## How long a sound is, in seconds, or 0 when it can't be read. The last one is kept, as the list is filled again
## at each letter typed.
func _length(rel: String) -> float:
	if rel == _length_of[0]:
		return _length_of[1]
	var path := Global.sound_dir().path_join(rel)
	var stream := AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	_length_of = [rel, stream.get_length() if stream else 0.0]
	return _length_of[1]


func _toggle_play() -> void:
	var rel := _selected()
	if rel == "":
		return
	if Global.playing_rel == rel:
		Global.stop_sound()
	else:
		Global.play_sound(rel)


func _on_playback(_rel: String, _playing: bool) -> void:
	_sync_play()


func _sync_play() -> void:
	var on := Global.playing_rel != "" and Global.playing_rel == _selected()
	_play.text = "Stop" if on else "Play"
	_play.icon = STOP_ICON if on else PLAY_ICON


func _choose() -> void:
	var it := _list.get_selected()
	if it and on_pick.is_valid():
		on_pick.call(String(it.get_metadata(0)))
	Global.stop_sound()
	queue_free()
