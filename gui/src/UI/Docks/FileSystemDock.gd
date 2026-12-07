## The FileSystem dock: every extracted script (work folder) and every game sound (Pc Sound) in one tree.
## Click selects (the Inspector shows it), double-click opens a script or plays a sound, right-click for more.
extends VBoxContainer

enum Menu { OPEN, PLAY, REPLACE, RESTORE, FIND_USES, SHOW_IN_FILE_MANAGER, COPY_PATH }

const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")
const SCRIPT_ICON := preload("res://assets/graphics/icons/godot/Script.svg")
const SOUND_ICON := preload("res://assets/graphics/icons/godot/AudioStreamOggVorbis.svg")
const FOLDER_COLOR := Color("8da5f3")
const CHANGED_COLOR := Color("ffd07b")

var scripts: PackedStringArray = []  # relative to the work folder
var sounds: PackedStringArray = []   # relative to Pc Sound
var _selected_kind := ""
var _selected_rel := ""

@onready var tree: Tree = %Tree
@onready var filter_edit: LineEdit = %Filter
@onready var changed_only: Button = %ChangedOnly
@onready var context_menu: PopupMenu = %ContextMenu
@onready var filter_timer: Timer = %FilterTimer


func _ready() -> void:
	filter_edit.text_changed.connect(func(_t: String) -> void: filter_timer.start())
	filter_timer.timeout.connect(_fill)
	changed_only.toggled.connect(func(_on: bool) -> void: _fill())
	%Rescan.pressed.connect(rescan)
	tree.item_selected.connect(_on_selected)
	tree.item_activated.connect(_on_activated)
	tree.item_mouse_selected.connect(_on_mouse_selected)
	tree.empty_clicked.connect(func(_p: Vector2, _b: int) -> void: tree.deselect_all())
	context_menu.id_pressed.connect(_on_menu)
	Global.settings_changed.connect(func(k: String) -> void: if k in Global.FOLDER_KEYS: rescan())   # not for every Editor Settings tick
	Global.script_status_changed.connect(_fill)
	Global.sounds_changed.connect(_fill)
	Global.script_open_requested.connect(func(rel: String, _l: int) -> void: reveal("script", rel))
	rescan()


func rescan() -> void:
	scripts.clear()
	sounds.clear()
	var work := Global.work_dir()
	if Global.is_extracted():
		_scan(work, "src", "hfs", scripts)
		if DirAccess.dir_exists_absolute(work.path_join("isolated")):
			for b in DirAccess.get_directories_at(work.path_join("isolated")):
				_scan(work, "isolated/" + b + "/src", "hfs", scripts)
	if Global.game_dir() != "" and DirAccess.dir_exists_absolute(Global.sound_dir()):
		for top in ["SFX", "Voice", "Music"]:
			_scan(Global.sound_dir(), top, "ogg", sounds)
	scripts.sort()
	sounds.sort()
	_fill()


func _scan(root: String, rel_dir: String, ext: String, out: PackedStringArray) -> void:
	var abs_dir := root.path_join(rel_dir)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for f in DirAccess.get_files_at(abs_dir):
		if f.get_extension().to_lower() == ext:
			out.append(rel_dir + "/" + f)
	for d in DirAccess.get_directories_at(abs_dir):
		if d != Global.SOUND_BACKUP:
			_scan(root, rel_dir + "/" + d, ext, out)


func _fill() -> void:
	tree.clear()
	var root := tree.create_item()
	var needle := filter_edit.text.strip_edges().to_lower().replace("\\", "/")
	var only_changed := changed_only.button_pressed
	var expand := needle != "" or only_changed
	var backup := Global.sound_dir().path_join(Global.SOUND_BACKUP)
	var replaced := {}
	if DirAccess.dir_exists_absolute(backup):
		var tmp: PackedStringArray = []
		for top in ["SFX", "Voice", "Music"]:
			_scan(backup, top, "ogg", tmp)
		for r in tmp:
			replaced[r] = true

	var scripts_root := _folder(root, "Scripts", Global.work_dir(), false)
	if not Global.is_extracted():
		_note(scripts_root, "Being copied from the game scripts...")
	var n := 0
	var folders := {}
	for rel in scripts:
		var mark: String = Global.modified.get(rel, "")
		if (needle != "" and not rel.to_lower().contains(needle)) or (only_changed and mark == ""):
			continue
		var it := _file(scripts_root, folders, "s:", rel, SCRIPT_ICON, expand)
		it.set_metadata(0, ["script", rel])
		if mark != "":
			it.set_text(0, it.get_text(0) + ("  (new)" if mark == "new" else "  (*)"))
			Global.mark_changed(it)
		n += 1
	if n == 0 and Global.is_extracted():
		_note(scripts_root, "No matching scripts")

	var sounds_root := _folder(root, "Sounds", Global.sound_dir(), true)
	if sounds.is_empty():
		_note(sounds_root, "Set the game folder: Project > Project Settings")
	n = 0
	for rel in sounds:
		var is_replaced := replaced.has(rel)
		if (needle != "" and not rel.to_lower().contains(needle)) or (only_changed and not is_replaced):
			continue
		var it := _file(sounds_root, folders, "a:", rel, SOUND_ICON, expand)
		it.set_metadata(0, ["sound", rel])
		if is_replaced:
			it.set_text(0, it.get_text(0) + "  (replaced)")
			Global.mark_changed(it)
		n += 1
	if n == 0 and not sounds.is_empty():
		_note(sounds_root, "No matching sounds")
	if _selected_rel != "":
		reveal(_selected_kind, _selected_rel, false)


