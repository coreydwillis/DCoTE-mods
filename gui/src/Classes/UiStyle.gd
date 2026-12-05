## Spacing and outlines on top of the exported Godot editor theme (assets/themes/editor_theme.tres), set once at
## start: a margin round the window, padding and a thin outline on the main screen and the docks, framed lists,
## and room between the panes. Kept here rather than in the 21,000-line theme file so it is easy to tune.
extends RefCounted

const LINE := Color(1, 1, 1, 0.08)       # outlines
const PANEL_BG := Color(0.161, 0.161, 0.161)
const INSET_BG := Color(0.133, 0.133, 0.133)   # lists, a shade darker than the panel they sit on
const GAP := 6                                   # between panes


static func apply() -> void:
	var th := ThemeDB.get_project_theme()
	if th == null:
		return
	# the window: a margin so nothing touches its edges
	var bg := th.get_stylebox("panel", "EditorBackground").duplicate() as StyleBoxFlat
	_margins(bg, GAP, 0, GAP, GAP)
	th.set_stylebox("panel", "EditorBackground", bg)
	# the main screen: padding and an outline
	th.set_stylebox("panel", "DockPanel", _box(PANEL_BG, 8))
	# the docks (FileSystem, Inspector): an outline under their tabs
	var tab := th.get_stylebox("panel", "TabContainer").duplicate() as StyleBoxFlat
	tab.border_color = LINE
	tab.set_border_width_all(1)
	tab.border_width_top = 0
	_margins(tab, 8, 8, 8, 8)
	th.set_stylebox("panel", "TabContainer", tab)
	# lists and tables: framed, a shade darker
	th.set_stylebox("panel", "Tree", _box(INSET_BG, 6))
	th.set_stylebox("panel", "ItemList", _box(INSET_BG, 8))
	# a framed group inside a screen (the Text screen's editing box, for one)
	th.set_type_variation("FramedPanel", "PanelContainer")
	th.set_stylebox("panel", "FramedPanel", _box(INSET_BG, 10))
	for t in ["SplitContainer", "HSplitContainer", "VSplitContainer"]:
		th.set_constant("separation", t, GAP)


static func _box(color: Color, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = LINE
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.corner_detail = 4
	_margins(s, pad, pad, pad, pad)
	return s


static func _margins(s: StyleBox, left: int, top: int, right: int, bottom: int) -> void:
	s.content_margin_left = left
	s.content_margin_top = top
	s.content_margin_right = right
	s.content_margin_bottom = bottom
