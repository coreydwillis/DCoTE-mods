## The Text screen (Assets > Text): every line of text the game shows, from the text tables of its archives
## (dcotemod text list): the subtitles of the voice lines, item descriptions, hints and the other on-screen words.
## Pick a line to edit it under the list; the Inspector links it to its voice line, its speaker and the script
## lines that show it. A saved line goes into an edited copy of the archives in the game's mods folder.
extends VBoxContainer

const CHANGED_COLOR := Color("ffd07b")
const DIM_COLOR := Color(1, 1, 1, 0.55)
const TEXT_ICON := preload("res://assets/graphics/icons/Text.svg")
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const PLAY_ICON := preload("res://assets/graphics/icons/godot/Play.svg")
const STOP_ICON := preload("res://assets/graphics/icons/godot/Stop.svg")
const RELOAD_ICON := preload("res://assets/graphics/icons/godot/Reload.svg")
const SAVE_ICON := preload("res://assets/graphics/icons/godot/Edit.svg")

enum Kind { ALL, SPOKEN, SHOWN }
const ANY := ""
const MAX_USES := 12   # script lines listed in the Inspector

var lines: Array = []    # {id, spoken, text, original, changed, archives}, in id order
var _by_id := {}         # id -> the line's dictionary
var _voice := {}         # id -> its voice line (relative to Pc Sound)
var uses := {}           # id -> [[script, line number, call], ...], from the project's scripts
var _uses_state := ""    # "", "reading", "done"
var selected := -1
var _loaded := false
var _pending_select := -1
var _thread: Thread

var filter_edit: LineEdit
var kind_option: OptionButton
var level_option: OptionButton
var speaker_option: OptionButton   # each item's metadata: the speaker names it stands for ([] for all)
var _asked_speakers := []         # [names, title] a screen asked for before the speakers were read (show_speakers)
var changed_only: CheckBox
var list: Tree
var count_label: Label
var head_label: Label
var original_label: Label
var edit: TextEdit
var save_button: Button
var revert_button: Button
var play_button: Button
var _filter_timer: Timer


func _ready() -> void:
	add_to_group("text_screen")
	add_theme_constant_override("separation", 6)
	var bar := HBoxContainer.new()
	add_child(bar)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Search text, ids, speakers"
	filter_edit.clear_button_enabled = true
	filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_edit.custom_minimum_size.x = 160
	bar.add_child(filter_edit)
	kind_option = _option(bar, "Subtitles are the lines with a recorded voice; the rest are shown only (descriptions, hints, menus)")
	kind_option.add_item("All Text", Kind.ALL)
	kind_option.add_item("Subtitles", Kind.SPOKEN)
	kind_option.add_item("Shown Only", Kind.SHOWN)
	level_option = _option(bar, "The level whose text has the line: Shared lines (common.xbd) are in every level")
	speaker_option = _option(bar, "Who says the line, from the voice lines' speakers (read on the Sounds screen)")
	speaker_option.add_item("All Speakers")
	speaker_option.set_item_metadata(0, [])
	changed_only = CheckBox.new()
	changed_only.text = "Changed Only"
	changed_only.tooltip_text = "Only the lines you changed"
	changed_only.toggled.connect(func(_on: bool) -> void: _fill())
	bar.add_child(changed_only)
	_filter_timer = Timer.new()
	_filter_timer.one_shot = true
	_filter_timer.wait_time = 0.25
	_filter_timer.timeout.connect(_fill)
	add_child(_filter_timer)
	filter_edit.text_changed.connect(func(_t: String) -> void: _filter_timer.start())

	var split := VSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	list = Tree.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.hide_root = true
	list.select_mode = Tree.SELECT_ROW
	list.columns = 5
	list.column_titles_visible = true
	var titles := ["Id", "Speaker", "Text", "In", "Status"]
	var ratios := [1, 2, 9, 2, 1]
	for i in titles.size():
		list.set_column_title(i, titles[i])
		list.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
		list.set_column_expand_ratio(i, ratios[i])
		list.set_column_clip_content(i, i > 0)
	list.item_selected.connect(_on_selected)
	list.item_activated.connect(_play)
	split.add_child(list)
	split.add_child(_build_editor())

	count_label = Label.new()
	count_label.theme_type_variation = &"DimLabel"
	count_label.clip_text = true
	add_child(count_label)

	Workflow.game_text_changed.connect(_on_text_saved)
	Global.sound_info_changed.connect(func() -> void:
		if _loaded:
			_fill_speakers()
			_fill())
	Global.playback_changed.connect(func(_r: String, _p: bool) -> void: _update_editor())
	Global.busy_changed.connect(func(_b: bool) -> void: _update_editor())
	var reread := func() -> void:   # another project, or the game's state changed (Restore, Install): read again
		_loaded = false
		selected = -1
		if is_visible_in_tree():
			_load()
	Global.settings_changed.connect(func(k: String) -> void:
		if k == "game" or k == "work":
			reread.call())
	Global.project_changed.connect(reread)
	Global.explore_changed.connect(func(_on: bool) -> void:
		if changed_only.button_pressed and Global.explore:
			changed_only.button_pressed = false
		_show_selected())
	Global.script_status_changed.connect(func() -> void:
		if _uses_state == "done":
			_uses_state = ""   # extracted again: read the scripts again when next needed
			_read_uses())
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load())
	var arg := Global.cmd_arg("text")   # --text=<id>: open the Text screen on a line (testing)
	if arg.is_valid_int():
		_pending_select = int(arg)


