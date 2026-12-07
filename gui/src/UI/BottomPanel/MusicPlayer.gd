## A small music player in the status bar: the game's own music (Pc Sound\Music in the game folder), in a random
## order. Off in Editor Settings > General > Music Player. It pauses while the game runs and while a sound plays,
## and plays from the game folder only: no music is copied anywhere.
extends HBoxContainer

const PLAY_ICON := preload("res://assets/graphics/icons/godot/Play.svg")
const PAUSE_ICON := preload("res://assets/graphics/icons/godot/Pause.svg")
const NEXT_ICON := preload("res://assets/graphics/icons/godot/Forward.svg")

var _player: AudioStreamPlayer
var _play: Button
var _next: Button
var _title: Label
var _volume: HSlider
var _tracks: PackedStringArray = []
var _order: Array[int] = []
var _held := false   # paused for the game or a sound, to go on after
var _save_pending := false


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	_player = AudioStreamPlayer.new()
	_player.finished.connect(next_track)
	add_child(_player)
	_play = _icon_button(PLAY_ICON, "Play the game's music, in a random order", toggle)
	_next = _icon_button(NEXT_ICON, "Next track", next_track)
	_title = Label.new()
	_title.theme_type_variation = &"DimLabel"
	_title.custom_minimum_size.x = 170
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.text = "Game Music"
	_title.tooltip_text = "The game's own music from its Pc Sound\\Music folder. Editor Settings > General turns this player off"
	_title.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_title)
	_volume = HSlider.new()
	_volume.custom_minimum_size.x = 70
	_volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.01
	_volume.focus_mode = Control.FOCUS_NONE
	_volume.tooltip_text = "Music volume"
	_volume.value = Global.get_number("music_volume", 0.5)
	_volume.value_changed.connect(func(v: float) -> void:
		_player.volume_db = linear_to_db(maxf(v, 0.001))
		# saved once the slider rests, not on every step of a drag (each save writes the settings file)
		if not _save_pending:
			_save_pending = true
			get_tree().create_timer(0.6).timeout.connect(func() -> void:
				_save_pending = false
				Global.set_setting("music_volume", str(snappedf(_volume.value, 0.01)))))
	_player.volume_db = linear_to_db(maxf(_volume.value, 0.001))
	add_child(_volume)
	Global.settings_changed.connect(func(k: String) -> void:
		if k == "music_player" or k == "game":
			_tracks.clear()
			_refresh())
	Global.playback_changed.connect(func(_rel: String, playing: bool) -> void: _hold(playing))
	Workflow.game_running_changed.connect(_hold)
	_refresh()
	if visible and Global.get_flag("music_autoplay", false) and Global.cmd_arg("screenshot") == "":
		next_track.call_deferred()


func _icon_button(icon: Texture2D, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.icon = icon
	b.flat = true
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	add_child(b)
	return b


func _refresh() -> void:
	visible = Global.get_flag("music_player", true) and Global.is_game_valid()
	if not visible and _player.playing:
		_player.stop()
		_set_playing(false)


## The game's music files, read once (Pc Sound\Music\<piece>\<part>.ogg).
func _find_tracks() -> void:
	_tracks.clear()
	var root := Global.game_dir().path_join("Pc Sound/Music")
	var dirs := [root]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			if not sub.begins_with("_"):   # dcotemod's backups of replaced sounds
				dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.get_extension().to_lower() == "ogg":
				_tracks.append(d.path_join(f))
	_order.clear()


func toggle() -> void:
	_held = false
	if _player.playing and not _player.stream_paused:
		_player.stream_paused = true
		_set_playing(false)
	elif _player.playing and _player.stream_paused:
		_player.stream_paused = false
		_set_playing(true)
	else:
		next_track()


func next_track() -> void:
	if _tracks.is_empty():
		_find_tracks()
	if _tracks.is_empty():
		_title.text = "No music found"
		return
	if _order.is_empty():
		for i in _tracks.size():
			_order.append(i)
		_order.shuffle()
	var path := _tracks[_order.pop_back()]
	var stream := AudioStreamOggVorbis.load_from_file(path)
	if stream == null:
		_title.text = "Could not play " + path.get_file()
		return
	stream.loop = false
	_player.stream = stream
	_player.play()
	_set_playing(true)
	# "AIR_FILLED_TUNNELS/Heavy.ogg" -> "Air Filled Tunnels (Heavy)"
	var piece := path.get_base_dir().get_file().capitalize()
	var part := path.get_file().get_basename()
	_title.text = piece if part.is_valid_int() else "%s (%s)" % [piece, part.capitalize()]
	_title.tooltip_text = "%s\nFrom the game's Pc Sound\\Music folder. Editor Settings > General turns this player off" % path.get_file()


func _set_playing(on: bool) -> void:
	_play.icon = PAUSE_ICON if on else PLAY_ICON
	_play.tooltip_text = "Pause the music" if on else "Play the game's music, in a random order"


## The game started or a sound plays: pause, and go on when it stops.
func _hold(on: bool) -> void:
	if on and _player.playing and not _player.stream_paused:
		_held = true
		_player.stream_paused = true
	elif not on and _held:
		_held = false
		_player.stream_paused = false
