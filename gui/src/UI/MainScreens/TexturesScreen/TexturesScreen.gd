## The Textures screen: browse the game's textures (levels, objects, menus, fonts), see them large, export them as
## PNG and replace them. dcotemod does the reading and writing (dcotemod texture ...): a replacement is made in the
## original's size and format and written to <game>\mods, so the game's own files stay as they are. Previews are
## converted once into the app's cache folder; they are the game's art, so they stay on this PC.
extends HSplitContainer

const GROUP_NAMES := {"common": "Shared", "menu": "Menus", "font": "Fonts (view only)"}
const PART_NAMES := {"objects": "Characters and props", "level": "Scenery"}
const THUMB := 80          # the thumbnails' size before you pick one with the slider under the grid
const THUMB_MIN := 48
const THUMB_MAX := 256
const CHANGED_COLOR := Color("ffd07b")   # what you changed, as on the Sounds screen
enum Show { ALL, CHARACTERS, PROPS, UNUSED, SCREENS, WRITING }
## the Show filters that need the texture scan ([] = any texture with writing)
const SCAN_SHOWS := {Show.WRITING: []}
const TextureInfo := preload("res://src/Classes/TextureInfo.gd")
const LoreDb := preload("res://src/Classes/LoreDb.gd")

var _loaded := false
var _containers: Array = []      # [kind, rel]
var _rel := ""                   # the file shown (in a folder's view, the picked texture's file)
var _group_files := PackedStringArray()   # a folder's files when a folder is shown, else empty
var _group_token := 0             # bumped when what is shown changes, so a folder still loading stops
var _preview_scope := ""
var _preview_revision := 0
var _group_done := true           # the folder's files are all read
var _all_open := false            # several files are shown (the Place and Part filters): files a filter brings back are read in
var _entries: Array = []         # [{id, w, h, format, mips, size, replaced, rel}]
var _selected := -1              # index into _entries
var _users := {}                 # texture id -> [[kind, level, label], ...] for the open file
var _changed := {}               # file -> number of its textures you replaced (dcotemod texture changed)
var _index := {}                 # file -> {texture id -> [[kind, level, label], ...]} (dcotemod texture index)
var _shown: Array[int] = []      # grid row -> index into _entries (the filter hides some)
var _pick_id := -1               # a texture to pick once its file is read (Main Menu Picture)
const MENU_FILE := "Resources\\Xbox\\common.pc.xbd"
const MENU_ID := 54              # the main menu background in common.pc.xbd (dcotemod texture index names it)

var filter_edit: LineEdit
var place_option: OptionButton    # where: All Places, a level, Shared, Menus, Fonts (item metadata: _place_key)
var part_option: OptionButton     # a level's Scenery or its Characters and Props (metadata: the file kind, "" both)
var title_label: Label
var grid: ItemList
var preview: TextureRect
var status_label: Label
var show_option: OptionButton
var changed_only: CheckBox
var character_option: OptionButton
var category_option: OptionButton   # the texture scan's categories (TextureInfo.CATEGORIES), item metadata the id
var user_chip: Button
var _user_filter := ""          # only textures a model whose name has this uses (set by the Models screen)
var _big: Window
var thumb_slider: HSlider
var _thumb := THUMB          # the thumbnails' size (kept between runs)
var _thumb_built := 0        # the size the grid's pictures were made at: larger ones are drawn smaller
var _regrid: Timer           # remakes the pictures a moment after the slider grows them
var _file_dialog: FileDialog
var details: Tree            # the Details view: one row per texture, with its kind, writing and Lore
var details_check: CheckButton
var _refilter_timer: Timer   # a search is applied a moment after the typing stops
# The grid is filled a few rows a frame, and its pictures are read on worker threads, so a large view (All
# Textures) can be scrolled and filtered while it fills.
var _fill_token := 0          # bumped by each new fill: pictures read for an older one only go to the cache
var _fill_k := 0              # the next entry the grid has not looked at
var _fill_keep := -1          # the entry to select once the fill is done
var _fill_settled := true     # the fill's selection and status are done
var _thumbs := {}             # "rel|id" -> Texture2D made at _thumbs_size
var _thumbs_size := 0
var _icon_rows: Array[int] = []   # grid rows still waiting for their picture, in order
var _icon_jobs := {}          # job number -> WorkerThreadPool task id
var _icon_job := 0
var _icon_mutex := Mutex.new()
var _icon_done: Array = []    # [job, token, row, key, Image] from the workers
var _detail_items: Array = [] # grid row -> its Details row
var _longest_frame_ms := 0    # while the grid fills (tests print it)
const FILL_BUDGET_USEC := 6000
const ICON_WORKERS := 4