func _option(bar: HBoxContainer, tooltip: String) -> OptionButton:
	var o := OptionButton.new()
	o.tooltip_text = tooltip
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size.x = 130
	o.item_selected.connect(func(_i: int) -> void: _fill())
	bar.add_child(o)
	return o


## The editing box under the list: the line, the game's own text when yours differs, and the buttons.
func _build_editor() -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"FramedPanel"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	head_label = Label.new()
	head_label.clip_text = true
	head_label.text = "Pick a line to edit it."
	box.add_child(head_label)
	original_label = Label.new()
	original_label.theme_type_variation = &"DimLabel"
	original_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	original_label.visible = false
	box.add_child(original_label)
	edit = TextEdit.new()
	edit.custom_minimum_size.y = 84
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.editable = false
	edit.placeholder_text = "The line's text"
	edit.tooltip_text = "Ctrl+Enter saves. The game shows Windows-1252 characters only: others become '?'"
	edit.text_changed.connect(_update_editor)
	edit.gui_input.connect(func(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k and k.pressed and k.keycode in [KEY_ENTER, KEY_KP_ENTER] and k.ctrl_pressed:
			edit.accept_event()
			_save())
	box.add_child(edit)
	var row := HBoxContainer.new()
	box.add_child(row)
	save_button = _button(row, "Save", SAVE_ICON, "Save this line into the game's text (in the mods folder). Ctrl+Enter", _save)
	revert_button = _button(row, "Use the Game's Text", RELOAD_ICON, "Put the game's own text back for this line", _revert)
	play_button = _button(row, "Play Voice Line", PLAY_ICON, "Play the recorded line that goes with this subtitle", _play)
	return panel


func _button(row: HBoxContainer, text: String, icon: Texture2D, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.tooltip_text = tooltip
	b.disabled = true
	b.pressed.connect(action)
	row.add_child(b)
	return b


# ---- loading ------------------------------------------------------------------------------------

func _load() -> void:
	_loaded = true
	if not Global.is_game_valid():
		list.clear()
		count_label.text = "Set the game folder first: Project > Project Settings."
		return
	if Global.is_busy():
		_loaded = false
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if is_visible_in_tree() and not _loaded:
				_load())
		return
	count_label.text = "Reading the game's text..."
	Global.run(PackedStringArray(["text", "list", "--json"]) + Global.game_args(), _on_listed, true)
	Global.load_sound_info()   # the speakers; it waits for the runner by itself


func _on_listed(code: int, out: String) -> void:
	var data = JSON.parse_string(out.substr(out.find("["))) if code == 0 and out.contains("[") else null
	if not data is Array:
		_loaded = false
		count_label.text = "Could not read the game's text."
		Global.log_error("Could not read the game's text: " + out.strip_edges().left(300))
		return
	_loaded = true
	lines = data
	_by_id.clear()
	for l: Dictionary in lines:
		l["id"] = int(l["id"])
		_by_id[l["id"]] = l
	_scan_voice()
	_fill_levels()
	_fill_speakers()
	_fill()
	_read_uses()
	get_tree().call_group("script_context", "queue_refresh")   # the words next to Say calls
	var pending := _pending_select
	_pending_select = -1
	if pending >= 0:
		select_line(pending)
		var words := Global.cmd_arg("text-edit")   # --text-edit=<words>: save them into that line (testing)
		if words != "" and selected == pending:
			edit.text = words
			_update_editor()
			_save()


## The voice lines on disk by id: Pc Sound/Voice/<folder>/<id as 6 digits>.ogg.
func _scan_voice() -> void:
	_voice.clear()
	var root := Global.sound_dir().path_join("Voice")
	if not DirAccess.dir_exists_absolute(root):
		return
	for d in DirAccess.get_directories_at(root):
		if d == Global.SOUND_BACKUP:
			continue
		for f in DirAccess.get_files_at(root.path_join(d)):
			var base := f.get_basename()
			if f.get_extension().to_lower() == "ogg" and base.is_valid_int():
				_voice[int(base)] = "Voice/%s/%s" % [d, f]


static func _place(archive: String) -> String:
	return "Shared" if archive.to_lower() == "common" else archive.capitalize()


func _fill_levels() -> void:
	var keep: String = level_option.get_item_metadata(level_option.selected) if level_option.selected >= 0 else ANY
	var count := {}
	for l: Dictionary in lines:
		for a: String in l["archives"]:
			count[a] = count.get(a, 0) + 1
	var names := count.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return (a.to_lower() == "common") or (b.to_lower() != "common" and a.naturalnocasecmp_to(b) < 0))
	level_option.clear()
	level_option.add_item("All Levels")
	level_option.set_item_metadata(0, ANY)
	for n: String in names:
		level_option.add_item("%s (%d)" % [_place(n), count[n]])
		level_option.set_item_metadata(level_option.item_count - 1, n)
		if n == keep:
			level_option.select(level_option.item_count - 1)


