## The Shaders screen (Assets > Shaders): the game's 119 vertex and pixel shaders (Resources\PC\SHADERS), from
## "dcotemod shader". Pick one to read its instructions and change its built-in constants (def cN): four numbers,
## shown as a colour too, since many are colours or colour weights. Replace puts your own compiled shader in its
## place. Changes go into <game>\mods at once; Export Mod Pack carries them.
extends HSplitContainer

const CODE_FONT_SIZE := 14

var _rows := []          # "shader list --json"
var _current := {}       # the selected row
var _loaded := false

var _filter: LineEdit
var _with_defs: CheckBox
var _tree: Tree
var _status: Label
var _title: Label
var _defs_box: VBoxContainer
var _code: TextEdit
var _replace_button: Button
var _compile_button: Button
var _reset_button: Button
var _file_dialog: FileDialog
var _export_dialog: FileDialog
var _export_file_dialog: FileDialog
var _load_dialog: FileDialog
var _export_file_button: Button
var _example: OptionButton
var _compile_source := false
var _target_shader := ""
const EXAMPLES := ["xbox-lightmaps", "xbox-lighting", "xbox-soft"]


func _ready() -> void:
	split_offset = 320
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 240
	add_child(left)
	var bar := HBoxContainer.new()
	left.add_child(bar)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filter, e.g. Sepia"
	_filter.clear_button_enabled = true
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.text_changed.connect(func(_t: String) -> void: _fill())
	bar.add_child(_filter)
	_with_defs = CheckBox.new()
	_with_defs.text = "With Constants"
	_with_defs.tooltip_text = "Only the shaders that have built-in constants to change"
	_with_defs.toggled.connect(func(_on: bool) -> void: _fill())
	bar.add_child(_with_defs)
	_tree = Tree.new()
	_tree.columns = 2
	_tree.column_titles_visible = true
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.set_column_title(0, "Shader")
	_tree.set_column_title(1, "Model")
	_tree.set_column_expand_ratio(0, 3)
	for i in 2:
		_tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.item_selected.connect(_on_selected)
	left.add_child(_tree)
	_status = Label.new()
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(_status)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var head := HBoxContainer.new()
	right.add_child(head)
	_title = Label.new()
	_title.text = "Pick a shader"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_replace_button = Button.new()
	_replace_button.text = "Replace..."
	_replace_button.tooltip_text = "Put your own compiled shader (.vso or .pso of the same kind) in its place"
	_replace_button.pressed.connect(_on_replace)
	head.add_child(_replace_button)
	_compile_button = Button.new()
	_compile_button.text = "Compile Source..."
	_compile_button.tooltip_text = "Build a Direct3D 9 assembly or HLSL source file for the selected shader" + \
			("" if OS.has_feature("windows") else ". This needs Windows: you can still replace a shader with a compiled one")
	_compile_button.pressed.connect(func() -> void: _pick_source(true))
	head.add_child(_compile_button)
	_reset_button = Button.new()
	_reset_button.text = "Reset"
	_reset_button.tooltip_text = "Put the game's shader back"
	_reset_button.pressed.connect(_on_reset)
	head.add_child(_reset_button)
	var profiles := HBoxContainer.new()
	right.add_child(profiles)
	_example = OptionButton.new()
	_example.add_item("Add Xbox example…")
	for label in ["Xbox lightmaps", "Xbox lightmaps and characters", "Xbox lightmaps and softer characters"]:
		_example.add_item(label)
	_example.item_selected.connect(_on_example)
	profiles.add_child(_example)
	var export := Button.new()
	export.text = "Export Shader Pack..."
	export.pressed.connect(func() -> void: _export_dialog.popup_centered_ratio(0.6))
	profiles.add_child(export)
	var files := HBoxContainer.new()
	right.add_child(files)
	_export_file_button = Button.new()
	_export_file_button.text = "Export Compiled File..."
	_export_file_button.tooltip_text = "Save the selected custom replacement by itself"
	_export_file_button.pressed.connect(_pick_export_file)
	files.add_child(_export_file_button)
	var load_pack := Button.new()
	load_pack.text = "Load Shader Pack..."
	load_pack.tooltip_text = "Copy a ZIP's shader changes into this project's working shaders for editing"
	load_pack.pressed.connect(func() -> void: _load_dialog.popup_centered_ratio(0.6))
	files.add_child(load_pack)
	_defs_box = VBoxContainer.new()
	right.add_child(_defs_box)
	_code = TextEdit.new()
	_code.editable = false
	_code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_code.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "monospace"])
	_code.add_theme_font_override("font", mono)
	_code.tooltip_text = "The shader's instructions, read from the game's file (yours when changed). For reading on your own PC"
	right.add_child(_code)
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.modulate = Color(1, 1, 1, 0.7)
	info.text = "Use Export Shader Pack to share just the shader changes. Project > Export Mod Pack can include them alongside other changes. Xbox examples are added to the launcher's Mods library and can be selected under Graphics."
	right.add_child(info)
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_selected.connect(_on_file_chosen)
	add_child(_file_dialog)
	_export_dialog = FileDialog.new()
	_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dialog.filters = PackedStringArray(["*.zip ; Shader pack"])
	_export_dialog.current_file = "My Shader Pack.zip"
	_export_dialog.file_selected.connect(_on_export_shader_pack)
	add_child(_export_dialog)
	_export_file_dialog = FileDialog.new()
	_export_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_file_dialog.file_selected.connect(_on_export_file)
	add_child(_export_file_dialog)
	_load_dialog = FileDialog.new()
	_load_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_load_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_load_dialog.filters = PackedStringArray(["*.zip ; Mod pack"])
	_load_dialog.file_selected.connect(_on_load_pack)
	add_child(_load_dialog)
	export.visible = not Global.explore
	load_pack.visible = not Global.explore
	Global.explore_changed.connect(func(on: bool) -> void:
		export.visible = not on
		load_pack.visible = not on)
	_set_editing()

	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load())
	Global.settings_changed.connect(func(key: String) -> void:
		if key == "game":
			_loaded = false
			if is_visible_in_tree():
				_load())
	Global.explore_changed.connect(func(_on: bool) -> void:
		_set_editing()
		_show_defs())


