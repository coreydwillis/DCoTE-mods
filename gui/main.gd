## DCoTE Mod Studio main window: section sidebar, section area, shared output log.
extends Control

const SETTINGS_PATH := "user://settings.cfg"
const SECTIONS := [
	{"name": "Game", "script": "res://sections/game_section.gd", "hint": "Game folder, extract, build, install, restore"},
	{"name": "Scripts", "script": "res://sections/scripts_section.gd", "hint": "Browse, search and edit the level scripts"},
	{"name": "Sounds", "script": "res://sections/sounds_section.gd", "hint": "Listen to and replace sound effects, voice and music"},
	{"name": "Difficulty", "script": "", "hint": "Coming later: damage and enemy stat presets"},
	{"name": "Enemies", "script": "", "hint": "Coming later: spawn caps, timers, extra enemies"},
	{"name": "Levels", "script": "", "hint": "Coming later: 3D level viewer"},
	{"name": "Settings XML", "script": "", "hint": "Coming later: weapons and sound settings via DCoTEHook"},
]

const COL_BG := Color("1d1f23")
const COL_PANEL := Color("25282d")
const COL_ACCENT := Color("6fb38a")

var settings := ConfigFile.new()
var runner: DcoteRunner
var log_view: RichTextLabel
var section_area: PanelContainer
var sections := {}
var nav := {}
var status_label: Label
var busy_label: Label
var current := ""


func _ready() -> void:
	settings.load(SETTINGS_PATH)
	_apply_cmdline_settings()
	runner = DcoteRunner.new()
	add_child(runner)
	runner.exe_path = get_setting("dcotemod", default_dcotemod())
	runner.line.connect(log_line)
	runner.busy_changed.connect(_on_busy)
	_build_ui()
	show_section(_cmd_arg("section", "Game"))
	_cmdline_actions()


# ---- settings ------------------------------------------------------------------------------

func get_setting(key: String, fallback: String = "") -> String:
	var v = settings.get_value("paths", key, "")
	return v if v != "" else fallback


func set_setting(key: String, value: String) -> void:
	settings.set_value("paths", key, value)
	settings.save(SETTINGS_PATH)
	if key == "dcotemod":
		runner.exe_path = value


func default_dcotemod() -> String:
	var candidates := [
		OS.get_executable_path().get_base_dir().path_join("dcotemod.exe"),
		OS.get_executable_path().get_base_dir().path_join("tools/dcotemod.exe"),
		ProjectSettings.globalize_path("res://").path_join("../dist/dcotemod.exe").simplify_path(),
	]
	for c in candidates:
		if FileAccess.file_exists(c):
			return c
	return candidates[0]


func game_dir() -> String:
	return get_setting("game")


func work_dir() -> String:
	return get_setting("work", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("DCoTE-mods/work"))


func game_args() -> PackedStringArray:
	var g := game_dir()
	return PackedStringArray(["--game", g]) if g != "" else PackedStringArray()


func work_args() -> PackedStringArray:
	return PackedStringArray(["--work", work_dir()])


func is_extracted() -> bool:
	return FileAccess.file_exists(work_dir().path_join(".dcotemod/src.sha256"))


# ---- layout --------------------------------------------------------------------------------

func _build_ui() -> void:
	var t := Theme.new()
	t.default_font_size = 15
	theme = t

	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var vsplit := VSplitContainer.new()
	vsplit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vsplit)

	var hsplit := HSplitContainer.new()
	hsplit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vsplit.add_child(hsplit)

	hsplit.add_child(_build_sidebar())

	section_area = PanelContainer.new()
	section_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section_area.add_theme_stylebox_override("panel", _flat(COL_BG, 12))
	hsplit.add_child(section_area)

	vsplit.add_child(_build_log())
	vsplit.split_offset = 560

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _flat(COL_PANEL, 6))
	var hb := HBoxContainer.new()
	bar.add_child(hb)
	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	hb.add_child(status_label)
	busy_label = Label.new()
	busy_label.modulate = COL_ACCENT
	hb.add_child(busy_label)
	root.add_child(bar)
	refresh_status()