## The speakers of the voice lines, most lines first, each with how many of the text's lines they say.
func _fill_speakers() -> void:
	var keep: Array = speaker_option.get_item_metadata(speaker_option.selected) if speaker_option.selected >= 0 else []
	var count := {}
	for id: int in _voice:
		if _by_id.has(id):
			for sp in _speaker(id).split(", ", false):
				count[sp] = int(count.get(sp, 0)) + 1
	var names := count.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b] or count[a] == count[b] and a.naturalnocasecmp_to(b) < 0)
	speaker_option.clear()
	speaker_option.add_item("All Speakers")
	speaker_option.set_item_metadata(0, [])
	for n: String in names:
		speaker_option.add_item("%s (%d)" % [n, count[n]])
		speaker_option.set_item_metadata(speaker_option.item_count - 1, [n])
		if keep == [n]:
			speaker_option.select(speaker_option.item_count - 1)
	if keep.size() > 1:
		_add_speaker_set(keep, String(_asked_speakers[1]) if _asked_speakers.size() == 2 else ", ".join(keep))
	if not _asked_speakers.is_empty() and not count.is_empty():
		var ask := _asked_speakers
		_asked_speakers = []
		show_speakers(PackedStringArray(ask[0]), String(ask[1]))


## Selects an item of the speaker list standing for several speaker names (a Lore page's person goes by more than one).
func _add_speaker_set(names: Array, title: String) -> void:
	speaker_option.add_item(title)
	speaker_option.set_item_metadata(speaker_option.item_count - 1, names)
	speaker_option.select(speaker_option.item_count - 1)


