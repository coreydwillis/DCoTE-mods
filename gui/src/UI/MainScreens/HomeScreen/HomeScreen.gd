## The landing page, and the one place for the state of the mod: the open project and its main actions, the next
## step to take, the game and the scripts (status), what has changed (each count opens the screen that changes it),
## the three areas with their screens, recent projects, and links to the docs. The project's workflow commands
## (extract, build, restore, verify) are here and in the Project menu; the run bar is in the top bar.
extends ScrollContainer

const ACCENT := Color("57a0ff")
const CHANGED := Color("ffd07b")
const GOOD := Color("5fd38d")
const ICON := preload("res://assets/graphics/splash.png")

## Explore mode's areas: looking, not changing (no Logic).
const EXPLORE_AREAS := [
	["World", "res://assets/graphics/icons/World.svg", [
		["Levels", "Fly through a level in 3D, lit as in the game. Click anything to see what it is."],
		["Models", "Every prop and character of a level, one at a time, to turn around and look at."],
		["Characters", "Each character's model, the levels they are in, their textures and voice lines."]]],
	["Media", "res://assets/graphics/icons/Media.svg", [
		["Textures", "Every picture of the characters, props, scenery and menus."],
		["Sounds", "Play any sound, voice line or piece of music."],
		["Text", "Read the subtitles, descriptions and other words the game shows."],
		["Shaders", "Read how the game draws its scenery and effects, such as the sepia and black and white."]]],
]

## The steps of making a mod, in order: [title, what to do, button, action name, done check name]. Home shows the one
## to do next; the arrows go back and forth through all of them, to see the whole flow and where each thing is.
const STEPS := [
	["Find the game", "Tell the Studio where the game is installed (the folder with CoCMainWin32.exe). It is found on its own when it can be.", "Project Settings", "settings", "game"],
	["Make a project", "A project keeps one mod: its scripts, pictures, sounds, text and moves, in a folder of its own. Each project's changes to the game are kept apart.", "New Project", "new_project", "project"],
	["Extract the scripts", "Unpack the level scripts into the project (about half a minute). Script markers in Levels, the links between screens and the Scripts screen need them.", "Extract Scripts", "extract", "extracted"],
	["Look around a level", "World > Levels: fly with the right mouse button and W A S D. Click a prop to pick it, then W moves it, E turns it and R scales it. Add puts new things in.", "Open Levels", "Levels", ""],
	["Change pictures, sounds and text", "Media: Textures replaces a picture, Sounds replaces or records a sound or voice line, Text changes the words the game shows.", "Open Textures", "Textures", ""],
	["Tune how it plays", "Logic: Difficulty has presets for damage and enemy senses; Settings has the weapons, ammo, AI and player values.", "Open Difficulty", "Difficulty", ""],
	["Change what happens", "Logic > Scripts: the level scripts say what happens, when and to whom. Build (Alt+B) checks and compiles your changes.", "Open Scripts", "Scripts", ""],
	["Try it in the game", "Run (top right, F5) builds, installs and starts the game. Start a New Game to see script and level changes. If it crashes, Logic > Logs shows what was running.", "Run the Game", "run", ""],
	["Share it", "Export Mod Pack saves everything you changed as one pack. The Complete Launcher's Mods tab installs it on another PC; none of the game's own files are in it.", "Export Mod Pack", "export", ""],
]
## Explore mode's tour: where to look.
const EXPLORE_STEPS := [
	["Fly through a level", "World > Levels: pick a level on the left. Hold the right mouse button and use W A S D (Q E down and up, Shift faster). Click a prop to see what it is.", "Open Levels", "Levels", ""],
	["Meet the characters", "World > Characters: every character, the levels they are in, their textures and voice lines.", "Open Characters", "Characters", ""],
	["Turn a model around", "World > Models: any prop or character of a level, on its own, to look at from every side.", "Open Models", "Models", ""],
	["See the pictures", "Media > Textures: every picture the game draws, from faces to the menus.", "Open Textures", "Textures", ""],
	["Listen", "Media > Sounds: play any sound, voice line or piece of music, with who says it.", "Open Sounds", "Sounds", ""],
	["Read", "Media > Text: the subtitles, notes, descriptions and menus, with the voice line to play.", "Open Text", "Text", ""],
]