func _set_editing() -> void:
	var can := not _current.is_empty() and not Global.explore
	_replace_button.visible = not Global.explore
	_compile_button.visible = not Global.explore
	_example.visible = not Global.explore
	_export_file_button.visible = not Global.explore
	_reset_button.visible = not Global.explore
	_replace_button.disabled = not can
	_compile_button.disabled = not can or OS.get_name() != "Windows"
	_example.disabled = not Global.is_game_valid() or OS.get_name() != "Windows"
	_export_file_button.disabled = not can or not _current.get("replaced", false)
	_reset_button.disabled = not can or not _current.get("changed", false)


func _load() -> void:
	if Global.game_dir() == "":
		_status.text = "Choose the game folder first."
		return
	_loaded = true
	_status.text = "Reading the shaders..."
	if not await Global.run_when_free(PackedStringArray(["shader", "list", "--json"]) + Global.game_args(), _on_list, true):
		_loaded = false


func _on_list(code: int, out: String) -> void:
	var start := out.find("[")
	var data = JSON.parse_string(out.substr(start)) if code == 0 and start >= 0 else null
	if not data is Array:
		_status.text = "Could not read the shaders: see Output."
		Global.log_failure(out)
		_loaded = false
		return
	_rows = data
	_fill()


func _fill() -> void:
	var keep := String(_current.get("name", ""))
	_tree.clear()
	var root := _tree.create_item()
	var f := _filter.text.strip_edges().to_lower()
	var shown := 0
	var changed := 0
	for r: Dictionary in _rows:
		if r.get("changed", false):
			changed += 1
		if _with_defs.button_pressed and (r["defs"] as Array).is_empty():
			continue
		if f != "" and not String(r["name"]).to_lower().contains(f):
			continue
		var it := root.create_child()
		it.set_text(0, r["name"])
		it.set_text(1, r["model"])
		it.set_tooltip_text(0, "%s: %s, %d instructions, %d built-in constants%s" % [r["name"], r["model"], int(r["instructions"]),
			(r["defs"] as Array).size(), " (replaced by your own)" if r.get("replaced", false) else ""])
		it.set_metadata(0, r)
		Global.mark_changed(it, r.get("changed", false))
		if r["name"] == keep:
			it.select(0)
			_current = r
		shown += 1
	_status.text = "%d of %d shaders shown, %d changed." % [shown, _rows.size(), changed]
	_set_editing()


func _on_selected() -> void:
	var it := _tree.get_selected()
	if it == null or not it.get_metadata(0) is Dictionary:
		return
	var r: Dictionary = it.get_metadata(0)
	var same := String(_current.get("name", "")) == String(r["name"]) and _code.text != ""
	_current = r
	_title.text = "%s  (%s, %d instructions)%s" % [r["name"], r["model"], int(r["instructions"]),
		"  replaced by your own" if r.get("replaced", false) else ("  changed" if r.get("changed", false) else "")]
	_set_editing()
	_show_defs()
	_inspect()
	if not same:
		_show_code()


