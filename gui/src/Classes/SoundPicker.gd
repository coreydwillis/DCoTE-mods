## A searchable list of the game's sounds to choose one from: used by the Scripts screen (the sound a call plays)
## and the Levels screen (a new positional sound). Type to filter by file name, description or speaker; double-click
## or press Choose. Play tries a sound first. Made in code: SoundPicker.pick(parent, on_pick, start).
extends ConfirmationDialog

const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const CATEGORIES := ["SFX", "Voice", "Music"]

var on_pick := Callable()   # (rel under Pc Sound) -> void
var _filter: LineEdit
var _category: OptionButton
var _list: Tree
var _count: Label
var _all: PackedStringArray = []


## Opens the picker over parent. start: the sound chosen now (Pc Sound path), shown selected.
static func pick(parent: Node, picked: Callable, start := "") -> void:
	var d := new()
	d.on_pick = picked
	parent.add_child(d)
	d._open(start)


func _init() -> void:
	title = "Choose a Sound"
	ok_button_text = "Choose"
	min_size = Vector2i(720, 520)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	_category = OptionButton.new()
	for c in CATEGORIES:
		_category.add_item(c)
	_category.item_selected.connect(func(_i: int) -> void: _scan_all())
	row.add_child(_category)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filter by name, description or speaker"
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.clear_button_enabled = true
	_filter.text_changed.connect(func(_t: String) -> void: _fill())
	row.add_child(_filter)
	var play := Button.new()
	play.text = "Play"
	play.icon = preload("res://assets/graphics/icons/godot/Play.svg")
	play.pressed.connect(func() -> void:
		var it := _list.get_selected()
		if it:
			Global.play_sound(it.get_metadata(0)))
	row.add_child(play)
	box.add_child(row)
	_list = Tree.new()
	_list.columns = 2
	_list.hide_root = true
	_list.column_titles_visible = true
	_list.set_column_title(0, "Sound")
	_list.set_column_title(1, "Description")
	_list.set_column_expand_ratio(0, 1)
	_list.set_column_expand_ratio(1, 3)
	_list.set_column_clip_content(1, true)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_activated.connect(func() -> void: _choose())
	box.add_child(_list)
	_count = Label.new()
	_count.theme_type_variation = &"DimLabel"
	box.add_child(_count)
	add_child(box)
	confirmed.connect(_choose)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)


func _open(start: String) -> void:
	var cat := CATEGORIES.find(start.get_slice("/", 0)) if start != "" else 0
	_category.select(maxi(cat, 0))
	_scan_all(start)
	popup_centered()
	_filter.grab_focus.call_deferred()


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


func _fill(select := "") -> void:
	_list.clear()
	var root := _list.create_item()
	var needle := _filter.text.strip_edges().to_lower()
	var n := 0
	for rel in _all:
		var desc := Global.sound_description(rel)
		var sp: String = Global.sound_info.get(rel, {}).get("speaker", "")
		if needle != "" and not (rel.to_lower().contains(needle) or desc.to_lower().contains(needle) or sp.to_lower().contains(needle)):
			continue
		n += 1
		if n > 3000:
			break   # the filter narrows it; thousands of rows are slow to build
		var it := _list.create_item(root)
		it.set_text(0, rel.substr(rel.find("/") + 1))
		it.set_icon(0, SOUND_ICON)
		it.set_text(1, desc if sp == "" else "%s: %s" % [sp, desc])
		it.set_tooltip_text(1, it.get_text(1))
		it.set_metadata(0, rel)
		if rel == select:
			it.select(0)
			_list.scroll_to_item.call_deferred(it)
	_count.text = "%d of %d sounds%s" % [mini(n, 3000), _all.size(), " (type to narrow it down)" if n > 3000 else ""]


func _choose() -> void:
	var it := _list.get_selected()
	if it and on_pick.is_valid():
		on_pick.call(String(it.get_metadata(0)))
	Global.stop_sound()
	queue_free()
