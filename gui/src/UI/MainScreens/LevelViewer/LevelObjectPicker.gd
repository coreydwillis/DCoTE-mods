## Add > Object from This Level Here...: a searchable list of the level's objects and their items (doors, lamps,
## crates, anything the level places), and a copy of the one picked put where the view is looking.
extends ConfirmationDialog

const PropEditor := preload("res://src/UI/MainScreens/LevelViewer/PropEditor.gd")
const ModelPreview := preload("res://src/UI/MainScreens/LevelViewer/ModelPreview.gd")

var viewer: Node
var editor: PropEditor
var at_m := Vector3.ZERO   # where the copy goes: the game's metres, Z up

var _filter: LineEdit
var _list: ItemList
var _ids: Array[String] = []
var _preview: ModelPreview


static func open(v: Node, point_m: Vector3) -> ConfirmationDialog:
	var d = load("res://src/UI/MainScreens/LevelViewer/LevelObjectPicker.gd").new()
	d.viewer = v
	d.editor = v.get("editor")
	d.at_m = point_m
	v.add_child(d)
	d._open()
	return d


func _init() -> void:
	title = "Add an Object from This Level"
	ok_button_text = "Place a Copy Here"
	confirmed.connect(_place)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)


func _open() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var note := Label.new()
	note.text = "A copy of the object or item you pick is placed where the view is looking (%.2f, %.2f, %.2f m), resting on what is there. Move it with the handles afterwards." % [at_m.x, at_m.y, at_m.z]
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 520
	box.add_child(note)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filter: a name, a kind (door, lamp) or a number"
	_filter.clear_button_enabled = true
	_filter.text_changed.connect(func(_t: String) -> void: _fill())
	box.add_child(_filter)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(520, 360)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_activated.connect(func(_i: int) -> void:
		_place()
		hide())
	_list.item_selected.connect(func(i: int) -> void:
		get_ok_button().disabled = false
		_preview.show_node(editor.pivots.get(_ids[i])))
	box.add_child(_list)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(box)
	_preview = ModelPreview.new()
	_preview.custom_minimum_size = Vector2(300, 300)
	h.add_child(_preview)
	add_child(h)
	_fill()
	var scale := get_tree().root.content_scale_factor
	content_scale_factor = scale
	popup_centered(Vector2i(Vector2(940, 560) * scale))
	_filter.grab_focus.call_deferred()


## The level's own objects and items (not copies, rooms or pieces), filtered.
func _fill() -> void:
	_list.clear()
	_ids.clear()
	var words := _filter.text.strip_edges().to_lower().split(" ", false)
	for e: Dictionary in editor.props:
		var id: String = e["id"]
		if id.contains("/") or editor.is_room(id) or editor.is_copy(id) or not editor.pivots.has(id):
			continue
		var text := editor.label(id)
		var line := "%s    %s" % [text, id] if not text.ends_with(id) else text
		var low := line.to_lower()
		var ok := true
		for w in words:
			if not low.contains(w):
				ok = false
				break
		if not ok:
			continue
		var size: Vector3 = e["size"]
		_list.add_item("%s%s   (%.1f x %.1f x %.1f m)" % ["" if e["is_group"] else "    ", line, size.x, size.y, size.z])
		_list.set_item_tooltip(_list.item_count - 1, ("The whole object, with all its items" if e["is_group"] else "One item of object " + id.get_slice(".", 0)))
		_ids.append(id)
	get_ok_button().disabled = _list.get_selected_items().is_empty()


func _place() -> void:
	var sel := _list.get_selected_items()
	if sel.is_empty():
		return
	editor.duplicate_of(_ids[sel[0]], [], at_m)
	queue_free()
