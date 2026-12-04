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
	Global.selection_changed.connect(inspect)
	Global.script_status_changed.connect(_refresh_if.bind("script"))
	Global.sounds_changed.connect(_refresh_if.bind("sound"))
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
		f.close()
	_property("Status", "Replaced (original backed up)" if replaced else "Original")
	stream = null
	_category("Preview")
	var playing := Global.playing_rel == rel
	_play_button = _button("Stop" if playing else "Play", STOP_ICON if playing else PLAY_ICON, "Double-clicking it in the FileSystem dock also plays it", _toggle_play)
	if replaced:
		_button("Play Original", PLAY_ICON, "Play the game's own version", Global.play_sound.bind(rel, true))
	_category("Actions")
	_button("Replace...", LOAD_ICON, "Use your own .ogg file instead; the original is backed up", pick_replacement.bind(rel), busy)
	if replaced:
		_button("Restore Original", RELOAD_ICON, "Put the game's own sound back", Workflow.restore_sound.bind(rel), busy)
	_button("Find Scripts That Play It", SEARCH_ICON, "Results appear in the Search Results panel", Workflow.find_sound_uses.bind(rel), busy)
	_button("Show in File Manager", FOLDER_ICON, path, Global.show_in_file_manager.bind(path))
	var hint := Label.new()
	hint.text = "Replacements must be Ogg Vorbis (.ogg). Matching the original's channels and sample rate is safest. Close the game before replacing."
	hint.theme_type_variation = &"DimLabel"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)


func _toggle_play() -> void:
	if Global.playing_rel == rel:
		Global.stop_sound()
	else:
		Global.play_sound(rel)


func _on_playback(which: String, playing: bool) -> void:
	if kind == "sound" and which == rel and _play_button:
		_play_button.text = "Stop" if playing else "Play"
		_play_button.icon = STOP_ICON if playing else PLAY_ICON


## Asks for an .ogg file and replaces the sound with it.
func pick_replacement(sound_rel: String) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.title = "Replace %s with" % sound_rel.get_file()
	fd.filters = PackedStringArray(["*.ogg ; Ogg Vorbis audio"])
	fd.file_selected.connect(func(file: String) -> void: Workflow.replace_sound(sound_rel, file))
	fd.canceled.connect(fd.queue_free)
	fd.file_selected.connect(func(_f: String) -> void: fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.6)
