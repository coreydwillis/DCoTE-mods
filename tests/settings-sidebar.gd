extends SceneTree
## Run with Godot --headless --path gui --script ../tests/settings-sidebar.gd.

func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	var project_dir := DirAccess.create_temp("dcote-settings-sidebar")
	if project_dir == null:
		printerr("Could not create the test project folder.")
		quit(1)
		return
	var studio := root.get_node("Global")
	studio._work_override = project_dir.get_current_dir()
	studio.has_project = true
	var scene := load("res://src/UI/MainScreens/SettingsScreen/SettingsScreen.tscn") as PackedScene
	var screen := scene.instantiate()
	if not screen.has_method("_fill_list"):
		_fail("Could not load the Game Settings screen.")
		return
	screen.hide()
	root.add_child(screen)
	screen._loaded = true
	screen.values = {
		"settings": [["Player/GodMode", "0", ""], ["Application/Subtitles", "1", ""]],
		"Weapons": [["Pistol/Damage", "10", ""]],
	}
	screen._fill_list()

	var sidebar: ItemList = screen.xml_list
	var body_index := -1
	for i in sidebar.item_count:
		if sidebar.get_item_text(i) == "Bodies After Death":
			body_index = i
	if sidebar.item_count < 3 or body_index < 0:
		_fail("Expected Bodies After Death and other settings groups.")
		return
	var full_count := sidebar.item_count
	var default_color := sidebar.get_item_custom_fg_color(body_index)
	sidebar.select(body_index)
	sidebar.item_selected.emit(body_index)
	var policy: OptionButton = screen.get_node("%BodyPolicy")
	policy.select(1)
	policy.item_selected.emit(1)

	if sidebar.item_count != full_count or sidebar.get_selected_items() != PackedInt32Array([body_index]):
		_fail("Changing the body policy changed the unfiltered sidebar or its selection.")
		return
	for i in sidebar.item_count:
		var color := sidebar.get_item_custom_fg_color(i)
		if i == body_index:
			if color == default_color or not sidebar.get_item_text(i).ends_with("(1)"):
				_fail("The changed body policy should have a highlight and change count.")
				return
		elif color != default_color:
			_fail("Unchanged sidebar labels must inherit the theme color. Got %s for %s." % [color, sidebar.get_item_text(i)])
			return

	var inherit := policy.item_count - 1
	policy.select(inherit)
	policy.item_selected.emit(inherit)
	if sidebar.item_count != full_count or sidebar.get_item_custom_fg_color(body_index) != default_color:
		_fail("Using the launcher setting should remove the highlight and leave the full list.")
		return
	policy.select(1)
	policy.item_selected.emit(1)
	var changed_only: CheckBox = screen.changed_only
	changed_only.button_pressed = true
	if sidebar.item_count != 1 or not sidebar.get_item_text(0).begins_with("Bodies After Death"):
		_fail("Changed Only should show the body policy while it is changed.")
		return
	policy.select(inherit)
	policy.item_selected.emit(inherit)
	if sidebar.item_count != 0:
		_fail("Resetting the only edited policy should clear the filtered list.")
		return
	changed_only.button_pressed = false
	if sidebar.item_count != full_count or sidebar.get_item_custom_fg_color(body_index) != default_color:
		_fail("Clearing Changed Only should restore all categories and the default text color.")
		return
	print("PASS Game Settings sidebar stays readable after changing or resetting Bodies After Death")
	quit()


func _fail(reason: String) -> void:
	printerr(reason)
	quit(1)