func _show_code() -> void:
	var shader := String(_current["name"])
	while Global.is_busy():
		await Global.busy_changed
	Global.run(PackedStringArray(["shader", "show", shader]) + Global.game_args(), func(code: int, out: String) -> void:
		if String(_current.get("name", "")) != shader:
			return
		_code.text = out.strip_edges() if code == 0 else "Could not read it: " + out.strip_edges(), true)


## One row per built-in constant: four numbers, a colour swatch (the numbers as red, green, blue, alpha), the game's
## value, Apply and Reset.
func _show_defs() -> void:
	for c in _defs_box.get_children():
		c.queue_free()
	if not _current.has("defs"):
		return
	var defs: Array = _current["defs"]
	if defs.is_empty():
		var l := Label.new()
		l.text = "No built-in constants: the game sets this shader's numbers while it runs."
		l.modulate = Color(1, 1, 1, 0.6)
		_defs_box.add_child(l)
		return
	if _current.get("replaced", false):
		var l := Label.new()
		l.text = "Replaced by your own shader: Reset to change its constants instead."
		l.modulate = Color(1, 1, 1, 0.6)
		_defs_box.add_child(l)
		return
	for d: Dictionary in defs:
		var row := HBoxContainer.new()
		_defs_box.add_child(row)
		var reg_label := Label.new()
		reg_label.text = String(d["reg"])
		reg_label.custom_minimum_size.x = 36
		row.add_child(reg_label)
		var spins := []
		var value: Array = d["value"]
		var game: Array = d["game"]
		var swatch := ColorPickerButton.new()
		swatch.custom_minimum_size = Vector2(36, 0)
		swatch.edit_alpha = true
		swatch.tooltip_text = "The four numbers as a colour (red, green, blue, alpha), for constants that are colours"
		for k in 4:
			var s := SpinBox.new()
			s.min_value = -100000
			s.max_value = 100000
			s.step = 0.0001
			s.value = float(value[k])
			s.custom_minimum_size.x = 92
			s.tooltip_text = "xyzw"[k] + ": the game's is " + String.num(float(game[k]), 6)
			s.editable = not Global.explore
			s.value_changed.connect(func(_v: float) -> void: _sync_swatch(swatch, spins))
			row.add_child(s)
			spins.append(s)
		_sync_swatch(swatch, spins)
		swatch.disabled = Global.explore
		swatch.color_changed.connect(func(c: Color) -> void:
			for k in 4:
				(spins[k] as SpinBox).set_value_no_signal([c.r, c.g, c.b, c.a][k]))
		row.add_child(swatch)
		# the simple view: one slider that scales the game's four numbers together (x0 to x3)
		var scale_label := Label.new()
		scale_label.custom_minimum_size.x = 48
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 3.0
		slider.step = 0.01
		slider.custom_minimum_size.x = 120
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.editable = not Global.explore
		slider.tooltip_text = "Strength: the game's four numbers times this (1 is the game's). Apply to use it"
		slider.set_value_no_signal(_ratio(value, game))
		scale_label.text = "x%.2f" % slider.value
		slider.value_changed.connect(func(v: float) -> void:
			scale_label.text = "x%.2f" % v
			for k in 4:
				(spins[k] as SpinBox).value = float(game[k]) * v)
		row.add_child(slider)
		row.add_child(scale_label)
		var changed := false
		for k in 4:
			if not is_equal_approx(float(value[k]), float(game[k])):
				changed = true
		var g := Label.new()
		g.text = "game: " + ", ".join(game.map(func(v) -> String: return String.num(float(v), 4)))
		g.modulate = Color(1, 1, 1, 0.5 if not changed else 0.8)
		row.add_child(g)
		if not Global.explore:
			var apply := Button.new()
			apply.text = "Apply"
			apply.tooltip_text = "Write these four numbers into the mods folder's copy of the shader"
			apply.pressed.connect(func() -> void:
				var vals := PackedStringArray()
				for s: SpinBox in spins:
					vals.append(String.num(s.value, 6))
				_run(PackedStringArray(["shader", "def", _current["name"], d["reg"], ",".join(vals)]), "Changed %s of %s." % [d["reg"], _current["name"]]))
			row.add_child(apply)
			var back := Button.new()
			back.text = "Reset to Game Values"
			back.tooltip_text = "Put the game's numbers back in the fields (Apply to use them)"
			back.pressed.connect(func() -> void:
				slider.set_value_no_signal(1.0)
				scale_label.text = "x1.00"
				for k in 4:
					(spins[k] as SpinBox).value = float(game[k]))
			row.add_child(back)


