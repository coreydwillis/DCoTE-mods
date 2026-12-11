## The Difficulty main screen: the numbers in the shared scripts that decide how hard the game is (the player's
## damage multiplier, how much each difficulty changes the enemies, each enemy class's stats, the AI's senses),
## with ready-made presets. It runs "dcotemod tune", which edits the work folder's scripts, so Build, Install
## and Export Mod Pack pick the changes up like any other script edit. A second tab edits the tuning tables.
extends VBoxContainer

const CHANGED_COLOR := Color("ffd07b")
const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")

var _rows := []      # Array of Dictionary from "tune list --json"
var _presets := []
var _loaded := false
var _filling := false

@onready var tree: Tree = %Values
@onready var preset_menu: OptionButton = %Preset
@onready var preset_info: Label = %PresetInfo
@onready var filter_edit: LineEdit = %Filter
@onready var changed_only: CheckBox = %ChangedOnly
@onready var status_label: Label = %Status


func _ready() -> void:
	tree.set_column_title(0, "Setting")
	tree.set_column_title(1, "Value")
	tree.set_column_title(2, "Game Value")
	tree.set_column_title(3, "What It Does")
	tree.set_column_expand_ratio(0, 3)
	tree.set_column_expand_ratio(1, 1)
	tree.set_column_expand_ratio(2, 1)
	tree.set_column_expand_ratio(3, 4)
	tree.set_column_clip_content(3, true)
	for i in 4:
		tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
	tree.item_edited.connect(_on_item_edited)
	preset_menu.item_selected.connect(_on_preset_selected)
	%ApplyPreset.pressed.connect(_apply_preset)
	%ResetValue.pressed.connect(_reset_selected)
	%ResetAll.pressed.connect(_reset_all)
	%Reload.pressed.connect(_load)
	tree.item_selected.connect(_inspect)
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill())
	changed_only.toggled.connect(func(_on: bool) -> void: _fill())
	Global.settings_changed.connect(_on_settings_changed)
	Global.script_status_changed.connect(_on_scripts_changed)
	Global.busy_changed.connect(func(_busy: bool) -> void: _update_editing())
	visibility_changed.connect(_on_visibility_changed)
	if get_parent() is TabContainer:
		_add_tables.call_deferred(get_parent())
	else:
		_make_tabs()
	_update_editing()


## Two tabs: the script values above, and the tuning tables (TablesPanel), which live in common.xbd instead.
func _make_tabs() -> void:
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var values := VBoxContainer.new()
	values.name = "Difficulty Values"
	for c in get_children():
		c.reparent(values)
	add_child(tabs)
	tabs.add_child(values)
	_add_tables(tabs)


func _add_tables(tabs: TabContainer) -> void:
	var tables := TablesPanel.new()
	tables.name = "Tuning Tables"
	tabs.add_child(tables)
	tabs.set_tab_tooltip(tabs.get_tab_idx_from_control(tables), "Curves for fall damage, recoil, aiming, stamina, bleeding, gamma and camera shakes")


func _on_visibility_changed() -> void:
	if is_visible_in_tree() and not _loaded:
		_load()


func _on_settings_changed(key: String) -> void:
	if key == "game" or key == "work":
		_loaded = false
		if is_visible_in_tree():
			_load()


## Scripts may have been edited by hand, restored or re-extracted: read the values again (now if the screen shows).
func _on_scripts_changed() -> void:
	_loaded = false
	if not is_visible_in_tree():
		return
	while Global.is_busy():
		await Global.busy_changed
	if not _loaded:
		_load()


func _load() -> void:
	if not Global.is_extracted():
		status_label.text = "The game's scripts are still being copied into the project: these values live in them."
		tree.clear()
		return
	_loaded = true
	status_label.text = "Reading the values from the scripts..."
	if not await Global.run_when_free(PackedStringArray(["tune", "list", "--json"]) + Global.work_args() + Global.game_args(), _on_list, true):
		_loaded = false


func _on_list(code: int, out: String) -> void:
	var start := out.find("{")
	var data = JSON.parse_string(out.substr(start)) if code == 0 and start >= 0 else null
	if not data is Dictionary:
		status_label.text = "Could not read the values: see Output."
		Global.log_failure(out)
		_loaded = false
		return
	_rows = data.get("tunables", [])
	_presets = data.get("presets", [])
	var keep := preset_menu.selected
	preset_menu.clear()
	for p in _presets:
		preset_menu.add_item(p["name"])
		preset_menu.set_item_metadata(preset_menu.item_count - 1, p)
	preset_menu.select(clampi(keep, 0, preset_menu.item_count - 1))
	_on_preset_selected(preset_menu.selected)
	_fill()


func _changed(row: Dictionary) -> bool:
	return row["value"] != null and row["original"] != null and not is_equal_approx(float(row["value"]), float(row["original"]))


func _text(row: Dictionary, v) -> String:
	if v == null:
		return "?"
	if row.get("integer", false):
		return str(int(v))
	return String.num(float(v), 6)


