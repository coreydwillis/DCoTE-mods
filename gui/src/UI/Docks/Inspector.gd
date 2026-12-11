## The Inspector dock: properties and actions of the selected script or sound, laid out like Godot's
## (a category header, then name / value rows).
extends VBoxContainer

const SCRIPT_ICON := preload("res://assets/graphics/icons/godot/Script.svg")
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const PLAY_ICON := preload("res://assets/graphics/icons/godot/Play.svg")
const STOP_ICON := preload("res://assets/graphics/icons/godot/Stop.svg")
const LOAD_ICON := preload("res://assets/graphics/icons/godot/Load.svg")
const RELOAD_ICON := preload("res://assets/graphics/icons/godot/Reload.svg")
const SEARCH_ICON := preload("res://assets/graphics/icons/godot/Search.svg")
const FOLDER_ICON := preload("res://assets/graphics/icons/godot/FolderBrowse.svg")
const EDIT_ICON := preload("res://assets/graphics/icons/godot/Edit.svg")
const Links := preload("res://src/Classes/Links.gd")
const Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const Ctx := preload("res://src/UI/MainScreens/ScriptEditor/ScriptContext.gd")
const LoreDb := preload("res://src/Classes/LoreDb.gd")

var kind := ""
var rel := ""
var _play_button: Button

@onready var content: VBoxContainer = %Content
@onready var title: Label = %Title
@onready var icon: TextureRect = %Icon


func _ready() -> void:
	add_to_group("inspector")
	# The dock keeps the width you give it: what it shows is clipped or wrapped to fit, never widening it, and a long
	# list scrolls. (A ScrollContainer that does not scroll sideways takes its content's width as its own minimum.)
	var scroll := content.get_parent() as ScrollContainer
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	content.custom_minimum_size.x = 0
	Global.selection_changed.connect(inspect)
	Global.script_status_changed.connect(_refresh_if.bind("script"))
	Global.sounds_changed.connect(_refresh_if.bind("sound"))
	Global.sound_info_changed.connect(_on_sound_info_changed)
	Global.playback_changed.connect(_on_playback)
	Global.busy_changed.connect(func(_b: bool) -> void: _refresh())
	Global.explore_changed.connect(func(_on: bool) -> void: _refresh())
	_refresh()


func inspect(new_kind: String, new_rel: String) -> void:
	kind = new_kind
	rel = new_rel
	_refresh()


func _refresh_if(which: String) -> void:
	if kind == which:
		_refresh()


func _refresh() -> void:
	for c in content.get_children():
		c.queue_free()
	_play_button = null
	match kind:
		"script":
			_show_script()
		"sound":
			_show_sound()
		"info":
			_show_info()
		_:
			title.text = "Inspector"
			icon.texture = null
			var l := Label.new()
			l.text = "Select something on this screen to see its properties here."
			l.theme_type_variation = &"DimLabel"
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(l)


# ---- building blocks ----------------------------------------------------------------------------

