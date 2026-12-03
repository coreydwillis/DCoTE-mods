## Sounds section: browse the game's sounds, play them, replace them with your own .ogg files.
extends HSplitContainer

const CATEGORIES := ["SFX", "Voice", "Music"]
const BACKUP := "_dcotemod_original"

var app
var category: OptionButton
var filter_edit: LineEdit
var replaced_only: CheckBox
var list: Tree
var count_label: Label
var title: Label
var details: RichTextLabel
var play_btn: Button
var play_orig_btn: Button
var stop_btn: Button
var replace_btn: Button
var restore_btn: Button
var find_btn: Button
var uses: ItemList
var uses_label: Label
var player: AudioStreamPlayer

var all_sounds: PackedStringArray = []  # relative to "Pc Sound", forward slashes
var replaced := {}
var selected := ""
var _filter_timer: Timer


func _ready() -> void:
	split_offset = 380
	player = AudioStreamPlayer.new()
	add_child(player)
	add_child(_build_left())
	add_child(_build_right())
	_filter_timer = Timer.new()
	_filter_timer.one_shot = true
	_filter_timer.wait_time = 0.2
	_filter_timer.timeout.connect(_fill_list)
	add_child(_filter_timer)
	_select("")


func _build_left() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(320, 0)
	var row := HBoxContainer.new()
	category = OptionButton.new()
	for c in CATEGORIES:
		category.add_item(c)
	category.item_selected.connect(_on_category)
	row.add_child(category)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter, e.g. 05016 or 04_JAIL"
	filter_edit.clear_button_enabled = true
	filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_edit.text_changed.connect(_on_filter)
	row.add_child(filter_edit)
	v.add_child(row)
	replaced_only = CheckBox.new()
	replaced_only.text = "Replaced sounds only"
	replaced_only.toggled.connect(_on_replaced_only)
	v.add_child(replaced_only)
	list = Tree.new()
	list.hide_root = true
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.item_selected.connect(_on_pick)
	list.item_activated.connect(_on_activate)
	v.add_child(list)
	count_label = Label.new()
	count_label.modulate = Color(1, 1, 1, 0.6)
	v.add_child(count_label)
	return v


func _build_right() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 20)
	v.add_child(title)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.fit_content = true
	v.add_child(details)

	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	play_btn = _button(row, "▶ Play", "Play the sound the game will use (double-click in the list also plays)", _play.bind(false))
	play_orig_btn = _button(row, "▶ Play original", "Play the game's original version", _play.bind(true))
	stop_btn = _button(row, "■ Stop", "Stop playback", _stop)
	replace_btn = _button(row, "Replace with…", "Pick an .ogg file to use instead (the original is backed up)", _pick_replacement)
	restore_btn = _button(row, "Restore original", "Put the game's own sound back", _restore)
	v.add_child(row)

	var row2 := HBoxContainer.new()
	find_btn = _button(row2, "Find scripts that play it", "Search the extracted scripts for this sound", _find_uses)
	uses_label = Label.new()
	uses_label.modulate = Color(1, 1, 1, 0.6)
	row2.add_child(uses_label)
	v.add_child(row2)
	uses = ItemList.new()
	uses.size_flags_vertical = Control.SIZE_EXPAND_FILL
	uses.item_activated.connect(_on_use)
	uses.item_selected.connect(_on_use)
	v.add_child(uses)

	var help := RichTextLabel.new()
	help.bbcode_enabled = true
	help.fit_content = true
	help.text = "[color=#9aa0a8]Replacements must be Ogg Vorbis (.ogg); Audacity can export them. " \
		+ "Matching the original's channels and sample rate is safest. " \
		+ "Changes apply to the game files straight away (close the game first); originals are kept in Pc Sound/" + BACKUP + ".[/color]"
	v.add_child(help)
	return v