## The areas of the top bar, each with its screens: [screen, what it is for]
const AREAS := [
	["World", "res://assets/graphics/icons/World.svg", [
		["Levels", "Fly through a level in 3D, and move, turn or scale its props."],
		["Models", "Every prop and character of a level, one at a time, to look at or export."],
		["Characters", "A character's model, levels, textures, voice lines and scripts."]]],
	["Media", "res://assets/graphics/icons/Media.svg", [
		["Textures", "Replace the pictures of characters, props, scenery and the menus."],
		["Sounds", "Play and replace any sound or voice line."],
		["Text", "Edit the subtitles, descriptions and other words the game shows."],
		["Shaders", "Change the colours and numbers built into the game's effects, or use your own shader."]]],
	["Logic", "res://assets/graphics/icons/Logic.svg", [
		["Scripts", "Edit the level scripts: what happens, when, and to whom."],
		["Settings", "Weapons, ammo, AI and the player: the values the game reads at start."],
		["Difficulty", "Damage, enemy toughness and senses, with presets."]]],
]

var _sc := 1.0   # sizes are in the window's own units: the window scales them (content_scale_factor)
var _column: VBoxContainer
var _title: Label
var _icon: TextureRect
const PackLogo := preload("res://src/Classes/PackLogo.gd")
var _subtitle: Label
var _actions: HBoxContainer
var _next_panel: PanelContainer
var _next_text: Label
var _next_button: Button
var _next_head: Label
var _step_title: Label
var _prev_step: Button
var _next_step: Button
var _step := -1         # the step shown, when you went back or forth (-1: the one to do now)
var _step_now := -1     # the step to do now, when last worked out
var _areas_section: VBoxContainer
var _stats_section: VBoxContainer
var _status_section: VBoxContainer
var _links: HBoxContainer
var _stats: HFlowContainer
var _status: HFlowContainer
var _areas: GridContainer
var _project_tools: HFlowContainer
var _project_tools_box: VBoxContainer
var _recent_box: VBoxContainer
var _recent: VBoxContainer
var _busy_buttons: Array[Button] = []


