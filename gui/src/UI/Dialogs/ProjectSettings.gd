## Project > Project Settings: the game folder, the work folder and where dcotemod.exe is.
extends AcceptDialog

@onready var edits := {"game": %GameEdit, "work": %WorkEdit, "dcotemod": %ToolEdit}


func _ready() -> void:
	%GameBrowse.pressed.connect(_browse.bind("game", true))
	%WorkBrowse.pressed.connect(_browse.bind("work", true))
	%ToolBrowse.pressed.connect(_browse.bind("dcotemod", false))
	%Detect.pressed.connect(Workflow.detect_game)
	for key in edits:
		var e: LineEdit = edits[key]
		e.text_submitted.connect(_apply.bind(key).unbind(1))
		e.focus_exited.connect(_apply.bind(key))
	confirmed.connect(_apply_all)
	close_requested.connect(_apply_all)
	Global.settings_changed.connect(_on_settings_changed)


func popup_settings() -> void:
	for key in edits:
		edits[key].text = _current(key)
	reset_size()   # fit the content: the window keeps a size it grew to before
	popup_centered()


func _current(key: String) -> String:
	match key:
		"work":
			return Global.work_dir()
		"dcotemod":
			return Global.runner.exe_path
		_:
			return Global.get_setting(key)


func _apply(key: String) -> void:
	var value: String = edits[key].text.strip_edges().replace("\\", "/")
	if value != _current(key):
		Global.set_setting(key, value)


func _apply_all() -> void:
	for key in edits:
		_apply(key)


func _on_settings_changed(key: String) -> void:
	if edits.has(key):
		edits[key].text = _current(key)


func _browse(key: String, is_dir: bool) -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR if is_dir else FileDialog.FILE_MODE_OPEN_FILE
	if not is_dir:
		fd.filters = PackedStringArray(["dcotemod.exe ; dcotemod"])
	var cur := _current(key)
	if cur != "":
		fd.current_dir = cur if is_dir else cur.get_base_dir()
	fd.dir_selected.connect(_picked.bind(key))
	fd.file_selected.connect(_picked.bind(key))
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _picked(value: String, key: String) -> void:
	edits[key].text = value
	_apply(key)