## How many times the game's numbers these are, from the first number the game has that is not 0 (1 when all are 0).
func _ratio(value: Array, game: Array) -> float:
	for k in 4:
		if not is_zero_approx(float(game[k])):
			return clampf(float(value[k]) / float(game[k]), 0.0, 3.0)
	return 1.0


func _sync_swatch(swatch: ColorPickerButton, spins: Array) -> void:
	if spins.size() < 4:
		return
	swatch.color = Color(clampf(spins[0].value, 0, 1), clampf(spins[1].value, 0, 1), clampf(spins[2].value, 0, 1), clampf(spins[3].value, 0, 1))


func _inspect() -> void:
	var defs: Array = _current["defs"]
	var rows := [["Model", String(_current["model"])], ["Instructions", str(int(_current["instructions"]))],
		["Built-in constants", str(defs.size())], ["Changed", "Replaced by your own" if _current.get("replaced", false) else ("Yes" if _current.get("changed", false) else "No")],
		["File", "Resources\\PC\\SHADERS\\" + String(_current["name"]), "dcotemod shader show %s" % _current["name"]]]
	var buttons := []
	if _current.get("changed", false) and not Global.explore:
		buttons.append(["Reset to the Game's Shader", _on_reset, "Remove the mods folder's copy"])
	Global.inspect_info({"title": String(_current["name"]), "sections": [{"name": "Shader", "rows": rows, "buttons": buttons}]}, self)


func _on_replace() -> void:
	_pick_source(false)


func _pick_source(compile_source: bool) -> void:
	if _current.is_empty():
		return
	_target_shader = String(_current["name"])
	_compile_source = compile_source
	_file_dialog.filters = PackedStringArray(["*.hlsl, *.asm, *.vsh, *.psh ; Shader source"] if compile_source else ["*.vso, *.pso ; Compiled shader"])
	_file_dialog.title = ("Compile source for %s" if compile_source else "Replace %s") % _target_shader
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_chosen(path: String) -> void:
	var verb := "compile" if _compile_source else "replace"
	_run(PackedStringArray(["shader", verb, _target_shader, path]), "Updated %s from %s." % [_target_shader, path.get_file()])


func _on_export_shader_pack(path: String) -> void:
	if not path.to_lower().ends_with(".zip"):
		path += ".zip"
	var name := path.get_file().get_basename()
	var args := PackedStringArray(["shader", "export", path, "--name", name, "--author", str(Global.project_value("author", ""))])
	Global.run(args + Global.game_args(), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
		else:
			Global.log_message("Shader pack exported to " + path + ". Import it from the launcher's Mods page."))


func _pick_export_file() -> void:
	_target_shader = String(_current["name"])
	_export_file_dialog.filters = PackedStringArray(["*.%s ; Compiled shader" % _target_shader.get_extension()])
	_export_file_dialog.current_file = _target_shader
	_export_file_dialog.popup_centered_ratio(0.6)


func _on_export_file(path: String) -> void:
	Global.run(PackedStringArray(["shader", "export-file", _target_shader, path]) + Global.game_args(), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
		else:
			Global.log_message(out.strip_edges()))


func _on_load_pack(path: String) -> void:
	if not Global.has_project:
		Global.log_error("Open or create a project before loading a shader pack for editing.")
		return
	var args := PackedStringArray(["pack", "load", path, "--shaders-only"])
	Global.run(args + Global.work_args() + Global.game_args(), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
		else:
			Global.log_message(out.strip_edges())
			_after_change(String(_current.get("name", ""))))


func _on_example(index: int) -> void:
	if index <= 0:
		return
	_example.select(0)
	Global.run(PackedStringArray(["shader", "example", EXAMPLES[index - 1]]) + Global.game_args(), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
		else:
			Global.log_message(out.strip_edges()))


func _on_reset() -> void:
	if _current.is_empty() or not _current.get("changed", false):
		return
	_run(PackedStringArray(["shader", "reset", _current["name"]]), "Put back the game's %s." % _current["name"])


func _run(args: PackedStringArray, done: String) -> void:
	var shader := String(_current["name"])
	Global.run(args + Global.work_args() + Global.game_args(), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
			return
		Global.log_message(done + " It is in the mods folder; Export Mod Pack carries it.")
		_after_change(shader), true)


func _after_change(shader: String) -> void:
	while Global.is_busy():
		await Global.busy_changed
	_current = {"name": shader}
	_code.text = ""
	_load()
	while Global.is_busy():
		await Global.busy_changed
	for r: Dictionary in _rows:
		if r["name"] == shader:
			_current = r
	if _current.has("defs"):
		_on_selected()