func _ready() -> void:
	add_to_group("textures_screen")
	split_offset = 0
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(middle)
	# where the textures are: a place and a part of it (the files they are read from), then what they are
	var where := HBoxContainer.new()
	middle.add_child(where)
	place_option = OptionButton.new()
	place_option.tooltip_text = "Where the textures are: one level, the shared files, the menus or the fonts, or All Places for every file at once (the first time, each file is made viewable once, which takes a while). The numbers count the textures that pass the filters"
	place_option.item_selected.connect(func(_i: int) -> void:
		Global.set_kept("textures", "place", _place())
		_fill_places()
		_open_selection())
	_narrow(place_option)
	place_option.size_flags_stretch_ratio = 1.0
	where.add_child(place_option)
	part_option = OptionButton.new()
	part_option.tooltip_text = "A level's scenery (its rooms, NifExport.pc.naf) or its characters and props (its .pc.xbd), or both"
	for x: Array in [["All Parts", ""], ["Scenery", "level"], ["Characters and Props", "objects"]]:
		part_option.add_item(x[0])
		part_option.set_item_metadata(part_option.item_count - 1, x[1])
	part_option.item_selected.connect(func(_i: int) -> void:
		Global.set_kept("textures", "part", _part())
		_fill_places()
		_open_selection())
	_narrow(part_option)
	where.add_child(part_option)
	var menu_button := Button.new()
	menu_button.text = "Main Menu Picture"
	menu_button.tooltip_text = "The picture behind the main menu (texture %d of %s). Replace it with your own: pick Use the Picture's Size when you replace it, so a larger picture stays sharper" % [MENU_ID, MENU_FILE]
	menu_button.pressed.connect(open_menu_picture)
	where.add_child(menu_button)
	var head := HBoxContainer.new()
	middle.add_child(head)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Search names, numbers, files, writing and kinds, e.g. Cultist, 106 or Refinery"
	filter_edit.clear_button_enabled = true
	filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_edit.custom_minimum_size.x = 160   # the window scales it (content_scale_factor)
	_refilter_timer = Timer.new()
	_refilter_timer.one_shot = true
	_refilter_timer.wait_time = 0.2
	_refilter_timer.timeout.connect(_refilter)
	add_child(_refilter_timer)
	filter_edit.text_changed.connect(func(_t: String) -> void: _refilter_timer.start())
	head.add_child(filter_edit)
	show_option = OptionButton.new()
	for t in ["All Textures", "Characters", "Props", "Not Used by a Model", "Menus and Screens", "With Writing"]:
		show_option.add_item(t)
	show_option.tooltip_text = "Only the textures characters or props use, as the Models screen reads them, or the menus and screens (the main menu background, the inventory, the font); or, from the texture scan, those with writing on them. The Place list keeps only the places that have some"
	show_option.item_selected.connect(func(_i: int) -> void: _refilter())
	_narrow(show_option)
	head.add_child(show_option)
	category_option = OptionButton.new()
	category_option.tooltip_text = "What the textures show, from the texture scan: what they look like, the writing read on them, the project's notes and the Lore pages they belong to. A texture can be in more than one. Pick All Places to see one kind across the whole game"
	category_option.item_selected.connect(func(_i: int) -> void: _refilter())
	_narrow(category_option)
	head.add_child(category_option)
	_fill_categories()
	character_option = OptionButton.new()
	character_option.tooltip_text = "Only one character's textures, in every level"
	character_option.add_item("All Characters")
	character_option.set_item_metadata(0, "")
	character_option.item_selected.connect(func(_i: int) -> void: _refilter())
	_narrow(character_option)
	head.add_child(character_option)
	changed_only = CheckBox.new()
	changed_only.text = "Changed Only"
	changed_only.tooltip_text = "Only the files with textures you replaced, and in them only those textures"
	changed_only.toggled.connect(func(_on: bool) -> void: _refilter())
	head.add_child(changed_only)
	var explore_now := func(_on := false) -> void:   # Explore mode: nothing is replaced, so no Changed Only
		changed_only.visible = not Global.explore
		if Global.explore and changed_only.button_pressed:
			changed_only.button_pressed = false
	Global.explore_changed.connect(explore_now)
	explore_now.call()
	user_chip = Button.new()
	user_chip.visible = false
	user_chip.tooltip_text = "Showing only this model's textures. Click to show them all"
	user_chip.pressed.connect(func() -> void: _set_user_filter(""))
	user_chip.clip_text = true
	user_chip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	user_chip.custom_minimum_size.x = 120
	user_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	user_chip.size_flags_stretch_ratio = 0.6
	head.add_child(user_chip)
	title_label = Label.new()
	title_label.text = "Reading the list of textures..."
	title_label.clip_text = true
	title_label.theme_type_variation = &"DimLabel"
	middle.add_child(title_label)
	grid = ItemList.new()
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.max_columns = 0
	grid.same_column_width = true
	grid.icon_mode = ItemList.ICON_MODE_TOP
	_thumb = clampi(int(Global.get_kept("textures", "thumb", THUMB)), THUMB_MIN, THUMB_MAX)
	if Global.cmd_arg("texture-thumb") != "":   # --texture-thumb=N: start at that size (testing)
		_thumb = clampi(int(Global.cmd_arg("texture-thumb")), THUMB_MIN, THUMB_MAX)
	grid.fixed_icon_size = Vector2i(_thumb, _thumb)
	grid.fixed_column_width = _thumb + 70
	grid.max_text_lines = 2
	grid.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	grid.item_selected.connect(_on_texture_selected)
	grid.item_activated.connect(func(row: int) -> void:   # double click or Enter: the same as View Large
		_on_texture_selected(row)
		_view_large())
	grid.gui_input.connect(_on_grid_input)
	middle.add_child(grid)
	details = Tree.new()
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.visible = false
	details.hide_root = true
	details.columns = 5
	details.column_titles_visible = true
	details.select_mode = Tree.SELECT_ROW
	for c in 5:
		details.set_column_title(c, ["Texture", "Size", "Kind", "Writing", "About"][c])
		details.set_column_expand(c, c >= 3 or c == 0)
		details.set_column_clip_content(c, true)
	details.set_column_custom_minimum_width(0, 170)
	details.set_column_custom_minimum_width(1, 80)
	details.set_column_custom_minimum_width(2, 96)
	details.set_column_custom_minimum_width(3, 200)
	details.set_column_custom_minimum_width(4, 160)
	details.set_column_expand_ratio(3, 2)
	details.item_selected.connect(func() -> void:
		var it := details.get_selected()
		if it != null:
			var row := int(it.get_metadata(0))
			if row < grid.item_count:
				grid.select(row)
			_on_texture_selected(row))
	details.item_activated.connect(_view_large)
	middle.add_child(details)
	var foot := HBoxContainer.new()
	middle.add_child(foot)
	status_label = Label.new()
	status_label.theme_type_variation = &"DimLabel"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	foot.add_child(status_label)
	# the thumbnails' size: drawn at once, the pictures remade a moment later when they grow
	var size_label := Label.new()
	size_label.text = "Size"
	size_label.theme_type_variation = &"DimLabel"
	foot.add_child(size_label)
	thumb_slider = HSlider.new()
	thumb_slider.min_value = THUMB_MIN
	thumb_slider.max_value = THUMB_MAX
	thumb_slider.step = 8
	thumb_slider.value = _thumb
	thumb_slider.custom_minimum_size.x = 120
	thumb_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thumb_slider.focus_mode = Control.FOCUS_NONE
	thumb_slider.tooltip_text = "The thumbnails' size (also Ctrl + mouse wheel over them). Kept for next time"
	thumb_slider.value_changed.connect(_set_thumb)
	foot.add_child(thumb_slider)
	details_check = CheckButton.new()
	details_check.text = "Details"
	details_check.focus_mode = Control.FOCUS_NONE
	details_check.tooltip_text = "A table instead of thumbnails: each texture's size, kind, the writing read on it and what it is about (Lore). Kept for next time"
	details_check.button_pressed = bool(Global.get_kept("textures", "details", false)) or Global.cmd_arg("texture-details") != ""
	details_check.toggled.connect(func(on: bool) -> void:
		Global.set_kept("textures", "details", on)
		_show_view())
	foot.add_child(details_check)
	_regrid = Timer.new()
	_regrid.one_shot = true
	_regrid.wait_time = 0.25
	_regrid.timeout.connect(func() -> void:
		if _thumb > _thumb_built and not _entries.is_empty():
			_fill_grid())
	add_child(_regrid)

	# the selected texture's preview, details and actions go to the Inspector (_update_side)
	preview = TextureRect.new()
	_update_side()

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	add_child(_file_dialog)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not _loaded:
			_load_list())
	Global.settings_changed.connect(func(k: String) -> void:
		if k == "game" or k == "work":
			_refresh_preview_scope())
	Global.project_changed.connect(_refresh_preview_scope)
	Global.explore_changed.connect(func(_on: bool) -> void: _refresh_preview_scope())
	_preview_scope = _preview_key()


func _preview_key() -> String:
	var project_path := Global.work_dir().simplify_path() if Global.has_project and not Global.explore else ""
	return JSON.stringify([Global.game_dir().simplify_path(), project_path]).sha256_text()


func _refresh_preview_scope() -> void:
	var scope := _preview_key()
	if scope == _preview_scope:
		return
	_preview_scope = scope
	_preview_revision += 1
	_group_token += 1
	_loaded = false
	_rel = ""
	_group_files.clear()
	_all_open = false
	_entries.clear()
	_thumbs.clear()
	_selected = -1
	_group_done = false
	_fill_grid()
	_update_side()
	if is_visible_in_tree():
		_load_list()


## The slider under the grid: the thumbnails are drawn at the new size at once; pictures made smaller than it are
## made again a moment after you stop.
func _set_thumb(v: float) -> void:
	_thumb = int(v)
	grid.fixed_icon_size = Vector2i(_thumb, _thumb)
	grid.fixed_column_width = _thumb + 70
	Global.set_kept("textures", "thumb", _thumb)
	if _thumb > _thumb_built:
		_regrid.start()
	grid.ensure_current_is_visible.call_deferred()


