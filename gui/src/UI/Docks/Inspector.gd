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

var kind := ""
var rel := ""
var _play_button: Button

@onready var content: VBoxContainer = %Content
@onready var title: Label = %Title
@onready var icon: TextureRect = %Icon


func _ready() -> void:
	add_to_group("inspector")
	Global.selection_changed.connect(inspect)
	Global.script_status_changed.connect(_refresh_if.bind("script"))
	Global.sounds_changed.connect(_refresh_if.bind("sound"))
	Global.sound_info_changed.connect(_on_sound_info_changed)
	Global.playback_changed.connect(_on_playback)
	Global.busy_changed.connect(func(_b: bool) -> void: _refresh())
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
			l.text = "Select a script or a sound in the FileSystem dock to see its properties here."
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


func _property(label: String, value: String, tooltip := "") -> void:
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
	v.editable = false
	v.tooltip_text = value
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	content.add_child(row)


func _button(text: String, tex: Texture2D, tooltip: String, action: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = tex
	b.tooltip_text = tooltip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = disabled
	b.pressed.connect(action)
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
		pic.custom_minimum_size = Vector2(0, 220 * Global.ui_scale())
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
		if str(sec.get("name", "")) != "":
			_category(str(sec["name"]))
		if str(sec.get("text", "")) != "":
			_wrapped("", str(sec["text"]), true)
		for r: Array in sec.get("rows", []):
			_property(str(r[0]), str(r[1]), str(r[2]) if r.size() > 2 else "")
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


# ---- sounds -------------------------------------------------------------------------------------

func _show_sound() -> void:
	title.text = rel.get_file()
	icon.texture = SOUND_ICON
	var path := Global.sound_dir().path_join(rel)
	var replaced := Global.is_sound_replaced(rel)
	var busy := Global.is_busy()
	var stream := AudioStreamOggVorbis.load_from_file(path)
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
	_property("Status", "Replaced (original backed up)" if replaced else "Original")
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
	content.add_child(match_box)
	if replaced:
		_button("Restore Original", RELOAD_ICON, "Put the game's own sound back", Workflow.restore_sound.bind(rel), busy)
	_button("Find Scripts That Play It", SEARCH_ICON, "Results appear in the Search Results panel", Workflow.find_sound_uses.bind(rel), busy)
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


func open_recorder(sound_rel: String) -> void:
	_open_recorder(sound_rel)


func _open_recorder(sound_rel: String) -> void:
	if _recorder == null:
		_recorder = preload("res://src/UI/Dialogs/Recorder.gd").new()
		_recorder.visible = false
		add_child(_recorder)
	_recorder.open(sound_rel, String(Global.sound_info.get(sound_rel, {}).get("text", "")))


## Asks for an audio file and replaces the sound with it, converted to the sound's format.
func pick_replacement(sound_rel: String) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = "Replace %s with" % sound_rel.get_file()
	fd.filters = PackedStringArray([
		"*.ogg, *.wav, *.mp3, *.flac, *.m4a, *.aac, *.wma, *.aif, *.aiff ; Audio files",
		"*.ogg ; Ogg Vorbis", "*.wav ; WAV", "*.mp3 ; MP3", "*.flac ; FLAC", "*.m4a, *.aac ; AAC",
		"*.wma ; Windows Media Audio", "*.aif, *.aiff ; AIFF"])
	fd.file_selected.connect(func(file: String) -> void: Workflow.replace_sound(sound_rel, file))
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
		var sl := Label.new()
		sl.text = "Subtitle (editable)"
		sl.theme_type_variation = &"DimLabel"
		content.add_child(sl)
		var sub := TextEdit.new()
		sub.text = String(info["text"])
		sub.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		sub.scroll_fit_content_height = true
		sub.custom_minimum_size.y = 48
		sub.tooltip_text = "The words the game shows. Changing them writes an edited copy of the text archives to the mods folder"
		content.add_child(sub)
		var sound_rel := rel
		_button("Save Subtitle", EDIT_ICON, "Change this line's subtitle (dcotemod text set)",
			func() -> void: Workflow.set_subtitle(sound_rel, sub.text), Global.is_busy())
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
		_wrapped("Played By", "Extract the scripts to see which play it.", true)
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