func _ready() -> void:
	add_to_group("home_screen")
	# SHOW_NEVER, not DISABLED: the page must not take its width from what is in it (the card columns follow
	# the width, which would then resize the page again)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var center := MarginContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(center)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 20)
	center.add_child(_column)
	resized.connect(func() -> void: _on_resized.call_deferred())

	# ---- the header: icon, name, project, actions
	var hero := _panel(Color(1, 1, 1, 0.035), 12, ACCENT)
	_column.add_child(hero)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 18)
	hero.add_child(hrow)
	_icon = TextureRect.new()
	_icon.texture = ICON
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(72, 72)
	hrow.add_child(_icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	hrow.add_child(names)
	_title = _label("", 26, Color.WHITE)
	names.add_child(_title)
	_subtitle = _label("", 15, Color(1, 1, 1, 0.65))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(_subtitle)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_actions.add_theme_constant_override("separation", 8)
	hrow.add_child(_actions)

	# ---- the next step
	_next_panel = _panel(Color(ACCENT, 0.10), 10, Color(ACCENT, 0.6))
	_column.add_child(_next_panel)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 14)
	_next_panel.add_child(nrow)
	_prev_step = _button("<")
	_prev_step.tooltip_text = "The step before"
	_prev_step.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prev_step.custom_minimum_size.x = 34
	_prev_step.pressed.connect(func() -> void: _go_step(-1))
	nrow.add_child(_prev_step)
	var ncol := VBoxContainer.new()
	ncol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ncol.add_theme_constant_override("separation", 4)
	nrow.add_child(ncol)
	_next_head = _label("NEXT STEP", 12, ACCENT)
	ncol.add_child(_next_head)
	_step_title = _label("", 17, Color.WHITE)
	ncol.add_child(_step_title)
	_next_text = _label("", 14, Color(1, 1, 1, 0.8))
	_next_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ncol.add_child(_next_text)
	_next_button = _button("", true)
	_next_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nrow.add_child(_next_button)
	_next_step = _button(">")
	_next_step.tooltip_text = "The step after"
	_next_step.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next_step.custom_minimum_size.x = 34
	_next_step.pressed.connect(func() -> void: _go_step(1))
	nrow.add_child(_next_step)

	# ---- status and changes
	_status = HFlowContainer.new()
	_status.add_theme_constant_override("h_separation", 8)
	_status.add_theme_constant_override("v_separation", 8)
	_status_section = _section("Status", _status)
	_column.add_child(_status_section)
	_stats = HFlowContainer.new()
	_stats.add_theme_constant_override("h_separation", 12)
	_stats.add_theme_constant_override("v_separation", 12)
	_stats_section = _section("Your changes", _stats)
	_column.add_child(_stats_section)

	# ---- the project's workflow commands
	_project_tools = HFlowContainer.new()
	_project_tools.add_theme_constant_override("h_separation", 8)
	_project_tools.add_theme_constant_override("v_separation", 8)
	for t: Array in [["Extract Scripts", "Unpack and decompile all level scripts into the project folder (about half a minute)", Workflow.extract],
			["Build", "Recompile the changed scripts and rebuild the level bundles in the work folder (Alt+B)", Workflow.build],
			["Restore Originals", "The game as it shipped: this project's installed scripts, replaced sounds and textures, edited text, moved props and collision are set aside in the project folder (Put My Changes Back or Install brings them back)", Workflow.restore],
			["Verify Tool Chain", "Round-trip test on the game's scripts in a temporary folder (under a minute)", Workflow.verify]]:
		var b := _button(t[0])
		b.custom_minimum_size.x = 180
		b.tooltip_text = t[1]
		b.pressed.connect(t[2])
		_project_tools.add_child(b)
		_busy_buttons.append(b)
	for t: Array in [["Open Project Folder", func() -> void: Global.open_folder(Global.work_dir())],
			["Open Game Folder", func() -> void: Global.open_folder(Global.game_dir())]]:
		var b := _button(t[0])
		b.custom_minimum_size.x = 180
		b.pressed.connect(t[1])
		_project_tools.add_child(b)
	_project_tools_box = _section("Project", _project_tools)
	_column.add_child(_project_tools_box)

	# ---- recent projects (when none is open)
	_recent_box = VBoxContainer.new()
	_recent_box.add_theme_constant_override("separation", 8)
	_recent_box.add_child(_heading("Recent projects"))
	_recent = VBoxContainer.new()
	_recent.add_theme_constant_override("separation", 6)
	_recent_box.add_child(_recent)
	_column.add_child(_recent_box)

	# ---- the areas and their screens
	# one grid, an area per column and a screen per row, so every tile has the same size and the rows line up
	_areas = GridContainer.new()
	_areas.add_theme_constant_override("h_separation", 12)
	_areas.add_theme_constant_override("v_separation", 10)
	_areas_section = _section("The Studio's screens", _areas)
	_column.add_child(_areas_section)
	_fill_areas()

	# ---- links
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 16)
	_column.add_child(links)
	_links = links
	for l: Array in [["Documentation", Global.DOCS_URL], ["Scripting guide", Global.DOCS_URL + "/scripting.md"],
			["Report a problem", Global.ISSUES_URL]]:
		var b := LinkButton.new()
		b.text = l[0]
		b.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		b.add_theme_color_override("font_color", ACCENT)
		var url: String = l[1]
		b.pressed.connect(func() -> void: OS.shell_open(url))
		links.add_child(b)
	var version := _label("v%s" % ProjectSettings.get_setting("application/config/version"), 13, Color(1, 1, 1, 0.35))
	version.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	links.add_child(version)

	Global.project_changed.connect(_refresh)
	Global.script_status_changed.connect(_refresh)
	Global.settings_changed.connect(func(_k: String) -> void: _refresh())
	Global.textures_changed.connect(func(_r: String) -> void: _refresh())
	Global.busy_changed.connect(_on_busy)
	Global.explore_changed.connect(func(_on: bool) -> void:
		_step = -1
		_fill_areas()
		_refresh())
	visibility_changed.connect(func() -> void: if visible: _refresh())
	_refresh()
	_on_resized.call_deferred()
	if Global.cmd_arg("scroll") != "":   # --scroll=PX: start scrolled down (testing)
		get_tree().create_timer(1.0).timeout.connect(func() -> void: scroll_vertical = int(Global.cmd_arg("scroll")))


