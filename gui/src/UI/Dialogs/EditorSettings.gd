## Editor > Editor Settings: the app's own settings, kept for every project (user://settings.cfg), as Godot's
## Editor Settings are. Each row saves at once. The Levels tab sets what a level shows when it opens; the View
## menu still changes it for the level on screen.
extends AcceptDialog

## [key, label, tooltip, default] for the Levels screen's View options when a level opens (LevelViewer reads them).
const LEVEL_VIEW := [
	["textures", "Textures", "Draw the game's textures; off shows plain surfaces", true],
	["lighting", "Baked Lighting", "The game's baked vertex lighting. It is dark without the game's dynamic lights", false],
	["lightmaps", "Lightmaps", "The game's lightmap textures", false],
	["rooms", "Rooms", "The level's rooms (its scenery)", true],
	["objects", "Objects", "The level's props and dynamic objects", true],
	["helpers", "Untextured Surfaces", "Surfaces the game doesn't draw (helpers, occluders), see-through", false],
	["animated", "Animated Objects", "Skinned props in their rest pose", false],
	["markers", "Script Markers", "Where the level's scripts put the player and characters, play sounds and look", true],
	["collision", "Collision", "The level's collision as green lines (it takes a moment to read)", false],
	["wireframe", "Wireframe", "Draw every triangle's edges", false],
	["map", "Map", "The level from above, in a corner of the view (where and how large: Map, below)", true],
	["fps", "FPS Counter", "Frames drawn each second, in the corner of the view", false],
]

var _rows := {}   # key -> the control showing it


func _ready() -> void:
	add_to_group("editor_settings")
	title = "Editor Settings"
	ok_button_text = "Close"
	min_size = Vector2i(Vector2(640, 520) * Global.ui_scale())
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(600, 440)
	add_child(tabs)
	tabs.add_child(_page("General", _general()))
	tabs.add_child(_page("Levels", _levels()))
	tabs.add_child(_page("Scripts", _scripts()))
	tabs.add_child(_page("Assets", _media()))


func popup_settings() -> void:
	_sync()
	popup_centered()


func _page(name_: String, grid: GridContainer) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.name = name_
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	m.add_child(grid)
	s.add_child(m)
	return s


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 8)
	return g


func _label(g: GridContainer, text: String, tip: String) -> void:
	var l := Label.new()
	l.text = text
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(l)


func _heading(g: GridContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color("57a0ff"))
	g.add_child(l)
	g.add_child(Control.new())


func _check(g: GridContainer, key: String, text: String, tip: String, default: bool) -> void:
	_label(g, text, tip)
	var c := CheckBox.new()
	c.text = "On"
	c.tooltip_text = tip
	c.set_meta("default", default)
	c.toggled.connect(func(on: bool) -> void: Global.set_flag(key, on))
	g.add_child(c)
	_rows[key] = c


func _choice(g: GridContainer, key: String, text: String, tip: String, items: Array, default: String) -> void:
	_label(g, text, tip)
	var o := OptionButton.new()
	o.tooltip_text = tip
	for it: Array in items:   # [value, label]
		o.add_item(it[1])
		o.set_item_metadata(o.item_count - 1, it[0])
	o.set_meta("default", default)
	o.item_selected.connect(func(i: int) -> void: Global.set_setting(key, str(o.get_item_metadata(i))))
	g.add_child(o)
	_rows[key] = o


func _number(g: GridContainer, key: String, text: String, tip: String, lo: float, hi: float, step: float, default: float, suffix := "") -> void:
	_label(g, text, tip)
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.suffix = suffix
	s.tooltip_text = tip
	s.set_meta("default", default)
	s.value_changed.connect(func(v: float) -> void: Global.set_setting(key, str(v)))
	g.add_child(s)
	_rows[key] = s


func _general() -> GridContainer:
	var g := _grid()
	_heading(g, "Starting")
	_choice(g, "startup", "On Startup", "What the app shows when it starts: the project list, or the project you had open last",
		[["list", "Show the Project List"], ["last", "Open the Last Project"]], "list")
	_check(g, "restore_screen", "Reopen the Last Screen", "Open the screen (Levels, Scripts, ...) you were on when the project was closed", true)
	_check(g, "check_updates", "Check for Updates", "Once a day at startup, ask GitHub whether a newer DCoTE Mod Studio is out, and say so (Help > Check for Updates asks now). Nothing is downloaded by itself", true)
	_heading(g, "Interface")
	var scales := [["auto", "Auto (%d%%)" % roundi(Global.auto_ui_scale() * 100)]]
	for v: float in Global.UI_SCALES:
		scales.append([str(v), "%d%%" % roundi(v * 100)])
	_choice(g, "ui_scale", "Interface Scale", "How large the interface is drawn. Takes effect at once", scales, "auto")
	(_rows["ui_scale"] as OptionButton).item_selected.connect(func(_i: int) -> void: Global.apply_ui_scale())
	_check(g, "music_player", "Music Player", "A small player in the status bar for the game's own music, in a random order. It pauses while the game runs and while a sound plays", true)
	_check(g, "music_autoplay", "Play Music at Startup", "Start the music player when the app opens", false)
	_check(g, "confirm_put_back_all", "Ask Before Putting Everything Back", "Ask first when Put Back All would undo every move in a level", true)
	return g


