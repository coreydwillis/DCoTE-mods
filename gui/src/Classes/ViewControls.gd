## The Controls toggle every 3D view has (Levels, Models, Characters): it shows or hides the mouse and key help
## drawn over the view. It is one setting, so turning it off in one view turns it off in all of them.
extends RefCounted

const KEY := "viewer_controls"
const TIP := "Show or hide the mouse and key help over the 3D view (one setting for Levels, Models and Characters)"
## The help of the Models and Characters views (Levels has its own, with the prop tools).
const HELP := "Middle mouse: orbit, Shift + middle: pan, wheel: zoom, F: frame\nRight mouse: look, W A S D Q E: fly (Shift faster)"


static func shown() -> bool:
	return Global.get_flag(KEY, true)


## A Controls toggle button for a view's toolbar, kept in step with the other views' toggles.
static func toggle() -> Button:
	var b := Button.new()
	b.text = "Controls"
	b.toggle_mode = true
	b.button_pressed = shown()
	b.tooltip_text = TIP
	b.toggled.connect(func(on: bool) -> void:
		if on != shown():
			Global.set_flag(KEY, on))
	Global.settings_changed.connect(func(key: String) -> void:
		if key == KEY and is_instance_valid(b):
			b.set_pressed_no_signal(shown()))
	return b


## The help text over a view's top left corner (as in Levels), shown while the toggle is on.
static func overlay(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_font_size_override("font_size", 13)
	l.visible = shown()
	Global.settings_changed.connect(func(key: String) -> void:
		if key == KEY and is_instance_valid(l):
			l.visible = shown())
	return l