# ---- building blocks ---------------------------------------------------------------------------

func _style(bg: Color, radius: int, border := Color(0, 0, 0, 0), pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(radius ))
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(maxi(1, int(_sc)))
	s.set_content_margin_all(int(pad ))
	return s


func _panel(bg: Color, radius: int, border := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg, radius, border, 18))
	return p


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(font_size ))
	l.add_theme_color_override("font_color", color)
	return l


func _heading(text: String) -> Label:
	return _label(text, 18, Color(1, 1, 1, 0.9))


## A heading with its content under it.
func _section(title: String, content: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(_heading(title))
	v.add_child(content)
	return v


func _button(text: String, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 14)
	var none := Color(0, 0, 0, 0)
	if primary:
		b.add_theme_stylebox_override("normal", _style(ACCENT.darkened(0.15), 8, none, 12))
		b.add_theme_stylebox_override("hover", _style(ACCENT, 8, none, 12))
		b.add_theme_stylebox_override("pressed", _style(ACCENT.darkened(0.3), 8, none, 12))
		b.add_theme_stylebox_override("disabled", _style(Color(1, 1, 1, 0.08), 8, none, 12))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	else:
		b.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.12), 12))
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.11), 8, Color(1, 1, 1, 0.25), 12))
		b.add_theme_stylebox_override("pressed", _style(Color(1, 1, 1, 0.04), 8, Color(1, 1, 1, 0.2), 12))
		b.add_theme_stylebox_override("disabled", _style(Color(1, 1, 1, 0.03), 8, Color(1, 1, 1, 0.06), 12))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## A clickable card: a panel that lights up under the mouse.
func _clickable(content: Control, action: Callable, tip := "", tint := Color(0, 0, 0, 0), radius := 10, pad := 16) -> PanelContainer:
	var p := PanelContainer.new()
	var normal := _style(Color(1, 1, 1, 0.04), radius, tint if tint.a > 0 else Color(1, 1, 1, 0.08), pad)
	var hover := _style(Color(1, 1, 1, 0.08), radius, ACCENT, pad)
	p.add_theme_stylebox_override("panel", normal)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.tooltip_text = tip
	p.mouse_entered.connect(func() -> void: p.add_theme_stylebox_override("panel", hover))
	p.mouse_exited.connect(func() -> void: p.add_theme_stylebox_override("panel", normal))
	p.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			action.call())
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in content.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	return p


## The screens' tiles: an area per column and a screen per row, so every tile has the same size and the rows line up.
## Explore mode has only World and Media, said for looking.
func _fill_areas() -> void:
	for c in _areas.get_children():
		_areas.remove_child(c)
		c.queue_free()
	var areas: Array = EXPLORE_AREAS if Global.explore else AREAS
	_areas.columns = areas.size()
	for a: Array in areas:
		_areas.add_child(_area_head(a))
	var rows := 0
	for a: Array in areas:
		rows = maxi(rows, (a[2] as Array).size())
	for i in rows:
		for a: Array in areas:
			var screens: Array = a[2]
			_areas.add_child(_screen_tile(screens[i]) if i < screens.size() else Control.new())


## The heading of an area of the top bar (World, Media, Logic) over its column of screens.
func _area_head(a: Array) -> HBoxContainer:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ic := TextureRect.new()
	ic.texture = load(a[1])
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.modulate = ACCENT
	head.add_child(ic)
	head.add_child(_label(a[0], 16, Color.WHITE))
	return head