func _category(text: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = &"InspectorCategory"
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	content.add_child(p)


## A name / value row. With on_set, the value can be typed in: Enter or leaving the box calls on_set(text).
func _property(label: String, value: String, tooltip := "", on_set := Callable()) -> void:
	if Global.explore:
		on_set = Callable()   # Explore mode: shown, not typed in
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 0.8
	l.clip_text = true
	l.tooltip_text = tooltip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.theme_type_variation = &"DimLabel"
	row.add_child(l)
	var v := LineEdit.new()
	v.text = value
	v.editable = on_set.is_valid()
	v.tooltip_text = (tooltip + "\n" if on_set.is_valid() and tooltip != "" else "") + ("Type a value and press Enter" if on_set.is_valid() else value)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size.x = 40
	if on_set.is_valid():
		v.select_all_on_focus = true
		var last := [value]
		var commit := func(t: String) -> void:
			if t != last[0]:
				last[0] = t
				on_set.call(t)
		v.text_submitted.connect(func(t: String) -> void:
			commit.call(t)
			v.release_focus())
		v.focus_exited.connect(func() -> void: commit.call(v.text))
	row.add_child(v)
	content.add_child(row)


## A name and a dropdown: picking another choice calls on_pick with its index.
func _choice(label: String, choices: Array, selected: int, tooltip: String, on_pick: Callable) -> void:
	if Global.explore:
		_property(label, str(choices[clampi(selected, 0, choices.size() - 1)]) if not choices.is_empty() else "", tooltip)
		return
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 0.8
	l.clip_text = true
	l.tooltip_text = tooltip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.theme_type_variation = &"DimLabel"
	row.add_child(l)
	var o := OptionButton.new()
	for c in choices:
		o.add_item(str(c))
	o.select(clampi(selected, 0, choices.size() - 1))
	o.tooltip_text = tooltip
	o.clip_text = true
	o.fit_to_longest_item = false
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size.x = 40
	o.item_selected.connect(func(i: int) -> void:
		if i != selected:
			on_pick.call(i))
	row.add_child(o)
	content.add_child(row)


## A checkbox: ticking or clearing it calls on_toggle with its state.
func _check(label: String, on: bool, tooltip: String, on_toggle: Callable) -> void:
	if Global.explore:
		_property(label, "Yes" if on else "No", tooltip)
		return
	var c := CheckBox.new()
	c.text = label
	c.button_pressed = on
	c.tooltip_text = tooltip
	c.toggled.connect(func(v: bool) -> void:
		if v != on:
			on_toggle.call(v))
	content.add_child(c)


func _button(text: String, tex: Texture2D, tooltip: String, action: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = tex
	b.tooltip_text = tooltip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.x = 0
	if tooltip == "":
		b.tooltip_text = text
	b.disabled = disabled
	b.pressed.connect(action)
	b.visible = not (Global.explore and Global.is_edit_action(text))   # Explore mode: only what looks and plays
	content.add_child(b)
	return b


# ---- anything a screen selected (Global.inspect_info) ---------------------------------------------

func _show_info() -> void:
	var info := Global.inspected
	title.text = str(info.get("title", "Inspector"))
	icon.texture = info.get("icon", null)
	if info.get("preview", null) is Texture2D:
		# a picture (a texture): fitted, double-click runs preview_action (view it large)
		var pic := TextureRect.new()
		pic.texture = info["preview"]
		pic.custom_minimum_size = Vector2(0, 220)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var act: Variant = info.get("preview_action", null)
		if act is Callable:
			pic.tooltip_text = "Double-click to view it large"
			pic.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
					(act as Callable).call())
		content.add_child(pic)
	for sec: Dictionary in info.get("sections", []):
		if Global.explore and Global.is_edit_section(str(sec.get("name", ""))):
			continue
		if str(sec.get("name", "")) != "":
			_category(str(sec["name"]))
		if str(sec.get("text", "")) != "":
			_wrapped("", str(sec["text"]), true)
		for r: Array in sec.get("rows", []):
			if r.size() > 5 and r[3] is Callable and r[4] is Array:   # [name, value, tip, on_pick(index), choices, selected]
				_choice(str(r[0]), r[4], int(r[5]), str(r[2]), r[3])
			elif r.size() == 4 and r[1] is bool and r[3] is Callable:   # [name, on, tip, on_toggle(on)]
				_check(str(r[0]), r[1], str(r[2]), r[3])
			else:
				_property(str(r[0]), str(r[1]), str(r[2]) if r.size() > 2 else "", r[3] if r.size() > 3 and r[3] is Callable else Callable())
		for b: Array in sec.get("buttons", []):
			_button(str(b[0]), null, str(b[2]) if b.size() > 2 else "", b[1])


# ---- scripts ------------------------------------------------------------------------------------

func _show_script() -> void:
	title.text = rel.get_file()
	icon.texture = SCRIPT_ICON
	var path := Global.work_dir().path_join(rel)
	var bytes := FileAccess.get_file_as_bytes(path)
	var status: String = Global.modified.get(rel, "")
	_category("Script")
	_property("Path", rel)
	var parts := rel.split("/")
	if parts.size() > 3 and parts[1] == "scripts":
		_property("Level", parts[2].to_upper())
	_property("Status", "New script" if status == "new" else ("Changed since extracting" if status == "modified" else "Unchanged"))
	_property("Size", "%.1f KB" % (bytes.size() / 1024.0))
	var text := bytes.get_string_from_ascii()
	_property("Lines", str(text.count("\n") + 1))
	_property("Encoding", "Windows-1252")
	_property("Line Endings", "CRLF (Windows)" if text.contains("\r\n") else "LF")
	_category("Actions")
	_button("Open in Script Editor", EDIT_ICON, "Double-clicking it in the FileSystem dock does the same", Global.open_script.bind(rel))
	_button("Show in File Manager", FOLDER_ICON, path, Global.show_in_file_manager.bind(path))
	_script_links(rel, text)


## What a script links to: what runs it, the points it uses (each opens its level), its sounds, characters,
## scripts and text lines.
func _script_links(script_rel: String, text: String) -> void:
	var folder := Markers.level_folder_of(script_rel)
	if folder != "":
		var runs: Array = Markers.triggers_cached(Global.work_dir(), folder).get(Markers.script_key(script_rel), [])
		_category("What Runs It")
		if runs.is_empty():
			_wrapped("", "Nothing in %s's scripts starts it: it may run when the level loads, or be started by the game itself." % folder, true)
		for e: Dictionary in runs.slice(0, 12):
			_button(Markers.trigger_text(e), null, "Open %s at line %d" % [e["from"], e["line"]], Global.open_script.bind(e["from"], e["line"]))
	var links := Ctx.links_of(text)
	var pts := Markers.points_of(text.split("\n"), script_rel)
	if not pts.is_empty():
		_category("Points (%d)" % pts.size())
		_wrapped("", "Each opens %s in Levels with its marker picked, where it can be dragged." % (folder if folder != "" else "the level"), true)
		for p: Dictionary in pts.slice(0, 40):
			var label := "Line %d: %s%s" % [p["line"], p["tag"], (": " + p["who"]) if p["who"] != "" and p["who"] != "Player" else ""]
			_button(label, null, "%s, %s, %s cm" % [p["pos"].x, p["pos"].y, p["pos"].z], Links.open_point.bind(script_rel, p["pos"]))
	if not links["sounds"].is_empty():
		_category("Sounds (%d)" % links["sounds"].size())
		var seen := {}
		for s: Array in links["sounds"]:
			if seen.has(s[0]):
				continue
			seen[s[0]] = true
			var desc := Global.sound_description(s[0])
			_button("%s%s" % [String(s[0]).get_file(), ("  " + desc) if desc != "" else ""], SOUND_ICON, "Line %d. Click to show it in Sounds" % s[1], Links.open_sound.bind(s[0]))
	if not links["characters"].is_empty():
		_category("Characters")
		for c: String in links["characters"]:
			_button(c, null, "The Characters screen", Links.open_character.bind(c))
	if not links["scripts"].is_empty():
		_category("Scripts It Starts or Answers With")
		for s: String in links["scripts"]:
			_button(s.get_file(), SCRIPT_ICON, s, func() -> void: Links.open_script_ref(s))
	if not links["texts"].is_empty():
		_category("Text Lines")
		for id: int in links["texts"]:
			_button("Text %d" % id, null, "Line %d of the script. Opens it in Text" % links["texts"][id], Links.open_text.bind(id))
	# what the script is about, from Lore: its level, its characters and names in its strings
	var lore := LoreDb.for_script(folder, links["characters"].keys(), text)
	if not lore.is_empty():
		_category("Lore")
		var first := LoreDb.get_entry(lore[0][0])
		_wrapped("", String(first.get("summary", "")), true)
		for x: Array in lore.slice(0, 10):
			var e := LoreDb.get_entry(x[0])
			var id: String = x[0]
			_button(String(e["title"]), null, "%s. Opens it in Lore > Wiki" % x[1], func() -> void:
				Global.main_screen_requested.emit("Wiki")
				get_tree().call_group("lore_screen", "open", id))


# ---- sounds -------------------------------------------------------------------------------------

func _show_sound() -> void:
	title.text = rel.get_file()
	icon.texture = SOUND_ICON
	var path := Global.sound_dir().path_join(rel)
	var replaced := Global.is_sound_replaced(rel)
	var busy := Global.is_busy()
	var found := FileAccess.file_exists(path)
	var stream: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path) if found else null
	_category("AudioStreamOggVorbis")
	_property("Game File", "Pc Sound/" + rel)
	if rel.begins_with("SFX/"):
		_property("Name in Scripts", "Sound/SFX/%s.wav" % rel.get_file().get_basename(), "Scripts play it by this name")
	if stream:
		_property("Length", "%.2f s" % stream.get_length())
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		_property("Size", "%.1f KB" % (f.get_length() / 1024.0))
		var fmt := _ogg_format(f.get_buffer(64))
		if fmt != "":
			_property("Format", fmt, "A replacement is converted to this")
		f.close()
	_property("Status", "Missing from the game folder" if not found else "Replaced (original backed up)" if replaced else "Original")
	stream = null
	_show_sound_description()
	_category("Preview")
	var playing := Global.playing_rel == rel
	_play_button = _button("Stop" if playing else "Play", STOP_ICON if playing else PLAY_ICON, "Double-clicking it in the FileSystem dock also plays it", _toggle_play)
	if replaced:
		_button("Play Original", PLAY_ICON, "Play the game's own version", Global.play_sound.bind(rel, true))
	_category("Actions")
	_button("Replace...", LOAD_ICON, "Use your own audio file instead (.ogg, .wav, .mp3, .flac, .m4a, .wma, .aiff). It is converted to this sound's format, and the original is backed up. Close the game first", pick_replacement.bind(rel), busy)
	_button("Record...", PLAY_ICON, "Record a new take with your microphone, with the words shown large, then trim it and use it", _open_recorder.bind(rel), busy)
	var match_box := CheckBox.new()
	match_box.text = "Match the original's volume"
	match_box.tooltip_text = "Scale your sound to the loudness of the game's own one when replacing"
	match_box.button_pressed = Global.get_setting("sound_match_volume", "1") == "1"
	match_box.toggled.connect(func(on: bool) -> void: Global.set_setting("sound_match_volume", "1" if on else "0"))
	match_box.visible = not Global.explore
	content.add_child(match_box)
	if replaced:
		_button("Restore Original", RELOAD_ICON, "Put the game's own sound back", Workflow.restore_sound.bind(rel), busy)
	_button("Find Scripts That Play It", SEARCH_ICON, "Results appear in the Search Results panel", Workflow.find_sound_uses.bind(rel), busy)
	if Global.current_screen != "Sounds":
		_button("Open in Sounds", SOUND_ICON, "The Sounds screen with this sound picked: its text, speaker and the scripts that play it", Links.open_sound.bind(rel))
	_button("Show in File Manager", FOLDER_ICON, path, Global.show_in_file_manager.bind(path))


