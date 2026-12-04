## The Textures screen: browse the game's textures (levels, objects, menus, fonts), see them large, export them as
## PNG and replace them. dcotemod does the reading and writing (dcotemod texture ...): a replacement is made in the
## original's size and format and written to <game>\mods, so the game's own files stay as they are. Previews are
## converted once into the app's cache folder; they are the game's art, so they stay on this PC.
extends HSplitContainer

const KIND_NAMES := {"level": "Levels", "objects": "Level objects", "common": "Shared objects", "menu": "Menus", "font": "Fonts (view only)"}
const THUMB := 80

var _loaded := false
var _containers: Array = []      # [kind, rel]
var _rel := ""                   # the file shown
var _entries: Array = []         # [{id, w, h, format, mips, size, replaced}]
var _selected := -1              # index into _entries

var filter_edit: LineEdit
var files: Tree
var title_label: Label
var grid: ItemList
var preview: TextureRect
var info_label: Label
var replace_button: Button
var restore_button: Button
var export_button: Button
var status_label: Label
var _file_dialog: FileDialog


func _ready() -> void:
	split_offset = 0
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 170
	add_child(left)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Filter Files"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill_files())
	left.add_child(filter_edit)
	files = Tree.new()
	files.hide_root = true
	files.size_flags_vertical = Control.SIZE_EXPAND_FILL
	files.item_selected.connect(_on_file_selected)
	left.add_child(files)

	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(middle)
	title_label = Label.new()
	title_label.text = "Pick a file on the left."
	title_label.clip_text = true
	middle.add_child(title_label)
	grid = ItemList.new()
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.max_columns = 0
	grid.same_column_width = true
	grid.icon_mode = ItemList.ICON_MODE_TOP
	grid.fixed_icon_size = Vector2i(THUMB, THUMB)
	grid.fixed_column_width = THUMB + 24
	grid.item_selected.connect(_on_texture_selected)
	middle.add_child(grid)
	status_label = Label.new()
	status_label.theme_type_variation = &"DimLabel"
	middle.add_child(status_label)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 250
	side.size_flags_horizontal = Control.SIZE_FILL
	right.add_child(side)
	preview = TextureRect.new()
	preview.custom_minimum_size = Vector2(240, 240)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(preview)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(info_label)
	replace_button = _button(side, "Replace...", "Pick a picture (PNG, JPG, TGA, BMP or WebP). It is resized to this texture's size and saved in its format, in the game's mods folder; the game's own file is not changed", _pick_replacement)
	restore_button = _button(side, "Restore Original", "Remove your replacement, so the game uses its own texture again", _restore)
	export_button = _button(side, "Export PNG...", "Save this texture as a PNG file, for editing", _export)
	_update_side()

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	add_child(_file_dialog)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load_list())
	Global.settings_changed.connect(func(k: String) -> void:
		if k == "game":
			_loaded = false
			if is_visible_in_tree():
				_load_list())


