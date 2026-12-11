extends VBoxContainer

@onready var query: LineEdit = $GlobalSearch/Query
@onready var results: ItemList = $Results
@onready var tabs: TabContainer = $Tabs
var _searching := false


func _ready() -> void:
	query.text_changed.connect(_search)
	query.focus_entered.connect(func() -> void: _search(query.text))
	query.text_submitted.connect(func(_text: String) -> void:
		if results.item_count > 0:
			_open_result(0))
	results.item_activated.connect(_open_result)
	results.item_clicked.connect(func(index: int, _at: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT:
			_open_result(index))
	Global.settings_changed.connect(func(key: String) -> void:
		if key in ["game", "work"]:
			query.clear()
			results.hide())


func _search(text: String) -> void:
	results.visible = not text.strip_edges().is_empty()
	if not results.visible:
		results.clear()
		return
	_fill_results()
	if _searching:
		return
	_searching = true
	for pane in tabs.get_children():
		if query.text.strip_edges().is_empty():
			break
		while Global.is_busy():
			await Global.busy_changed
		if not pane._loaded:
			await pane._load()
		while Global.is_busy():
			await Global.busy_changed
		await get_tree().process_frame
		if results.visible:
			_fill_results()
	_searching = false
	if results.visible:
		_fill_results()


func _fill_results() -> void:
	results.clear()
	var text := query.text.strip_edges().to_lower()
	if text.is_empty():
		return
	var game = tabs.get_child(0)
	for section: String in game.GROUPS + ["@Engine Reference"] + game.values.keys():
		if section == "settings":
			continue
		for row: Array in game._rows_for(section):
			if game._matches(row, text):
				_add_result(0, game._list_name(section), str(row[0]).get_file().capitalize(), section, str(row[0]).get_file())
	if Global.has_project and "bodies after death".contains(text):
		_add_result(0, "Game Settings", "Bodies After Death", game.BODIES, "Bodies After Death")
	var difficulty = tabs.get_child(1)
	for row: Dictionary in difficulty._rows:
		var name := str(row.get("label", ""))
		if ("%s %s %s" % [name, row.get("group", ""), row.get("id", "")]).to_lower().contains(text):
			_add_result(1, "Difficulty", name, "", name)
	if tabs.get_tab_count() > 2:
		var tables = tabs.get_child(2)
		for row: Dictionary in tables._rows:
			var name: String = tables._row_name(row)
			if name.to_lower().contains(text):
				_add_result(2, "Tuning Tables", name, "", name)
	if results.item_count == 0:
		results.add_item("Searching…" if _searching else "No matching settings")
		results.set_item_selectable(0, false)


func _add_result(tab: int, group: String, label: String, section: String, local_filter: String) -> void:
	var i := results.add_item("%s  ·  %s" % [group, label])
	results.set_item_metadata(i, [tab, section, local_filter])


func _open_result(index: int) -> void:
	var result = results.get_item_metadata(index)
	if not result is Array:
		return
	var pane = tabs.get_child(result[0])
	tabs.current_tab = result[0]
	match result[0]:
		0:
			pane.changed_only.set_pressed_no_signal(false)
			pane.get_node("%Reference").set_pressed_no_signal(pane._is_reference(result[1]))
			pane.filter_edit.text = result[2]
			pane.filter_edit.placeholder_text = "Filter reference values" if pane._is_reference(result[1]) else "Filter Game Settings"
			pane.current = result[1]
			pane._fill_list()
		1:
			pane.changed_only.set_pressed_no_signal(false)
			pane.filter_edit.text = result[2]
			pane._fill()
		2:
			pane._named.set_pressed_no_signal(false)
			pane._filter.text = result[2]
			pane._fill()
	results.hide()
