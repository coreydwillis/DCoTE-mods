## Record Replacement: record a new take of a sound with a microphone, trim it, and use it as the replacement.
## Godot's own audio input does the recording (AudioStreamMicrophone and AudioEffectRecord, MIT licensed), so nothing
## else is installed. The line's words are shown large while recording. Trimming: drag the start and end, or let
## Trim Silence cut the quiet ends and shorten long pauses. The take is saved as a WAV and replaced like any file
## (converted to the sound's own format by dcotemod).
extends Window

const BUS := "DCoTE Record"
const SILENCE_DB := -42.0      # quieter than this counts as silence
const KEEP_GAP := 0.25         # pauses longer than this (seconds) are shortened to it

var sound_rel := ""
var _prompt_for_subtitle := true
var _record: AudioEffectRecord
var _mic: AudioStreamPlayer
var _take: AudioStreamWAV
var _samples := PackedFloat32Array()   # mono, -1..1, for drawing and trimming
var _rate := 44100
var _start := 0.0                      # trim, as fractions of the take
var _end := 1.0
var _player: AudioStreamPlayer

var device_menu: OptionButton
var script_label: Label
var record_button: Button
var play_button: Button
var original_button: Button
var use_button: Button
var silence_button: Button
var wave: Control
var start_slider: HSlider
var end_slider: HSlider
var status: Label
var level_bar: ProgressBar


func _ready() -> void:
	title = "Record Replacement"
	close_requested.connect(_close)
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	bg.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var dl := Label.new()
	dl.text = "Microphone"
	top.add_child(dl)
	device_menu = OptionButton.new()
	device_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	device_menu.item_selected.connect(func(i: int) -> void:
		AudioServer.input_device = device_menu.get_item_text(i)
		Global.set_setting("record_device", device_menu.get_item_text(i)))
	top.add_child(device_menu)
	level_bar = ProgressBar.new()
	level_bar.custom_minimum_size = Vector2(160, 0)
	level_bar.show_percentage = false
	level_bar.tooltip_text = "Input level"
	top.add_child(level_bar)

	var sp := PanelContainer.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	script_label = Label.new()
	script_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	script_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	script_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	script_label.add_theme_font_size_override("font_size", 34)
	sp.add_child(script_label)

	wave = Control.new()
	wave.custom_minimum_size.y = 110
	wave.draw.connect(_draw_wave)
	wave.clip_contents = true
	v.add_child(wave)
	var trim := GridContainer.new()
	trim.columns = 2
	v.add_child(trim)
	start_slider = _slider(trim, "Start", 0.0)
	end_slider = _slider(trim, "End", 1.0)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	record_button = _button(row, "Record", "Start recording (Space)", _toggle_record)
	play_button = _button(row, "Play", "Play the trimmed take", _toggle_play)
	original_button = _button(row, "Play Original", "Listen to the game's own version (the original, even if it is replaced), for reference", _toggle_original)
	silence_button = _button(row, "Trim Silence", "Cut the quiet start and end, and shorten pauses longer than %.2f s" % KEEP_GAP, _trim_silence)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	status = Label.new()
	status.theme_type_variation = &"DimLabel"
	row.add_child(status)
	use_button = _button(row, "Use as Replacement", "Replace the sound with this take (converted to its format; the original is backed up)", _use)
	_button(row, "Cancel", "", _close)

	_player = AudioStreamPlayer.new()
	_player.finished.connect(func() -> void: play_button.text = "Play")
	Global.playback_changed.connect(_on_playback)
	add_child(_player)
	_update()


func _slider(parent: Control, label: String, value: float) -> HSlider:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.001
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(_v: float) -> void:
		_start = minf(start_slider.value, end_slider.value - 0.01)
		_end = maxf(end_slider.value, _start + 0.01)
		_update())
	parent.add_child(s)
	return s