func _toggle_play() -> void:
	if Global.playing_rel == rel:
		Global.stop_sound()
	else:
		Global.play_sound(rel)


func _on_playback(which: String, playing: bool) -> void:
	if kind == "sound" and which == rel and _play_button:
		_play_button.text = "Stop" if playing else "Play"
		_play_button.icon = STOP_ICON if playing else PLAY_ICON


## The channels and sample rate in an Ogg Vorbis file's first header, e.g. "Mono, 44100 Hz".
static func _ogg_format(head: PackedByteArray) -> String:
	for i in range(0, head.size() - 16):
		if head[i] == 1 and head.slice(i + 1, i + 7).get_string_from_ascii() == "vorbis":
			var ch := head[i + 11]
			var rate := head.decode_u32(i + 12)
			return "%s, %d Hz" % [["Mono", "Stereo"][ch - 1] if ch <= 2 else "%d channels" % ch, rate]
	return ""


var _recorder: Window


func open_recorder(sound_rel: String, prompt_for_subtitle := true) -> void:
	_open_recorder(sound_rel, prompt_for_subtitle)


func _open_recorder(sound_rel: String, prompt_for_subtitle := true) -> void:
	if _recorder == null:
		_recorder = preload("res://src/UI/Dialogs/Recorder.gd").new()
		_recorder.visible = false
		add_child(_recorder)
	_recorder.open(sound_rel, String(Global.sound_info.get(sound_rel, {}).get("text", "")), prompt_for_subtitle)