func _levels() -> GridContainer:
	var g := _grid()
	_heading(g, "Shown When a Level Opens")
	for v: Array in LEVEL_VIEW:
		_check(g, "levels_" + v[0], v[1], v[2], v[3])
	_choice(g, "levels_quality", "Quality", "Lower draws fewer pixels and less far, for big levels on slower graphics cards (View > Quality changes it too)",
		[["0", "Full"], ["1", "Balanced"], ["2", "Fast"], ["3", "Fastest"]], "0")
	_heading(g, "Map")
	_choice(g, "levels_map_corner", "Corner", "Which corner of the view the map sits in (hover the map, or View > Map, to change it there)",
		[["0", "↖  Top Left"], ["1", "↗  Top Right"], ["2", "↙  Bottom Left"], ["3", "↘  Bottom Right"]], "3")
	_number(g, "levels_map_size", "Width", "How wide the map is, as a share of the view's width (or drag the map's inner corner or edges)", 5, 95, 1, 28, " %")
	_number(g, "levels_map_height", "Height", "How tall the map is, as a share of the view's height; 0 is three quarters of its width (or drag the map's inner corner or edges)", 0, 95, 1, 0, " %")
	_heading(g, "Camera")
	_check(g, "levels_remember_camera", "Remember Where You Were", "Open each level where you last looked from, instead of an overview", true)
	_number(g, "levels_fly_speed", "Fly Speed", "The speed of W A S D flying when a level opens (0: fitted to the level's size). The mouse wheel still changes it while you look around", 0, 100, 0.5, 0, " m/s")
	_number(g, "levels_mouse_look", "Mouse Look Speed", "How fast the view turns with the right mouse button held", 0.25, 4, 0.05, 1, " x")
	_heading(g, "Moving Props")
	_check(g, "removed_script_check", "Check Scripts When Removing", "When a door, prop or item is removed, list the script lines that name it and offer to turn off the ones that only act on it (they come back on with it)", true)
	_check(g, "levels_snap", "Snap On", "Start with Snap on (Ctrl snaps while dragging either way)", false)
	_number(g, "snap_move", "Snap: Move Step", "How far a snapped move goes in one step", 0.01, 10, 0.01, 0.1, " m")
	_number(g, "snap_turn", "Snap: Turn Step", "How far a snapped turn goes in one step", 1, 90, 1, 15, " °")
	_number(g, "snap_scale", "Snap: Scale Step", "How much a snapped scale changes in one step", 0.01, 1, 0.01, 0.1)
	return g


func _scripts() -> GridContainer:
	var g := _grid()
	_heading(g, "Script Editor")
	_number(g, "script_font_size", "Font Size", "The size of the script editor's text (14 is the interface's own)", 8, 48, 1, 14, " px")
	_number(g, "script_indent", "Indent Size", "Spaces per indent (Tab inserts these)", 1, 8, 1, 4)
	_check(g, "script_minimap", "Minimap", "The small picture of the whole script at the right edge", true)
	_check(g, "script_wrap", "Wrap Long Lines", "Wrap lines wider than the editor instead of scrolling sideways", false)
	_check(g, "script_braces", "Close Brackets and Quotes", "Typing an opening bracket or quote adds the closing one", true)
	_check(g, "script_whitespace", "Show Tabs and Spaces", "Draw a mark for each tab and space", false)
	_check(g, "script_check", "Check for Mistakes", "Underline what is out of the script language's rules (a missing ;, an undeclared name, a function that does not exist, the wrong number of arguments, a string put in an int) as you type. Red is an error, amber a warning; F8 goes to the next", true)
	_check(g, "script_show_changes", "Show Changes from the Game", "Mark the lines that differ from the game's own script: a green bar for added lines, blue for changed, a red wedge where lines were taken out. Click a bar to see the game's lines and put them back", true)
	return g


func _media() -> GridContainer:
	var g := _grid()
	_heading(g, "Textures")
	_choice(g, "texture_size", "Default Replacement Size", "What Replace picks first when a new picture's size differs from the texture's (it asks each time). Keep the Game's Size shrinks or stretches a new picture to the texture's size. Use the Picture's Size keeps a larger (or smaller) picture as it is, rounded to a power of 2 up to 4096, for higher resolution textures",
		[["keep", "Keep the Game's Size"], ["picture", "Use the Picture's Size"]], "keep")
	_heading(g, "Sounds")
	_check(g, "sound_autoplay", "Play When Selected", "Play a sound as soon as it is picked in the Sounds screen's list", false)
	return g


## Shows the saved values (or the defaults).
func _sync() -> void:
	for key: String in _rows:
		var c: Control = _rows[key]
		if c is CheckBox:
			(c as CheckBox).set_pressed_no_signal(Global.get_flag(key, c.get_meta("default")))
		elif c is OptionButton:
			var o := c as OptionButton
			var v := Global.get_setting(key, c.get_meta("default"))
			for i in o.item_count:
				if str(o.get_item_metadata(i)) == v or (v.is_valid_float() and str(o.get_item_metadata(i)).is_valid_float() and is_equal_approx(float(v), float(o.get_item_metadata(i)))):
					o.select(i)
		elif c is SpinBox:
			var sv := Global.get_number(key, c.get_meta("default"))
			(c as SpinBox).set_value_no_signal(sv if sv >= (c as SpinBox).min_value else c.get_meta("default"))   # an old 0 (the interface's own) shows as the default
