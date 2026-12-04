## The Sounds main screen: a table of the game's sounds with a description of each (your note, the subtitle of
## a voice line, or the scripts and sound banks that use it). Selecting one shows it in the Inspector, where it
## can be played, replaced, restored or given a note; double-click plays it.
extends VBoxContainer

const CATEGORIES := ["SFX", "Voice", "Music"]
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const CHANGED_COLOR := Color("ffd07b")
const NOTE_COLOR := Color("8fd4ff")       # your own notes
const DIM_COLOR := Color(1, 1, 1, 0.55)   # where it is used, when there is no text

var all_sounds: PackedStringArray = []  # relative to Pc Sound
var replaced := {}
var selected := ""
var _loaded := false

@onready var category: OptionButton = %Category
@onready var filter_edit: LineEdit = %Filter
@onready var replaced_only: CheckBox = %ReplacedOnly
@onready var list: Tree = %List
@onready var count_label: Label = %Count


func _ready() -> void:
	for c in CATEGORIES:
		category.add_item(c)
	_set_columns(false)
	category.item_selected.connect(func(_i: int) -> void: _load())
	filter_edit.text_changed.connect(func(_t: String) -> void: %FilterTimer.start())
	%FilterTimer.timeout.connect(_fill)
	replaced_only.toggled.connect(func(_on: bool) -> void: _fill())
	list.item_selected.connect(_on_selected)
	list.item_activated.connect(_on_activated)
	%Play.pressed.connect(_on_activated)
	%Stop.pressed.connect(Global.stop_sound)
	Global.sounds_changed.connect(_load)
	Global.sound_info_changed.connect(_fill)
	Global.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(_on_visibility_changed)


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


## Sound | Description | Status, with a Speaker column after Sound for voice lines.
func _set_columns(voice: bool) -> void:
	list.columns = 4 if voice else 3
	var titles := ["Sound", "Speaker", "Description", "Status"] if voice else ["Sound", "Description", "Status"]
	var ratios := [3, 2, 6, 1] if voice else [2, 6, 1]
	for i in titles.size():
		list.set_column_title(i, titles[i])
		list.set_column_expand_ratio(i, ratios[i])
		list.set_column_clip_content(i, i > 0)
		list.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)


func _fill() -> void:
	var voice: bool = CATEGORIES[category.selected] == "Voice"
	if list.columns != (4 if voice else 3):
		_set_columns(voice)
	var dc := 2 if voice else 1   # the Description column
	list.clear()
	var root := list.create_item()
	var needle := filter_edit.text.strip_edges().to_lower()
	var n := 0
	var sel_item: TreeItem = null
	for rel in all_sounds:
		var desc := Global.sound_description(rel)
		var info: Dictionary = Global.sound_info.get(rel, {})
		var speaker: String = info.get("speaker", "")
		if needle != "" and not (rel.to_lower().contains(needle) or desc.to_lower().contains(needle) or speaker.to_lower().contains(needle)):
			continue
		var is_replaced := replaced.has(rel)
		if replaced_only.button_pressed and not is_replaced:
			continue
		var it := list.create_item(root)
		it.set_text(0, rel.substr(rel.find("/") + 1))
		it.set_icon(0, SOUND_ICON)
		if voice:
			it.set_text(1, speaker)
			if info.get("speakerInferred", false):
				it.set_custom_color(1, DIM_COLOR)
				it.set_tooltip_text(1, "%s: worked out from the script's folder or the cutscene, so less certain" % speaker)
			else:
				it.set_tooltip_text(1, speaker)
		it.set_text(dc, desc)
		it.set_tooltip_text(dc, desc)
		if Global.sound_notes.has(rel):
			it.set_custom_color(dc, NOTE_COLOR)
		elif not (info.has("text") or info.has("description")):
			it.set_custom_color(dc, DIM_COLOR)
		it.set_text(dc + 1, "Replaced" if is_replaced else "")
		if is_replaced:
			for c in list.columns:
				it.set_custom_color(c, CHANGED_COLOR)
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


func _on_selected() -> void:
	var it := list.get_selected()
	if it:
		selected = it.get_metadata(0)
		Global.select("sound", selected)


func _on_activated() -> void:
	_on_selected()
	if selected != "":
		Global.play_sound(selected)
