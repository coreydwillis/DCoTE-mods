## The landing page: what the project is, what has changed, and a card for each of the other tabs.
extends ScrollContainer

const CARDS := [
	["Characters", "Pick a character: its model in 3D, the levels it is in, its textures, voice lines and scripts."],
	["Settings", "Weapons, ammo, AI and the player: the game's built-in settings."],
	["Difficulty", "Tune damage, enemy stats and AI senses, with presets."],
	["Sounds", "Browse, play and replace sounds and voice lines, in the order the scripts use them."],
	["Textures", "Browse the pictures of each level, export them and replace them."],
	["Models", "View each object of a level in 3D and export it."],
	["Levels", "Walk through whole levels in 3D with their objects."],
	["Placement", "Move and turn the props of a level, on a map seen from above."],
	["Scripts", "Edit the level scripts: the most powerful, and the most involved, tab."],
]

var _info: Label
var _changes: Label


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var sc := Global.ui_scale()
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(24 * sc))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(12 * sc))
	margin.add_child(box)
	var title := Label.new()
	title.text = "DCoTE Mod Studio"
	title.add_theme_font_size_override("font_size", int(28 * sc))
	box.add_child(title)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	_changes = Label.new()
	_changes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_changes.add_theme_color_override("font_color", Color("ffd07b"))
	box.add_child(_changes)
	box.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", int(12 * sc))
	grid.add_theme_constant_override("v_separation", int(12 * sc))
	box.add_child(grid)
	for c: Array in CARDS:
		var b := Button.new()
		b.text = "%s\n%s" % [c[0], c[1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64 * sc)
		b.pressed.connect(Global.main_screen_requested.emit.bind(c[0]))
		grid.add_child(b)
	Global.project_changed.connect(_refresh)
	Global.script_status_changed.connect(_refresh)
	Global.textures_changed.connect(func(_r: String) -> void: _refresh())
	visibility_changed.connect(func() -> void: if visible: _refresh())
	_refresh()


func _refresh() -> void:
	if _info == null:
		return
	var lines := PackedStringArray()
	if Global.has_project:
		lines.append("Project: %s" % Global.project_name())
		var d := str(Global.project_value("description", ""))
		if d != "":
			lines.append(d)
	else:
		lines.append("No project open. Use Project > New Project or Open Project to start a mod.")
	var g := Global.game_dir()
	lines.append("Game: %s" % (g if g != "" else "not set (Project > Settings)"))
	lines.append("Scripts extracted: %s" % ("yes" if Global.is_extracted() else "no (Project > Extract)"))
	_info.text = "\n".join(lines)
	var ch := Global.installed_changes()
	var parts := PackedStringArray()
	if Global.modified.size() > 0:
		parts.append("%d script(s) changed in the project" % Global.modified.size())
	for k: String in ["scripts", "sounds", "textures", "text"]:
		var n: int = (ch.get(k, []) as Array).size()
		if n > 0:
			parts.append("%d %s file(s) in the game" % [n, k])
	_changes.text = ("Changes: " + ", ".join(parts)) if parts.size() > 0 else "No changes yet."
