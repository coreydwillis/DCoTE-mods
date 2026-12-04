## Generates the app's theme and icon files. Run it after changing colours or the icon:
##   godot --headless --path gui --script res://tools/make_assets.gd
## It writes assets/themes/dark.tres, assets/graphics/splash.png and assets/graphics/icon.ico.
extends SceneTree

# The colours of the Godot 4.7 editor's default "Modern" theme (base #292929, accent #569eff, contrast 0.3).
const BASE := Color("292929")
const ACCENT := Color("569eff")
const FONT := Color("e0e0e0")
const RADIUS := 4


func _init() -> void:
	_make_theme()
	_make_icons()
	quit()


static func _dark(amount: float) -> Color:
	return BASE.lerp(Color.BLACK, amount)


static func _light(amount: float) -> Color:
	return BASE.lerp(Color.WHITE, amount)


static func _box(bg: Color, margin := 4.0, radius := RADIUS, border := Color(0, 0, 0, 0), border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_content_margin_all(margin)
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	s.anti_aliasing = radius > 0
	return s


static func _empty(margin := 4.0) -> StyleBoxEmpty:
	var s := StyleBoxEmpty.new()
	s.set_content_margin_all(margin)
	return s


func _make_theme() -> void:
	var t := Theme.new()
	t.default_font_size = 14
	var panel_bg := BASE
	var dark1 := _dark(0.3)   # trees, text fields, code
	var dark2 := _dark(0.45)  # the area behind docks
	var button := _light(0.06)
	var button_hover := _light(0.12)
	var line := _light(0.12)
	var font_dim := FONT.darkened(0.35)
	var font_disabled := Color(FONT, 0.35)
	var sel := Color(ACCENT, 0.3)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Courier New", "monospace"])

	for type in ["Label", "Button", "CheckBox", "CheckButton", "OptionButton", "MenuButton", "LinkButton", "MenuBar", "TabBar", "TabContainer", "Tree", "ItemList", "LineEdit", "TextEdit", "CodeEdit", "PopupMenu", "TooltipLabel"]:
		t.set_color("font_color", type, FONT)
	t.set_color("default_color", "RichTextLabel", FONT)

	# Panels: docks sit on a darker background, like the editor.
	t.set_stylebox("panel", "Panel", _box(panel_bg, 0, 0))
	t.set_stylebox("panel", "PanelContainer", _box(panel_bg, 4, 0))
	t.set_type_variation("EditorBackground", "PanelContainer")
	t.set_stylebox("panel", "EditorBackground", _box(dark2, 4, 0))
	t.set_type_variation("DockPanel", "PanelContainer")
	t.set_stylebox("panel", "DockPanel", _box(panel_bg, 6, RADIUS))
	t.set_type_variation("InspectorCategory", "PanelContainer")
	t.set_stylebox("panel", "InspectorCategory", _box(_light(0.08), 4, 2))
	t.set_type_variation("HeaderLabel", "Label")
	t.set_font_size("font_size", "HeaderLabel", 15)
	t.set_type_variation("DimLabel", "Label")
	t.set_color("font_color", "DimLabel", font_dim)
	t.set_type_variation("OutputLog", "RichTextLabel")
	t.set_font("normal_font", "OutputLog", mono)
	t.set_font_size("normal_font_size", "OutputLog", 13)
	t.set_stylebox("normal", "OutputLog", _box(dark1, 6, RADIUS))

	# Buttons.
	var focus := _box(Color(0, 0, 0, 0), 4, RADIUS, Color(ACCENT, 0.6), 1)
	focus.draw_center = false
	for type in ["Button", "OptionButton", "MenuButton", "CheckBox", "CheckButton"]:
		var plain: bool = type in ["CheckBox", "CheckButton"]
		t.set_stylebox("normal", type, _empty() if plain else _box(button, 6))
		t.set_stylebox("hover", type, _box(button_hover, 6))
		t.set_stylebox("pressed", type, _empty() if plain else _box(dark1, 6))
		t.set_stylebox("hover_pressed", type, _box(button_hover, 6))
		t.set_stylebox("disabled", type, _empty() if plain else _box(Color(button, 0.5), 6))
		t.set_stylebox("focus", type, focus)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, ACCENT)
		t.set_color("font_hover_pressed_color", type, ACCENT)
		t.set_color("font_disabled_color", type, font_disabled)
		t.set_color("icon_normal_color", type, FONT)
		t.set_color("icon_pressed_color", type, ACCENT)
		t.set_color("icon_hover_pressed_color", type, ACCENT)
		t.set_color("icon_disabled_color", type, font_disabled)
	t.set_constant("h_separation", "Button", 6)

	# Flat buttons for tool bars, main-screen buttons and bottom-panel buttons.
	for variation in ["FlatButton", "MainScreenButton", "BottomPanelButton", "RunBarButton"]:
		t.set_type_variation(variation, "Button")
		t.set_stylebox("normal", variation, _empty(5))
		t.set_stylebox("hover", variation, _box(Color(1, 1, 1, 0.07), 5))
		t.set_stylebox("pressed", variation, _box(Color(ACCENT, 0.18), 5))
		t.set_stylebox("hover_pressed", variation, _box(Color(ACCENT, 0.25), 5))
		t.set_stylebox("disabled", variation, _empty(5))
	t.set_stylebox("normal", "RunBarButton", _empty(6))
	t.set_type_variation("RunBar", "PanelContainer")
	t.set_stylebox("panel", "RunBar", _box(dark1, 2, RADIUS))

	# Text fields.
	var field := _box(dark1, 6, RADIUS, line, 1)
	var field_focus := _box(dark1, 6, RADIUS, ACCENT, 1)
	for type in ["LineEdit", "TextEdit", "CodeEdit"]:
		t.set_stylebox("normal", type, field)
		t.set_stylebox("focus", type, field_focus)
		t.set_stylebox("read_only", type, _box(_dark(0.15), 6, RADIUS, line, 1))
		t.set_color("caret_color", type, FONT)
		t.set_color("selection_color", type, sel)
		t.set_color("font_placeholder_color", type, Color(FONT, 0.4))
		t.set_color("font_uneditable_color", type, font_dim)
	t.set_font("font", "CodeEdit", mono)
	t.set_font_size("font_size", "CodeEdit", 14)
	t.set_stylebox("normal", "CodeEdit", _box(dark1, 4, 0))
	t.set_stylebox("focus", "CodeEdit", _box(dark1, 4, 0))
	t.set_color("font_color", "CodeEdit", Color("cdcfd2"))
	t.set_color("current_line_color", "CodeEdit", Color(1, 1, 1, 0.05))
	t.set_color("line_number_color", "CodeEdit", Color(FONT, 0.35))
	t.set_color("word_highlighted_color", "CodeEdit", Color(1, 1, 1, 0.07))
	t.set_color("search_result_color", "CodeEdit", Color(ACCENT, 0.2))
	t.set_color("search_result_border_color", "CodeEdit", Color(ACCENT, 0.6))
	t.set_color("brace_mismatch_color", "CodeEdit", Color("ff786b"))
	t.set_color("completion_background_color", "CodeEdit", _light(0.04))
	t.set_color("completion_selected_color", "CodeEdit", sel)

	# Trees and lists (FileSystem, script list, search results).
	var tree_bg := _box(dark1, 4, RADIUS)
	for type in ["Tree", "ItemList"]:
		t.set_stylebox("panel", type, tree_bg)
		t.set_stylebox("focus", type, _empty(0))
		t.set_stylebox("selected", type, _box(sel, 2, 2))
		t.set_stylebox("selected_focus", type, _box(Color(ACCENT, 0.4), 2, 2))
		t.set_stylebox("hovered", type, _box(Color(1, 1, 1, 0.05), 2, 2))
		t.set_color("font_selected_color", type, Color.WHITE)
		t.set_color("font_hovered_color", type, Color.WHITE)
		t.set_color("guide_color", type, Color(1, 1, 1, 0.05))
	t.set_stylebox("cursor", "Tree", _empty(0))
	t.set_stylebox("cursor_unfocused", "Tree", _empty(0))
	t.set_stylebox("cursor", "ItemList", _empty(0))
	t.set_stylebox("cursor_unfocused", "ItemList", _empty(0))
	t.set_color("relationship_line_color", "Tree", Color(1, 1, 1, 0.1))
	t.set_constant("draw_relationship_lines", "Tree", 1)
	t.set_constant("v_separation", "Tree", 2)
	t.set_constant("v_separation", "ItemList", 2)

	# Tabs: the selected tab matches the panel under it and gets an accent line.
	var tab_sel := _box(panel_bg, 6, 0)
	tab_sel.border_color = ACCENT
	tab_sel.border_width_top = 2
	tab_sel.corner_radius_top_left = RADIUS
	tab_sel.corner_radius_top_right = RADIUS
	var tab_un := _box(dark2, 6, 0)
	tab_un.corner_radius_top_left = RADIUS
	tab_un.corner_radius_top_right = RADIUS
	for type in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_selected", type, tab_sel)
		t.set_stylebox("tab_unselected", type, tab_un)
		t.set_stylebox("tab_hovered", type, _box(_light(0.04), 6, RADIUS))
		t.set_stylebox("tab_disabled", type, tab_un)
		t.set_stylebox("tab_focus", type, _empty(0))
		t.set_color("font_selected_color", type, FONT)
		t.set_color("font_unselected_color", type, font_dim)
		t.set_color("font_hovered_color", type, FONT)
	t.set_stylebox("panel", "TabContainer", _box(panel_bg, 6, 0))
	t.set_stylebox("tabbar_background", "TabContainer", _box(dark2, 0, 0))

	# Menus and popups.
	var popup := _box(_light(0.02), 4, RADIUS, line, 1)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", _box(Color(ACCENT, 0.3), 4, 2))
	t.set_stylebox("separator", "PopupMenu", _box(line, 0, 0))
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", font_disabled)
	t.set_color("font_accelerator_color", "PopupMenu", Color(FONT, 0.5))
	t.set_constant("v_separation", "PopupMenu", 6)
	t.set_stylebox("normal", "MenuBar", _empty(6))
	t.set_stylebox("hover", "MenuBar", _box(Color(1, 1, 1, 0.07), 6))
	t.set_stylebox("pressed", "MenuBar", _box(Color(1, 1, 1, 0.1), 6))
	t.set_stylebox("hover_pressed", "MenuBar", _box(Color(1, 1, 1, 0.1), 6))
	t.set_stylebox("disabled", "MenuBar", _empty(6))
	t.set_color("font_hover_color", "MenuBar", Color.WHITE)
	t.set_color("font_pressed_color", "MenuBar", Color.WHITE)
	t.set_stylebox("panel", "TooltipPanel", _box(_light(0.06), 6, RADIUS, line, 1))
	t.set_stylebox("panel", "AcceptDialog", _box(panel_bg, 10, 0))
	t.set_stylebox("embedded_border", "Window", _box(panel_bg, 0, RADIUS))

	# Separators and scroll bars.
	var sep := StyleBoxLine.new()
	sep.color = line
	t.set_stylebox("separator", "HSeparator", sep)
	var vsep := StyleBoxLine.new()
	vsep.color = line
	vsep.vertical = true
	t.set_stylebox("separator", "VSeparator", vsep)
	for type in ["HScrollBar", "VScrollBar"]:
		t.set_stylebox("scroll", type, _empty(0))
		t.set_stylebox("scroll_focus", type, _empty(0))
		t.set_stylebox("grabber", type, _box(Color(1, 1, 1, 0.15), 3, 3))
		t.set_stylebox("grabber_highlight", type, _box(Color(1, 1, 1, 0.25), 3, 3))
		t.set_stylebox("grabber_pressed", type, _box(Color(ACCENT, 0.6), 3, 3))
	for type in ["HSplitContainer", "VSplitContainer"]:
		t.set_constant("separation", type, 6)
	t.set_color("font_color", "TooltipLabel", FONT)

	var err := ResourceSaver.save(t, "res://assets/themes/dark.tres")
	print("theme: ", error_string(err))


