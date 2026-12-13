## Project > Export Mod Pack: turns your work (changed and new scripts, settings changes, replaced sounds and
## textures, moved props, changed text) into a mod
## pack in <game>\mods\ModPacks\<id>, where the Complete Launcher's Mods tab finds it. Changed scripts are saved
## as small find/replace edits, so the pack holds none of the game's own files.
extends ConfirmationDialog

const SECTION := "pack"
const PackLogo := preload("res://src/Classes/PackLogo.gd")

@onready var name_edit: LineEdit = %PackName
@onready var id_label: Label = %PackId
@onready var version_edit: LineEdit = %Version
@onready var author_edit: LineEdit = %Author
@onready var description_edit: TextEdit = %Description
@onready var new_game: CheckBox = %NewGame
@onready var scripts_box: CheckBox = %IncludeScripts
@onready var settings_box: CheckBox = %IncludeSettings
@onready var sounds_box: CheckBox = %IncludeSounds
@onready var enable_box: CheckBox = %EnableAfter
var levels_box: CheckBox
var ai_box: CheckBox
var textures_box: CheckBox
var shaders_box: CheckBox
@onready var summary: Label = %Summary


func _ready() -> void:
	add_to_group("export_pack")
	# moved props and text, and textures inside the game's packed files: both rebuilt on the player's own copy
	levels_box = CheckBox.new()
	levels_box.text = "Moved props and changed text"
	levels_box.tooltip_text = "Your prop moves and copies (Levels) and changed lines (Text), as numbers and words: the player's dcotemod rebuilds the level files"
	textures_box = CheckBox.new()
	textures_box.text = "Replaced textures"
	textures_box.tooltip_text = "Your pictures for the textures you replaced: the player's dcotemod encodes them into their own copy of the game's files"
	shaders_box = CheckBox.new()
	shaders_box.text = "Changed shaders"
	shaders_box.tooltip_text = "Includes shader constants and compiled replacements from Assets > Shaders"
	for b in [shaders_box, textures_box, levels_box]:
		b.button_pressed = true
		sounds_box.add_sibling(b)
	# AI usage: the author's own answer, asked again here so every pack carries one
	ai_box = CheckBox.new()
	ai_box.text = "AI was used to make art in this mod"
	ai_box.tooltip_text = "Pictures, textures, models, sounds, voices, music or writing made or changed with generative AI"
	var head := Label.new()
	head.text = "AI Usage"
	head.theme_type_variation = &"HeaderLabel"
	enable_box.add_sibling(head)
	head.add_sibling(ai_box)
	var honor: Label = preload("res://src/UI/Dialogs/ProjectSettings.gd").honor_label()
	ai_box.add_sibling(honor)
	get_ok_button().text = "Export"
	confirmed.connect(_export)
	name_edit.text_changed.connect(func(_t: String) -> void: _update())
	if Global.cmd_arg("export-pack") != "":   # testing
		get_tree().create_timer(3.0).timeout.connect(popup_export)


## The folder name for a pack name; the same rule as dcotemod's ModPack.MakeId.
static func make_id(pack_name: String) -> String:
	var out := ""
	for c in pack_name.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
		elif out != "" and not out.ends_with("-"):
			out += "-"
	out = out.trim_suffix("-")
	return out if out != "" else "my-mod"