func _build_sidebar() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(210, 0)
	panel.add_theme_stylebox_override("panel", _flat(COL_PANEL, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)

	var title := Label.new()
	title.text = "DCoTE Mod Studio"
	title.add_theme_font_size_override("font_size", 19)
	v.add_child(title)
	var sub := Label.new()
	sub.text = "Call of Cthulhu: DCoTE"
	sub.modulate = Color(1, 1, 1, 0.55)
	v.add_child(sub)
	v.add_child(HSeparator.new())

	var group := ButtonGroup.new()
	for s in SECTIONS:
		var b := Button.new()
		b.text = s["name"]
		b.tooltip_text = s["hint"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(0, 34)
		if s["script"] == "":
			b.disabled = true
			b.text += "  (soon)"
		b.pressed.connect(show_section.bind(s["name"]))
		v.add_child(b)
		nav[s["name"]] = b

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var credit := Label.new()
	credit.text = "Script tools by sucklead (MIT)"
	credit.modulate = Color(1, 1, 1, 0.45)
	credit.add_theme_font_size_override("font_size", 12)
	v.add_child(credit)
	return panel


func _build_log() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 120)
	panel.add_theme_stylebox_override("panel", _flat(Color("16181b"), 6))
	var v := VBoxContainer.new()
	panel.add_child(v)
	var head := HBoxContainer.new()
	var l := Label.new()
	l.text = "Output"
	l.modulate = Color(1, 1, 1, 0.6)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	var clear := Button.new()
	clear.text = "Clear"
	clear.flat = true
	clear.pressed.connect(func(): log_view.clear())
	head.add_child(clear)
	v.add_child(head)
	log_view = RichTextLabel.new()
	log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_view.scroll_following = true
	log_view.selection_enabled = true
	log_view.add_theme_font_override("normal_font", _mono())
	log_view.add_theme_font_size_override("normal_font_size", 13)
	v.add_child(log_view)
	return panel


static func _flat(color: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_content_margin_all(margin)
	return s


static func _mono() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New", "monospace"])
	return f


func show_section(name: String) -> void:
	var def = null
	for s in SECTIONS:
		if s["name"] == name and s["script"] != "":
			def = s
	if def == null:
		return
	for k in sections:
		sections[k].visible = false
	if not sections.has(name):
		var c: Control = load(def["script"]).new()
		c.set("app", self)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		section_area.add_child(c)
		sections[name] = c
	sections[name].visible = true
	nav[name].button_pressed = true
	current = name
	if sections[name].has_method("on_show"):
		sections[name].on_show()


## Jump to a script (path relative to the work folder) at a line.
func open_script(rel: String, line := 0) -> void:
	show_section("Scripts")
	sections["Scripts"].open_file(rel, line)


# ---- log and status ------------------------------------------------------------------------

func log_line(text: String, is_error := false) -> void:
	if is_error:
		log_view.push_color(Color("e06c6c"))
	elif text.begins_with("> "):
		log_view.push_color(COL_ACCENT)
	else:
		log_view.push_color(Color("c8ccd2"))
	log_view.add_text(text + "\n")
	log_view.pop()


func _on_busy(b: bool) -> void:
	busy_label.text = "Working…  " if b else ""
	for k in sections:
		if sections[k].has_method("on_busy"):
			sections[k].on_busy(b)


func refresh_status() -> void:
	var g := game_dir()
	var parts := PackedStringArray()
	parts.append("Game: " + (g if g != "" else "not set"))
	parts.append("Work: " + work_dir() + ("" if is_extracted() else " (not extracted)"))
	if g != "" and DirAccess.dir_exists_absolute(g.path_join("Scripts/_dcotemod_original")):
		parts.append("script backup present")
	status_label.text = "   |   ".join(parts)


# ---- command line (testing aid) --------------------------------------------------------------
# --set=key=value      store a setting (game, work, dcotemod)
# --section=Name       open a section
# --open=rel:line      open a script in the Scripts section
# --sound=rel          select a sound in the Sounds section
# --uses=1             then list the scripts that play it
# --search=text        search all scripts for text
# --screenshot=path    save a PNG of the window after loading, then quit

func _cmd_arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _apply_cmdline_settings() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			var kv := a.substr(6).split("=", true, 1)
			if kv.size() == 2:
				settings.set_value("paths", kv[0], kv[1])
	settings.save(SETTINGS_PATH)


func _cmdline_actions() -> void:
	var open := _cmd_arg("open")
	if open != "":
		var i := open.rfind(":")
		if i > 2:
			open_script(open.substr(0, i), int(open.substr(i + 1)))
		else:
			open_script(open)
	var sound := _cmd_arg("sound")
	if sound != "":
		show_section("Sounds")
		sections["Sounds"].select_sound(sound)
	var search := _cmd_arg("search")
	if search != "":
		show_section("Scripts")
		sections["Scripts"].search_for(search)
	if _cmd_arg("uses") != "" and sections.has("Sounds"):
		await get_tree().create_timer(2.0).timeout
		sections["Sounds"].find_uses()
	var shot := _cmd_arg("screenshot")
	if shot != "":
		await get_tree().create_timer(float(_cmd_arg("wait", "4"))).timeout
		OS.low_processor_usage_mode = false  # idle windows do not redraw otherwise
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()