func _button(parent: Control, text: String, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Opens the recorder for a sound; words are what to read (the subtitle), if known.
func open(rel: String, words: String, prompt_for_subtitle := true) -> void:
	_prompt_for_subtitle = prompt_for_subtitle
	sound_rel = rel
	title = "Record Replacement: " + rel.get_file()
	script_label.text = words if words != "" else "(No subtitle for this sound. Record whatever it should be.)"
	_take = null
	_samples.clear()
	_start = 0.0
	_end = 1.0
	start_slider.set_value_no_signal(0.0)
	end_slider.set_value_no_signal(1.0)
	if words == "" and rel.get_file().get_basename().is_valid_int():
		_fetch_words(rel)
	_setup_audio()
	_update()
	# the app's interface scale applies to this window too
	var scale := get_tree().root.content_scale_factor
	content_scale_factor = scale
	min_size = Vector2i(Vector2(640, 460) * scale)
	popup_centered(Vector2i(Vector2(920, 640) * scale))
	record_button.grab_focus()


## The sound index may not be loaded yet: ask dcotemod for the line's text (once the runner is free).
func _fetch_words(rel: String) -> void:
	while Global.is_busy():
		await Global.busy_changed
	if rel != sound_rel:
		return
	Global.run(PackedStringArray(["text", "get", str(int(rel.get_file().get_basename()))]) + Global.game_args(),
		func(code: int, out: String) -> void:
			if code == 0 and out.strip_edges() != "" and rel == sound_rel:
				script_label.text = out.strip_edges(), true)


func _setup_audio() -> void:
	if not ProjectSettings.get_setting("audio/driver/enable_input", false):
		status.text = "Audio input is off in this build (audio/driver/enable_input)."
	device_menu.clear()
	var want: String = Global.get_setting("record_device", "Default")
	for d in AudioServer.get_input_device_list():
		device_menu.add_item(d)
		if d == want:
			device_menu.select(device_menu.item_count - 1)
	AudioServer.input_device = device_menu.get_item_text(device_menu.selected) if device_menu.selected >= 0 else "Default"
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_mute(bus, true)   # don't play the microphone back through the speakers
		var rec := AudioEffectRecord.new()
		rec.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(bus, rec)
		AudioServer.add_bus_effect(bus, AudioEffectCapture.new())
	_record = AudioServer.get_bus_effect(bus, 0)
	if _mic == null:
		_mic = AudioStreamPlayer.new()
		_mic.stream = AudioStreamMicrophone.new()
		_mic.bus = BUS
		add_child(_mic)
	if not _mic.playing:
		_mic.play()


func _process(_delta: float) -> void:
	if not visible:
		return
	var bus := AudioServer.get_bus_index(BUS)
	if bus >= 0:
		var db := AudioServer.get_bus_peak_volume_left_db(bus, 0)
		level_bar.value = clampf((db + 60.0) / 60.0, 0.0, 1.0) * 100.0
	if _record and _record.is_recording_active():
		status.text = "Recording..."


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_toggle_record()
		set_input_as_handled()


func _toggle_record() -> void:
	if _record == null:
		return
	if _record.is_recording_active():
		_record.set_recording_active(false)
		_take = _record.get_recording()
		_read_samples()
		_start = 0.0
		_end = 1.0
		start_slider.set_value_no_signal(0.0)
		end_slider.set_value_no_signal(1.0)
	else:
		_player.stop()
		Global.stop_sound()
		_record.set_recording_active(true)
	_update()


func _read_samples() -> void:
	_samples.clear()
	if _take == null:
		return
	_rate = _take.mix_rate
	var data := _take.data
	var ch := 2 if _take.stereo else 1
	var frames := data.size() / (2 * ch)
	_samples.resize(frames)
	for i in frames:
		var s := 0.0
		for c in ch:
			s += data.decode_s16((i * ch + c) * 2) / 32768.0
		_samples[i] = s / ch


func _trimmed() -> PackedFloat32Array:
	var a := int(_start * _samples.size())
	var b := int(_end * _samples.size())
	return _samples.slice(a, maxi(a + 1, b))


func _toggle_original() -> void:
	if Global.playing_rel == sound_rel:
		Global.stop_sound()
		return
	_player.stop()
	play_button.text = "Play"
	Global.play_sound(sound_rel, true)


func _on_playback(which: String, playing: bool) -> void:
	if which == sound_rel and original_button:
		original_button.text = "Stop Original" if playing else "Play Original"


func _toggle_play() -> void:
	if _player.playing:
		_player.stop()
		play_button.text = "Play"
		return
	if _samples.is_empty():
		return
	Global.stop_sound()
	_player.stream = _wav(_trimmed())
	_player.play()
	play_button.text = "Stop"


## A mono 16-bit WAV stream of samples.
func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = _rate
	w.stereo = false
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	w.data = data
	return w


## Cuts the quiet start and end, and shortens every pause longer than KEEP_GAP to KEEP_GAP.
func _trim_silence() -> void:
	if _samples.is_empty():
		return
	var win := maxi(1, _rate / 100)   # 10 ms windows
	var limit := db_to_linear(SILENCE_DB)
	var loud: Array[bool] = []
	for i in range(0, _samples.size(), win):
		var peak := 0.0
		for k in range(i, mini(i + win, _samples.size())):
			peak = maxf(peak, absf(_samples[k]))
		loud.append(peak > limit)
	var first := loud.find(true)
	var last := loud.rfind(true)
	if first < 0:
		status.text = "Only silence was recorded. Check the microphone and its level."
		return
	var keep := int(KEEP_GAP * 100)
	var out := PackedFloat32Array()
	var pad := 5   # 50 ms around the speech
	var quiet := 0
	for w in range(maxi(0, first - pad), mini(loud.size(), last + pad + 1)):
		quiet = 0 if loud[w] else quiet + 1
		if quiet > keep:
			continue
		out.append_array(_samples.slice(w * win, mini((w + 1) * win, _samples.size())))
	var before := _samples.size()
	_samples = out
	_take = _wav(out)
	_start = 0.0
	_end = 1.0
	start_slider.set_value_no_signal(0.0)
	end_slider.set_value_no_signal(1.0)
	_update()
	status.text = "Trimmed %.2f s of silence." % (float(before - out.size()) / _rate)


func _draw_wave() -> void:
	var r := Rect2(Vector2.ZERO, wave.size)
	wave.draw_rect(r, Color(0.1, 0.1, 0.12))
	if _samples.is_empty():
		wave.draw_string(get_theme_default_font(), Vector2(10, r.size.y / 2), "Press Record (or Space), read the line, then press Stop.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.6, 0.6))
		return
	var w := int(r.size.x)
	var mid := r.size.y / 2
	var per := maxf(1.0, float(_samples.size()) / w)
	for x in w:
		var a := int(x * per)
		var peak := 0.0
		for k in range(a, mini(a + int(per), _samples.size()), maxi(1, int(per) / 64)):
			peak = maxf(peak, absf(_samples[k]))
		var inside := float(x) / w >= _start and float(x) / w <= _end
		wave.draw_line(Vector2(x, mid - peak * mid), Vector2(x, mid + peak * mid),
			Color(0.45, 0.75, 1.0) if inside else Color(0.3, 0.3, 0.35))
	for f in [_start, _end]:
		wave.draw_line(Vector2(f * w, 0), Vector2(f * w, r.size.y), Color(1, 0.8, 0.3), 2)


func _update() -> void:
	var recording := _record != null and _record.is_recording_active()
	record_button.text = "Stop" if recording else ("Record Again" if not _samples.is_empty() else "Record")
	play_button.disabled = _samples.is_empty() or recording
	silence_button.disabled = _samples.is_empty() or recording
	original_button.disabled = recording
	use_button.disabled = _samples.is_empty() or recording or Global.is_busy()
	if not recording and not _samples.is_empty():
		status.text = "%.2f s kept of %.2f s." % [(_end - _start) * _samples.size() / _rate, float(_samples.size()) / _rate]
	wave.queue_redraw()


func _use() -> void:
	var path := ProjectSettings.globalize_path("user://cache/recording.wav")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if _wav(_trimmed()).save_to_wav(path) != OK:
		Global.log_error("Could not save the recording to " + path)
		return
	# keep a copy in the project, so the take is not lost
	if Global.has_project:
		var keep := Global.work_dir().path_join("recordings").path_join(sound_rel.get_basename() + ".wav")
		DirAccess.make_dir_recursive_absolute(keep.get_base_dir())
		DirAccess.copy_absolute(path, keep)
	_close()
	Workflow.replace_sound(sound_rel, path, _prompt_for_subtitle)


func _close() -> void:
	if _record and _record.is_recording_active():
		_record.set_recording_active(false)
	if _mic:
		_mic.stop()
	_player.stop()
	if Global.playing_rel == sound_rel:
		Global.stop_sound()
	hide()