func popup_export() -> void:
	var pe := get_tree().get_first_node_in_group("prop_editor")
	if pe != null and pe.has_method("flush_moves") and pe.flush_moves(popup_export):
		return   # moves in Levels written first, so the pack has them
	if not Global.has_project:
		Global.log_error("Open or create a project first: Project > New Project or Open Project.")
		return
	if not Global.is_game_valid():
		Global.log_error("Set the game folder first (Project > Project Settings).")
		return
	var c := Global.config
	# the mod's name and details are the project's
	name_edit.text = str(Global.project_value("name", "My Mod"))
	version_edit.text = str(Global.project_value("version", "1.0"))
	author_edit.text = str(Global.project_value("author", ""))
	description_edit.text = str(Global.project_value("description", ""))
	ai_box.button_pressed = str(Global.project_value("ai_art", "")) == "yes"
	new_game.button_pressed = c.get_value(SECTION, "new_game", false)
	enable_box.button_pressed = c.get_value(SECTION, "enable", true)
	var sounds := 0
	var backup := Global.sound_dir().path_join(Global.SOUND_BACKUP)
	if DirAccess.dir_exists_absolute(backup):
		sounds = _count_files(backup)
	var settings := 0
	for n in get_tree().get_nodes_in_group("settings_screen"):
		settings = n.change_count()
	var scripts := Global.modified.values().count("modified")
	scripts_box.text = "Changed scripts (%d)" % scripts
	settings_box.text = "Changed settings (%d)" % settings if settings >= 0 else "Changed settings"
	sounds_box.text = "Replaced sounds (%d)" % sounds
	scripts_box.button_pressed = scripts > 0
	settings_box.button_pressed = true
	sounds_box.button_pressed = sounds > 0
	_update()
	popup_centered(Vector2i(int(680 * Global.ui_scale()), 0))
	name_edit.grab_focus()
	name_edit.select_all()


func _count_files(dir: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		n += 1
	for d in DirAccess.get_directories_at(dir):
		n += _count_files(dir.path_join(d))
	return n


func _update() -> void:
	var id := make_id(name_edit.text)
	var dest := Global.native_path(Global.game_dir().path_join(Global.PACKS_FOLDER).path_join(id))
	id_label.text = id
	var exists := FileAccess.file_exists(dest.path_join("modpack.json"))
	summary.text = ("Replaces the pack in " if exists else "Saved to ") + dest
	summary.tooltip_text = summary.text
	get_ok_button().disabled = name_edit.text.strip_edges() == ""


func _export() -> void:
	var c := Global.config
	Global.set_project_value("name", name_edit.text.strip_edges())
	Global.set_project_value("version", version_edit.text.strip_edges())
	Global.set_project_value("author", author_edit.text.strip_edges())
	Global.set_project_value("description", description_edit.text.strip_edges())
	Global.set_project_value("ai_art", "yes" if ai_box.button_pressed else "no")
	c.set_value(SECTION, "new_game", new_game.button_pressed)
	c.set_value(SECTION, "enable", enable_box.button_pressed)
	c.save(Global.SETTINGS_PATH)
	if not await Workflow.save_scripts_for_build():
		return
	var id := make_id(name_edit.text)
	var args := PackedStringArray(["pack", "export", "--name", name_edit.text.strip_edges(), "--id", id,
		"--version", version_edit.text.strip_edges(), "--author", author_edit.text.strip_edges(),
		"--description", description_edit.text.strip_edges(),
		"--attribution", str(Global.project_value("attribution", "")),
		"--ai-art", "yes" if ai_box.button_pressed else "no",
		"--ai-note", str(Global.project_value("ai_note", "")),
		"--made-with", "DCoTE Mod Studio " + str(ProjectSettings.get_setting("application/config/version"))])
	# the logo from Project Settings: dcotemod checks it again and copies it into the pack
	var logo: String = PackLogo.project_file(Global.work_dir(), str(Global.project_value("logo", "")))
	if logo != "" and PackLogo.check(logo) == "":
		args += PackedStringArray(["--logo", Global.native_path(logo)])
	else:
		args.append("--no-logo")
	if new_game.button_pressed:
		args.append("--new-game")
	if not scripts_box.button_pressed:
		args.append("--no-scripts")
	if not settings_box.button_pressed:
		args.append("--no-settings")
	if not sounds_box.button_pressed:
		args.append("--no-sounds")
	if not levels_box.button_pressed:
		args.append("--no-levels")
	if not textures_box.button_pressed:
		args.append("--no-textures")
	if not shaders_box.button_pressed:
		args.append("--no-shaders")
	Global.run(args + Global.game_args() + Global.work_args(), _on_exported.bind(id))


func _on_exported(code: int, _out: String, id: String) -> void:
	if code != 0:
		Global.log_error("Export failed.")
		return
	Global.log_message("Mod pack exported. The Complete Launcher lists it on its Mods tab.", Global.LogKind.SUCCESS)
	if enable_box.button_pressed:
		Global.run(PackedStringArray(["mods", "enable", id]) + Global.game_args())