## Shows the lines said by any of these speakers (the Lore screen's "Lines ... says" links here), titled as given.
func show_speakers(names: PackedStringArray, title: String) -> void:
	if not _loaded or lines.is_empty() or speaker_option.item_count <= 1:
		_asked_speakers = [Array(names), title]
		if is_visible_in_tree() and not _loaded:
			_load()
		return
	filter_edit.text = ""
	kind_option.select(0)
	level_option.select(0)
	changed_only.set_pressed_no_signal(false)
	var found := []
	for i in range(1, speaker_option.item_count):
		var m: Array = speaker_option.get_item_metadata(i)
		if m.size() == 1 and names.has(String(m[0])):
			found.append(m[0])
	if found.size() == 1:
		for i in range(1, speaker_option.item_count):
			if speaker_option.get_item_metadata(i) == found:
				speaker_option.select(i)
	elif found.is_empty():
		Global.log_error("No voice lines of %s in the game's text." % title)
		speaker_option.select(0)
	else:
		_add_speaker_set(found, title)
	_fill()


func _speaker(id: int) -> String:
	var rel: String = _voice.get(id, "")
	return String(Global.sound_info.get(rel, {}).get("speaker", "")) if rel != "" else ""


func _fill() -> void:
	list.clear()
	var root := list.create_item()
	var needle := filter_edit.text.strip_edges().to_lower()
	var want_kind := kind_option.get_selected_id()
	var want_level: String = level_option.get_item_metadata(level_option.selected) if level_option.selected >= 0 else ANY
	var want_speakers: Array = speaker_option.get_item_metadata(speaker_option.selected) if speaker_option.selected >= 0 else []
	var n := 0
	var changed := 0
	var sel_item: TreeItem = null
	for l: Dictionary in lines:
		var id: int = l["id"]
		var spoken := _voice.has(id) or bool(l["spoken"])
		if l["changed"]:
			changed += 1
		if want_kind == Kind.SPOKEN and not spoken or want_kind == Kind.SHOWN and spoken:
			continue
		if want_level != ANY and not want_level in l["archives"]:
			continue
		if changed_only.button_pressed and not l["changed"]:
			continue
		var speaker := _speaker(id)
		if not want_speakers.is_empty() and not Array(speaker.split(", ", false)).any(func(sp: String) -> bool: return want_speakers.has(sp)):
			continue
		var text: String = l["text"]
		if needle != "" and not (str(id) == needle or text.to_lower().contains(needle) or speaker.to_lower().contains(needle)):
			continue
		var it := list.create_item(root)
		it.set_text(0, str(id))
		it.set_text_alignment(0, HORIZONTAL_ALIGNMENT_RIGHT)
		if spoken:
			it.set_icon(0, SOUND_ICON)
			it.set_icon_max_width(0, 14)
			it.set_tooltip_text(0, "Line %d, with a voice line" % id)
		it.set_text(1, speaker)
		var one_line := text.replace("\n", "  ")
		it.set_text(2, one_line)
		it.set_tooltip_text(2, text)
		var places := ", ".join(Array(l["archives"]).map(_place))
		it.set_text(3, places)
		it.set_tooltip_text(3, places)
		it.set_custom_color(3, DIM_COLOR)
		it.set_text(4, "Changed" if l["changed"] else "")
		if l["changed"]:
			Global.mark_changed(it)
		it.set_metadata(0, id)
		if id == selected:
			sel_item = it
		n += 1
	if sel_item:
		list.set_block_signals(true)
		sel_item.select(0)
		list.set_block_signals(false)
		list.scroll_to_item(sel_item)
	count_label.text = "%d of %d lines shown, %d changed by you. Lines with the sound icon have a recorded voice." % [n, lines.size(), changed]


# ---- the script lines that show each line --------------------------------------------------------

## Reads the project's scripts in the background for the Say calls (PlayerSay, Say, LocationSay,
## SayCutsceneCharacter, D_StopSay, ...) and the number arguments of them that are text ids.
func _read_uses() -> void:
	if _uses_state != "" or not Global.is_extracted():
		return
	var dock = get_tree().get_first_node_in_group("filesystem_dock")
	if dock == null or dock.scripts.is_empty():
		return
	_uses_state = "reading"
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = Thread.new()
	var ids := {}
	for id in _by_id:
		ids[id] = true
	_thread.start(_uses_worker.bind((dock.scripts as PackedStringArray).duplicate(), Global.work_dir(), ids))