## Ctrl + mouse wheel over the grid changes the thumbnails' size, as in a file browser.
func _on_grid_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or not mb.ctrl_pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		thumb_slider.value += 16
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		thumb_slider.value -= 16
	else:
		return
	grid.accept_event()


## A drop-down that may shrink to fit the window, cutting its text short, instead of widening the row.
static func _narrow(o: OptionButton) -> void:
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size.x = 130
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.size_flags_stretch_ratio = 0.5


func _button(parent: Control, text: String, tooltip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## The runner takes one task at a time: wait for one already going.
func _run(args: PackedStringArray, on_done: Callable) -> void:
	var revision := _preview_revision
	while Global.is_busy():
		await Global.busy_changed
	if revision != _preview_revision:
		return
	Global.run(args + Global.game_args(), func(code: int, out: String) -> void:
		if revision == _preview_revision:
			on_done.call(code, out), true)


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
	title_label.text = "Reading which models use each texture..."
	_run(PackedStringArray(["texture", "index"]), _on_index)


func _on_index(code: int, out: String) -> void:
	_index.clear()
	if code == 0:
		for l in out.split("\n", false):
			var p := l.strip_edges().split("\t")
			if p.size() < 5:
				continue
			var file := p[0]
			if not _index.has(file):
				_index[file] = {}
			var id := int(p[1])
			if not _index[file].has(id):
				_index[file][id] = []
			var x := [p[2], p[3], p[4]]
			if not _index[file][id].has(x):   # the same model can name a texture more than once
				_index[file][id].append(x)
		TextureInfo.set_index_text(out)
	_fill_characters()
	_run(PackedStringArray(["texture", "changed"]), _on_changed)


func _on_changed(code: int, out: String) -> void:
	_parse_changed(code, out)
	_after_lists()
	# what each texture looks like and the writing on it: made once (about a minute), then only checked
	TextureInfo.ensure(func() -> void:
		if TextureInfo.is_ready():
			_fill_categories()
			var want := Global.cmd_arg("texture-category")   # --texture-category=<id>: pick a category (testing)
			for i in category_option.item_count:
				if want != "" and String(category_option.get_item_metadata(i)) == want:
					category_option.select(i)
			if want != "":
				var names := PackedStringArray()
				for i in category_option.item_count:
					names.append(category_option.get_item_text(i))
				print("test categories: ", ", ".join(names))
			_fill_places()
			_fill_grid()
			if Global.cmd_arg("texture-all") != "":   # --texture-all=1: All Places (testing)
				_select_meta(place_option, "")
				_select_meta(part_option, "")
				_fill_places()
				_open_selection()
				var search := Global.cmd_arg("texture-search")   # --texture-search=<text>: typed 8 s later (testing)
				if search != "":
					get_tree().create_timer(8.0).timeout.connect(func() -> void:
						filter_edit.text = search
						_refilter()
						print("test search while reading: %d shown, longest frame %d ms" % [_shown.size(), _longest_frame_ms])))


## Opens one texture of a file (Lore pages and the Levels screen link here).
func show_texture(rel: String, id: int) -> void:
	_clear_filters()
	show_option.select(Show.ALL)
	_set_user_filter("", false)
	_pick_id = id
	if not _loaded:
		_load_list()
	if _rel == rel and _group_files.is_empty() and not _entries.is_empty():
		_fill_grid()
	else:
		_open(rel)


func _parse_changed(code: int, out: String) -> void:
	_changed.clear()
	if code == 0:
		for l in out.split("\n", false):
			var file := l.strip_edges().get_slice("|", 0)
			if file != "":
				_changed[file] = _changed.get(file, 0) + 1


func _after_lists() -> void:
	_fill_places()
	if Global.cmd_arg("menu-picture") != "":   # --menu-picture=1: the Main Menu Picture (testing)
		open_menu_picture()
		return
	var wanted := Global.cmd_arg("texture-file")   # --texture-file=<rel>: open one (testing)
	if wanted != "":
		_set_user_filter(Global.cmd_arg("texture-user"), false)   # --texture-user=<name> (testing)
		_open(wanted.replace("/", "\\"))
		return
	if _rel == "" and _group_files.is_empty():
		# the place and part picked last time (the first level the first time)
		var first := ""
		for c in _containers:
			if c[0] == "level" or c[0] == "objects":
				first = _place_key(c[0], c[1])
				break
		_select_meta(place_option, String(Global.get_kept("textures", "place", first)))
		_select_meta(part_option, String(Global.get_kept("textures", "part", "")))
		_fill_places()
		_open_selection()


static func _label(kind: String, rel: String) -> String:
	var parts := rel.split("\\")
	match kind:
		"level": return parts[1] if parts.size() > 1 else rel
		"objects", "common": return rel.get_file().trim_suffix(".pc.xbd")
	return rel.trim_prefix(parts[0] + "\\")


## The level a level file belongs to (01_HOUSE), or "" for menus, fonts and shared files.
static func _level_of(kind: String, rel: String) -> String:
	return _label(kind, rel).to_upper() if kind == "level" or kind == "objects" else ""


## A character's name without its variant ("c0 Cultist Variant #1" -> "Cultist").
static func _base_name(label: String) -> String:
	var n := label.substr(label.find(" ") + 1) if label.find(" ") > 0 else label
	for cut in [" Variant", " #", " - "]:
		var k := n.find(cut)
		if k > 0:
			n = n.left(k)
	return n.strip_edges()


## Fills the Character filter: every character name in the index, with how many textures it has.
func _fill_characters() -> void:
	var keep := String(character_option.get_item_metadata(character_option.selected))
	var counts := {}
	for file in _index:
		for id in _index[file]:
			var seen := {}
			for x in _index[file][id]:
				if x[0] == "character":
					var n := _base_name(String(x[2]))
					if not seen.has(n):
						seen[n] = true
						counts[n] = counts.get(n, 0) + 1
	var names := counts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	character_option.clear()
	character_option.add_item("All Characters")
	character_option.set_item_metadata(0, "")
	for n in names:
		character_option.add_item("%s (%d)" % [n, counts[n]])
		character_option.set_item_metadata(character_option.item_count - 1, n)
		if n == keep:
			character_option.select(character_option.item_count - 1)


func _character() -> String:
	return String(character_option.get_item_metadata(character_option.selected)) if character_option.selected >= 0 else ""


## Whether any filter that needs to know the users is on.
func _narrowed() -> bool:
	return show_option.selected in [Show.CHARACTERS, Show.PROPS, Show.SCREENS] or SCAN_SHOWS.has(show_option.selected) or _category() != "" or _character() != "" or _user_filter != ""


func _category() -> String:
	return String(category_option.get_item_metadata(category_option.selected)) if category_option.selected > 0 else ""


## The Category menu, with how many textures of the game are in each once the scan is read.
func _fill_categories() -> void:
	var keep := _category()
	var counts := {}
	if TextureInfo.is_ready():
		for c in _containers:
			var users: Dictionary = _index.get(c[1], {})
			for id: int in TextureInfo.ids_of(c[1]):
				for cat in TextureInfo.categories_of(c[1], id, users.get(id, [])):
					counts[cat] = counts.get(cat, 0) + 1
	category_option.clear()
	category_option.add_item("All Kinds")
	category_option.set_item_metadata(0, "")
	for c: Array in TextureInfo.CATEGORIES:
		var i := category_option.item_count
		category_option.add_item("%s (%d)" % [c[1], counts[c[0]]] if counts.has(c[0]) else String(c[1]))
		category_option.set_item_metadata(i, c[0])
		category_option.set_item_tooltip(i, c[2])
		category_option.set_item_disabled(i, TextureInfo.is_ready() and not counts.has(c[0]))
		if c[0] == keep:
			category_option.select(i)


func _refilter() -> void:
	_fill_places()
	if _all_open:
		_extend_group(_selected_rels())
	elif _rel != "" and _rel != MENU_FILE and _narrowed() and not _selected_rels().has(_rel):
		_open_selection()   # the open file was filtered away: show what is left
		return
	_fill_grid()


## Whether a texture with these users passes the filters. name is its friendly name, label its file's.
func _passes(u: Array, id: int, name: String, file_label: String, rel := "") -> bool:
	if _user_filter != "" and not u.any(func(x: Array) -> bool: return _is_user(String(x[2]))):
		return false
	var ch := _character()
	if ch != "" and not u.any(func(x: Array) -> bool: return x[0] == "character" and _base_name(String(x[2])) == ch):
		return false
	match show_option.selected:
		Show.CHARACTERS:
			if not u.any(func(x: Array) -> bool: return x[0] == "character"): return false
		Show.PROPS:
			if not u.any(func(x: Array) -> bool: return x[0] == "object"): return false
		Show.UNUSED:
			if not u.is_empty(): return false
		Show.SCREENS:
			if not u.any(func(x: Array) -> bool: return x[0] == "screen"): return false
	if SCAN_SHOWS.has(show_option.selected):
		var kinds: Array = SCAN_SHOWS[show_option.selected]
		if rel == "" or (TextureInfo.writing(rel, id) == "" if kinds.is_empty() else not kinds.has(TextureInfo.kind_of(rel, id))):
			return false
	var cat := _category()
	if cat != "" and (rel == "" or not TextureInfo.categories_of(rel, id, u).has(cat)):
		return false
	var f := filter_edit.text.strip_edges()
	if f != "" and not (file_label.containsn(f) or name.containsn(f) or str(id) == f or (rel != "" and TextureInfo.search_text(rel, id).contains(f.to_lower()))):
		return false
	return true


## How many textures of a file pass the filters: -1 when that can't be told without reading the file (it
## is then listed), 0 hides it.
func _count(kind: String, rel: String) -> int:
	if changed_only.button_pressed:
		return _changed.get(rel, 0)
	var f := filter_edit.text.strip_edges()
	var label := _label(kind, rel)
	var users: Dictionary = _index.get(rel, {})
	# with the scan read, a search or a scan filter counts the file's textures one by one
	if TextureInfo.is_ready() and (SCAN_SHOWS.has(show_option.selected) or _category() != "" or (f != "" and not label.containsn(f) and not _level_of(kind, rel).containsn(f))):
		var m := 0
		for id: int in TextureInfo.ids_of(rel):
			if _passes(users.get(id, []), id, _name_in(users, id), label, rel):
				m += 1
		return m
	if show_option.selected == Show.SCREENS and kind in ["menu", "font"] and _character() == "" and _user_filter == "":
		return -1 if f == "" or label.containsn(f) else 0
	if users.is_empty() or show_option.selected == Show.UNUSED:
		if _narrowed():
			return 0
		return -1 if f == "" or label.containsn(f) or _level_of(kind, rel).containsn(f) else 0
	if not _narrowed() and (f == "" or label.containsn(f)):
		return -1
	var n := 0
	for id in users:
		if _passes(users[id], id, _name_in(users, id), label):
			n += 1
	return n


## A file's place: its level (01_HOUSE), or its kind for the menus, the fonts and the shared files.
static func _place_key(kind: String, rel: String) -> String:
	var level := _level_of(kind, rel)
	return level if level != "" else kind


func _place() -> String:
	return String(place_option.get_item_metadata(place_option.selected)) if place_option.selected >= 0 else ""


func _part() -> String:
	return String(part_option.get_item_metadata(part_option.selected)) if part_option.selected >= 0 else ""


static func _select_meta(o: OptionButton, value: String) -> void:
	for i in o.item_count:
		if String(o.get_item_metadata(i)) == value:
			o.select(i)
			return


## Fills the Place and Part lists: every place, with how many of its textures pass the filters (a place with none
## is greyed out), and which parts the picked place has. * marks a place with textures you replaced.
func _fill_places() -> void:
	var keep := _place()
	var counts := {}     # place -> matching textures (-1: not known until its files are read)
	var parts := {}      # place -> {kind: true} of its files that match
	var order: Array[String] = []
	var changed := {}
	var all_total := 0
	for c in _containers:
		var key := _place_key(c[0], c[1])
		if not order.has(key):
			order.append(key)
		if _changed.has(c[1]):
			changed[key] = true
		var n := _count(c[0], c[1])
		if n == 0:
			continue
		counts[key] = -1 if n < 0 or int(counts.get(key, 0)) < 0 else int(counts.get(key, 0)) + n
		if not parts.has(key):
			parts[key] = {}
		parts[key][c[0]] = true
		all_total = -1 if n < 0 or all_total < 0 else all_total + n
	place_option.clear()
	place_option.add_item("All Places" + (" (%d)" % all_total if all_total > 0 else ""))
	place_option.set_item_metadata(0, "")
	for key in order:
		var name: String = key.capitalize() if not GROUP_NAMES.has(key) else GROUP_NAMES[key]
		var n: int = counts.get(key, 0)
		place_option.add_item(name + (" (%d)" % n if n > 0 else "") + ("  *" if changed.has(key) else ""))
		place_option.set_item_metadata(place_option.item_count - 1, key)
		place_option.set_item_disabled(place_option.item_count - 1, not counts.has(key))
		place_option.set_item_tooltip(place_option.item_count - 1, key + ("\nHas textures you replaced" if changed.has(key) else ""))
	_select_meta(place_option, keep)
	# the parts are a level's two files; the shared files, menus and fonts have one kind each
	var here: Dictionary = parts.get(keep, {}) if keep != "" else {"level": true, "objects": true}
	part_option.disabled = keep != "" and GROUP_NAMES.has(keep)
	for i in part_option.item_count:
		var kind := String(part_option.get_item_metadata(i))
		part_option.set_item_disabled(i, kind != "" and not here.has(kind))


## The files the Place and Part filters pick, that have textures passing the other filters.
func _selected_rels() -> PackedStringArray:
	var out := PackedStringArray()
	var place := _place()
	var part := _part() if not part_option.disabled else ""
	for c in _containers:
		if place != "" and _place_key(c[0], c[1]) != place:
			continue
		if part != "" and c[0] != part:
			continue
		if _count(c[0], c[1]) == 0:
			continue
		out.append(c[1])
	return out


func _selection_title() -> String:
	var place := _place()
	var title: String = "All Places" if place == "" else (place.capitalize() if not GROUP_NAMES.has(place) else GROUP_NAMES[place])
	var part := _part()
	if part != "" and not part_option.disabled:
		title += ", " + PART_NAMES.get(part, part)
	return title


## Shows what the Place and Part filters pick: one file, or all of its files' textures in one grid.
func _open_selection() -> void:
	var rels := _selected_rels()
	if rels.is_empty():
		_group_token += 1
		_all_open = false
		_group_done = true
		_group_files = PackedStringArray()
		_rel = ""
		_entries.clear()
		_selected = -1
		_fill_grid()
		_update_side()
		title_label.text = "%s: no textures pass the filters." % _selection_title()
		return
	if rels.size() == 1:
		if rels[0] != _rel or not _group_files.is_empty():
			_open(rels[0])
		return
	_open_group(rels, _selection_title())
	_all_open = true


## Sets the Place and Part filters to a file's (without opening anything): links from other screens open a file.
func _show_place_of(rel: String) -> void:
	for c in _containers:
		if c[1] == rel:
			_select_meta(place_option, _place_key(c[0], c[1]))
			_select_meta(part_option, c[0] if c[0] == "level" or c[0] == "objects" else "")
			_fill_places()
			return


## The main menu's picture, picked in the shared file (File > Change the Main Menu Picture, the list's first row).
func open_menu_picture() -> void:
	_pick_id = MENU_ID
	if not _loaded:
		_load_list()
	if _rel == MENU_FILE and not _entries.is_empty():
		_fill_grid()
	else:
		_open(MENU_FILE)


## Opens a file with a filter chosen (0 all, 1 characters, 2 props): the Models screen's Inspector links here.
func show_file(rel: String, show: int, user := "") -> void:
	_clear_filters()
	show_option.select(show)
	_set_user_filter(user, false)
	if not _loaded:
		_load_list()
	_open(rel)


## A prop is "o5" (matched exactly); a character by its name ("Cultist" matches "c2 Cultist Variant #1").
func _is_user(label: String) -> bool:
	if _user_filter.begins_with("o") and _user_filter.substr(1).is_valid_int():
		return label == _user_filter
	return label.containsn(_user_filter)


## The filters a link from another screen must not be hidden by: the search, kind, character and Changed Only.
func _clear_filters() -> void:
	filter_edit.text = ""
	_refilter_timer.stop()
	changed_only.set_pressed_no_signal(false)
	for o: OptionButton in [character_option, category_option]:
		if o.item_count > 0:
			o.select(0)


func _set_user_filter(user: String, refill := true) -> void:
	_user_filter = user
	user_chip.text = "Used by %s  x" % ("Object " + user.substr(1) if user.begins_with("o") and user.substr(1).is_valid_int() else user)
	user_chip.visible = user != ""
	if refill:
		_fill_grid()


func _cache_dir(rel: String) -> String:
	return "user://cache/texture-previews".path_join(_preview_scope).path_join(rel.replace("\\", "/"))


## A level's or folder's files, read one after the other into one grid.
func _open_group(rels: PackedStringArray, title: String) -> void:
	_group_token += 1
	_group_files = rels
	_rel = ""
	_selected = -1
	_entries.clear()
	_users = {}
	_group_done = false
	_fill_grid()
	_update_side()
	title_label.text = "%s   (%d files)" % [title, rels.size()]
	_load_group(0, _group_token)


## All Textures with a filter changed: files listed now that it has not read yet are read into it too.
func _extend_group(listed: PackedStringArray) -> void:
	var more := PackedStringArray()
	for rel in listed:
		if not _group_files.has(rel):
			more.append(rel)
	if more.is_empty():
		return
	var start := _group_files.size()
	_group_files.append_array(more)
	title_label.text = "%s   (%d files)" % [_selection_title(), _group_files.size()]
	if _group_done:
		_group_done = false
		_load_group(start, _group_token)


func _load_group(i: int, token: int) -> void:
	if token != _group_token:
		return
	if i >= _group_files.size():
		_group_done = true
		_grow_grid()
		return
	var rel := _group_files[i]
	status_label.text = "Reading %d of %d..." % [i + 1, _group_files.size()]
	_run(PackedStringArray(["texture", "info", rel]), func(code: int, out: String) -> void:
		if token != _group_token:
			return
		var got := _parse_info(out, rel) if code == 0 else []
		var add := func() -> void:
			if token != _group_token:
				return
			_entries.append_array(got)
			_grow_grid()   # the files read so far show at once; the grid keeps scrolling and filtering
			_load_group(i + 1, token)
		var missing := rel.get_extension().to_lower() != "bmp" and got.any(func(e: Dictionary) -> bool:
			return not FileAccess.file_exists(_cache_dir(rel).path_join("%d.png" % e["id"])))
		if missing:
			status_label.text = "Converting %s for viewing (once)..." % rel.get_file()
			_convert(PackedStringArray(), add, rel)
		else:
			add.call())


static func _parse_info(out: String, rel: String) -> Array:
	var got := []
	for l in out.split("\n", false):
		var p := l.split("\t")
		if p.size() >= 6:
			got.append({"id": int(p[0]), "w": int(p[1]), "h": int(p[2]), "format": p[3], "mips": int(p[4]),
				"size": int(p[5]), "replaced": p.size() > 6 and p[6] == "replaced", "rel": rel})
	return got


func _open(rel: String) -> void:
	_show_place_of(rel)
	_group_token += 1
	_all_open = false
	_group_done = true
	_group_files = PackedStringArray()
	_rel = rel
	_selected = -1
	grid.clear()
	_update_side()
	var kind := ""
	for c in _containers:
		if c[1] == rel:
			kind = c[0]
	var level := _level_of(kind, rel)
	title_label.text = ("%s, %s   (%s)" % [level.capitalize(), PART_NAMES.get(kind, ""), rel]) if level != "" else rel
	_users.clear()
	status_label.text = "Reading..."
	_run(PackedStringArray(["texture", "info", rel]), _on_info)


func _on_info(code: int, out: String) -> void:
	_entries.clear()
	if code != 0:
		status_label.text = "Could not read the file. See the Output panel."
		return
	_entries = _parse_info(out, _rel)
	var missing := _rel.get_extension().to_lower() != "bmp" and _entries.any(func(e: Dictionary) -> bool:
		return not FileAccess.file_exists(_cache_dir(_rel).path_join("%d.png" % e["id"])))
	if missing:
		status_label.text = "Converting %d texture(s) for viewing (once)..." % _entries.size()
		_convert(PackedStringArray(), _read_users)
	else:
		_read_users()


## Who uses each texture, from the index, then fill the grid.
func _read_users() -> void:
	_users = _index.get(_rel, {})
	_fill_grid()


func _wanted(e: Dictionary) -> bool:
	if changed_only.button_pressed and not e["replaced"]:
		return false
	var rel: String = e.get("rel", _rel)
	var kind := _kind_of(rel)
	if show_option.selected == Show.SCREENS and kind in ["menu", "font"]:
		var f := filter_edit.text.strip_edges()
		return _user_filter == "" and _character() == "" and (f == "" or rel.containsn(f) or str(e["id"]) == f)
	var users: Dictionary = _index.get(rel, {})
	return _passes(users.get(e["id"], []), e["id"], _name_in(users, e["id"]), _label(kind, rel) + " " + _level_of(kind, rel), rel)


func _kind_of(rel: String) -> String:
	for c in _containers:
		if c[1] == rel:
			return c[0]
	return ""


## A texture's friendly name, from who uses it: the characters ("Cultist Variant #1"), or else a prop and
## who it goes with ("Object 3, with Shot Cultist"); "" when no model uses it.
func _name(id: int) -> String:
	return _name_in(_users, id)


func _name_in(users: Dictionary, id: int) -> String:
	var u: Array = users.get(id, [])
	for x in u:
		if x[0] == "screen":
			return String(x[2])
	var chars := PackedStringArray()
	for x in u:
		if x[0] == "character":
			var n := String(x[2])
			n = n.substr(n.find(" ") + 1) if n.find(" ") > 0 else n
			if not chars.has(n):
				chars.append(n)
	if not chars.is_empty():
		return chars[0] + (" and %d more" % (chars.size() - 1) if chars.size() > 1 else "")
	for x in u:
		if x[0] == "object":
			var w := _with(users, x, id)
			return "Object %s%s" % [String(x[2]).trim_prefix("o"), ", with " + w if w != "" else ""]
	return ""


## Converts textures of the open file into the preview cache: ids, or all of them if empty.
func _convert(ids: PackedStringArray, then: Callable, rel := "") -> void:
	if rel == "":
		rel = _rel
	var args := PackedStringArray(["texture", "export", rel, "--out", ProjectSettings.globalize_path(_cache_dir(rel))])
	if not ids.is_empty():
		args += PackedStringArray(["--ids", ",".join(ids)])
	_run(args, func(_code: int, _out: String) -> void: then.call())


func _image(e: Dictionary) -> Image:
	return Image.load_from_file(_image_path(e))


func _image_path(e: Dictionary) -> String:
	var rel: String = e.get("rel", _rel)
	if rel.get_extension().to_lower() == "bmp":
		return Global.game_dir().path_join(rel.replace("\\", "/"))
	return ProjectSettings.globalize_path(_cache_dir(rel).path_join("%d.png" % e["id"]))


## The scan's word on a texture for a tooltip: its kind and the writing read on it.
static func _scan_text(rel: String, id: int) -> String:
	var k := TextureInfo.kind_of(rel, id)
	if k == "":
		return ""
	var w := TextureInfo.writing(rel, id)
	return "\nKind: %s%s" % [TextureInfo.kind_name(k), ("\nWriting: " + w.replace("\n", " / ")) if w != "" else ""]


## One row of the Details view, for grid row i.
func _details_row(e: Dictionary, i: int, name: String, tex: Texture2D) -> void:
	var rel: String = e.get("rel", _rel)
	var it := details.create_item(details.get_root())
	it.set_metadata(0, i)
	_detail_items.append(it)
	it.set_text(0, ("* " if e["replaced"] else "") + (name if name != "" else "Texture %d" % e["id"]))
	it.set_tooltip_text(0, "Texture %d of %s" % [e["id"], rel])
	if tex != null:
		it.set_icon(0, tex)
		it.set_icon_max_width(0, 32)
	it.set_text(1, "%d x %d" % [e["w"], e["h"]])
	var k := TextureInfo.kind_of(rel, e["id"])
	it.set_text(2, TextureInfo.kind_name(k) if k != "" else "")
	var cats := PackedStringArray()
	for c in TextureInfo.categories_of(rel, e["id"], _users_of(rel, e["id"])):
		cats.append(TextureInfo.category_name(c))
	it.set_tooltip_text(2, TextureInfo.KINDS.get(k, ["", "Not scanned yet"])[1] + ("\nIn: " + ", ".join(cats) if not cats.is_empty() else ""))
	var w := TextureInfo.writing(rel, e["id"])
	it.set_text(3, w.replace("\n", " / "))
	it.set_tooltip_text(3, w if w != "" else "No writing found")
	var about := PackedStringArray()
	var what := String(TextureInfo.note(rel, e["id"]).get("what", ""))
	var ids: Array = TextureInfo.lore_of(rel, e["id"])
	if rel.begins_with("Backgrounds"):
		for x: Array in LoreDb.statues_of_texture(rel, e["id"]):
			what = (what + " " if what != "" else "") + String(x[0]["caption"])
			ids.append_array(x[1])
	for l: String in ids:
		var t := String(LoreDb.get_entry(l).get("title", l))
		if not about.has(t):
			about.append(t)
	it.set_text(4, ", ".join(about) if not about.is_empty() else what)
	it.set_tooltip_text(4, (what + "\n" if what != "" else "") + ("Lore: " + ", ".join(about) if not about.is_empty() else ""))
	if e["replaced"]:
		it.set_custom_color(0, CHANGED_COLOR)


## Who uses a texture (dcotemod texture index): [[kind, level, label], ...].
func _users_of(rel: String, id: int) -> Array:
	return (_index.get(rel, {}) as Dictionary).get(id, [])


func _show_view() -> void:
	details.visible = details_check.button_pressed
	grid.visible = not details_check.button_pressed


func _fill_grid() -> void:
	grid.clear()
	details.clear()
	details.create_item()
	_show_view()
	_shown.clear()
	_detail_items.clear()
	_icon_rows.clear()
	_fill_token += 1
	_fill_keep = _selected
	_fill_k = 0
	_fill_settled = false
	if _thumb > _thumbs_size or _thumbs.size() > 6000:
		_thumbs.clear()
		_thumbs_size = _thumb
	_thumb_built = _thumbs_size
	_grow_grid()


## Looks at the entries the grid has not seen yet: the first rows at once, the rest a few a frame.
func _grow_grid() -> void:
	_fill_more()
	set_process(true)


func _process(delta: float) -> void:
	_longest_frame_ms = maxi(_longest_frame_ms, int(delta * 1000.0))
	var busy := _fill_more()
	busy = _pump_icons() or busy
	if not busy:
		set_process(false)


## Adds rows for a frame's time; true while entries are left. Once all are in (and a folder is all read)
## the selection and status are set.
func _fill_more() -> bool:
	var t0 := Time.get_ticks_usec()
	while _fill_k < _entries.size():
		_add_row(_fill_k)
		_fill_k += 1
		if Time.get_ticks_usec() - t0 > FILL_BUDGET_USEC:
			return true
	if not _fill_settled and _group_done:
		_fill_settled = true
		_settle_grid()
	return false


func _add_row(k: int) -> void:
	var e: Dictionary = _entries[k]
	if not _wanted(e):
		return
	_shown.append(k)
	var rel: String = e.get("rel", _rel)
	var key := "%s|%d" % [rel, e["id"]]
	var tex: Texture2D = _thumbs.get(key)
	var name := _name_in(_index.get(rel, {}), e["id"])
	var note_label := TextureInfo.label(rel, e["id"])
	if name == "" and note_label != "":
		name = note_label
	if name == "" and rel.begins_with("Backgrounds"):
		var carved := LoreDb.statues_of_texture(rel, e["id"])
		if not carved.is_empty():
			name = " and ".join(PackedStringArray(carved.map(func(x: Array) -> String: return String(x[0]["title"]).trim_prefix("The "))))
	var i := grid.add_item("%s%s\n#%d  %dx%d" % ["* " if e["replaced"] else "", name if name != "" else "Texture %d" % e["id"], e["id"], e["w"], e["h"]], tex)
	if e["replaced"]:
		Global.mark_changed_item(grid, i)
	grid.set_item_tooltip(i, "%sTexture %d: %dx%d %s%s%s%s" % [name + "\n" if name != "" else "", e["id"], e["w"], e["h"], e["format"], "\nReplaced by you" if e["replaced"] else "", _users_text(e["id"], 6, rel), _scan_text(rel, e["id"])])
	_details_row(e, i, name, tex)
	if tex == null:
		_icon_rows.append(i)


func _settle_grid() -> void:
	var n := _entries.filter(func(e: Dictionary) -> bool: return e["replaced"]).size()
	status_label.text = "%d texture(s)%s%s. * = replaced by you." % [_entries.size(), (", %d shown" % _shown.size()) if _shown.size() != _entries.size() else "", (", %d replaced" % n) if n > 0 else ""]
	if _selected != _fill_keep and _selected >= 0 and _shown.has(_selected):
		return   # you picked one while the grid filled
	var keep := _fill_keep
	var pick := Global.cmd_arg("texture-pick")   # --texture-pick=<id> (testing)
	if _pick_id >= 0:
		pick = str(_pick_id)
		_pick_id = -1
		keep = -1
	if pick != "" and keep < 0:
		for k in _shown:
			if int(_entries[k]["id"]) == int(pick):
				keep = k
	var row := _shown.find(keep)
	if row >= 0:
		grid.select(row)
		_select_detail(row)
		grid.ensure_current_is_visible.call_deferred()
		_on_texture_selected(row)
	elif _shown.size() == 1:
		grid.select(0)
		_select_detail(0)
		_on_texture_selected(0)
	else:
		_selected = -1
		_update_side()


## Takes the pictures the workers made and hands them more rows, those in view first; true while any wait.
func _pump_icons() -> bool:
	_icon_mutex.lock()
	var done := _icon_done
	_icon_done = []
	_icon_mutex.unlock()
	for d: Array in done:
		WorkerThreadPool.wait_for_task_completion(_icon_jobs[d[0]])
		_icon_jobs.erase(d[0])
		var img: Image = d[4]
		var tex: Texture2D = ImageTexture.create_from_image(img) if img != null else null
		if d[1] == _fill_token and tex != null:
			if d[5] == _thumbs_size:
				_thumbs[d[3]] = tex
			_set_row_icon(d[2], tex)
	while _icon_jobs.size() < ICON_WORKERS and not _icon_rows.is_empty():
		var row := _next_icon_row()
		var e: Dictionary = _entries[_shown[row]]
		var key := "%s|%d" % [e.get("rel", _rel), e["id"]]
		if _thumbs.has(key):
			_set_row_icon(row, _thumbs[key])
			continue
		_icon_job += 1
		_icon_jobs[_icon_job] = WorkerThreadPool.add_task(_read_thumb.bind(_icon_job, _fill_token, row, key, _image_path(e), _thumbs_size))
	return not _icon_jobs.is_empty() or not _icon_rows.is_empty()


func _set_row_icon(row: int, tex: Texture2D) -> void:
	if row < grid.item_count:
		grid.set_item_icon(row, tex)
	if row < _detail_items.size():
		var it: TreeItem = _detail_items[row]
		it.set_icon(0, tex)
		it.set_icon_max_width(0, 32)


## The waiting row nearest the top of the view (rows below it first, then those above).
func _next_icon_row() -> int:
	var top := grid.get_item_at_position(Vector2(2, 2), false) if grid.visible and grid.item_count > 0 else 0
	var at := _icon_rows.bsearch(maxi(top, 0))
	if at >= _icon_rows.size():
		at = _icon_rows.size() - 1
	var row: int = _icon_rows[at]
	_icon_rows.remove_at(at)
	return row


## On a worker thread: reads a picture and makes it thumbnail-sized. Touches no node.
func _read_thumb(job: int, token: int, row: int, key: String, path: String, size: int) -> void:
	var img: Image = null
	if FileAccess.file_exists(path):
		img = Image.load_from_file(path)
	if img != null and not img.is_empty():
		var s: float = float(size) / maxi(img.get_width(), img.get_height())
		if s < 1.0:
			img.resize(maxi(1, int(img.get_width() * s)), maxi(1, int(img.get_height() * s)), Image.INTERPOLATE_BILINEAR)
	else:
		img = null
	_icon_mutex.lock()
	_icon_done.append([job, token, row, key, img, size])
	_icon_mutex.unlock()


func _exit_tree() -> void:
	for job: int in _icon_jobs:
		WorkerThreadPool.wait_for_task_completion(_icon_jobs[job])
	_icon_jobs.clear()


## A user's label with a friendly name where one is known. Characters carry theirs ("c7 Shot Cultist").
## Props have none in the game files, so a prop is named from the characters that share the texture
## ("o3 Prop, with Shot Cultist"), or else from the link that led here ("o3 Prop, with Cultist").
func _user_label(x: Array, id: int) -> String:
	if x[0] == "character":
		return String(x[2])
	var w := _user_with(x, id)
	return String(x[2]) + " Prop" + (", with " + w if w != "" else "")


## For a prop: who it goes with, from the texture's other users or the link that led here, or "".
func _user_with(x: Array, id: int) -> String:
	return _with(_users, x, id)


func _with(users: Dictionary, x: Array, id: int) -> String:
	var with := PackedStringArray()
	for y in users.get(id, []):
		if y[0] == "character" and y[1] == x[1]:
			var n := String(y[2])
			n = n.substr(n.find(" ") + 1) if n.find(" ") > 0 else n
			if not with.has(n):
				with.append(n)
	if with.is_empty() and _user_filter != "" and not (_user_filter.begins_with("o") and _user_filter.substr(1).is_valid_int()):
		with.append(_user_filter)
	return ", ".join(with)


func _users_text(id: int, most: int, rel := "") -> String:
	var u: Array = (_users if rel == "" else _index.get(rel, {})).get(id, [])
	if u.is_empty():
		return ""
	var names := PackedStringArray()
	for x in u.slice(0, most):
		names.append("%s %s" % [x[1], _user_label(x, id)])
	return "\nUsed by: " + ", ".join(names) + (" and %d more" % (u.size() - most) if u.size() > most else "")


func _open_user(x: Array) -> void:
	var id: String = x[2].get_slice(" ", 0)
	var title := ""
	if x[0] != "character" and _selected >= 0:
		var w := _user_with(x, _entries[_selected]["id"])
		if w != "":
			title = "Object %s, with %s" % [id.trim_prefix("o"), w]
	Global.main_screen_requested.emit("Models")
	get_tree().call_group("models_screen", "show_object", x[1], id.trim_prefix("o"), title)


func _view_large() -> void:
	if preview.texture == null:
		return
	if _big == null:
		_big = Window.new()
		_big.close_requested.connect(_big.hide)
		_big.wrap_controls = false
		var bg := ColorRect.new()
		bg.color = Color(0.12, 0.12, 0.12)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_big.add_child(bg)
		var r := TextureRect.new()
		r.name = "Pic"
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_big.add_child(r)
		add_child(_big)
	(_big.get_node("Pic") as TextureRect).texture = preview.texture
	var e: Dictionary = _entries[_selected]
	_big.title = "Texture %d of %s (%d x %d)" % [e["id"], _rel.get_file(), e["w"], e["h"]]
	var screen := DisplayServer.screen_get_usable_rect(get_window().current_screen).size
	var want := Vector2i(e["w"], e["h"]) * 2
	var fit := minf(1.0, minf(screen.x * 0.8 / want.x, screen.y * 0.8 / want.y))
	_big.size = Vector2i(maxi(320, int(want.x * fit)), maxi(240, int(want.y * fit)))
	_big.popup_centered()


func _select_detail(row: int) -> void:
	var it := details.get_root().get_first_child() if details.get_root() else null
	while it != null:
		if int(it.get_metadata(0)) == row:
			it.select(0)
			details.scroll_to_item(it)
			return
		it = it.get_next()


func _on_texture_selected(row: int) -> void:
	var index: int = _shown[row]
	_selected = index
	var e: Dictionary = _entries[index]
	if not _group_files.is_empty():
		_rel = e["rel"]
		_users = _index.get(_rel, {})
	var img := _image(e)
	preview.texture = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	_update_side()


## Shows the selected texture in the Inspector: picture, details, who uses it (each opens in Models) and
## the actions. With none selected, the open file.
func _update_side() -> void:
	var has := _selected >= 0 and _selected < _entries.size()
	if not has:
		preview.texture = null
		if _rel != "":
			Global.inspect_info({"title": title_label.text.get_slice("   (", 0), "sections": [{"name": "File", "rows": [
				["Path", _rel], ["Textures", str(_entries.size())],
				["Replaced", str(_entries.filter(func(e: Dictionary) -> bool: return e["replaced"]).size())]],
				"text": "Pick a texture to see it here."}]}, self)
		return
	var font := _rel.begins_with("Fonts")
	var e: Dictionary = _entries[_selected]
	var name := _name(e["id"])
	var users := []
	for x in _users.get(e["id"], []):
		var u: Array = x
		if u[0] == "screen":
			continue   # its name is the title; there is no model to open
		users.append(["%s  %s" % [u[1], _user_label(u, e["id"])], func() -> void: _open_user(u),
			"A %s in %s. Opens it in the Models screen" % ["character" if u[0] == "character" else "prop", u[1]]])
	var actions := [["View Large", _view_large, "Open the texture in its own window (resizable)"]]
	if not font:
		actions.append(["Replace...", _pick_replacement, "Pick a picture (PNG, JPG, TGA, BMP or WebP). It is saved in this texture's format, in the game's mods folder; the game's own file is not changed. " + "When the picture's size differs from the texture's, you pick: resize it to the texture's size, or keep its own size (rounded to a power of 2) for a sharper texture. Editor Settings > Assets sets which comes first"])
	if e["replaced"]:
		actions.append(["Restore Original", _restore, "Remove your replacement, so the game uses its own texture again"])
	if _rel.get_extension().to_lower() != "bmp":
		actions.append(["Export PNG...", _export, "Save this texture as a PNG file, for editing"])
	var sections := [{"name": "Texture", "rows": [["File", _rel.get_file(), _rel], ["Number", str(e["id"])],
		["Size", "%d x %d" % [e["w"], e["h"]]], ["Format", "%s, %d mip level(s)" % [e["format"], e["mips"]]],
		["Status", "Replaced by you" if e["replaced"] else "Original"]],
		"text": "Fonts can't be replaced here: each goes with a table of letter positions." if font else ""}]
	sections.append(_scan_section(e))
	sections.append({"name": "Used by", "buttons": users, "text": "" if not users.is_empty() else "No model uses it: level art, menus or effects."})
	sections.append({"name": "Actions", "buttons": actions})
	Global.inspect_info({"title": name if name != "" else "Texture %d" % e["id"], "preview": preview.texture,
		"preview_action": _view_large, "sections": sections}, self)


## What the scan and the project's notes say about a texture, with its Lore pages as links.
func _scan_section(e: Dictionary) -> Dictionary:
	var id: int = e["id"]
	if not TextureInfo.is_ready():
		return {"name": "What It Shows", "text": "Reading the textures for writing and kinds (once, about a minute)..." if Global.is_busy() else "Not scanned yet: open this screen with the game folder set."}
	var rows := []
	var k := TextureInfo.kind_of(_rel, id)
	if k != "":
		rows.append(["Kind", TextureInfo.kind_name(k), TextureInfo.KINDS.get(k, ["", ""])[1]])
	var cats := PackedStringArray()
	for c in TextureInfo.categories_of(_rel, id, _users_of(_rel, id)):
		cats.append(TextureInfo.category_name(c))
	if not cats.is_empty():
		rows.append(["Categories", ", ".join(cats), "The Category filters it is in"])
	var n := TextureInfo.note(_rel, id)
	if not n.is_empty():
		rows.append(["Shows", String(n["what"]), "A note written for the project"])
	var w := TextureInfo.writing(_rel, id)
	rows.append(["Writing", w.replace("\n", " / ") if w != "" else "None found", "Read by Windows' text recognition. It can misread worn or small letters"])
	var s: Dictionary = TextureInfo.scanned(_rel, id)
	if not s.is_empty():
		rows.append(["Alpha", String(s.get("alpha", "")).capitalize(), "How the texture uses transparency"])
	var lore_ids: Array = TextureInfo.lore_of(_rel, id).duplicate()
	for x: Array in LoreDb.statues_of_texture(_rel, id):   # an idol or carving is cut in it
		rows.append(["Carving", String(x[0]["title"]), "%s (room %s). The Lore screen shows it turning" % [x[0]["caption"], x[0]["room_name"]]])
		for l: String in x[1]:
			if not lore_ids.has(l):
				lore_ids.append(l)
	var lore := []
	for l: String in lore_ids:
		var le := LoreDb.get_entry(l)
		if le.is_empty():
			continue
		lore.append(["Lore: %s" % le["title"], func() -> void:
			Global.main_screen_requested.emit("Wiki")
			get_tree().call_group("lore_screen", "open", l), String(le.get("summary", ""))])
	return {"name": "What It Shows", "rows": rows, "buttons": lore}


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
	if img.get_width() == int(e["w"]) and img.get_height() == int(e["h"]):
		_replace_sized(e, tmp, "keep")
		return
	_ask_size(e, tmp, img.get_size())


## The picture's size is not the texture's: resize it to the texture's, or keep its own (Editor Settings > Assets
## picks which button comes first).
func _ask_size(e: Dictionary, tmp: String, pic: Vector2i) -> void:
	var d := ConfirmationDialog.new()
	d.title = "Replacement Size"
	d.dialog_text = "The picture is %d x %d; texture %d is %d x %d.\nResize it to the texture's size, or keep the picture's own size (rounded to a power of 2, up to 4096) for a sharper texture?" % [pic.x, pic.y, e["id"], e["w"], e["h"]]
	var own := "Use the Picture's Size"
	var game := "Resize to %d x %d" % [e["w"], e["h"]]
	var first_picture := Global.get_setting("texture_size", "keep") == "picture"
	d.ok_button_text = own if first_picture else game
	d.add_button(game if first_picture else own, true, "other")
	d.custom_action.connect(func(_a: StringName) -> void:
		d.hide()
		_replace_sized(e, tmp, "keep" if first_picture else "picture"))
	d.confirmed.connect(func() -> void: _replace_sized(e, tmp, "picture" if first_picture else "keep"))
	d.visibility_changed.connect(func() -> void: if not d.visible: d.queue_free.call_deferred())
	add_child(d)
	d.popup_centered()


func _replace_sized(e: Dictionary, tmp: String, size: String) -> void:
	var args := PackedStringArray(["texture", "replace", _rel, str(e["id"]), tmp, "--size", size])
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
	Global.textures_changed.emit(_rel)
	_thumbs.clear()
	# the preview cache holds what the game reads: convert this texture again, then reread the list
	if not _group_files.is_empty():
		var rels := _group_files
		var title := title_label.text.get_slice("   (", 0)
		_convert(PackedStringArray([str(id)]), func() -> void:
			_open_group(rels, title))
	else:
		_convert(PackedStringArray([str(id)]), func() -> void: _run(PackedStringArray(["texture", "info", _rel]), _on_info))
	_run(PackedStringArray(["texture", "changed"]), func(c: int, o: String) -> void:
		_parse_changed(c, o)
		_fill_places())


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