func _button(row: Container, text: String, hint: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = hint
	b.pressed.connect(cb)
	row.add_child(b)
	return b


func _sound_root() -> String:
	return app.game_dir().path_join("Pc Sound")


# ---- section hooks -------------------------------------------------------------------------

func on_show() -> void:
	if all_sounds.is_empty():
		_load_category()


func on_busy(b: bool) -> void:
	replace_btn.disabled = b or selected == ""
	restore_btn.disabled = b or not replaced.has(selected)
	find_btn.disabled = b or selected == ""


## Select a sound by path relative to "Pc Sound" (or an SFX number).
func select_sound(s: String) -> void:
	s = s.replace("\\", "/")
	if s.is_valid_int():
		s = "SFX/" + s + ".ogg"
	var cat := s.get_slice("/", 0)
	var idx := CATEGORIES.find(cat)
	if idx >= 0 and idx != category.selected:
		category.select(idx)
		_load_category()
	elif all_sounds.is_empty():
		_load_category()
	filter_edit.text = s.get_file().get_basename()
	_fill_list()
	_select(s)


# ---- list ----------------------------------------------------------------------------------

func _on_category(_i: int) -> void:
	_load_category()


func _load_category() -> void:
	all_sounds.clear()
	replaced.clear()
	var root := _sound_root()
	if app.game_dir() == "" or not DirAccess.dir_exists_absolute(root):
		list.clear()
		count_label.text = "Set the game folder in the Game section first."
		return
	var cat: String = CATEGORIES[category.selected]
	_scan(root, cat)
	all_sounds.sort()
	var backup_root := root.path_join(BACKUP)
	if DirAccess.dir_exists_absolute(backup_root):
		var tmp: PackedStringArray = []
		_scan_into(backup_root, "", tmp)
		for r in tmp:
			replaced[r] = true
	_fill_list()


func _scan(root: String, rel_dir: String) -> void:
	_scan_into(root, rel_dir, all_sounds)


func _scan_into(root: String, rel_dir: String, out: PackedStringArray) -> void:
	var abs_dir := root.path_join(rel_dir) if rel_dir != "" else root
	for f in DirAccess.get_files_at(abs_dir):
		if f.get_extension().to_lower() == "ogg":
			out.append((rel_dir + "/" + f) if rel_dir != "" else f)
	for d in DirAccess.get_directories_at(abs_dir):
		if d == BACKUP:
			continue
		_scan_into(root, (rel_dir + "/" + d) if rel_dir != "" else d, out)


func _on_filter(_t: String) -> void:
	_filter_timer.start()


func _on_replaced_only(_on: bool) -> void:
	_fill_list()


func _fill_list() -> void:
	list.clear()
	var root := list.create_item()
	var needle := filter_edit.text.strip_edges().to_lower()
	var n := 0
	for rel in all_sounds:
		if needle != "" and not rel.to_lower().contains(needle):
			continue
		if replaced_only.button_pressed and not replaced.has(rel):
			continue
		var it := list.create_item(root)
		it.set_text(0, rel.substr(rel.find("/") + 1) + ("   ★ replaced" if replaced.has(rel) else ""))
		it.set_metadata(0, rel)
		if replaced.has(rel):
			it.set_custom_color(0, Color("e0b060"))
		if rel == selected:
			it.select(0)
		n += 1
	count_label.text = "%d of %d %s sounds, %d replaced" % [n, all_sounds.size(), CATEGORIES[category.selected], replaced.size()]


func _on_pick() -> void:
	var it := list.get_selected()
	if it and it.get_metadata(0) != selected:
		_select(it.get_metadata(0))


func _on_activate() -> void:
	_on_pick()
	_play(false)


func _select(rel: String) -> void:
	selected = rel
	uses.clear()
	uses_label.text = ""
	var has := rel != ""
	play_btn.disabled = not has
	stop_btn.disabled = not has
	play_orig_btn.visible = replaced.has(rel)
	on_busy(app.runner.busy if app else false)
	if not has:
		title.text = "Sounds"
		details.text = "Pick a sound on the left. Double-click plays it."
		return
	title.text = rel.get_file()
	var path := _sound_root().path_join(rel)
	var stream := AudioStreamOggVorbis.load_from_file(path)
	var lines := PackedStringArray()
	lines.append("[b]Game file:[/b] Pc Sound/" + rel)
	if rel.begins_with("SFX/"):
		lines.append("[b]Name in scripts:[/b] Sound/SFX/%s.wav" % rel.get_file().get_basename())
	if stream:
		lines.append("[b]Length:[/b] %.2f s" % stream.get_length())
	lines.append("[b]Size:[/b] %.1f KB" % (FileAccess.get_file_as_bytes(path).size() / 1024.0))
	if replaced.has(rel):
		lines.append("[color=#e0b060]Replaced. The original is kept in Pc Sound/%s/%s[/color]" % [BACKUP, rel])
	details.text = "\n".join(lines)


# ---- actions -------------------------------------------------------------------------------

func _play(original: bool) -> void:
	if selected == "":
		return
	var path := _sound_root().path_join(BACKUP + "/" + selected if original else selected)
	var stream := AudioStreamOggVorbis.load_from_file(path)
	if stream == null:
		app.log_line("Could not play " + path, true)
		return
	player.stream = stream
	player.play()


func _stop() -> void:
	player.stop()


func _pick_replacement() -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.filters = PackedStringArray(["*.ogg ; Ogg Vorbis audio"])
	fd.file_selected.connect(_replace_with)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _replace_with(file: String) -> void:
	player.stop()
	player.stream = null
	var args: PackedStringArray = PackedStringArray(["sound", "replace", selected, file]) + app.game_args()
	app.runner.run(args, _after_change)


func _restore() -> void:
	player.stop()
	player.stream = null
	app.runner.run(PackedStringArray(["sound", "restore", selected]) + app.game_args(), _after_change)


func _after_change(_code: int, _out: String) -> void:
	var keep := selected
	_load_category()
	_select(keep)


func find_uses() -> void:
	_find_uses()


func _find_uses() -> void:
	if not app.is_extracted():
		app.log_line("Extract the scripts first (Game section) to search them.", true)
		return
	uses.clear()
	uses_label.text = "Searching…"
	app.runner.run(PackedStringArray(["sound", "find", selected]) + app.work_args(), _on_found, true)


func _on_found(_code: int, out: String) -> void:
	uses.clear()
	var n := 0
	for l in out.split("\n"):
		# src\scripts\x\y.hfs:185: D_PlaySoundAmbient(...)
		var m := l.find(".hfs:")
		if m < 0:
			continue
		var rel := l.substr(0, m + 4).replace("\\", "/")
		var rest := l.substr(m + 5)
		var line_no := int(rest.get_slice(":", 0))
		var idx := uses.add_item("%s:%d   %s" % [rel.trim_prefix("src/"), line_no, rest.substr(rest.find(":") + 1).strip_edges()])
		uses.set_item_metadata(idx, [rel, line_no])
		n += 1
	uses_label.text = "%d use(s) in scripts" % n if n > 0 else "Not played by any script (it may be played by the engine itself)."


func _on_use(idx: int) -> void:
	var m = uses.get_item_metadata(idx)
	app.open_script(m[0], m[1])