## A screen's tile: its name and what it is for, all tiles the same size (two lines of text kept for each).
func _screen_tile(sc: Array) -> PanelContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.add_child(_label(sc[0], 15, Color(1, 1, 1, 0.92)))
	var d := _label(sc[1], 12, Color(1, 1, 1, 0.55))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 160
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(d)
	var t := _clickable(row, Global.main_screen_requested.emit.bind(sc[0]), "Open " + sc[0], Color(0, 0, 0, 0), 10, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size.y = 84
	return t


func _stat(count: int, what: String, tab: String, tip: String) -> PanelContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 150 
	col.add_child(_label(str(count), 28, CHANGED if count > 0 else Color(1, 1, 1, 0.35)))
	col.add_child(_label(what, 13, Color(1, 1, 1, 0.65)))
	return _clickable(col, Global.main_screen_requested.emit.bind(tab), tip, Color(CHANGED, 0.35) if count > 0 else Color(0, 0, 0, 0))


func _chip(ok: bool, text: String, tip: String, action := Callable()) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label("●", 12, GOOD if ok else CHANGED))
	row.add_child(_label(text, 13, Color(1, 1, 1, 0.8)))
	if action.is_valid():
		return _clickable(row, action, tip, Color(0, 0, 0, 0), 14, 8)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.04), 14, Color(1, 1, 1, 0.1), 8))
	p.tooltip_text = tip
	p.add_child(row)
	return p


func _on_resized() -> void:
	if _column == null:
		return
	# keep the page a readable width, centred, and fit the tool cards to it
	var w := size.x
	var page := minf(w - 48 , 1180 )
	var side := maxi(int((w - page) / 2), 24)
	var m := _column.get_parent() as MarginContainer
	if m.get_theme_constant("margin_left") != side:
		for s: String in ["left", "right"]:
			m.add_theme_constant_override("margin_" + s, side)
		m.add_theme_constant_override("margin_top", 24)
		m.add_theme_constant_override("margin_bottom", 24)


func _on_busy(busy: bool) -> void:
	for b in _busy_buttons:
		if is_instance_valid(b):
			b.disabled = busy


# ---- filling in --------------------------------------------------------------------------------