func _make_icons() -> void:
	var svg := FileAccess.get_file_as_string("res://assets/graphics/icon.svg")
	var splash := Image.new()
	splash.load_svg_from_string(svg, 2.0)
	print("splash: ", error_string(splash.save_png("res://assets/graphics/splash.png")))
	# An .ico holding PNG images, which Windows reads since Vista.
	var sizes := [16, 24, 32, 48, 64, 128, 256]
	var pngs: Array[PackedByteArray] = []
	for s in sizes:
		var img := Image.new()
		img.load_svg_from_string(svg, s / 256.0)
		pngs.append(img.save_png_to_buffer())
	var ico := PackedByteArray()
	ico.append_array(_u16([0, 1, sizes.size()]))
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		var s: int = sizes[i]
		ico.append_array(PackedByteArray([s % 256, s % 256, 0, 0]))
		ico.append_array(_u16([1, 32]))
		ico.append_array(_u32(pngs[i].size()))
		ico.append_array(_u32(offset))
		offset += pngs[i].size()
	for p in pngs:
		ico.append_array(p)
	var f := FileAccess.open("res://assets/graphics/icon.ico", FileAccess.WRITE)
	f.store_buffer(ico)
	f.close()
	print("icon.ico: ", ico.size(), " bytes")


static func _u16(values: Array) -> PackedByteArray:
	var b := PackedByteArray()
	for v in values:
		b.append(v & 0xff)
		b.append((v >> 8) & 0xff)
	return b


static func _u32(v: int) -> PackedByteArray:
	return PackedByteArray([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff])