static func _uses_worker(files: PackedStringArray, work: String, ids: Dictionary) -> Dictionary:
	var rx := RegEx.create_from_string("(\\w*Say\\w*)\\s*\\(([^()]*)\\)")
	var found := {}
	for rel in files:
		var text := FileAccess.get_file_as_bytes(work.path_join(rel)).get_string_from_ascii()
		if not text.contains("Say"):
			continue
		var n := 0
		for l in text.split("\n"):
			n += 1
			if not l.contains("Say"):
				continue
			for m in rx.search_all(l):
				for a in m.get_string(2).split(","):
					a = a.strip_edges()
					if a.is_valid_int() and ids.has(int(a)):
						if not found.has(int(a)):
							found[int(a)] = []
						found[int(a)].append([rel, n, m.get_string(1)])
	return found


func _process(_delta: float) -> void:
	if _uses_state == "reading" and _thread and not _thread.is_alive():
		uses = _thread.wait_to_finish()
		_uses_state = "done"
		if selected >= 0:
			_inspect()


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


# ---- the selected line -----------------------------------------------------------------------------

## Shows a line (its id) in the list and the editor. For the Sounds screen's Edit Subtitle and --text.
## Shows the lines that have these words (the Lore screen's "In the Game's Text" links here).
func search(words: String) -> void:
	for o: OptionButton in [kind_option, level_option, speaker_option]:
		if o.item_count > 0:   # (the level list is filled when the text is read)
			o.select(0)
	changed_only.set_pressed_no_signal(false)
	filter_edit.text = words
	_filter_timer.start()


func select_line(id: int) -> void:
	if not _loaded or lines.is_empty():
		_pending_select = id
		if is_visible_in_tree():
			_load()
		return
	if not _by_id.has(id):
		Global.log_error("No text line %d in the game's text." % id)
		return
	selected = id
	filter_edit.text = ""
	for o: OptionButton in [kind_option, level_option, speaker_option]:
		if o.item_count > 0:
			o.select(0)
	changed_only.set_pressed_no_signal(false)
	_fill()
	_show_selected()


func _on_selected() -> void:
	var it := list.get_selected()
	if it:
		selected = int(it.get_metadata(0))
		_show_selected()


func _show_selected() -> void:
	var l: Dictionary = _by_id.get(selected, {})
	edit.editable = not l.is_empty() and not Global.explore   # Explore mode: read only
	edit.text = String(l.get("text", ""))
	edit.clear_undo_history()
	_update_editor()
	_inspect()


func _update_editor() -> void:
	save_button.visible = not Global.explore
	revert_button.visible = not Global.explore
	changed_only.visible = not Global.explore
	var l: Dictionary = _by_id.get(selected, {})
	if l.is_empty():
		for b in [save_button, revert_button, play_button]:
			b.disabled = true
		return
	var id: int = l["id"]
	var speaker := _speaker(id)
	var kind := ("a subtitle, said by %s" % speaker if speaker != "" else "a subtitle") if _voice.has(id) else "shown on screen"
	head_label.text = "Line %d: %s%s" % [id, kind, "   (changed by you)" if l["changed"] else ""]
	original_label.visible = bool(l["changed"])
	original_label.text = "The game's text: " + String(l["original"])
	var busy := Global.is_busy()
	save_button.disabled = busy or edit.text.strip_edges() == String(l["text"]).strip_edges()
	revert_button.disabled = busy or not l["changed"]
	var rel: String = _voice.get(id, "")
	play_button.disabled = rel == ""
	var playing := rel != "" and Global.playing_rel == rel
	play_button.text = "Stop" if playing else "Play Voice Line"
	play_button.icon = STOP_ICON if playing else PLAY_ICON