func _fill() -> void:
	_filling = true
	tree.clear()
	var root := tree.create_item()
	var f := filter_edit.text.strip_edges().to_lower()
	var groups := {}
	for row: Dictionary in _rows:
		var changed := _changed(row)
		if changed_only.button_pressed and not changed:
			continue
		if f != "" and not (String(row["label"]).to_lower().contains(f) or String(row["group"]).to_lower().contains(f)
				or String(row["id"]).contains(f)):
			continue
		var g: TreeItem = groups.get(row["group"])
		if g == null:
			g = root.create_child()
			g.set_text(0, row["group"])
			g.set_icon(0, FOLDER_ICON)
			g.set_selectable(0, false)
			for c in range(1, 4):
				g.set_selectable(c, false)
			groups[row["group"]] = g
		var it := g.create_child()
		it.set_text(0, row["label"])
		it.set_tooltip_text(0, "%s\n%s" % [row["id"], row["description"]])
		it.set_cell_mode(1, TreeItem.CELL_MODE_RANGE)
		var step := 1.0 if row.get("integer", false) else (0.01 if float(row["max"]) > 10 else 0.001)
		it.set_range_config(1, float(row["min"]), float(row["max"]), step)
		it.set_range(1, float(row["value"]) if row["value"] != null else 0.0)
		it.set_editable(1, row["value"] != null)
		it.set_text(2, _text(row, row["original"]))
		it.set_text(3, row["description"])
		it.set_tooltip_text(3, row["description"])
		it.set_metadata(0, row)
		_mark(it, changed)
	_filling = false
	_update_status()


func _mark(it: TreeItem, changed: bool) -> void:
	Global.mark_changed(it, changed)


func _on_item_edited() -> void:
	if _filling:
		return
	var it := tree.get_edited()
	if it == null or not it.get_metadata(0) is Dictionary:
		return
	var row: Dictionary = it.get_metadata(0)
	var v := it.get_range(1)
	if row["value"] != null and is_equal_approx(v, float(row["value"])):
		return
	_run_tune(PackedStringArray(["set", row["id"], String.num(v, 6)]), "Set %s to %s." % [row["label"], _text(row, v)])


## The selected value in the Inspector: what it is, where it lives, its range, and a reset.
func _inspect() -> void:
	var it := tree.get_selected()
	if it == null or not it.get_metadata(0) is Dictionary:
		return
	var row: Dictionary = it.get_metadata(0)
	var rows := [["Value", _text(row, row["value"])], ["Game value", _text(row, row["original"])],
		["Changed", "Yes" if _changed(row) else "No"], ["Range", "%s to %s" % [_text(row, row["min"]), _text(row, row["max"])]],
		["Whole numbers", "Yes" if row.get("integer", false) else "No"], ["Group", str(row["group"])],
		["Id", str(row["id"]), "The name dcotemod tune uses: dcotemod tune set %s <value>" % row["id"]]]
	var steps := String(row["difficulty"]) if row.get("difficulty") is String else ""   # said here once, not in every row
	if steps != "":
		rows.append(["Difficulty", "Steps change it" if steps.begins_with("The value on Normal") else "Same on all", steps])
	for k in ["script", "file", "where"]:
		if row.has(k):
			rows.append([k.capitalize(), str(row[k])])
	var buttons := []
	if _changed(row):
		buttons.append(["Reset to the Game's Value", _reset_selected, "Put the game's value back in the script"])
	Global.inspect_info({"title": "%s: %s" % [row["group"], row["label"]] if row["group"] != "Player" else str(row["label"]), "sections": [
		{"name": "Difficulty Value", "rows": rows, "buttons": buttons},
		{"name": "About", "text": str(row["description"]) + ("\n\n" + steps if steps != "" else "")}]}, self)


func _reset_selected() -> void:
	var it := tree.get_selected()
	if it == null or not it.get_metadata(0) is Dictionary:
		return
	var row: Dictionary = it.get_metadata(0)
	if _changed(row):
		_run_tune(PackedStringArray(["reset", row["id"]]), "Reset %s." % row["label"])


func _reset_all() -> void:
	var n := _rows.filter(_changed).size()
	if n == 0:
		return
	Global.confirm.call("Put all %d changed values back to the game's?" % n, "Reset",
		_run_tune.bind(PackedStringArray(["reset", "--all"]), "Reset every value."))


func _on_preset_selected(i: int) -> void:
	if i < 0 or i >= preset_menu.item_count:
		preset_info.text = ""
		return
	preset_info.text = preset_menu.get_item_metadata(i)["description"]


func _apply_preset() -> void:
	var i := preset_menu.selected
	if i < 0:
		return
	var p: Dictionary = preset_menu.get_item_metadata(i)
	Global.confirm.call("Apply %s? It starts from the game's values, so it replaces the changes made here." % p["name"],
		"Apply", _run_tune.bind(PackedStringArray(["preset", p["id"]]), "Applied %s." % p["name"]))


func _run_tune(args: PackedStringArray, done_text: String) -> void:
	if Global.is_busy():
		_fill()
		return
	var full := PackedStringArray(["tune"]) + args + Global.work_args() + Global.game_args()
	status_label.text = "Saving difficulty changes…"
	Global.run(full, func(code: int, out: String) -> void:
		if code != 0:
			Global.log_failure(out)
		else:
			Global.log_message(done_text + " Build and Install, or Export Mod Pack, to use it.")
		Global.refresh_script_status()
		_load(), true)


func _update_editing() -> void:
	var busy := Global.is_busy()
	tree.mouse_filter = Control.MOUSE_FILTER_IGNORE if busy else Control.MOUSE_FILTER_STOP
	tree.focus_mode = Control.FOCUS_NONE if busy else Control.FOCUS_ALL
	for button: BaseButton in [%Preset, %ApplyPreset, %ResetValue, %ResetAll, %Reload]:
		button.disabled = busy


func _update_status() -> void:
	var n := _rows.filter(_changed).size()
	status_label.text = "%d values, %d changed. They are script edits: Build and Install to play them, or Project > Export Mod Pack." % [_rows.size(), n]
