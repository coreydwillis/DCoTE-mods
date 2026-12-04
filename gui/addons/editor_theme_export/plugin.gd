## Saves the theme the Godot editor generates for itself (by the engine's own theme code, editor/themes/*.cpp)
## as a resource, so DCoTE Mod Studio uses exactly the editor's styleboxes, colours, icons and fonts.
## The few names the app's scenes use are then mapped onto the editor's own styles (see _app_variations).
##
## Run it with the editor at 100% display scale; tools/export_editor_theme.ps1 does this with a
## self-contained copy of Godot, so your own editor settings are not touched.
@tool
extends EditorPlugin

const OUT := "res://assets/themes/editor_theme.tres"


func _enter_tree() -> void:
	if OS.get_environment("DCOTE_EXPORT_THEME") == "":
		return
	_export.call_deferred()


func _export() -> void:
	await get_tree().process_frame
	var editor_theme := EditorInterface.get_editor_theme()
	var theme := Theme.new()
	theme.merge_with(editor_theme)  # EditorTheme itself cannot be saved or duplicated
	theme.default_font = editor_theme.get_font("main", "EditorFonts")
	theme.default_font_size = editor_theme.get_font_size("main_size", "EditorFonts")
	theme.default_base_scale = 1.0
	_app_variations(theme, editor_theme)
	var err := ResourceSaver.save(theme, OUT)
	print("editor theme -> ", OUT, ": ", error_string(err), " (", theme.get_type_list().size(), " types, scale ", EditorInterface.get_editor_scale(), ")")
	get_tree().quit()


## The app's own type variations, each set to the editor style that plays the same part in the Godot editor.
static func _app_variations(t: Theme, ed: Theme) -> void:
	var styles := "EditorStyles"
	_panel(t, "EditorBackground", "PanelContainer", ed.get_stylebox("Background", styles))   # behind everything
	_panel(t, "DockPanel", "PanelContainer", ed.get_stylebox("Content", styles))            # the main screen
	_panel(t, "RunBar", "PanelContainer", ed.get_stylebox("LaunchPadNormal", styles))       # run buttons, top right
	_panel(t, "InspectorCategory", "PanelContainer", ed.get_stylebox("bg", "EditorInspectorCategory"))

	t.set_type_variation("HeaderLabel", "Label")
	t.set_font("font", "HeaderLabel", ed.get_font("bold", "EditorFonts"))
	t.set_font_size("font_size", "HeaderLabel", ed.get_font_size("main_size", "EditorFonts"))

	t.set_type_variation("DimLabel", "Label")
	t.set_color("font_color", "DimLabel", ed.get_color("font_disabled_color", "Editor").lerp(ed.get_color("font_color", "Editor"), 0.5))

	# The Output panel and the code editor use the editor's code fonts.
	t.set_type_variation("OutputLog", "RichTextLabel")
	t.set_font("normal_font", "OutputLog", ed.get_font("output_source", "EditorFonts"))
	t.set_font("bold_font", "OutputLog", ed.get_font("output_source_bold", "EditorFonts"))
	t.set_font_size("normal_font_size", "OutputLog", ed.get_font_size("output_source_size", "EditorFonts"))
	t.set_font_size("bold_font_size", "OutputLog", ed.get_font_size("output_source_size", "EditorFonts"))
	t.set_stylebox("normal", "OutputLog", ed.get_stylebox("normal", "LineEdit"))
	t.set_font("font", "CodeEdit", ed.get_font("source", "EditorFonts"))
	t.set_font_size("font_size", "CodeEdit", ed.get_font_size("source_size", "EditorFonts"))


static func _panel(t: Theme, variation: String, base: String, style: StyleBox) -> void:
	t.set_type_variation(variation, base)
	if style:
		t.set_stylebox("panel", variation, style)