func _button(parent: Control, text: String, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## The runner takes one task at a time: wait for one already going.
func _run(args: PackedStringArray, on_done: Callable) -> void:
	while Global.is_busy():
		await Global.busy_changed
	Global.run(args + Global.game_args(), on_done, true)


func _load_list() -> void:
	if not Global.is_game_valid():
		title_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_loaded = true
	title_label.text = "Reading the list of textures..."
	_run(PackedStringArray(["texture", "list"]), _on_list)


func _on_list(code: int, out: String) -> void:
	_containers.clear()
	if code != 0:
		_loaded = false
		title_label.text = "Could not list the textures. See the Output panel."
		return
	for l in out.split("\n", false):
		var parts := l.strip_edges().split("\t")
		if parts.size() == 2:
			_containers.append([parts[0], parts[1]])
	title_label.text = "Pick a file on the left."
	_fill_files()
	var wanted := Global.cmd_arg("texture-file")   # --texture-file=<rel>: open one (testing)
	if wanted != "":
		_open(wanted.replace("/", "\\"))


static func _label(kind: String, rel: String) -> String:
	var parts := rel.split("\\")
	match kind:
		"level": return parts[1] if parts.size() > 1 else rel
		"objects", "common": return rel.get_file().trim_suffix(".pc.xbd")
	return rel.trim_prefix(parts[0] + "\\")


func _fill_files() -> void:
	files.clear()
	var root := files.create_item()
	var groups := {}
	var f := filter_edit.text.strip_edges()
	for c in _containers:
		var label := _label(c[0], c[1])
		if f != "" and not label.containsn(f):
			continue
		if not groups.has(c[0]):
			var g := files.create_item(root)
			g.set_text(0, KIND_NAMES.get(c[0], c[0]))
			g.set_selectable(0, false)
			g.collapsed = f == "" and c[0] in ["menu", "font"]
			groups[c[0]] = g
		var it := files.create_item(groups[c[0]])
		it.set_text(0, label)
		it.set_tooltip_text(0, c[1])
		it.set_metadata(0, c[1])
		if c[1] == _rel:
			it.select(0)


func _on_file_selected() -> void:
	var it := files.get_selected()
	if it != null and it.get_metadata(0) != null:
		_open(String(it.get_metadata(0)))


func _cache_dir(rel: String) -> String:
	return "user://cache/textures".path_join(rel.replace("\\", "/"))


func _open(rel: String) -> void:
	_rel = rel
	_selected = -1
	grid.clear()
	_update_side()
	title_label.text = rel
	status_label.text = "Reading..."
	_run(PackedStringArray(["texture", "info", rel]), _on_info)


func _on_info(code: int, out: String) -> void:
	_entries.clear()
	if code != 0:
		status_label.text = "Could not read the file. See the Output panel."
		return
	for l in out.split("\n", false):
		var p := l.split("\t")
		if p.size() >= 6:
			_entries.append({"id": int(p[0]), "w": int(p[1]), "h": int(p[2]), "format": p[3], "mips": int(p[4]),
				"size": int(p[5]), "replaced": p.size() > 6 and p[6] == "replaced"})
	var missing := _rel.get_extension().to_lower() != "bmp" and _entries.any(func(e: Dictionary) -> bool:
		return not FileAccess.file_exists(_cache_dir(_rel).path_join("%d.png" % e["id"])))
	if missing:
		status_label.text = "Converting %d texture(s) for viewing (once)..." % _entries.size()
		_convert(PackedStringArray(), _fill_grid)
	else:
		_fill_grid()


## Converts textures of the open file into the preview cache: ids, or all of them if empty.
func _convert(ids: PackedStringArray, then: Callable) -> void:
	var args := PackedStringArray(["texture", "export", _rel, "--out", ProjectSettings.globalize_path(_cache_dir(_rel))])
	if not ids.is_empty():
		args += PackedStringArray(["--ids", ",".join(ids)])
	_run(args, func(_code: int, _out: String) -> void: then.call())


func _image(e: Dictionary) -> Image:
	if _rel.get_extension().to_lower() == "bmp":
		return Image.load_from_file(Global.game_dir().path_join(_rel.replace("\\", "/")))
	return Image.load_from_file(_cache_dir(_rel).path_join("%d.png" % e["id"]))


func _fill_grid() -> void:
	grid.clear()
	var keep := _selected
	for e in _entries:
		var img := _image(e)
		var tex: Texture2D = null
		if img != null and not img.is_empty():
			var t := img.duplicate() as Image
			var s: float = float(THUMB) / maxi(t.get_width(), t.get_height())
			if s < 1.0:
				t.resize(maxi(1, int(t.get_width() * s)), maxi(1, int(t.get_height() * s)), Image.INTERPOLATE_BILINEAR)
			tex = ImageTexture.create_from_image(t)
		var i := grid.add_item("%s%d  %dx%d" % ["* " if e["replaced"] else "", e["id"], e["w"], e["h"]], tex)
		grid.set_item_tooltip(i, "Texture %d: %dx%d %s%s" % [e["id"], e["w"], e["h"], e["format"], "\nReplaced by you" if e["replaced"] else ""])
	var n := _entries.filter(func(e: Dictionary) -> bool: return e["replaced"]).size()
	status_label.text = "%d texture(s)%s. * = replaced by you." % [_entries.size(), (", %d replaced" % n) if n > 0 else ""]
	if keep >= 0 and keep < grid.item_count:
		grid.select(keep)
		_on_texture_selected(keep)
	elif _entries.size() == 1:
		grid.select(0)
		_on_texture_selected(0)


func _on_texture_selected(index: int) -> void:
	_selected = index
	var e: Dictionary = _entries[index]
	var img := _image(e)
	preview.texture = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	_update_side()


func _update_side() -> void:
	var has := _selected >= 0 and _selected < _entries.size()
	var font := _rel.begins_with("Fonts")
	replace_button.disabled = not has or font
	restore_button.disabled = not has or not _entries[_selected]["replaced"]
	export_button.disabled = not has or _rel.get_extension().to_lower() == "bmp"
	if not has:
		preview.texture = null
		info_label.text = ""
		return
	var e: Dictionary = _entries[_selected]
	info_label.text = "Texture %d of %s\n%d x %d, %s, %d mip level(s)%s%s" % [e["id"], _rel.get_file(), e["w"], e["h"],
		e["format"], e["mips"], "\nReplaced by you (in the mods folder)" if e["replaced"] else "",
		"\nFonts can't be replaced here: each goes with a table of letter positions." if font else ""]


func _pick_replacement() -> void:
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.title = "Replace Texture"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.tga, *.bmp, *.webp ; Pictures"])
	_reconnect(_file_dialog.file_selected, _replace_with)
	_file_dialog.popup_centered_ratio(0.6)


func _reconnect(sig: Signal, target: Callable) -> void:
	for c in sig.get_connections():
		sig.disconnect(c["callable"])
	sig.connect(target)


func _replace_with(path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		Global.log_error("Could not read the picture " + path)
		return
	# dcotemod reads 8-bit PNG: hand it the picture in that form
	img.convert(Image.FORMAT_RGBA8)
	var tmp := ProjectSettings.globalize_path("user://cache/replacement.png")
	DirAccess.make_dir_recursive_absolute(tmp.get_base_dir())
	img.save_png(tmp)
	var e: Dictionary = _entries[_selected]
	var args := PackedStringArray(["texture", "replace", _rel, str(e["id"]), tmp])
	if Global.has_project:
		args += PackedStringArray(["--work", Global.work_dir()])
	_run(args, _after_change.bind(e["id"]))


func _restore() -> void:
	var e: Dictionary = _entries[_selected]
	var args := PackedStringArray(["texture", "restore", _rel, str(e["id"])])
	if Global.has_project:
		args += PackedStringArray(["--work", Global.work_dir()])
	_run(args, _after_change.bind(e["id"]))


func _after_change(code: int, _out: String, id: int) -> void:
	if code != 0:
		return
	# the preview cache holds what the game reads: convert this texture again, then reread the list
	_convert(PackedStringArray([str(id)]), func() -> void: _run(PackedStringArray(["texture", "info", _rel]), _on_info))


func _export() -> void:
	var e: Dictionary = _entries[_selected]
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.title = "Export Texture"
	_file_dialog.filters = PackedStringArray(["*.png ; PNG"])
	_file_dialog.current_file = "%s_%d.png" % [_rel.get_file().get_basename().get_basename(), e["id"]]
	_reconnect(_file_dialog.file_selected, func(path: String) -> void:
		var src := ProjectSettings.globalize_path(_cache_dir(_rel).path_join("%d.png" % e["id"]))
		if DirAccess.copy_absolute(src, path) == OK:
			Global.log_message("Saved " + path, Global.LogKind.SUCCESS)
		else:
			Global.log_error("Could not save " + path))
	_file_dialog.popup_centered_ratio(0.6)