func _folder(parent: TreeItem, text: String, tooltip: String, collapsed: bool) -> TreeItem:
	var it := tree.create_item(parent)
	it.set_text(0, text)
	it.set_icon(0, FOLDER_ICON)
	it.set_icon_modulate(0, FOLDER_COLOR)
	it.set_tooltip_text(0, tooltip)
	it.set_selectable(0, false)
	it.collapsed = collapsed and filter_edit.text == "" and not changed_only.button_pressed
	return it


func _note(parent: TreeItem, text: String) -> void:
	var it := tree.create_item(parent)
	it.set_text(0, text)
	it.set_custom_color(0, Color(1, 1, 1, 0.45))
	it.set_selectable(0, false)


## Adds a file under its folders (created as needed); key_prefix keeps the scripts and sounds trees apart.
func _file(top: TreeItem, folders: Dictionary, key_prefix: String, rel: String, icon: Texture2D, expand: bool) -> TreeItem:
	var parts := rel.split("/")
	var parent := top
	var acc := key_prefix
	for i in parts.size() - 1:
		acc += parts[i] + "/"
		if not folders.has(acc):
			var f := tree.create_item(parent)
			f.set_text(0, parts[i])
			f.set_icon(0, FOLDER_ICON)
			f.set_icon_modulate(0, FOLDER_COLOR)
			f.set_selectable(0, false)
			f.collapsed = not expand
			folders[acc] = f
		parent = folders[acc]
	var it := tree.create_item(parent)
	it.set_text(0, parts[parts.size() - 1])
	it.set_icon(0, icon)
	it.set_tooltip_text(0, rel)
	return it


## Selects and scrolls to a file, opening its folders.
func _has(kind: String, rel: String) -> bool:
	var it := tree.get_root()
	while it != null:
		var m = it.get_metadata(0)
		if m is Array and m[0] == kind and m[1] == rel:
			return true
		it = it.get_next_in_tree()
	return false


func reveal(kind: String, rel: String, emit := true) -> void:
	if not _has(kind, rel) and (filter_edit.text != "" or changed_only.button_pressed):
		filter_edit.text = ""   # the filter hid it: cleared, so the file opened is in the list
		filter_timer.stop()
		changed_only.set_pressed_no_signal(false)
		_fill()
	var it := tree.get_root()
	while it != null:
		var m = it.get_metadata(0)
		if m is Array and m[0] == kind and m[1] == rel:
			var p := it.get_parent()
			while p != null:
				p.collapsed = false
				p = p.get_parent()
			if emit:
				it.select(0)
			else:
				tree.set_block_signals(true)
				it.select(0)
				tree.set_block_signals(false)
			tree.scroll_to_item(it, true)
			return
		it = it.get_next_in_tree()


func _meta() -> Array:
	var it := tree.get_selected()
	if it == null or not it.get_metadata(0) is Array:
		return []
	return it.get_metadata(0)


func _on_selected() -> void:
	var m := _meta()
	if m.is_empty():
		return
	_selected_kind = m[0]
	_selected_rel = m[1]
	Global.select(m[0], m[1])


func _on_activated() -> void:
	var m := _meta()
	if m.is_empty():
		var it := tree.get_selected()
		if it:
			it.collapsed = not it.collapsed
		return
	if m[0] == "script":
		Global.open_script(m[1])
	else:
		Global.play_sound(m[1])


func _on_mouse_selected(pos: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_RIGHT:
		return
	var m := _meta()
	if m.is_empty():
		return
	context_menu.clear()
	if m[0] == "script":
		context_menu.add_item("Open", Menu.OPEN)
	else:
		context_menu.add_item("Play", Menu.PLAY)
		context_menu.add_item("Replace...", Menu.REPLACE)
		if Global.is_sound_replaced(m[1]):
			context_menu.add_item("Restore Original", Menu.RESTORE)
		context_menu.add_item("Find Scripts That Play It", Menu.FIND_USES)
	context_menu.add_separator()
	context_menu.add_item("Copy Path", Menu.COPY_PATH)
	context_menu.add_item("Show in File Manager", Menu.SHOW_IN_FILE_MANAGER)
	context_menu.position = Vector2i(tree.get_screen_position() + pos)
	context_menu.reset_size()
	context_menu.popup()


func _abs_path(m: Array) -> String:
	return (Global.work_dir() if m[0] == "script" else Global.sound_dir()).path_join(m[1])


func _on_menu(id: int) -> void:
	var m := _meta()
	if m.is_empty():
		return
	match id:
		Menu.OPEN:
			Global.open_script(m[1])
		Menu.PLAY:
			Global.play_sound(m[1])
		Menu.REPLACE:
			get_tree().call_group("inspector", "pick_replacement", m[1])
		Menu.RESTORE:
			Workflow.restore_sound(m[1])
		Menu.FIND_USES:
			Workflow.find_sound_uses(m[1])
		Menu.COPY_PATH:
			DisplayServer.clipboard_set(Global.native_path(_abs_path(m)))
		Menu.SHOW_IN_FILE_MANAGER:
			Global.show_in_file_manager(_abs_path(m))