## The mods folder's files from no project: listed, with Show in Folder and Move to Recycle Bin.
func _show_unknown(files: Array) -> void:
	var mods := Global.game_dir().path_join("mods")
	var d := ConfirmationDialog.new()
	d.title = "Files in the Mods Folder from No Project"
	var listed := "\n".join(files.map(func(f: String) -> String: return "mods/" + f.replace("\\", "/")))
	d.dialog_text = "The game reads these files from its mods folder, but no project of yours and no mod pack made them (an older version of the Studio, another tool, or by hand). Restore Originals and Reset leave them.\n\n%s\n\nMove them to the Recycle Bin? You can restore them from there." % listed
	d.ok_button_text = "Move to Recycle Bin"
	d.add_button("Show in Folder", false, "show")
	d.custom_action.connect(func(a: StringName) -> void:
		if a == &"show":
			Global.show_in_file_manager(mods.path_join(String(files[0]).replace("\\", "/"))))
	d.confirmed.connect(func() -> void:
		var gone := 0
		for f: String in files:
			if OS.move_to_trash(mods.path_join(f.replace("\\", "/"))) == OK:
				gone += 1
		Global.log_message("Moved %d file(s) from the mods folder to the Recycle Bin." % gone, Global.LogKind.SUCCESS)
		Global.settings_changed.emit("game")
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered(Vector2i(720, 0))


## The game hook (CoCHD.asi) is what makes the game read the mods folder. The Studio carries one (hook\ next to
## dcotemod.exe); Run updates an older one in the game, and this chip says how the game's compares, and installs it.
func _hook_chip() -> Control:
	var mine := Global.runner.exe_path.get_base_dir().path_join("hook/CoCHD.asi")
	var theirs := Global.game_dir().path_join("Engine/scripts/CoCHD.asi")
	var install := func() -> void:
		Global.run(PackedStringArray(["hook", "--install"]) + Global.game_args(), func(_code: int, _out: String) -> void: _refresh())
	if not FileAccess.file_exists(mine):
		return _chip(true, "Game hook: not checked", "This Studio was built without the game hook (hook\\CoCHD.asi next to dcotemod.exe), so it can't update the game's")
	if not FileAccess.file_exists(theirs):
		return _chip(false, "No game hook: Install It",
			"The game reads the mods folder through the Complete Launcher's hook (Engine\\scripts\\CoCHD.asi), and the game has none. Click to put in the Studio's, with the ASI loader that loads it", install)
	if FileAccess.get_md5(mine) == FileAccess.get_md5(theirs):
		return _chip(true, "Game hook up to date", "The game reads the mods folder through Engine\\scripts\\CoCHD.asi, the same one this Studio carries")
	return _chip(false, "Game hook differs: Update It",
		"The game's Engine\\scripts\\CoCHD.asi is not the one this Studio carries. Run updates an older one before it starts the game; click to do it now (a newer one is kept)", install)


func _moves_count() -> int:
	var f := Global.game_dir().path_join("mods/.dcotemod-moves.json")
	var j = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null
	var n := 0
	if j is Dictionary:
		for lv in j.values():
			n += (lv as Dictionary).size() if lv is Dictionary else 0
	return n


func refresh() -> void:
	_refresh()


func _refresh() -> void:
	if _title == null:
		return
	var has := Global.has_project
	var game_ok := Global.is_game_valid()
	var extracted := Global.is_extracted()
	_title.text = Global.project_name() if has else "DCoTE Mod Studio"
	var logo: Texture2D = PackLogo.project_texture(Global.work_dir(), str(Global.project_value("logo", ""))) if has else null
	_icon.texture = logo if logo != null else ICON   # the mod's own logo (Project Settings), or the app's icon
	var sub := ""
	if has:
		var d := str(Global.project_value("description", ""))
		var a := str(Global.project_value("author", ""))
		sub = d if d != "" else "A mod for Call of Cthulhu: Dark Corners of the Earth"
		if a != "":
			sub += "   ·   by " + a
	else:
		sub = "Make mods for Call of Cthulhu: Dark Corners of the Earth. Open a project to begin, or explore the game."
	var exploring := Global.explore and has
	if exploring:
		_title.text = "Exploring the Game" if Global.is_explore_workspace() else Global.project_name() + "  (Exploring)"
		sub = "View only: look at the levels, models, characters, pictures, sounds and text. Nothing is changed or installed."
	_subtitle.text = sub

	# actions
	for c in _actions.get_children():
		c.queue_free()
	_busy_buttons.assign(_busy_buttons.filter(func(b: Button) -> bool: return b.get_parent() == _project_tools))
	if exploring:
		var stop := _button("Back to Projects" if Global.is_explore_workspace() else "Stop Exploring", true)
		stop.tooltip_text = "The project list, to make or open a mod" if Global.is_explore_workspace() else "Editing again: the Logic screens, the run bar and every edit come back"
		stop.pressed.connect(func() -> void:
			if Global.is_explore_workspace():
				Global.leave_project.call(Global.close_project)
			else:
				Global.set_explore(false))
		_actions.add_child(stop)
	elif has:
		var pack := _button("Export Mod Pack")
		pack.tooltip_text = "Save everything you changed as one mod pack to share"
		pack.pressed.connect(func() -> void: get_tree().call_group("export_pack", "popup_export"))
		var inst: Button
		inst = _button("Install into Game", true)
		inst.tooltip_text = "Build, then put your changed scripts in the game's mods folder, where the Complete Launcher and DCoTEHook make the game read them. The game's own files are not changed.\nStart a New Game to see script changes"
		inst.pressed.connect(Workflow.install)
		var gear := _button("Project Settings")
		gear.tooltip_text = "The mod's name, description and credits, the game folder and where dcotemod.exe is"
		gear.pressed.connect(func() -> void: get_tree().call_group("project_settings", "popup_settings"))
		for b: Button in [gear, pack, inst]:
			_actions.add_child(b)
			_busy_buttons.append(b)
	else:
		var open := _button("Open Project")
		open.pressed.connect(func() -> void: preload("res://src/UI/ProjectManager/ProjectManager.gd").browse_project(self))
		var new := _button("New Project", true)
		new.pressed.connect(func() -> void: get_tree().call_group("new_project", "popup_new"))
		var look := _button("Explore the Game")
		look.tooltip_text = "Look at everything the game has, with nothing to edit and nothing changed"
		look.pressed.connect(Global.open_explore)
		_actions.add_child(look)
		_actions.add_child(open)
		_actions.add_child(new)
	_on_busy(Global.is_busy())

	# status chips
	for c in _status.get_children():
		c.queue_free()
	var settings := func() -> void: get_tree().call_group("project_settings", "popup_settings")
	var g := Global.game_dir()
	_status.add_child(_chip(game_ok, "Game folder found" if game_ok else ("Game folder not set" if g == "" else "Not the game folder"),
		Global.native_path(g) if game_ok else ("Set it in Project Settings" if g == "" else g + " has no Scripts/01_house.bat"), settings))
	if not FileAccess.file_exists(Global.runner.exe_path):
		_status.add_child(_chip(false, "dcotemod.exe not found", Global.runner.exe_path + "\nSet where it is in Project Settings", settings))
	elif game_ok and not exploring:
		_status.add_child(_hook_chip())
	if has and not exploring:
		_status.add_child(_chip(extracted, "Scripts extracted" if extracted else "Scripts not extracted",
			Global.native_path(Global.work_dir()) if extracted else "Click to extract them", Callable() if extracted else Workflow.extract))
		if extracted and not Global.script_status_known:
			_status.add_child(_chip(true, "Checking for changed scripts...", ""))
		var installed := Global.has_script_backup()
		_status.add_child(_chip(true, "Your scripts are installed" if installed else "The game runs its own scripts",
			"Your built scripts are in the game's mods folder; Restore Originals puts the game back as it shipped" if installed else "No scripts of yours are installed yet"))
		if Workflow.changes_set_aside():
			_status.add_child(_chip(false, "Your changes are set aside: Put Them Back",
				"Restore Originals set this project's changes to the game aside in the project folder. Click to put them back (Install does it too)", Workflow.put_back_changes))
	var unknown := Global.unknown_mods_files() if game_ok and not exploring else []
	if not unknown.is_empty():
		_status.add_child(_chip(false, "%d file(s) in the mods folder from no project" % unknown.size(),
			"The game reads these, but no project or mod pack made them (an older version of the Studio, another tool, or by hand), so Restore Originals leaves them:\n" + "\n".join(unknown.slice(0, 12)) + "\nClick to see them", _show_unknown.bind(unknown)))
	_project_tools_box.visible = has and not exploring
	_stats_section.visible = not exploring

	# changes
	for c in _stats.get_children():
		c.queue_free()
	var ch := Global.installed_changes()
	var scripts := Global.modified.size()
	var moves := _moves_count()
	var sounds := (ch["sounds"] as Array).size()
	var textures := (ch["textures"] as Array).size()
	var text := (ch["text"] as Array).size()
	var settings_n := 0
	var ss := get_tree().get_first_node_in_group("settings_screen")
	if has and ss and ss.has_method("change_count"):
		settings_n = ss.change_count()
	if has and Workflow.changes_set_aside():
		# Restore Originals put the game back: like the other counts, scripts count what the game runs now
		_stats.add_child(_stat(0, "scripts changed (%d set aside)" % scripts if scripts > 0 else "scripts changed", "Scripts",
			"Restore Originals set this project's changes aside: the game runs its own scripts. The %d changed script(s) stay in the project; Put Them Back (Status) or Install returns them" % scripts))
		scripts = 0
	else:
		_stats.add_child(_stat(scripts, "scripts changed", "Scripts", "Scripts changed in this project since extracting; marked (*) in the FileSystem dock"))
	_stats.add_child(_stat(settings_n, "settings changed", "Settings", "Settings screen edits (weapons, AI, player). They go into the game through a mod pack"))
	_stats.add_child(_stat(sounds, "sounds replaced", "Sounds", "Replaced sounds in the game"))
	_stats.add_child(_stat(textures, "texture files", "Textures", "Pictures replaced in the game's mods folder"))
	_stats.add_child(_stat(text, "text lines", "Text", "Subtitles and other lines you changed"))
	_stats.add_child(_stat(moves, "props moved", "Levels", "Props you moved, turned or scaled in the Levels viewer"))
	var total := scripts + sounds + textures + text + moves + settings_n

	# recent projects
	_recent_box.visible = not has
	for c in _recent.get_children():
		c.queue_free()
	if not has:
		var list := Global.recent_projects()
		if list.is_empty():
			_recent.add_child(_label("No projects yet. New Project makes one.", 14, Color(1, 1, 1, 0.5)))
		for p: Dictionary in list.slice(0, 6):
			var row := HBoxContainer.new()
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(_label(String(p["name"]), 16, Color.WHITE))
			col.add_child(_label(String(p["dir"]), 12, Color(1, 1, 1, 0.45)))
			row.add_child(col)
			row.add_child(_label(Time.get_date_string_from_unix_time(int(p["modified"])), 12, Color(1, 1, 1, 0.45)))
			var dir := String(p["dir"])
			_recent.add_child(_clickable(row, func() -> void: Global.leave_project.call(func() -> void: Global.open_project(dir)), "Open " + dir))

	# the steps: the one to do now, or the one you went back or forth to
	var now := 0
	if exploring:
		now = 0
	elif not game_ok:
		now = 0
	elif not has:
		now = 1
	elif not extracted:
		now = 2
	elif total == 0:
		now = 3
	else:
		now = 7   # changes made: try them
	if now != _step_now:
		_step_now = now
		_step = -1   # the state moved on: show the new step to do
	_show_step()


func _steps() -> Array:
	return EXPLORE_STEPS if Global.explore and Global.has_project else STEPS


## The arrows: the step before or after the one shown.
func _go_step(d: int) -> void:
	var cur := _step if _step >= 0 else _step_now
	_step = clampi(cur + d, 0, _steps().size() - 1)
	_show_step()


func _step_done(check: String) -> bool:
	match check:
		"game": return Global.is_game_valid()
		"project": return Global.has_project
		"extracted": return Global.has_project and Global.is_extracted()
	return false


func _show_step() -> void:
	var steps := _steps()
	var i := clampi(_step if _step >= 0 else _step_now, 0, steps.size() - 1)
	var s: Array = steps[i]
	var done := _step_done(s[4])
	_next_head.text = ("STEP %d OF %d" % [i + 1, steps.size()]) + ("  ·  DONE" if done else ("  ·  NEXT" if i == _step_now and not (Global.explore and Global.has_project) else ""))
	_next_head.add_theme_color_override("font_color", GOOD if done else ACCENT)
	_step_title.text = s[0]
	_next_text.text = s[1]
	_prev_step.disabled = i == 0
	_next_step.disabled = i == steps.size() - 1
	for c in _next_button.pressed.get_connections():
		_next_button.pressed.disconnect(c["callable"])
	_next_button.text = s[2]
	_next_button.visible = not done
	var action := _step_action(String(s[3]))
	_next_button.disabled = not action.is_valid()
	if action.is_valid():
		_next_button.pressed.connect(action)


## What a step's button does: a screen's name opens it; the others are the Studio's commands.
func _step_action(what: String) -> Callable:
	match what:
		"settings":
			return func() -> void: get_tree().call_group("project_settings", "popup_settings")
		"new_project":
			return func() -> void: get_tree().call_group("new_project", "popup_new")
		"extract":
			return Workflow.extract if Global.has_project else Callable()
		"run":
			return Workflow.run_project if Global.has_project else Callable()
		"export":
			return (func() -> void: get_tree().call_group("export_pack", "popup_export")) if Global.has_project else Callable()
	if not Global.has_project:
		return Callable()   # the screens need a project
	return Global.main_screen_requested.emit.bind(what)