## Asks for an audio file and replaces the sound with it, converted to the sound's format.
func pick_replacement(sound_rel: String, prompt_for_subtitle := true) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = "Replace %s with" % sound_rel.get_file()
	fd.filters = PackedStringArray([
		"*.ogg, *.wav, *.mp3, *.flac, *.m4a, *.aac, *.wma, *.aif, *.aiff ; Audio files",
		"*.ogg ; Ogg Vorbis", "*.wav ; WAV", "*.mp3 ; MP3", "*.flac ; FLAC", "*.m4a, *.aac ; AAC",
		"*.wma ; Windows Media Audio", "*.aif, *.aiff ; AIFF"])
	fd.file_selected.connect(func(file: String) -> void: Workflow.replace_sound(sound_rel, file, prompt_for_subtitle))
	fd.canceled.connect(fd.queue_free)
	fd.file_selected.connect(func(_f: String) -> void: fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.6)


# ---- sound descriptions -------------------------------------------------------------------------

var _note_edit: TextEdit


## Refreshes the sound's description when the index arrives, but not while its note is being typed.
func _on_sound_info_changed() -> void:
	if kind == "sound" and not (_note_edit and is_instance_valid(_note_edit) and _note_edit.has_focus()):
		_refresh()


func _show_sound_description() -> void:
	var info: Dictionary = Global.sound_info.get(rel, {})
	_category("Description")
	if info.has("description"):
		_wrapped("Description", info["description"])
	if info.has("text"):
		_wrapped("Subtitle", String(info["text"]))
		var line_id := int(rel.get_file().get_basename())
		_button("Edit Subtitle", EDIT_ICON, "Edit this line's subtitle on the Text screen (Assets > Text)",
			func() -> void:
				Global.main_screen_requested.emit("Text")
				get_tree().call_group("text_screen", "select_line", line_id))
	elif rel.begins_with("Voice/"):
		_wrapped("Subtitle", "No subtitle in the game's text tables.", true)
	if info.has("speaker"):
		if info.get("speakerInferred", false):
			_property("Speaker", info["speaker"], "Worked out from the script's folder or the cutscene, so less certain")
		else:
			_property("Speaker", info["speaker"], "From the scripts that play this line")
		var who: String = info["speaker"]
		_button("Show %s's Model" % who, SEARCH_ICON, "The Models screen, filtered to this character in every level",
			func() -> void:
				Global.main_screen_requested.emit("Models")
				get_tree().call_group("models_screen", "filter_character", who))
	elif rel.begins_with("Voice/"):
		_property("Speaker", "Unknown", "No script plays this line by its number; the engine may pick it (enemy barks, for example)")
	if info.has("banks"):
		_property("Sound Bank", ", ".join(info["banks"]), "Levels whose XACT sound project (Pc Sound/XACT) includes it")
	var uses: Array = info.get("uses", [])
	if not uses.is_empty():
		var n: int = info.get("useCount", uses.size())
		_wrapped("Played By", "%d script line%s:" % [n, "" if n == 1 else "s"], true)
		for u in uses:
			var b := _button("%s:%d  %s" % [String(u[0]).get_file(), int(u[1]), u[2]], SCRIPT_ICON,
				"%s, line %d" % [u[0], int(u[1])], Global.open_script.bind(String(u[0]), int(u[1])))
			b.flat = true
			b.clip_text = true
		if n > uses.size():
			_wrapped("", "and %d more: use Find Scripts That Play It." % (n - uses.size()), true)
	elif not Global.is_extracted():
		_wrapped("Played By", "Shown once the game's scripts are copied into the project.", true)
	elif info.has("speaker"):
		_wrapped("Played By", "Scripts play it by its text id, %d, rather than by file name." % int(rel.get_file().get_basename()), true)
	elif not Global.sound_info.is_empty():
		_wrapped("Played By", "No script names it; the game engine plays it itself.", true)
	var l := Label.new()
	l.text = "Your Note"
	l.theme_type_variation = &"DimLabel"
	content.add_child(l)
	_note_edit = TextEdit.new()
	_note_edit.text = Global.sound_notes.get(rel, "")
	_note_edit.placeholder_text = "What it is, e.g. a hybrid's taunt. Saved in the work folder; the list and its filter use it."
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note_edit.scroll_fit_content_height = true
	_note_edit.custom_minimum_size.y = 64
	var sound := rel
	_note_edit.focus_exited.connect(func() -> void: Global.set_sound_note(sound, _note_edit.text))
	_note_edit.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ENTER and not e.shift_pressed:
			_note_edit.accept_event()
			Global.set_sound_note(sound, _note_edit.text)
			_note_edit.release_focus())
	content.add_child(_note_edit)


## A label and a wrapped value under it, for text too long for a property row.
func _wrapped(label: String, value: String, dim := false) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	if label != "":
		var l := Label.new()
		l.text = label
		l.theme_type_variation = &"DimLabel"
		box.add_child(l)
	var v := Label.new()
	v.text = value
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	if dim:
		v.theme_type_variation = &"DimLabel"
	box.add_child(v)
	content.add_child(box)