func _save() -> void:
	if selected < 0 or save_button.disabled or Global.explore:
		return
	if edit.text.strip_edges() == "":
		Global.log_error("A line can't be empty; use the game's text instead to undo a change.")
		return
	Workflow.set_text(selected, edit.text)


func _revert() -> void:
	var l: Dictionary = _by_id.get(selected, {})
	if not l.is_empty():
		Workflow.reset_text(selected, String(l["original"]))


func _play() -> void:
	var rel: String = _voice.get(selected, "")
	if rel == "":
		return
	if Global.playing_rel == rel:
		Global.stop_sound()
	else:
		Global.play_sound(rel)


## Reads the game's text if it isn't yet, for other screens (the script editor shows a line's words).
func ensure_loaded() -> void:
	if not _loaded:
		_load()


## A line's words (yours if you changed it), or "" while the text is not read yet.
func words(id: int) -> String:
	return String(_by_id.get(id, {}).get("text", ""))


func _on_text_saved(id: int, text: String, changed: bool) -> void:
	var l: Dictionary = _by_id.get(id, {})
	if l.is_empty():
		return
	l["text"] = text
	l["changed"] = changed
	get_tree().call_group("script_context", "queue_refresh")
	_fill()
	if id == selected:
		_show_selected()


## The Inspector: where the line is, its voice line and speaker, and the script lines that show it.
func _inspect() -> void:
	var l: Dictionary = _by_id.get(selected, {})
	if l.is_empty():
		return
	var id: int = l["id"]
	var sections := []
	var places := ", ".join(Array(l["archives"]).map(_place))
	sections.append({"name": "Text Line", "rows": [
		["Id", str(id), "The line's number in the game's text tables. Scripts show it by this number"],
		["Status", "Changed by you" if l["changed"] else "The game's text", ""],
		["In", places, "The archives whose text table has it: Shared is common.xbd, read in every level"]]})
	var rel: String = _voice.get(id, "")
	if rel != "":
		var info: Dictionary = Global.sound_info.get(rel, {})
		var rows := [["Sound", rel.get_file(), "Pc Sound/" + rel]]
		var buttons := [
			["Show in Sounds", func() -> void:
				Global.main_screen_requested.emit("Sounds")
				get_tree().call_group("sounds_screen", "select_sound", rel), "The Sounds screen, on this voice line: replace or record it there"]]
		var who: String = info.get("speaker", "")
		if who != "":
			rows.append(["Speaker", who, "Worked out from the script's folder or the cutscene, so less certain" if info.get("speakerInferred", false) else "From the scripts that play this line"])
			buttons.append(["%s's Model" % who, func() -> void:
				Global.main_screen_requested.emit("Models")
				get_tree().call_group("models_screen", "filter_character", who), "The Models screen, filtered to this character"])
		sections.append({"name": "Voice Line", "rows": rows, "buttons": buttons})
	var u: Array = uses.get(id, [])
	var sec := {"name": "In the Scripts"}
	if not Global.is_extracted():
		sec["text"] = "Shown once the game's scripts are copied into the project."
	elif _uses_state != "done":
		sec["text"] = "Reading the scripts..."
	elif u.is_empty():
		sec["text"] = "No script shows it by its number: the game shows it itself (an item description, a hint or a menu) or picks it at random (an enemy's bark)."
	else:
		sec["text"] = "%d script line%s:" % [u.size(), "" if u.size() == 1 else "s"]
		var buttons := []
		for x: Array in u.slice(0, MAX_USES):
			buttons.append(["%s, line %d  %s" % [String(x[0]).get_file(), x[1], x[2]], Global.open_script.bind(String(x[0]), int(x[1])), "%s, line %d" % [x[0], x[1]]])
		if u.size() > MAX_USES:
			buttons.append(["%d more: list them all in Search Results" % (u.size() - MAX_USES), func() -> void:
				Global.search_results_ready.emit("Scripts that show text line %d" % id, u.map(func(x: Array) -> Array: return [x[0], x[1], x[2]])), ""])
		sec["buttons"] = buttons
	sections.append(sec)
	Global.inspect_info({"title": "Text Line %d" % id, "icon": TEXT_ICON, "sections": sections}, self)
