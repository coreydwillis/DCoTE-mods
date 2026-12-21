## The Levels main screen: a 3D viewer for the game's levels and the objects in them (props, doors, machinery,
## characters in their bind pose). dcotemod converts a level to glTF once (cached in the work folder's viewer
## folder); this screen loads it, applies the game's blend modes and lightmaps, and lets you fly through it, hide
## rooms and objects, isolate one, and export the .glb for Blender or any glTF tool.
## It is also where props are moved: pick one in the view, on the map or in the list, then move, turn or scale it
## with the handles (W, E, R, like the Godot editor) or type the numbers in the bar under the view (PropEditor).
extends HSplitContainer

const ViewControls := preload("res://src/Classes/ViewControls.gd")
const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const PropEditor := preload("res://src/UI/MainScreens/LevelViewer/PropEditor.gd")
const LevelMap := preload("res://src/UI/MainScreens/LevelViewer/LevelMap.gd")
const LevelAdd := preload("res://src/UI/MainScreens/LevelViewer/LevelAdd.gd")
const Ruler := preload("res://src/UI/MainScreens/LevelViewer/Ruler.gd")
const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
const LevelObjectPicker := preload("res://src/UI/MainScreens/LevelViewer/LevelObjectPicker.gd")
const Gizmo := preload("res://src/UI/MainScreens/LevelViewer/Gizmo.gd")
const ScriptRefs := preload("res://src/UI/MainScreens/LevelViewer/ScriptRefs.gd")
const LevelProblems := preload("res://src/UI/MainScreens/LevelViewer/LevelProblems.gd")
const SoundPickerScript := preload("res://src/Classes/SoundPicker.gd")
const TextureInfo := preload("res://src/Classes/TextureInfo.gd")
const LoreDb := preload("res://src/Classes/LoreDb.gd")
const LoreData := preload("res://src/Classes/LoreData.gd")
const CHANGED_COLOR := Color("ffd07b")
const TOOLS := [
	[Gizmo.Mode.SELECT, "res://assets/graphics/icons/ToolSelect.svg", "Select (Q): click a prop to pick it"],
	[Gizmo.Mode.MOVE, "res://assets/graphics/icons/ToolMove.svg", "Move (W): drag an arrow to move along it, the square to slide over the floor. Hold Ctrl to snap (the steps are in Editor Settings)"],
	[Gizmo.Mode.ROTATE, "res://assets/graphics/icons/ToolRotate.svg", "Turn (E): the green ring turns about the vertical, the red one tilts about X, the blue one rolls about Y. A character spawn you added turns with the green ring too ([ and ] also turn it). Hold Ctrl to snap (the steps are in Editor Settings)"],
	[Gizmo.Mode.SCALE, "res://assets/graphics/icons/ToolScale.svg", "Scale (R): drag a cube, away from the middle to grow. Hold Ctrl to snap (the steps are in Editor Settings)"],
]

enum ViewMenu { TEXTURES, LIGHTING, LIGHTMAPS, ROOMS, OBJECTS, WIREFRAME, FRAME, ISOLATE, HELPERS, ANIMATED, MARKERS, COLLISION, FPS, PATHS,
	OVERDRAW, ORTHO, VIEW_TOP, VIEW_FRONT, VIEW_SIDE, NORMAL, MEASURE, LOGIC }
const PATHS_KIND := 1000   # Script Item Types: the walk-to paths, after the kinds

## View > Quality: [name, tip, 3D render scale, MSAA, draw distance in m (0: as far as the level goes)]. Lower ones
## draw fewer pixels and less far, for big levels on slower graphics cards.
const QUALITY := [
	["Full", "Every pixel, smoothed edges, the whole level", 1.0, Viewport.MSAA_4X, 0.0],
	["Balanced", "Slightly fewer pixels, lighter edge smoothing, 300 m", 0.85, Viewport.MSAA_2X, 300.0],
	["Fast", "Two thirds of the pixels, no edge smoothing, 150 m", 0.67, Viewport.MSAA_DISABLED, 150.0],
	["Fastest", "Half the pixels, no edge smoothing, 80 m: for the biggest levels", 0.5, Viewport.MSAA_DISABLED, 80.0]]

const CACHE_FOLDER := "viewer/v12"   # bump when dcotemod converts levels differently
const ROOM_ICON := preload("res://assets/graphics/icons/godot/3D.svg")
const OBJECT_ICON := preload("res://assets/graphics/icons/godot/Tools.svg")
const FOLDER_ICON := preload("res://assets/graphics/icons/godot/Folder.svg")

var level := ""
var _levels_loaded := false
var _scene: Node3D
var _state: GLTFState
var _materials: Array[BaseMaterial3D] = []
var _lightmaps := {}  # material -> Texture2D
# the baked lighting is very dark without the game's dynamic lights, so it starts off
var _show := {"textures": true, "lighting": false, "lightmaps": false, "rooms": true, "objects": true, "helpers": false,
	"wireframe": false, "overdraw": false, "animated": false, "markers": true, "collision": false, "fps": false, "paths": true}
var _isolated: Node3D
var _ruler: Ruler            # View > Measure: its two points and line, or null before the first use
var _measuring := false
var _filling := false
var _level_loading := false
## A level picked while the Studio was busy or loading another: [name, reconvert], opened once it is free.
var _queued_level := []
var _load_thread: Thread
var _pending_export := ""
var _pending_pick := ""
var _pending_open := ""
var editor: PropEditor
var map: Control
var _tool_buttons := {}
var _snap_button: Button
var _map_button: Button
var _controls_button: Button   # shows or hides the mouse and key help (ViewControls, shared with Models and Characters)
var _map_menu: PopupMenu
## The map's sizes: its width as a share of the view's, in percent, with their names.
const MAP_SIZES := [[18, "Small"], [28, "Medium"], [40, "Large"], [55, "Extra Large"]]
var _dup_button: Button
var _remove_button: Button
var _moved_only: CheckBox
var _edit_bar: HFlowContainer   # wraps onto a second row when the view is narrow
var _edit_name: Label
var _spins := {}
var _setting_spins := false
var _tree_sync_queued := false
var _undo_button: Button
var _redo_button: Button
var _triggers := {}          # script key -> what starts it (ScriptMarkers.triggers)
var _pending_point := {}     # show_point waiting for a level: {folder, pos (cm), tried: [level names]}
var _collision: MeshInstance3D   # the collision points of the level (View > Collision Points)
var _shapes := []                # the collision shapes you added: [kind, pos (cm, bottom middle), size (cm), yaw (degrees), surface]
var _shapes_level := ""
var _pieces := []               # the game's loose collision pieces (dcotemod level collision --pieces): dictionaries
var _pieces_level := ""
var _solid_row_busy := false     # a shape or piece picks its own row in the tree
var _collision_level := ""
var _removed_seen := {}        # ids removed when last looked: what changed is what was just removed or brought back
var _removed_level := ""
var _refs_dialog: ConfirmationDialog
var _refs_pending: Array = []
var _refs_names := PackedStringArray()
var _uses := []              # the level's use points (dcotemod level uses), as markers of kind "use"
var _uses_level := ""
var _drop_loaded := false    # the project changed while a level loaded: drop it
var _level_inspected := false   # the Inspector shows the level's summary (refreshed when moves or markers change)
var _bookmarks_menu: PopupMenu
var _quality_menu: PopupMenu
var _menus: Array = []        # the Props, Add and Collision menus
var _view_before_explore := {}   # what View showed before Explore mode lit the level
var _fps_label: Label
var _marker_kinds_menu: PopupMenu   # View > Script Item Types
var _normal_button: Button          # on the view while it is orthographic
var _kept_camera := []      # the camera's place last kept for this level (_keep_camera)
var _groups := []   # what Add made in this level (LevelMade.groups), read with the markers
var _select_sources := []   # scripts LevelAdd just wrote: their marker is picked when the markers are made
var _select_near = null      # where LevelAdd put it (game cm): of those markers, the nearest is picked
const SPIN_KEYS := ["x", "y", "z", "turn", "tilt", "roll", "scale"]
const MOVE_INDEX := {"x": 0, "y": 1, "z": 2, "turn": 3, "scale": 4, "tilt": 5, "roll": 6}

@onready var level_list: ItemList = %LevelList
@onready var filter_edit: LineEdit = %ContentFilter
@onready var content: Tree = %Content
@onready var view_menu: MenuButton = %ViewMenu
@onready var isolate_button: Button = %Isolate
@onready var export_button: Button = %ExportGltf
@onready var reconvert_button: Button = %Reconvert
@onready var run_from_level: Button = %RunFromLevel
## Play from Here: Run from This Level, with the player moved to the middle of the view (made beside Run from This Level)
var play_here_button: Button
@onready var viewport_container: SubViewportContainer = %ViewportContainer
@onready var viewport: SubViewport = %Viewport
@onready var world_root: Node3D = %World
@onready var camera: Camera3D = %Camera
@onready var environment: WorldEnvironment = %Environment
@onready var overlay: Label = %Overlay
@onready var status_label: Label = %Status
@onready var export_dialog: FileDialog = %ExportDialog


func _ready() -> void:
	var keep := Timer.new()
	keep.wait_time = 2.0
	keep.autostart = true
	keep.timeout.connect(_keep_camera)
	add_child(keep)
	add_to_group("levels_screen")
	Global.textures_changed.connect(func(rel: String) -> void:
		# the level geometry, its objects or the shared objects: convert the level again (now if it is open)
		var parts := rel.replace("\\", "/").split("/")
		var name := parts[1] if parts[0].to_lower() == "backgrounds" and parts.size() > 2 else rel.get_file().get_basename().get_basename()
		var shared := name.to_lower() == "common"
		for f in DirAccess.get_files_at(Global.work_dir().path_join(CACHE_FOLDER)):
			if shared or f.get_basename().to_lower() == name.to_lower():
				DirAccess.remove_absolute(Global.work_dir().path_join(CACHE_FOLDER).path_join(f))
		if level != "" and (shared or level.to_lower() == name.to_lower()) and is_visible_in_tree():
			open_level(level, true))
	# The Wireframe view draws only meshes made after this is on: Godot builds a mesh's line list when the mesh is
	# created, and only while this flag is set. Levels are loaded later, so all of them get one.
	RenderingServer.set_debug_generate_wireframes(true)
	visibility_changed.connect(_on_visibility_changed)
	level_list.item_selected.connect(func(i: int) -> void: open_level(String(level_list.get_item_metadata(i))))
	content.item_edited.connect(_on_item_edited)
	content.item_activated.connect(_on_item_activated)
	content.multi_selected.connect(func(_it: TreeItem, _col: int, _on: bool) -> void:
		if not _filling and not _tree_sync_queued:
			_tree_sync_queued = true
			_on_item_selected.call_deferred())
	# the name picks it (Ctrl or Shift for several), the box in the second column shows or hides it
	content.select_mode = Tree.SELECT_MULTI
	content.columns = 2
	content.set_column_expand(1, false)
	content.set_column_custom_minimum_width(1, 30)
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill_tree())
	isolate_button.toggled.connect(_on_isolate_toggled)
	export_button.pressed.connect(_on_export_pressed)
	reconvert_button.pressed.connect(func() -> void: if level != "": open_level(level, true))
	run_from_level.pressed.connect(func() -> void: Workflow.run_project(level))
	play_here_button = Button.new()
	play_here_button.name = "PlayFromHere"
	play_here_button.text = "Play from Here"
	play_here_button.tooltip_text = "Start the game and choose New Game: a moment after the level starts, the player is moved to the floor under the middle of the view, facing the way the view does. The short script that does it is taken out when the game closes"
	play_here_button.visible = false
	run_from_level.add_sibling(play_here_button)
	play_here_button.pressed.connect(play_from_here)
	Global.explore_changed.connect(func(_on: bool) -> void: _update_level_run())
	Global.busy_changed.connect(func(_busy: bool) -> void: _update_level_run())
	Global.busy_changed.connect(_on_busy_for_queue)
	Workflow.game_running_changed.connect(func(_running: bool) -> void: _update_level_run())
	_update_level_run()
	export_dialog.file_selected.connect(_on_export_file)
	viewport_container.gui_input.connect(_on_viewport_input)
	viewport_container.mouse_exited.connect(func() -> void: camera.release())
	camera.speed_changed.connect(func(_s: float) -> void: _update_overlay())
	_setup_editing()
	content.set_column_expand(0, true)
	var popup := view_menu.get_popup()
	Global.drop_below(popup, view_menu)
	# the level's own models and pictures
	popup.add_separator("Level")
	popup.add_check_item("Textures", ViewMenu.TEXTURES)
	popup.add_check_item("Baked Lighting", ViewMenu.LIGHTING)
	popup.add_check_item("Lightmaps", ViewMenu.LIGHTMAPS)
	popup.add_check_item("Rooms", ViewMenu.ROOMS)
	popup.add_check_item("Objects", ViewMenu.OBJECTS)
	popup.add_check_item("Untextured Surfaces", ViewMenu.HELPERS)
	popup.add_check_item("Animated Objects (rest pose)", ViewMenu.ANIMATED)
	popup.add_check_item("Collision", ViewMenu.COLLISION)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.COLLISION), "The level's collision (what the player and characters walk on and bump into), as green lines along its triangles. Where there are none, nothing stops you. Read from the level's PHYS chunk, with your imported collision if you have some. Moved props and room parts take their collision with them")
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.ANIMATED), "Skinned props (ropes, arms, creatures) the game poses by animation. Without it they show in their rest pose, which looks scrambled")
	# what the level's scripts place: all at once, or each kind from the submenu
	popup.add_separator("Script Items")
	popup.add_check_item("Show Script Items", ViewMenu.MARKERS)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.MARKERS), "Where the level's scripts put the player and characters, play sounds and look: every MakePoint in the project's scripts of this level. Which kinds show: Script Item Types")
	_marker_kinds_menu = PopupMenu.new()
	_marker_kinds_menu.name = "MarkerKinds"
	_marker_kinds_menu.hide_on_checkable_item_selection = false
	_marker_kinds_menu.id_pressed.connect(_on_marker_kind)
	popup.add_child(_marker_kinds_menu)
	popup.add_submenu_node_item("Script Item Types", _marker_kinds_menu)
	popup.set_item_tooltip(popup.item_count - 1, "Show or hide each kind of script item: spawns, walk-to points, sounds and the others, and the walk-to paths")
	_fill_marker_kinds_menu()
	popup.add_item("Level Logic...", ViewMenu.LOGIC, KEY_MASK_SHIFT | KEY_L)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.LOGIC), "How the level's scripts fit together: what starts each one, the globals that tie them, what they do, and which of it reaches every player in multiplayer. Double-click a row to open its script. Shift+L")
	popup.add_separator("Display")
	popup.add_check_item("Wireframe", ViewMenu.WIREFRAME)
	popup.add_check_item("Overdraw", ViewMenu.OVERDRAW)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.OVERDRAW), "Every surface drawn see-through and added up, as in Godot's Overdraw view: bright areas are drawn many times over (layered glass, fog cards, hidden rooms), which is what slows a level down")
	popup.add_check_item("FPS Counter", ViewMenu.FPS)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.FPS), "Frames drawn each second in the corner of the view (it counts while the view changes: an idle view is not redrawn)")
	_quality_menu = PopupMenu.new()
	_quality_menu.name = "QualityMenu"
	for i in QUALITY.size():
		_quality_menu.add_radio_check_item(QUALITY[i][0], i)
		_quality_menu.set_item_tooltip(i, QUALITY[i][1])
	_quality_menu.id_pressed.connect(func(i: int) -> void: Global.set_setting("levels_quality", str(i)))
	popup.add_child(_quality_menu)
	popup.add_submenu_node_item("Quality", _quality_menu)
	popup.set_item_tooltip(popup.item_count - 1, "Fewer pixels and a shorter draw distance make big levels smoother on slower graphics cards (Editor Settings > Levels too)")
	popup.add_separator("Camera")
	popup.add_item("Normal View (Perspective)", ViewMenu.NORMAL)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.NORMAL), "Back to the usual 3D view after Orthographic or the Top, Front and Side views, looking from where you are")
	popup.add_item("Frame Selection", ViewMenu.FRAME, KEY_F)
	popup.add_check_item("Measure", ViewMenu.MEASURE, KEY_MASK_SHIFT | KEY_M)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.MEASURE), "Click two places on the level to see how far apart they are, in metres and the game's centimetres, across and up. Esc stops measuring. Shift+M")
	# as in Godot's 3D view: perspective or orthographic, and views along the axes (orthographic until you orbit)
	popup.add_check_item("Orthographic", ViewMenu.ORTHO, KEY_KP_5)
	popup.set_item_tooltip(popup.get_item_index(ViewMenu.ORTHO), "No perspective: sizes and distances read true, for lining things up. The wheel zooms. Numpad 5")
	popup.add_item("Top View", ViewMenu.VIEW_TOP, KEY_KP_7)
	popup.add_item("Front View", ViewMenu.VIEW_FRONT, KEY_KP_1)
	popup.add_item("Side View", ViewMenu.VIEW_SIDE, KEY_KP_3)
	for id in [ViewMenu.VIEW_TOP, ViewMenu.VIEW_FRONT, ViewMenu.VIEW_SIDE]:
		popup.set_item_tooltip(popup.get_item_index(id), "Looks along the axis at the point in front of you, orthographic until you orbit (middle mouse). With Ctrl on the number pad: from the other side")
	# camera bookmarks, as in other level editors: Ctrl+1..9 keeps the view, 1..9 goes back to it (per level)
	_bookmarks_menu = PopupMenu.new()
	_bookmarks_menu.name = "Bookmarks"
	_bookmarks_menu.id_pressed.connect(_on_bookmarks_menu)
	popup.add_child(_bookmarks_menu)
	popup.add_submenu_node_item("Bookmarks", _bookmarks_menu)
	# the map: shown or not, its corner and its size (the strip on the map does the same)
	_map_menu = PopupMenu.new()
	_map_menu.name = "MapMenu"
	_map_menu.id_pressed.connect(_on_map_menu)
	popup.add_child(_map_menu)
	popup.add_submenu_node_item("Map", _map_menu)
	popup.about_to_popup.connect(_sync_view_menu)   # Numpad 5 and the axis views change it from outside the menu
	popup.about_to_popup.connect(_sync_map_menu)
	popup.about_to_popup.connect(_sync_bookmarks_menu)
	popup.id_pressed.connect(_on_view_menu)
	_fps_label = Label.new()
	_fps_label.name = "Fps"
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_color_override("font_color", Color(1, 1, 0.6, 0.9))
	_fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_fps_label.add_theme_font_size_override("font_size", 13)
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.visible = false
	viewport_container.add_child(_fps_label)
	var tick := Timer.new()
	tick.wait_time = 0.5
	tick.autostart = true
	tick.timeout.connect(_update_fps)
	add_child(tick)
	Global.settings_changed.connect(func(key: String) -> void:
		if key == "levels_quality":
			_apply_quality()
		elif key.begins_with("levels_") and _show.has(key.trim_prefix("levels_")) and not Global.explore:
			_setting_to_view(key.trim_prefix("levels_")))
	_apply_quality()
	_view_defaults()
	Global.explore_changed.connect(func(_on: bool) -> void: _apply_explore())
	Global.project_changed.connect(_on_project_changed)
	_apply_explore.call_deferred()
	for key in _show:
		var v := Global.cmd_arg(key)
		if v != "":
			_show[key] = v == "1"
	_sync_view_menu()
	_set_loaded(false)
	_update_overlay()


# ---- collision ----------------------------------------------------------------------------------------

## The level's collision as green lines along its triangles' edges (dcotemod level collision --obj: yours when
## you imported some), made once per level.
func _build_collision() -> void:
	if _scene == null or _collision_level == level:
		return
	var lv := level
	var obj := OS.get_user_data_dir().path_join("collision").path_join(lv + ".obj")
	DirAccess.make_dir_recursive_absolute(obj.get_base_dir())
	status_label.text = RegEx.create_from_string("  [\\d,]+ collision triangles\\.").sub(status_label.text, "") + "  Reading the collision..."
	editor._run(PackedStringArray(["level", "collision", level, "--obj", obj]), func(code: int, _out: String) -> void:
		if lv != level or _scene == null:
			return
		if _collision:
			_collision.queue_free()
			_collision = null
		status_label.text = status_label.text.replace("  Reading the collision...", "")
		if code != 0:
			Global.log_error("Reading the collision of %s failed. See the Output panel." % lv)
			return
		var f := FileAccess.open(obj, FileAccess.READ)
		if f == null:
			return
		var pts := PackedVector3Array()
		var lines := PackedVector3Array()
		var seen := {}
		var tris := 0
		while not f.eof_reached():
			var l := f.get_line()
			if l.begins_with("v "):
				var a := l.split(" ", false)
				pts.append(PropEditor.to_godot(Vector3(float(a[1]), float(a[2]), float(a[3]))))
			elif l.begins_with("f "):
				var a := l.split(" ", false)
				var idx: Array[int] = []
				for k in range(1, a.size()):
					idx.append(int(a[k].get_slice("/", 0)) - 1)
				tris += maxi(0, idx.size() - 2)
				for k in idx.size():
					var i: int = idx[k]
					var j: int = idx[(k + 1) % idx.size()]
					var key := mini(i, j) * 1048576 + maxi(i, j)   # each shared edge once
					if seen.has(key) or i < 0 or j < 0 or i >= pts.size() or j >= pts.size():
						continue
					seen[key] = true
					lines.append(pts[i])
					lines.append(pts[j])
		f.close()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = lines
		var mesh := ArrayMesh.new()
		if lines.size() > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.3, 1.0, 0.45)
			mesh.surface_set_material(0, mat)
		_collision = MeshInstance3D.new()
		_collision.name = "Collision"
		_collision.mesh = mesh
		_collision.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(_collision)
		_collision_level = lv
		_collision.visible = _show["collision"]
		status_label.text = RegEx.create_from_string("  [\\d,]+ collision triangles\\.").sub(status_label.text, "") + "  %s collision triangles." % _thousands(tris)
		if _pieces_level != lv:
			_load_pieces())


## Collision menu: the level's collision out to an OBJ, an edited OBJ back in, or the game's again.
func _on_collision_menu(id: int) -> void:
	if level == "":
		return
	if id >= 10 and id < 10 + SHAPES.size():
		add_shape(SHAPES[id - 10][0], view_point_cm())
		return
	if id == 2:
		var moved := _pieces.filter(_piece_changed).size()
		Global.confirm.call("Use the game's own collision for %s again, dropping the collision you imported, the %d shape(s) you added and the %d loose piece(s) you moved or took out?" % [level, _shapes.size(), moved], "Use the Game's", func() -> void:
			editor._run(PackedStringArray(["level", "collision", level, "--reset"]), func(code: int, out: String) -> void:
				_after_collision(code, out)
				_load_shapes()
				if _show["collision"]:
					_load_pieces()
				else:
					_pieces_level = ""))
		return
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.filters = PackedStringArray(["*.obj ; Wavefront OBJ"])
	if id == 0:
		fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		fd.title = "Save the collision of %s as" % level
		fd.current_file = level + "_collision.obj"
		fd.file_selected.connect(func(file: String) -> void:
			editor._run(PackedStringArray(["level", "collision", level, "--obj", file]), func(code: int, _out: String) -> void:
				if code == 0:
					status_label.text = "Saved the collision of %s to %s. Edit it in Blender (OBJ import: Up Axis Z, Forward Axis Y) and bring it back with Collision > Import." % [level, file.get_file()]
				else:
					Global.log_error("Saving the collision failed. See the Output panel.")))
	else:
		fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		fd.title = "Collision for %s from" % level
		fd.file_selected.connect(func(file: String) -> void:
			editor._run(PackedStringArray(["level", "collision", level, "--import", file]), _after_collision))
	fd.canceled.connect(fd.queue_free)
	fd.file_selected.connect(func(_f: String) -> void: fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _after_collision(code: int, out: String) -> void:
	if code != 0:
		Global.log_error("Changing the collision failed. See the Output panel.")
		return
	var first := out.strip_edges().get_slice("\n", 0)
	if first != "":
		status_label.text = first
	_collision_level = ""
	if _show["collision"]:
		_build_collision()


# ---- markers from the scripts ------------------------------------------------------------------------

## A see-through marker for each point the level's scripts use (ScriptMarkers), under a "Markers" node of the level
## so the list, the View menu, Isolate and framing treat them like rooms and objects.
func _build_markers() -> void:
	if _scene == null or not Global.has_project:
		return
	# the changed scripts of this level are compared with the game's own text (dcotemod originals), so the points
	# you added show as yours
	if not Global.script_status_known:   # the list of changed scripts comes from a check at startup
		var lv := level
		await Global.script_status_changed
		if lv != level or _scene == null:
			return
	if _uses_level != level:   # the spots the player can use come from the level file: read once per level
		var lv := level
		editor._run(PackedStringArray(["level", "uses", level, "--moved"]), func(code: int, out: String) -> void:
			if lv != level or _scene == null:
				return
			_uses = _parse_uses(out) if code == 0 else []
			_uses_level = lv
			_build_markers())
		return
	var work := Global.work_dir()
	var folders := ScriptMarkers.folders_for(work, level)
	var touched := false
	for rel: String in Global.modified:
		for f: String in folders:
			if rel.begins_with(f + "/"):
				touched = true
	if touched:
		var out := work.path_join(".dcotemod/originals")
		var lv := level
		editor._run(PackedStringArray(["originals", "--out", out]) + Global.work_args(), func(_code: int, _o: String) -> void:
			if lv == level and _scene != null:
				_make_markers(ScriptMarkers.scan(work, level, Global.modified, out) + _uses.duplicate(true)))
	else:
		_make_markers(ScriptMarkers.scan(work, level) + _uses.duplicate(true))


## Lines of dcotemod level uses --moved: "x,y,z" (centimetres, where it is now), the script, its id (U3), its name in
## the level file, the item or room part it stands on (and moves with), and "off" when turned off. As markers named
## for the level file's name ("Use: Store Room Shelves 02", "Comment: Bottom Of Stairs Pic01"); one moved on its own
## keeps where it was before (orig) for Put Back.
func _parse_uses(out: String) -> Array:
	var r := []
	var own: Dictionary = editor.level_moves() if editor else {}
	for l in out.split("\n", false):
		var f := l.strip_edges().split("\t")
		if f.size() < 2:
			continue
		var c := f[0].split(",")
		if c.size() != 3:
			continue
		var rel := "src/" + f[1].replace("\\", "/").to_lower()
		var comment := rel.contains("/playerspeech/")
		var name := f[3] if f.size() > 3 else ""
		var who := name.capitalize() if name != "" else rel.get_file().get_basename()
		var p := {"pos": Vector3(float(c[0]), float(c[1]), float(c[2])), "kind": "use", "func": "",
			"tag": "Comment" if comment else "Use", "who": who, "yours": false, "fixed": not Global.has_project or Global.explore,
			"sources": [[rel, 1]], "script": f[1], "use": f[2] if f.size() > 2 else "", "name": name,
			"on": f[4] if f.size() > 4 else "", "off": f.size() > 5 and f[5] == "off", "added": f.size() > 6 and f[6] == "added"}
		if p["added"]:   # one of yours (Add > Use Point Here): moved, changed and removed in its own list
			p["tag"] = "New use point"
			p["yours"] = true
			r.append(p)
			continue
		var m = own.get(p["use"])
		if m is Array and (m as Array).size() >= 3:
			var by := Vector3(float(m[0]), float(m[1]), float(m[2])) * 100.0   # model moves --json gives metres
			if by.length() > 0.5:
				p["orig"] = (p["pos"] as Vector3) - by   # its own move, on top of what it stands on
			p["yours"] = by.length() > 0.5 or p["off"]
		r.append(p)
	return r


## Moves a use point by delta (centimetres) on its own, or turns it off or on (flag "--remove" / "--restore"), or
## puts it back ("--reset"): dcotemod model move LEVEL U3 ..., then reads the places again.
func _use_command(p: Dictionary, flag: String, delta := Vector3.ZERO) -> void:
	var args := PackedStringArray(["model", "move", level, String(p["use"])])
	if flag != "":
		args.append(flag)
	else:
		var mt := delta / 100.0
		args.append_array(["--by", "%s,%s,%s" % [_m(mt.x), _m(mt.y), _m(mt.z)]])
	if p.get("added", false):   # one of yours: level uses LEVEL --set NAME --at X,Y,Z (cm) or --drop NAME
		var to := (p["pos"] as Vector3) + delta
		if flag == "--remove":
			args = PackedStringArray(["level", "uses", level, "--drop", String(p["use"])])
			flag = "--drop"
		else:
			args = PackedStringArray(["level", "uses", level, "--set", String(p["use"]), "--at", "%s,%s,%s" % [_m(to.x), _m(to.y), _m(to.z)]])
	var lv := level
	editor._run(args, func(code: int, out: String) -> void:
		if code != 0:
			Global.log_error("Use point %s: %s" % [p["use"], out.strip_edges()])
		if lv != level:
			return
		if flag == "--drop":   # its marker goes: read the use points and make the markers again
			_uses_level = ""
			_build_markers()
		else:
			editor.load_moves(func() -> void:
				_refresh_use_places(String(p["use"])))
		var said := {"--remove": "Turned off %s: the player can't use it in the game. Install to try it.",
			"--restore": "Turned %s on again.", "--reset": "Put %s back where the game has it.",
			"--drop": "Removed %s (its script stays in the project)."}
		Global.log_message(String(said.get(flag, "Moved %s. Install to try it.")) % marker_label(p)))


static func _m(v: float) -> String:
	return ("%.4f" % v).rstrip("0").rstrip(".")


## Add > Use Point Here: a dialog for a new use point at a point (cm). It runs one of this level's use scripts (the
## same as an existing use point: a comment, a note, a button) or a new script of yours in the level's dcote folder,
## which can have the player say a line (PlayerSay, by text id: the Text screen finds the ids). dcotemod writes it
## into the level file's copy (level uses --add).
func _add_use_point(at: Vector3) -> void:
	var d := ConfirmationDialog.new()
	d.title = "New: Use Point"
	d.min_size = Vector2i(520, 0)
	var grid := GridContainer.new()
	grid.columns = 2
	d.add_child(grid)
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "MOD_USE_1 (letters, digits, _)"
	name_edit.custom_minimum_size.x = 300
	var runs := OptionButton.new()
	runs.add_item("A new script of mine")
	var scripts := ["" ]
	var seen := {}
	for p: Dictionary in _uses:
		var rel: String = (p["sources"] as Array)[0][0]
		var game_path := String(p.get("script", rel.trim_prefix("src/")))   # as the level file spells it
		if seen.has(game_path.to_lower()):
			continue
		seen[game_path.to_lower()] = true
		runs.add_item("Same as %s (%s)" % [marker_label(p), rel.get_file()])
		scripts.append(game_path)
	var line := SpinBox.new()
	line.min_value = 0
	line.max_value = 99999
	line.tooltip_text = "The text id of a line the player says when they use it (PlayerSay), 0 for none. The Text screen lists the ids; a line you recorded or wrote works too"
	runs.item_selected.connect(func(i: int) -> void: line.editable = i == 0)
	for row: Array in [["Name", name_edit], ["Runs", runs], ["Player says line", line]]:
		var l := Label.new()
		l.text = row[0]
		grid.add_child(l)
		grid.add_child(row[1])
	var note := Label.new()
	note.text = "At %s, %s, %s cm. Drag its marker afterwards to place it exactly." % [ScriptMarkers._num(at.x), ScriptMarkers._num(at.y), ScriptMarkers._num(at.z)]
	grid.add_child(Control.new())
	grid.add_child(note)
	d.confirmed.connect(func() -> void:
		var name := name_edit.text.strip_edges().to_upper()
		var path: String = scripts[runs.selected]
		var made := []
		if runs.selected == 0:   # a new script, in the level's dcote folder
			var work := Global.work_dir()
			var folder := LevelMade.level_folder(work, level)
			if folder == "":
				Global.log_error("No script folder of %s in the project: reset the scripts (Project > Reset Scripts to the Game's)." % level)
				return
			DirAccess.make_dir_recursive_absolute(work.path_join(folder.path_join("dcote")))
			var base := "Use" + (name.capitalize().replace(" ", "") if name != "" else "Point")
			var rel := LevelMade.free_rel(work, folder.path_join("dcote"), base)
			var lines := PackedStringArray([LevelMade.HEADER % "a use point", "// What happens when the player uses this spot (Levels > Add > Use Point Here)"])
			if int(line.value) > 0:
				lines.append("PlayerSay(%d, 0);" % int(line.value))
			var e := LevelMade.write(work, rel, lines)
			if e != "":
				Global.log_error(e)
				return
			made.append(rel)
			path = rel.trim_prefix("src/")
		var args := PackedStringArray(["level", "uses", level, "--add", "%s,%s,%s" % [_m(at.x), _m(at.y), _m(at.z)], "--script", path.replace("/", "\\")])
		if name != "":
			args.append_array(["--name", name])
		var lv := level
		editor._run(args, func(code: int, out: String) -> void:
			if code != 0:
				Global.log_error("Adding the use point: " + out.strip_edges())
				return
			Global.log_message(out.strip_edges().get_slice("\n", 0) + " Build and install to try it.", Global.LogKind.SCRIPT)
			if lv == level:
				_uses_level = ""
				if made.is_empty():
					_build_markers()
				else:
					scripts_added(made, "", 0)
					Global.refresh_script_status())
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


## Reads where the use points are now (after a prop, room part or use point moved) and moves their markers there,
## keeping the rest of the markers as they are. inspect: a use point id to show in the Inspector after.
func _refresh_use_places(inspect := "") -> void:
	if _scene == null or not Global.has_project:
		return
	var lv := level
	editor._run(PackedStringArray(["level", "uses", level, "--moved"]), func(code: int, out: String) -> void:
		if code != 0 or lv != level or _scene == null:
			return
		_uses = _parse_uses(out)
		var by := {}
		for p: Dictionary in _uses:
			by[p["use"]] = p
		var top := markers_node()
		if top == null:
			return
		for n in top.find_children("*", "Node3D", true, false):
			if not n.has_meta("marker"):
				continue
			var old: Dictionary = n.get_meta("marker")
			if not old.has("use") or not by.has(old["use"]):
				continue
			var p: Dictionary = by[old["use"]]
			p["n"] = old.get("n", 0)
			var at := PropEditor.to_godot((p["pos"] as Vector3) / 100.0)
			n.set_meta("marker", p)
			n.set_meta("point", at)
			n.set_meta("label", marker_label(p))
			(n as Node3D).global_position = at + (n.get_meta("offset", Vector3.ZERO) as Vector3)
			if n is GeometryInstance3D:
				(n as GeometryInstance3D).transparency = 0.7 if p["off"] else 0.0   # turned off: faded
			for l in n.get_children():
				if l is Label3D:
					(l as Label3D).text = marker_label(p)
			if p["use"] == inspect:
				_inspect_marker(n)
		_mark_tree())


func _make_markers(points: Array) -> void:
	_check_pending_point.call_deferred()
	_triggers = ScriptMarkers.triggers_cached(Global.work_dir(), level)
	var old := _group_node("markers")
	if old:
		old.free()
	var rooms := _group_node("rooms")
	var area := _bounds(rooms if rooms else _scene).grow(10.0)
	var top := Node3D.new()
	top.name = "Markers"
	_scene.add_child(top)
	var kinds := {}
	var shown := 0
	# a thing added with Add is labeled with the name it was given ("New spawn: Visitor1"), not its folder
	var named := {}
	var copies := []   # the folders of full copies (police7): their points the original never uses are not shown twice
	_groups = LevelMade.groups(Global.work_dir(), level)
	for g: Dictionary in _groups:
		if String((g["settings"] as Dictionary).get("clone", "")) == "1":
			copies.append(String(g["main"]).get_base_dir().to_lower() + "/")
		var nm := String((g["settings"] as Dictionary).get("name", ""))
		if nm != "":
			for f: String in g["files"]:
				named[f.to_lower()] = nm
	# a full copy's unused points are the original's again: not shown, and where one shares a place with the
	# original's, the point is the original's (not "yours", not named after the copy)
	if not copies.is_empty():
		var in_copy := func(src: Array) -> bool:
			var f := String(src[0]).replace("\\", "/").to_lower()
			return copies.any(func(c: String) -> bool: return f.begins_with(c))
		var kept := []
		for p: Dictionary in points:
			if p["kind"] == "unused":
				var own: Array = (p.get("sources", []) as Array).filter(func(src: Array) -> bool: return not in_copy.call(src))
				if own.is_empty():
					continue
				if own.size() < (p["sources"] as Array).size():
					p["sources"] = own
					p["yours"] = false
			kept.append(p)
		points = kept
	for p: Dictionary in points:
		for src: Array in p.get("sources", []):
			var key := String(src[0]).replace("\\", "/").to_lower()
			if named.has(key):
				p["who"] = named[key]
				break
	_number_markers(points)
	for p: Dictionary in points:
		var at := PropEditor.to_godot(p["pos"] / 100.0)
		if not area.has_point(at):
			continue   # another part of the level, or an offset rather than a place
		var kind: String = p["kind"]
		if not kinds.has(kind):
			var k := Node3D.new()
			k.name = kind.capitalize()
			k.set_meta("kind", kind)
			k.set_meta("label", ScriptMarkers.KINDS[kind][0])
			kinds[kind] = k
		(kinds[kind] as Node3D).add_child(_marker(p, at))
		shown += 1
	# in a fixed order, the people first
	for kind: String in ScriptMarkers.KINDS:
		if kinds.has(kind):
			top.add_child(kinds[kind])
	if top.get_child_count() == 0:
		top.free()
		return
	top.visible = _show["markers"]
	_apply_marker_kinds()
	_build_walk_paths()
	_fill_tree()
	if _level_inspected:
		_inspect_prop("")
	if not _select_sources.is_empty():
		var want_src := _select_sources
		var near = _select_near
		_select_sources = []
		_select_near = null
		# the one nearest where it was added (a copy's scripts have the original's other places too); else the first,
		# people first (the kinds are in that order). Never an unused point of a full copy
		var pick: Node3D = null
		var best := INF
		for k in top.get_children():
			for mk in k.get_children():
				var mp: Dictionary = mk.get_meta("marker", {})
				if mp.get("kind", "") == "unused" \
						or not (mp.get("sources", []) as Array).any(func(src: Array) -> bool: return String(src[0]) in want_src):
					continue
				var d := 0.0 if near == null else (mp.get("pos", Vector3.ZERO) as Vector3).distance_to(near)
				if pick == null or d < best:
					pick = mk
					best = d
		if pick:
			select_marker_node(pick)
		if Global.cmd_arg("test-add") != "":
			var mp: Dictionary = pick.get_meta("marker", {}) if pick else {}
			print("test add picked: ", mp.get("kind", "none"), " ", mp.get("who", ""), " ", mp.get("sources", []), " of ", want_src)
	status_label.text = RegEx.create_from_string("  \\d+ script markers\\.").sub(status_label.text, "") + ("" if Global.explore else "  %d script markers." % shown)
	var want := Global.cmd_arg("marker")   # --marker=<kind>: pick the first marker of that kind (testing)
	if want != "" and kinds.has(want) and (kinds[want] as Node3D).get_child_count() > 0:
		var m: Node3D = (kinds[want] as Node3D).get_child(0)
		var it := content.get_root()
		while it:
			if it.get_metadata(0) == m:
				it.get_parent().collapsed = false
				_tree_pick(it)
				content.scroll_to_item(it)
				frame_selected()
				break
			it = it.get_next_in_tree()
		var mv := Global.cmd_arg("marker-move")   # --marker-move=X,Y,Z: move that marker by metres (testing)
		if mv != "":
			var d := mv.split(",")
			var from := m.global_position
			var to := from + PropEditor.to_godot(Vector3(float(d[0]), float(d[1]), float(d[2])))
			m.global_position = to
			editor.record_marker(m, from)
			_on_marker_moved(m, from, to)
			print("test marker move: ", (m.get_meta("marker") as Dictionary)["pos"], " ", (m.get_meta("marker") as Dictionary)["sources"], " from ", from, " to ", to)
		print("test marker state: ", (m.get_meta("marker") as Dictionary).get("orig", "no orig"), " moved markers ", moved_markers().size())
		if Global.cmd_arg("marker-back") != "":   # --marker-back=1: put it back after (testing)
			put_back_marker(m)
			print("test marker back: ", (m.get_meta("marker") as Dictionary)["pos"], " ", (m.get_meta("marker") as Dictionary).get("orig", "no orig"), " moved markers ", moved_markers().size())


## Dotted lines between each character's walk-to points: the points one script sends the same character to, joined
## in the order of the lines that use them. Rebuilt when the markers are made or one moves.
func _build_walk_paths() -> void:
	var old := _group_node("walkpaths")
	if old:
		old.free()
	var markers := _group_node("markers")
	if markers == null:
		return
	var routes := {}   # "who|file" -> [[use line, position]]
	for k in markers.get_children():
		for mk in k.get_children():
			var p: Dictionary = mk.get_meta("marker", {})
			if String(p.get("kind", "")) != "path" or marker_is_off(mk):
				continue
			for src: Array in p.get("sources", []):
				var key := "%s|%s" % [String(p.get("who", "")).to_lower(), String(src[0]).to_lower()]
				if not routes.has(key):
					routes[key] = []
				routes[key].append([int(src[2]) if src.size() > 2 else int(src[1]), (mk as Node3D).global_position])
	var im := ImmediateMesh.new()
	var drawn := 0
	for key: String in routes:
		var stops: Array = routes[key]
		if stops.size() < 2:
			continue
		stops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in stops.size() - 1:
			var a: Vector3 = stops[i][1] + Vector3.UP * 0.1
			var b: Vector3 = stops[i + 1][1] + Vector3.UP * 0.1
			var d := a.distance_to(b)
			if d < 0.05:
				continue
			if drawn == 0:
				im.surface_begin(Mesh.PRIMITIVE_LINES)
			var dir := (b - a) / d
			var t := 0.0
			while t < d:   # 0.35 m dashes, 0.25 m gaps
				im.surface_add_vertex(a + dir * t)
				im.surface_add_vertex(a + dir * minf(t + 0.35, d))
				t += 0.6
			# a small arrowhead at the far end, so the way they walk shows
			var side := dir.cross(Vector3.UP)
			if side.length() < 0.01:
				side = dir.cross(Vector3.RIGHT)
			side = side.normalized() * 0.18
			var tip := b - dir * 0.3
			for w in [side, -side]:
				im.surface_add_vertex(tip)
				im.surface_add_vertex(tip - dir * 0.3 + w)
			drawn += 1
	if drawn == 0:
		return
	im.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ScriptMarkers.KINDS["path"][1]
	mat.no_depth_test = true
	mat.render_priority = 1
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.mesh = im
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := Node3D.new()
	top.name = "WalkPaths"
	top.add_child(mi)
	top.visible = _show["paths"] and _show["markers"]
	_scene.add_child(top)


func _marker(p: Dictionary, at: Vector3) -> MeshInstance3D:
	var kind: String = p["kind"]
	var col: Color = ScriptMarkers.KINDS[kind][1]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col, 0.45)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var person := kind in ["player", "character", "new"]
	if person:
		var c := CapsuleMesh.new()
		c.radius = 0.3
		c.height = 1.8
		mi.mesh = c
		mi.position = at + Vector3(0, 0.9, 0)   # standing on the point
	else:
		var sp := SphereMesh.new()
		sp.radius = 0.22
		sp.height = 0.44
		mi.mesh = sp
		mi.position = at
	mi.material_override = mat
	if p.get("off", false):
		mi.transparency = 0.7   # a use point turned off: faded
	mi.set_meta("label", marker_label(p))
	mi.set_meta("marker", p)
	mi.set_meta("point", at)
	mi.set_meta("offset", mi.position - at)
	mi.set_meta("radius", 0.45 if person else 0.3)
	# every marker says what it is ("Spawn: Police3", "Player teleport", "Sound: ..."); the minor kinds only up close
	var l := Label3D.new()
	l.text = marker_label(p)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.004
	l.font_size = 36 if person else 30
	l.outline_size = 10
	l.modulate = col.lightened(0.25)
	l.no_depth_test = false
	l.position = Vector3(0, 1.25, 0) if person else Vector3(0, 0.4, 0)
	l.visibility_range_end = 45.0 if person or kind in ["sound", "stored"] else 22.0
	mi.add_child(l)
	_set_face_arrow(mi)
	return mi


## The arrow on the ground at a marker that shows which way the one put there faces: bright when a script line turns
## them, faint for the game's default facing or a facing not yet checked in the game. Made again when it changes.
func _set_face_arrow(mi: MeshInstance3D) -> void:
	for c in mi.get_children():
		if c.has_meta("face_arrow"):
			c.free()
	var p: Dictionary = mi.get_meta("marker", {})
	if p.is_empty():
		return
	var fd := ScriptMarkers.face_direction(p)
	if fd.is_empty():
		return
	var d2: Vector2 = fd["dir"]
	var d := PropEditor.to_godot(Vector3(d2.x, d2.y, 0.0))
	var sure: bool = fd["sure"]
	# flat on the ground, along -Z before it is turned: a shaft from the edge of the marker, then a head
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.07
	var z0 := -0.3
	var z1 := -0.85 if sure else -0.75
	var z2 := -1.3 if sure else -1.1
	for v: Vector3 in [Vector3(-w, 0, z0), Vector3(w, 0, z0), Vector3(w, 0, z1),
			Vector3(-w, 0, z0), Vector3(w, 0, z1), Vector3(-w, 0, z1),
			Vector3(-0.28, 0, z1), Vector3(0.28, 0, z1), Vector3(0, 0, z2)]:
		im.surface_add_vertex(v)
	im.surface_end()
	var col: Color = ScriptMarkers.KINDS[String(p["kind"])][1]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.lightened(0.2), 0.9 if sure else 0.35)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1
	var arrow := MeshInstance3D.new()
	arrow.name = "Faces"
	arrow.set_meta("face_arrow", true)
	arrow.mesh = im
	arrow.material_override = mat
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.position = -(mi.get_meta("offset", Vector3.ZERO) as Vector3) + Vector3(0, 0.04, 0)   # on the point, just above the floor
	arrow.rotation.y = atan2(-d.x, -d.z)
	mi.add_child(arrow)


## A point a marker faces moved (cm): every marker turned toward it turns with it.
func _face_target_moved(from_cm: Vector3, to_cm: Vector3) -> void:
	var top := markers_node()
	if top == null:
		return
	for k in top.get_children():
		for mk in k.get_children():
			var p: Dictionary = mk.get_meta("marker", {})
			var f: Dictionary = p.get("face", {})
			if String(f.get("how", "")) == "point" and (f["to"] as Vector3).distance_to(from_cm) < 1.0:
				f["to"] = to_cm
				_set_face_arrow(mk)


## Numbers the markers that would have the same name ("Shot fired from: alley_fight 1", "... 2"), in the order of
## their script line, so every marker in the list and the Inspector is told apart.
static func _number_markers(points: Array) -> void:
	var by := {}
	for p: Dictionary in points:
		p.erase("n")
		var k := marker_label(p)
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(p)
	for k: String in by:
		var same: Array = by[k]
		if same.size() < 2:
			continue
		same.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa: Array = a.get("sources", [["", 0]])[0]
			var sb: Array = b.get("sources", [["", 0]])[0]
			return [String(sa[0]), int(sa[1])] < [String(sb[0]), int(sb[1])])
		for i in same.size():
			(same[i] as Dictionary)["n"] = i + 1


## A marker's name: its tag and who or what ("Spawn: Police3", "New spawn: Guard", "Sound: door_creak"), with a
## number when the level has several of the same name.
static func marker_label(p: Dictionary) -> String:
	var who: String = p["who"]
	var t: String = p["tag"]
	var s := "%s: %s" % [t, who] if who != "" and who != "Player" else t
	if int(p.get("n", 0)) > 0:
		s += " %d" % int(p["n"])
	if p.get("off", false):
		s += " (off)"
	elif p.get("yours", false) and p["kind"] != "new":
		s += " (yours)"
	return s


# ---- showing a point from a script (Links.open_point) -------------------------------------------------

## Opens the level of a script folder ("01_house", "02_streets_one") with the marker at pos (centimetres) picked.
## A level in parts (_PT1, _PT2) is tried part by part until one has the point inside its rooms.
func show_point(folder: String, pos_cm: Vector3) -> void:
	_clear_filters()
	_pending_point = {"folder": folder.to_lower(), "pos": pos_cm, "tried": []}
	if level_list.item_count == 0:
		if not _levels_loaded:
			load_levels()
		return   # _on_levels goes on
	_next_point_level()


func _point_levels(folder: String) -> Array:
	var r := []
	for i in level_list.item_count:
		var n := String(level_list.get_item_metadata(i))
		var l := n.to_lower()
		if l == folder or l.begins_with(folder + "_pt") or (folder.substr(0, 2).is_valid_int() and l.substr(0, 3) == folder.substr(0, 3)):
			r.append(n)
	return r


func _next_point_level() -> void:
	if _pending_point.is_empty():
		return
	var tried: Array = _pending_point["tried"]
	var all := _point_levels(_pending_point["folder"])
	if _scene and level in all and not level in tried:
		tried.append(level)
		if _try_point():
			return
	for n: String in all:
		if not n in tried:
			if Global.is_busy() or _level_loading:
				get_tree().create_timer(0.3).timeout.connect(_next_point_level, CONNECT_ONE_SHOT)
				return
			tried.append(n)
			open_level(n)
			return
	status_label.text = "The point %s is not inside any part of %s." % [str(_pending_point["pos"] / 100.0), _pending_point["folder"]]
	_pending_point = {}


func _check_pending_point() -> void:
	if not _pending_point.is_empty() and not _try_point():
		_next_point_level()


## The point is in the open level: picks the marker there (or frames the spot) and returns true.
func _try_point() -> bool:
	var at := PropEditor.to_godot(_pending_point["pos"] / 100.0)
	var rooms := _group_node("rooms")
	if _scene == null or not _bounds(rooms if rooms else _scene).grow(5.0).has_point(at):
		return false
	_pending_point = {}
	var best: Node3D = null
	var top := _group_node("markers")
	if top:
		var best_d := 0.6
		for m in top.find_children("*", "MeshInstance3D", true, false):
			var d := ((m as Node3D).get_meta("point", Vector3.INF) as Vector3).distance_to(at)
			if d < best_d:
				best_d = d
				best = m
	if best:
		select_marker_node(best)
	else:
		camera.frame(AABB(at - Vector3.ONE * 2, Vector3.ONE * 4))
	return true


## Picks a marker as if clicked: the list, the Inspector and the move handles.
func select_marker_node(m: Node3D) -> void:
	editor.select("")
	var it := content.get_root()
	while it:
		if it.get_metadata(0) == m:
			var pa := it.get_parent()
			while pa:
				pa.collapsed = false
				pa = pa.get_parent()
			_tree_pick(it)
			content.scroll_to_item(it)
			break
		it = it.get_next_in_tree()
	editor.select_marker(m)
	camera.frame(_bounds(m).grow(3.0))


## Picks the marker the mouse ray passes nearest, within its size; false if there is none.
func _pick_marker(at: Vector2) -> bool:
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	var shape_t := INF
	var shape: Node3D = null
	var sn := _group_node("collisionshapes")
	if sn and sn.is_visible_in_tree():
		for mi: MeshInstance3D in sn.find_children("*", "MeshInstance3D", true, false):
			var local_from := mi.global_transform.affine_inverse() * from
			var local_dir := (mi.global_transform.affine_inverse().basis * dir).normalized()
			var hit = mi.get_aabb().grow(0.05).intersects_ray(local_from, local_dir)
			if hit != null:
				var t := from.distance_to(mi.global_transform * (hit as Vector3))
				if t < shape_t:
					shape_t = t
					shape = mi
	var pn := _group_node("collisionpieces")
	if pn and pn.is_visible_in_tree():
		for mi: MeshInstance3D in pn.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible or mi.mesh == null:
				continue
			var inv := mi.global_transform.affine_inverse()
			var local_from := inv * from
			var local_dir := (inv.basis * dir).normalized()
			if mi.get_aabb().grow(0.05).intersects_ray(local_from, local_dir) == null:
				continue
			var faces := mi.mesh.get_faces()
			for k in range(0, faces.size() - 2, 3):
				var hit = Geometry3D.ray_intersects_triangle(local_from, local_dir, faces[k], faces[k + 1], faces[k + 2])
				if hit != null:
					var t := from.distance_to(mi.global_transform * (hit as Vector3))
					if t < shape_t:
						shape_t = t
						shape = mi
	var top := _group_node("markers")
	if top == null or not top.is_visible_in_tree():
		if shape:
			select_shape(shape)
			return true
		return false
	var best: Node3D = null
	var best_t := shape_t
	for mi in top.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree() or not m.has_meta("marker"):
			continue   # a marker's facing arrow is picked as the marker
		var c := m.global_position
		var t := (c - from).dot(dir)
		if t <= 0 or t >= best_t:
			continue
		if (from + dir * t).distance_to(c) <= float(m.get_meta("radius", 0.3)) * (2.0 if m.mesh is CapsuleMesh else 1.0):
			best_t = t
			best = m
	if best == null:
		if shape:
			select_shape(shape)
			return true
		return false
	_select_marker_node(best)
	return true


## Selects a script marker as a click in the view does: in the list and the Inspector, with the move handles.
func _select_marker_node(best: Node3D) -> void:
	editor.select("")
	var it := content.get_root()
	while it:
		if it.get_metadata(0) == best:
			var pa := it.get_parent()
			while pa:
				pa.collapsed = false
				pa = pa.get_parent()
			_tree_pick(it)   # shows it in the Inspector
			content.scroll_to_item(it)
			break
		it = it.get_next_in_tree()
	editor.select_marker(best)


func _inspect_marker(node: Node3D) -> void:
	_level_inspected = false
	var p: Dictionary = node.get_meta("marker")
	var kind: String = p["kind"]
	if kind == "use":
		_inspect_use(p)
		return
	var pos: Vector3 = p["pos"]
	var n := (p["sources"] as Array).size()
	var set_axis := func(axis: int, t: String) -> void:
		if not t.strip_edges().is_valid_float():
			return
		var cm: Vector3 = (node.get_meta("marker") as Dictionary)["pos"]
		cm[axis] = float(t) * 100.0
		var at := PropEditor.to_godot(cm / 100.0) + (node.get_meta("offset", Vector3.ZERO) as Vector3)
		var from := node.global_position
		node.global_position = at
		editor.record_marker(node, from)
		_on_marker_moved(node, from, at)
	var rows := [["Kind", ScriptMarkers.KINDS[kind][0], ScriptMarkers.KINDS[kind][2]],
		["Used by", p["func"] if p["func"] != "" else "(not used)"],
		["Who / what", p["who"] if p["who"] != "" else "-"],
		["X (m)", "%.2f" % (pos.x / 100), "The game's X. Type a value to move the point: every script line below is rewritten", set_axis.bind(0)],
		["Y (m)", "%.2f" % (pos.y / 100), "The game's Y", set_axis.bind(1)],
		["Z (m)", "%.2f" % (pos.z / 100), "Up", set_axis.bind(2)],
		["In the script", "MakePoint(%sF, %sF, %sF)" % [ScriptMarkers._num(pos.x), ScriptMarkers._num(pos.y), ScriptMarkers._num(pos.z)], "Centimetres, as the script has it"]]
	var mine: Dictionary = added_of(node).get("settings", {})
	if ScriptMarkers.FACE_KINDS.has(kind) and (String(mine.get("kind", "")) != "spawn" or String(mine.get("clone", "")) == "1"):
		rows.append(["Faces", ScriptMarkers.face_text(p), "Which way it looks: the arrow on the marker. Read from the script line after it that turns it (PointAtLocation, PointAtAngle, PointAtCharacter)"])
	if p.has("orig"):
		var o: Vector3 = p["orig"]
		rows.append(["Moved from (m)", "%.2f, %.2f, %.2f" % [o.x / 100, o.y / 100, o.z / 100], "Where the game's own script has it"])
	elif p.get("yours", false):
		rows.append(["Yours", "Not in the game's own scripts", "Added or changed in this project"])
	var off := TURN_OFF_KINDS.has(kind) and marker_is_off(node)
	if off:
		rows.append(["Turned off", "Its script line is a comment", "Remove turned it off; Turn Back On returns it"])
	# what makes the scripts with this point run
	var runs := []
	var seen := {}
	for s: Array in p["sources"]:
		for e: Dictionary in _triggers.get(ScriptMarkers.script_key(s[0]), []):
			var text := ScriptMarkers.trigger_text(e)
			if seen.has(text):
				continue
			seen[text] = true
			var rel: String = e["from"]
			var line: int = e["line"]
			runs.append([text, func() -> void: Global.open_script(rel, line), "Open %s at line %d" % [rel, line]])
	var buttons := []
	for s: Array in (p["sources"] as Array).slice(0, 12):
		var rel: String = s[0]
		var line: int = s[1]
		buttons.append(["%s, line %d" % [rel.get_file(), line], func() -> void: Global.open_script(rel, line), rel])
	var move_text := "Drag it with the move handles (W) or type X, Y and Z above: the MakePoint on %s rewritten, and the scripts saved. Build to try it in the game." % ("its script line is" if n == 1 else "all %d script lines is" % n)
	var first: Array = (p["sources"] as Array)[0] if n > 0 else ["", 0]
	var top_buttons := [] if n == 0 else [["Open Script Line (%s, line %d)" % [String(first[0]).get_file(), int(first[1])],
		func() -> void: Global.open_script(String(first[0]), int(first[1])), "Open the script on the Scripts screen at the line with this point"]]
	if off:
		top_buttons.append(["Turn Back On", turn_off_marker.bind(node, true), "Make the script line that uses this point run again"])
	var sections := [{"name": "Script Marker", "rows": rows, "text": ScriptMarkers.CONTEXT.get(kind, ""), "buttons": top_buttons}]
	# the level's own characters whose start this point is: hunting and can't be hurt, without touching their scripts
	if kind == "character" and Global.has_project:
		var who_rows := []
		for name: String in _characters_at(p):
			var tw := LevelMade.tweak_of(_groups, name)
			var st: Dictionary = tw.get("settings", {})
			who_rows.append(["%s hunts the player" % name, String(st.get("hunt", "0")) == "1", "It turns on the player and attacks until one of them dies. A new script waits until it is in the level and starts the game's way of turning a character on the player on it; its own scripts are stopped", func(on: bool) -> void:
				_set_tweak(node, name, "hunt", on)])
			who_rows.append(["%s can't be hurt" % name, String(st.get("immune", "0")) == "1", "The player's attacks don't hurt it (Hittable 0)", func(on: bool) -> void:
				_set_tweak(node, name, "immune", on)])
		if not who_rows.is_empty():
			sections.append({"name": "Character Changes", "rows": who_rows, "text": "Applies in every part of the level and on every visit. Build to try it in the game."})
	var g := added_of(node)
	if not g.is_empty():
		sections.append(_added_section(node, g))
	else:
		sections.append({"name": "Copy It", "text": "Duplicate (Ctrl+D) opens Add with this point's kind and settings filled in, 1 m to the side.",
			"buttons": [["Duplicate  (Ctrl+D)", duplicate_marker.bind(node), "A new point like this one, written into the scripts as Add does"]]})
	sections.append_array([
		{"name": "Moving It", "text": move_text, "buttons": [["Put Back", put_back_marker.bind(node), "Where the game's own script has it, in every script line above (Ctrl+Z undoes it)"]] if p.has("orig") else []},
		{"name": "What Runs It", "text": ScriptMarkers.TRIGGER_NOTE if not runs.is_empty() else "Nothing in this level's scripts starts the script with this point: it may run when the level loads, or be started by the game itself.", "buttons": runs.slice(0, 10)},
		{"name": "Scripts (%d)" % n, "buttons": buttons}])
	Global.inspect_info({"title": _label(node), "sections": sections}, self)


# ---- things added with Add ---------------------------------------------------------------------------

## The characters a point of the game's scripts starts: the ones whose start script (or a script it runs) has it.
func _characters_at(p: Dictionary) -> Array:
	var r := []
	for s: Array in p["sources"]:
		for e: Dictionary in _triggers.get(ScriptMarkers.script_key(s[0]), []):
			if String(e["how"]) == "character" and not r.has(String(e["name"])):
				r.append(String(e["name"]))
	return r


func _set_tweak(node: Node3D, who: String, key: String, on: bool) -> void:
	var errors := LevelMade.set_tweak(Global.work_dir(), level, who, key, on)
	if not errors.is_empty():
		Global.log_error("Changing %s: %s" % [who, "; ".join(errors)])
	else:
		Global.log_message("%s %s %s." % [who, "now" if on else "no longer", "hunts the player" if key == "hunt" else "can't be hurt"], Global.LogKind.SCRIPT)
	_refresh_added([])
	_inspect_marker_again(node)

## The thing added with Add (LevelMade) that a marker's point belongs to, or {}.
func added_of(node: Node3D) -> Dictionary:
	if not is_instance_valid(node) or not node.has_meta("marker") or not Global.has_project:
		return {}
	var p: Dictionary = node.get_meta("marker")
	# its own scripts in the dcote folders, or a full copy's (police7) in the level's folders
	for src: Array in p["sources"]:
		var rel := String(src[0]).replace("\\", "/").to_lower()
		for g: Dictionary in _groups:
			for f: String in g["files"]:
				if f.to_lower() == rel:
					return g
	return {}


## What a marker's spawn is turned by in the view (with the Turn tool's green ring or [ and ]), or "" when it can't
## be turned: the main script of a spawn made with Add, or "game|<script>|<x> <y> <z>" for a character the game's own
## scripts put somewhere (the player too, when a line already turns them). A full copy made with Add (Police7) is
## not turned here: its scripts are the game's, written again from its settings.
func turnable_spawn(node: Node3D) -> String:
	if not is_instance_valid(node) or not node.has_meta("marker"):
		return ""
	var p: Dictionary = node.get_meta("marker")
	var kind := String(p.get("kind", ""))
	if not kind in ["character", "new", "player"]:
		return ""
	var g := added_of(node)
	if not g.is_empty():
		var s: Dictionary = g.get("settings", {})
		if kind == "player" or String(s.get("kind", "")) != "spawn" or String(s.get("clone", "")) == "1":
			return ""
		return String(g["main"])
	var file := String((p.get("face", {}) as Dictionary).get("file", ""))
	if file == "":
		for src: Array in p.get("sources", []):
			if src.size() >= 3 and int(src[2]) > 0:
				file = src[0]
				break
	if file == "":
		return ""
	var pos: Vector3 = p["pos"]
	var key := "game|%s|%d %d %d" % [file, roundi(pos.x), roundi(pos.y), roundi(pos.z)]
	if not node.has_meta("turn_key"):   # read from the script once per marker: the gizmo asks often
		node.set_meta("turn_key", key if not _game_turn(key, 0.0).has("error") else "")
	return String(node.get_meta("turn_key"))


## A thing made with Add as its scripts have it now (not as the markers last read them), by its main script; {} if gone.
func _added_now(main: String) -> Dictionary:
	if not Global.has_project or main == "":
		return {}
	for g: Dictionary in LevelMade.groups(Global.work_dir(), level):
		if String(g["main"]) == main:
			return g
	return {}


## Which way a spawn faces now, in degrees (key: from turnable_spawn): a spawn of Add by its Faces setting, a spawn
## of the game's scripts by the line that turns it; the game's default when nothing turns it.
func added_face(main: String) -> float:
	if main.begins_with("game|"):
		return float(_game_turn(main, 0.0).get("face", ScriptMarkers.DEFAULT_FACE_DEG))
	var face := String((_added_now(main).get("settings", {}) as Dictionary).get("face", ""))
	return fposmod(float(face), 360.0) if face.is_valid_float() else ScriptMarkers.DEFAULT_FACE_DEG


## Turns a spawn (key: from turnable_spawn). face is degrees as Faces has them ("" for the game's default, no line
## written). A spawn of Add has its scripts written again; a spawn of the game's scripts has the line that turns it
## changed, or one written after the line that puts it there. Returns what to give back to undo it: the setting it
## had, or for a spawn of the game's scripts the change that puts the line back.
func set_added_face(main: String, face: String) -> String:
	if main.begins_with("game|"):
		return _set_game_face(main, face)
	var g := _added_now(main)
	if g.is_empty():
		return face
	var s: Dictionary = (g["settings"] as Dictionary).duplicate(true)
	var was := String(s.get("face", ""))
	if was == face:
		return was
	s["face"] = face
	_change_added(g, s)
	return was


## The text of a script as it is now: in its editor when it is open there, else the file. Lines without their \r.
func _script_lines(rel: String) -> PackedStringArray:
	var se := get_tree().get_first_node_in_group("script_editor")
	var text: String = se.open_text(rel) if se and se.has_method("open_text") else ""
	if text == "":
		text = TextCodec.read_file(Global.work_dir().path_join(rel))
	return text.replace("\r\n", "\n").split("\n")


## How to turn a spawn of the game's scripts (key: "game|<script>|<x> <y> <z>") to deg, read from the script as it
## is now: see ScriptMarkers.turn_edit.
func _game_turn(key: String, deg: float) -> Dictionary:
	var parts := key.split("|")
	if parts.size() != 3:
		return {"error": "not a spawn of the game's scripts"}
	var rel := parts[1]
	if not Global.has_project or not FileAccess.file_exists(Global.work_dir().path_join(rel)):
		return {"error": "%s is missing" % rel.get_file()}
	return ScriptMarkers.turn_edit(_script_lines(rel), rel, parts[2], deg)


## Turns a spawn of the game's scripts: face is degrees, or a change to put back (JSON, from an undo). Returns the
## change that undoes this one (JSON), or "" when nothing changed.
func _set_game_face(key: String, face: String) -> String:
	var edit := {}
	if face.begins_with("{"):
		edit = JSON.parse_string(face)
	else:
		if not face.is_valid_float():
			return ""
		var r := _game_turn(key, fposmod(float(face), 360.0))
		if r.has("error"):
			Global.log_error("Turning it: " + String(r["error"]))
			return ""
		edit = r["edit"]
	_fill_old(edit)
	var e := _apply_script_edit(edit)
	if e != "":
		Global.log_error("Turning it: " + e)
		return ""
	var back := _undo_of(edit)
	var rel := String(edit["file"])
	Global.log_message("Turned the spawn in %s, line %d. Build to try it." % [rel.get_file(), int(edit["line"])], Global.LogKind.SCRIPT)
	var parts := key.split("|")
	var xyz := parts[2].split(" ")
	_select_near = Vector3(float(xyz[0]), float(xyz[1]), float(xyz[2]))
	_refresh_added([rel])
	return JSON.stringify(back)


## A change of _apply_script_edit with the text a script it writes has now as its old ("" when there is none), so that
## its undo puts that back.
func _fill_old(e: Dictionary) -> void:
	match String(e["how"]):
		"write":
			var path := Global.work_dir().path_join(String(e["file"]))
			e["old"] = "\n".join(_script_lines(String(e["file"]))).strip_edges(false, true) if FileAccess.file_exists(path) else ""
		"multi":
			for x: Dictionary in e["edits"]:
				_fill_old(x)


## The change that undoes a change of _apply_script_edit.
func _undo_of(edit: Dictionary) -> Dictionary:
	var back := edit.duplicate(true)
	match String(edit["how"]):
		"replace", "write":
			back["old"] = edit["new"]
			back["new"] = edit["old"]
		"insert":
			back["how"] = "remove"
			back["old"] = edit["new"]
			back["new"] = ""
		"remove":
			back["how"] = "insert"
			back["new"] = edit["old"]
			back["old"] = ""
		"multi":
			var all := []
			for x: Dictionary in edit["edits"]:
				all.push_front(_undo_of(x))
			back["edits"] = all
	return back


## One change to one line of a script ({how: replace, insert or remove, file, line (1-based), old, new}): in its
## editor when it is open there, else the file. {how: write} writes a whole script (new; "" deletes it), and {how:
## multi, edits} makes each change of edits in turn. Returns "" or what went wrong.
func _apply_script_edit(e: Dictionary) -> String:
	var rel := String(e["file"])
	var line := int(e["line"])
	var se := get_tree().get_first_node_in_group("script_editor")
	var path := Global.work_dir().path_join(rel)
	match String(e["how"]):
		"replace":
			return se.replace_line(rel, line, e["old"], e["new"]) if se else ScriptRefs.replace_line_in_file(path, line, e["old"], e["new"])
		"insert":
			return se.insert_line(rel, line - 1, e["new"]) if se else LevelMade.insert_line_in_file(path, line - 1, e["new"])
		"remove":
			return se.remove_line(rel, line, e["old"]) if se else LevelMade.remove_line_in_file(path, line, e["old"])
		"write":
			if String(e["new"]) == "":
				if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
					return "could not delete " + rel.get_file()
				return ""
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			return LevelMade.write(Global.work_dir(), rel, String(e["new"]).split("\n"))
		"multi":
			for x: Dictionary in e["edits"]:
				var err := _apply_script_edit(x)
				if err != "":
					return err
			return ""
	return "an unknown change"


## Shows a marker's arrow turned to deg while its ring is dragged, before anything is written.
func preview_face(node: Node3D, deg: float) -> void:
	if not is_instance_valid(node):
		return
	for c in node.get_children():
		if c.has_meta("face_arrow"):
			(c as Node3D).rotation.y = -deg_to_rad(deg)   # deg_dir in the view: (sin, 0, -cos)
	overlay.text = "Faces %s degrees (0 is +Y, 90 is +X)" % ScriptMarkers._num(roundf(fposmod(deg, 360.0)))
	overlay.visible = true


## The ring was let go: the help comes back. redraw (the turn called off): the arrow is drawn again as written.
func end_face_preview(node: Node3D, redraw: bool) -> void:
	if redraw and is_instance_valid(node) and node is MeshInstance3D:
		_set_face_arrow(node as MeshInstance3D)
	overlay.visible = _measuring or ViewControls.shown()
	_update_overlay()


## The way from a point (game centimetres) to the camera, in degrees as Faces has them: 0 is +Y, 90 is +X.
func camera_face_deg(from_cm: Vector3) -> float:
	var cam := PropEditor.to_game(camera.global_position) * 100.0
	var d := Vector2(cam.x - from_cm.x, cam.y - from_cm.y)
	return 0.0 if d.length() < 1.0 else ScriptMarkers.dir_deg(d)


## The Inspector's section for a thing added: its settings (each change writes its scripts again), Duplicate, Remove.
func _added_section(node: Node3D, g: Dictionary) -> Dictionary:
	var s: Dictionary = g["settings"]
	var buttons := [["Remove It  (Delete)", remove_added.bind(g), "Delete its scripts (%s) and the RunScript line that starts it" % ", ".join((g["files"] as Array).map(func(f: String) -> String: return f.get_file()))]]
	if s.is_empty():
		return {"name": "Added by You", "text": "Made with Add (%s) before the Studio kept its settings: remove it and add it again to change them." % g["what"], "buttons": buttons}
	buttons.push_front(["Duplicate  (Ctrl+D)", duplicate_marker.bind(node), "Another with the same settings, 1 m to the side"])
	if String(s.get("kind", "")) == "spawn" and String(s.get("clone", "")) != "1":
		var pos: Vector3 = (node.get_meta("marker") as Dictionary)["pos"]
		buttons.push_front(["Face the Camera", func() -> void:
			var ns: Dictionary = s.duplicate(true)
			ns["face"] = ScriptMarkers._num(roundf(camera_face_deg(pos)))
			editor.record_face(String(g["main"]), String(s.get("face", "")))
			_change_added(g, ns), "Turn it to look toward where the view is now"])
	var work := Global.work_dir()
	var folder := LevelMade.level_folder(work, level)
	var set_s := func(key: String, value: Variant) -> void:
		var ns: Dictionary = s.duplicate(true)
		ns[key] = value
		_change_added(g, ns)
	var rows := [["What", String(LevelMade.KINDS.get(s.get("kind", ""), ["?"])[0]).trim_suffix(" Here..."), LevelMade.KINDS.get(s.get("kind", ""), ["", ""])[1]]]
	var starts := LevelMade.starts(work, level, folder)
	var labels := starts.map(func(st: Array) -> String: return st[0])
	var cur := 0
	for i in starts.size():
		if String(starts[i][2]).to_lower() == String(s.get("target", "")).to_lower():
			cur = i
	if not (g["starts"] as Array).is_empty() and cur == 0 and String(s.get("target", "")).to_lower() != String(starts[0][2]).to_lower():
		labels.append("Started from %s" % String(s.get("target", "")).get_file())
		cur = labels.size() - 1
	rows.append(["Happens", labels[cur], "What makes it happen: the RunScript line that starts it moves to that script", func(i: int) -> void:
		if i < starts.size():
			var ns: Dictionary = s.duplicate(true)
			ns["target"] = starts[i][2]
			ns["when"] = starts[i][1]
			_change_added(g, ns), labels, cur])
	rows.append(["After (s)", String(s.get("delay", "0")), "A wait before it happens (a Wait line at the top of its script)", func(t: String) -> void:
		if t.strip_edges().is_valid_float():
			set_s.call("delay", ScriptMarkers._num(maxf(float(t), 0.0)))])
	match String(s.get("kind", "")):
		"spawn", "stored", "glance":
			rows.append(["Name", String(s.get("name", "")), "What scripts call it" + (" (another name if a script of the level already adds one with this name)" if s["kind"] == "spawn" else ""), func(t: String) -> void:
				if t.strip_edges() != "":
					set_s.call("name", t.strip_edges().replace("\"", ""))])
	match String(s.get("kind", "")):
		"spawn":
			var model: Array = s.get("model", ["?", "0", "1"])
			rows.append(["Character", "%s (class %s)" % [model[0], model[1]], "Add another spawn to pick another character"])
			if s.get("reuse", "0") == "1":
				rows.append(["Model", String(s.get("model_name", "")), "The level's own model of this character, made by its main script: many characters can share one, as the game's do"])
			var weapons := LevelMade.WEAPONS.map(func(w: String) -> String: return w if w != "" else "(none)")
			rows.append(["Weapon", weapons[maxi(LevelMade.WEAPONS.find(String(s.get("weapon", ""))), 0)], "Given with AddWeapon and SelectWeapon", func(i: int) -> void:
				set_s.call("weapon", LevelMade.WEAPONS[i]), weapons, maxi(LevelMade.WEAPONS.find(String(s.get("weapon", ""))), 0)])
			# the one it behaves like: the level's characters, as Add lists them
			var likes := [""]
			var like_labels := ["(nobody: just stands there)"]
			for c: Array in LevelMade.characters(work, level):
				likes.append(String(c[1]))
				like_labels.append("%s (%s)" % [c[0], String(c[1]).get_file().get_basename()])
			var like_at := -1
			for i in likes.size():
				if String(likes[i]).to_lower() == String(s.get("like", "")).to_lower():
					like_at = i
			if like_at < 0:
				likes.append(String(s.get("like", "")))
				like_labels.append(String(s.get("like", "")).get_file())
				like_at = likes.size() - 1
			rows.append(["Behaves like", like_labels[like_at], "Its setup lines (name text, stats, weapons) are copied from this character's start script. With Scripts set to Its Own, a numbered one (Police1) is copied whole as the next free number", func(i: int) -> void:
				if i < likes.size():
					set_s.call("like", likes[i]), like_labels, like_at])
			if String(s.get("clone", "")) != "1":
				var face := String(s.get("face", ""))
				rows.append(["Faces (degrees)", ScriptMarkers._num(float(face)) if face.is_valid_float() else "", "Which way it looks when it appears, shown by the arrow: 0 is the level's +Y (the green axis), 90 is +X (the red axis). Leave it empty for the game's default (no line written). Or turn it in the view: the Turn tool's green ring (E), or [ and ] (Shift for 1 degree)", func(t: String) -> void:
					var v := t.strip_edges()
					var nf := "" if v == "" else ScriptMarkers._num(fposmod(float(v), 360.0)) if v.is_valid_float() else face
					if nf != face:
						editor.record_face(String(g["main"]), face)
						set_s.call("face", nf)])
			rows.append(["Hunts the player", String(s.get("hunt", "0")) == "1", "It turns on the player and attacks until one of them dies", func(on: bool) -> void:
				set_s.call("hunt", "1" if on else "0")])
			rows.append(["Can't be hurt", String(s.get("immune", "0")) == "1", "The player's attacks don't hurt it", func(on: bool) -> void:
				set_s.call("immune", "1" if on else "0")])
			var idle := String(s.get("idle", "0")) == "1"
			rows.append(["Scripts", "Idle" if idle else "Its own", "Idle: no script of the game's moves or talks to it. Its own: it runs the behaviour scripts of the one it behaves like", func(i: int) -> void:
				set_s.call("idle", "1" if i == 0 else "0"), ["Idle", "Its own"], 0 if idle else 1])
		"sound":
			rows.append(["Sound", String(s.get("sound", "")).get_file(), String(s.get("sound", ""))])
			rows.append(["Heard within (m)", String(s.get("range", "50")), "How far away it can be heard", func(t: String) -> void:
				if t.strip_edges().is_valid_float():
					set_s.call("range", ScriptMarkers._num(clampf(float(t), 1, 500)))])
			rows.append(["Volume", String(s.get("volume", "1")), "1 is the sound's own loudness", func(t: String) -> void:
				if t.strip_edges().is_valid_float():
					set_s.call("volume", ScriptMarkers._num(clampf(float(t), 0.05, 4)))])
			var looped := String(s.get("loop", "0")) == "1"
			rows.append(["Repeat", "Loop" if looped else "Once", "Loop plays it over and over until a script stops it", func(i: int) -> void:
				set_s.call("loop", str(i)), ["Once", "Loop"], 1 if looped else 0])
			if looped:
				rows.append(["Stop with", LevelMade.stop_line(s), "Put this line in a script to stop the loop" if LevelMade.bank_loops(s)
					else "Put this line in a script to stop the loop. The sound plays to its end first"])
		"look":
			rows.append(["Turn time (s)", String(s.get("time", "0")), "How long the view takes to turn", func(t: String) -> void:
				if t.strip_edges().is_valid_float():
					set_s.call("time", ScriptMarkers._num(maxf(float(t), 0)))])
		"path":
			var whos := LevelMade.characters(work, level).map(func(c: Array) -> String: return c[0])
			var wi := maxi(whos.find(String(s.get("who", ""))), 0)
			if not whos.is_empty():
				rows.append(["Who", whos[wi], "A character of this level", func(i: int) -> void: set_s.call("who", whos[i]), whos, wi])
			rows.append(["How", "Runs" if s.get("run", "0") == "1" else "Walks", "Walks or runs there", func(i: int) -> void:
				set_s.call("run", "1" if i == 1 else "0"), ["Walks", "Runs"], 1 if s.get("run", "0") == "1" else 0])
		"stored":
			rows.append(["In your scripts", "D_GetGlobalPoint(\"%s\")" % s.get("name", ""), "What gives this point in a script (copy it from here)"])
		"glance":
			rows.append(["Noticed within (m)", String(s.get("range", "4")), "How near a character must come", func(t: String) -> void:
				if t.strip_edges().is_valid_float():
					set_s.call("range", ScriptMarkers._num(clampf(float(t), 0.5, 50)))])
		"event":
			rows.append(["Script line", String(s.get("line", "")), "The line that runs: change its numbers or names here", func(t: String) -> void:
				if t.strip_edges() != "":
					set_s.call("line", t.strip_edges())])
			rows.append(["Player within (m)", String(s.get("range", "0")), "It happens when the player comes this close (0: at once)", func(t: String) -> void:
				if t.strip_edges().is_valid_float():
					set_s.call("range", ScriptMarkers._num(clampf(float(t), 0, 100)))])
	var text := "Made with Add. A change here writes its scripts again (they stay where they are; the marker keeps its place)."
	if String(s.get("kind", "")) == "sound":
		buttons.push_front(["Choose Another Sound...", func() -> void:
			SoundPickerScript.pick(self, func(rel: String) -> void: set_s.call("sound", rel), String(s.get("sound", "")), level),
			"Pick the sound it plays: the list shows the sounds this level can play"])
		if not SoundPickerScript.plays_in(String(s.get("sound", "")), level):
			text = "SILENT IN THIS LEVEL. " + (SoundPickerScript.NOT_HERE % SoundPickerScript.level_bank(level)) + "\n\n" + text
	return {"name": "Added by You", "text": text, "rows": rows, "buttons": buttons}


func _change_added(g: Dictionary, s: Dictionary) -> void:
	var errors := LevelMade.change(Global.work_dir(), level, g, s)
	if not errors.is_empty():
		Global.log_error("Changing it: " + "; ".join(errors))
	else:
		Global.log_message("Changed: %s (%s)." % [LevelMade.describe(s), String(g["main"]).get_file()], Global.LogKind.SCRIPT)
	_refresh_added(g["files"])


## Removes a thing added with Add: its scripts and its RunScript line.
## The kinds of the game's own points whose use can be turned off without breaking the script: one call that only
## plays, looks, walks or teleports. A character's place, a stored point or point maths are read by other lines.
const TURN_OFF_KINDS := ["sound", "look", "path", "player", "glance"]
const OFF_NAME := "script point"


## The script lines that use a marker's point and can be turned off (or are): [[rel, line, text]]. Only a line that
## is the call alone (not "n = D_PlaySound...(...)", whose result other lines read).
func marker_off_lines(node: Node3D) -> Array:
	var p: Dictionary = node.get_meta("marker", {})
	var r := []
	var se := get_tree().get_first_node_in_group("script_editor")
	for src: Array in p.get("sources", []):
		if src.size() < 3 or int(src[2]) <= 0:
			continue
		var rel: String = src[0]
		var text: String = se.open_text(rel) if se and se.has_method("open_text") else ""
		if text == "":
			text = TextCodec.read_file(Global.work_dir().path_join(rel))
		var lines := text.replace("\r\n", "\n").split("\n")
		var i := int(src[2]) - 1
		if i >= lines.size():
			continue
		var code := ScriptRefs.turned_on(lines[i], OFF_NAME).strip_edges()
		if RegEx.create_from_string("^\\w+\\s*\\(.*\\)\\s*;\\s*(//.*)?$").search(code):
			r.append([rel, i + 1, lines[i]])
	return r


## Whether the marker's use lines are turned off now.
func marker_is_off(node: Node3D) -> bool:
	var lines := marker_off_lines(node)
	return not lines.is_empty() and lines.all(func(l: Array) -> bool: return String(l[2]).contains(ScriptRefs.mark(OFF_NAME)))


## Remove on a point of the game's scripts: its use line turned into a comment, so nothing plays, walks or looks there.
func turn_off_marker(node: Node3D, on := false) -> void:
	var se := get_tree().get_first_node_in_group("script_editor")
	var n := 0
	for l: Array in marker_off_lines(node):
		var text: String = l[2]
		var is_off := text.contains(ScriptRefs.mark(OFF_NAME))
		if is_off == (not on):
			continue
		var new := ScriptRefs.turned_on(text, OFF_NAME) if on else ScriptRefs.turned_off(text, OFF_NAME)
		var e := _replace_line(se, l[0], l[1], text, new)
		if e != "":
			Global.log_error(e)
			continue
		n += 1
	if n == 0:
		Global.log_error("Nothing to turn %s: the line that uses this point is not one call on its own." % ("on" if on else "off"))
		return
	Global.log_message("%s %d script line(s) that use the point. Build to try it." % ["Turned on" if on else "Turned off", n], Global.LogKind.SCRIPT)
	ScriptMarkers.clear_cache(level)
	Global.refresh_script_status()
	_inspect_marker_again(node)


func _inspect_marker_again(node: Node3D) -> void:
	if is_instance_valid(node) and editor.marker == node:
		_sync_selection_buttons("")
		_inspect_marker(node)


func remove_added(g: Dictionary) -> void:
	if Global.is_busy() or Workflow.game_running:
		return
	var errors := LevelMade.remove(Global.work_dir(), g)
	if not errors.is_empty():
		Global.log_error("Removing it: " + "; ".join(errors))
		return
	Global.log_message("Removed: %s (deleted %s, and the line that started it)." % [g["what"], ", ".join((g["files"] as Array).map(func(f: String) -> String: return f.get_file()))], Global.LogKind.SCRIPT)
	editor.select_marker(null)
	_refresh_added([])
	Workflow.invalidate_reset_outputs(true, PackedStringArray([level]))


## Props > Remove All Added: every thing Add wrote into the level's scripts, and every copied prop.
func remove_all_added() -> void:
	var errors := []
	var n := 0
	# read again after each: taking one thing's lines out moves the lines of the others in the same script
	var gs := LevelMade.groups(Global.work_dir(), level)
	var left := gs.size()
	while not gs.is_empty() and left > 0:
		errors.append_array(LevelMade.remove(Global.work_dir(), gs[0]))
		n += 1
		left -= 1
		gs = LevelMade.groups(Global.work_dir(), level)
	# the shared scripts characters were given (hunting, can't be hurt): nothing runs them now
	for f: String in [LevelMade.HUNT_FILE, LevelMade.IMMUNE_FILE]:
		var rel := LevelMade.lib_rel(Global.work_dir(), level, f)
		if rel != "" and FileAccess.file_exists(Global.work_dir().path_join(rel)):
			DirAccess.remove_absolute(Global.work_dir().path_join(rel))
	var lib := LevelMade.lib_rel(Global.work_dir(), level, LevelMade.HUNT_FILE).get_base_dir()
	if lib != "" and DirAccess.dir_exists_absolute(Global.work_dir().path_join(lib)) and DirAccess.get_files_at(Global.work_dir().path_join(lib)).is_empty():
		DirAccess.remove_absolute(Global.work_dir().path_join(lib))
	var copies := 0
	for id: String in editor.pivots.keys():
		if editor.is_copy(id):
			editor.delete_copy(id, false)
			copies += 1
	if not errors.is_empty():
		Global.log_error("Removing: " + "; ".join(errors))
	Global.log_message("Removed everything added to %s: %d thing(s) from the scripts, %d copied prop(s)." % [level, n, copies], Global.LogKind.SCRIPT)
	editor.select_marker(null)
	_refresh_added([])


func _refresh_added(select: Array) -> void:
	ScriptMarkers.clear_cache(level)
	scripts_added(select, "", 0)
	Global.refresh_script_status()


## Duplicate (Ctrl+D) on a script marker: a thing added is written again with the same settings, 1 m to the side; a
## point of the game's scripts opens Add with its kind and what can be read from it filled in.
func duplicate_marker(node: Node3D) -> void:
	if is_instance_valid(node) and (node.get_meta("marker", {}) as Dictionary).get("fixed", false):
		Global.log_message("A use point can't be copied yet: a new one needs a new object in the level file. Move this one instead, or turn it off.")
		return
	if is_instance_valid(node) and node.has_meta("piece"):
		Global.log_message("A loose piece of the game's collision can't be copied: add a collision shape instead (Collision menu).")
		return
	if is_instance_valid(node) and node.has_meta("shape"):
		var sh: Array = _shapes[int(node.get_meta("shape"))]
		add_shape(sh[0], (sh[1] as Vector3) + Vector3(100, 0, 0), sh[2], sh[3], sh[4])
		return
	if not is_instance_valid(node) or not Global.has_project or not Global.is_extracted():
		return
	var p: Dictionary = node.get_meta("marker")
	var at: Vector3 = (p["pos"] as Vector3) + Vector3(100, 0, 0)
	var g := added_of(node)
	if not g.is_empty() and not (g["settings"] as Dictionary).is_empty():
		var s: Dictionary = (g["settings"] as Dictionary).duplicate(true)
		s.erase("model_name")
		s.erase("reuse")
		if s.has("name") and s["kind"] != "spawn":
			s["name"] = LevelAdd._next_name(String(s["name"]))
		LevelAdd.add_now(self, s, at)
		return
	var kinds := {"character": "spawn", "new": "spawn", "sound": "sound", "player": "player", "look": "look", "path": "path", "stored": "stored"}
	var kind: String = kinds.get(p["kind"], "")
	if kind == "":
		Global.alert("Add can't make a point of this kind (%s). Add makes spawns, sounds, player teleports, look-at, walk-to, named and glance points." % ScriptMarkers.KINDS[p["kind"]][0], "Duplicate")
		return
	var s := {}
	match kind:
		"spawn":
			s["like"] = (p["sources"] as Array)[0][0]   # its start script: where TeleportToPosition puts it
			if String(p["who"]) != "":
				s["name"] = p["who"]
		"path":
			s["who"] = p["who"]
		"stored":
			s["name"] = p["who"]
		"sound":
			if String(p["who"]) != "":
				s["sound"] = preload("res://src/Classes/Links.gd").sound_rel(String(p["who"]))
	LevelAdd.open(self, kind, at, s)


# ---- collision shapes (dcotemod level collision --shape-...) -----------------------------------------------

## kind -> menu text, tooltip, size (cm)
const SHAPES := [
	["box", "Collision Box Here", "A solid box (1 m) where the view is looking, added to the level's collision: pick it to move it with the handles, and to set its size and turn in the Inspector", Vector3(100, 100, 100)],
	["cylinder", "Collision Cylinder Here", "An upright solid cylinder (0.6 m across, 2 m high) where the view is looking: a post, a pillar", Vector3(60, 60, 200)],
	["ramp", "Collision Ramp Here", "A ramp rising along its X side (3 m long, 1.5 m wide, 1 m high) where the view is looking: turn it in the Inspector", Vector3(300, 150, 100)],
	["panel", "Collision Panel Here", "A flat square to stand on (2 x 2 m) where the view is looking: a floor, a ledge, a bridge", Vector3(200, 200, 1)],
	["cut", "Collision Opening Here", "A box (1.2 m wide, 2.2 m high) that takes the game's collision out where it is, keeping the parts around it: open a blocked doorway or a gap in a wall. Drawn red; size and turn it like the others. View > Collision shows the result", Vector3(120, 60, 220)],
]


static func _shape_text(sh: Array) -> String:
	var p: Vector3 = sh[1]
	var z: Vector3 = sh[2]
	return "%s,%s,%s,%s,%s,%s,%s,%s,%d" % [sh[0], ScriptMarkers._num(p.x), ScriptMarkers._num(p.y), ScriptMarkers._num(p.z),
		ScriptMarkers._num(z.x), ScriptMarkers._num(z.y), ScriptMarkers._num(z.z), ScriptMarkers._num(sh[3]), int(sh[4])]


func _load_shapes(select_last := false) -> void:
	if level == "":
		return
	var lv := level
	editor._run(PackedStringArray(["level", "collision", level, "--shapes"]), func(code: int, out: String) -> void:
		if lv != level:
			return
		_shapes.clear()
		if code == 0:
			for l in out.split("\n", false):
				var t := l.strip_edges().split("\t")
				if t.size() != 2 or not t[0].is_valid_int():
					continue
				var v := t[1].split(",")
				if v.size() < 9:
					continue
				_shapes.append([v[0], Vector3(float(v[1]), float(v[2]), float(v[3])), Vector3(float(v[4]), float(v[5]), float(v[6])), float(v[7]), int(v[8])])
		_shapes_level = lv
		_build_shapes()
		if select_last and not _shapes.is_empty():
			var sn := _group_node("collisionshapes")
			if sn and sn.get_child_count() > 0:
				select_shape(sn.get_child(sn.get_child_count() - 1)))


## The shapes as see-through orange solids (a node "CollisionShapes" in the level), each pickable and movable.
func _build_shapes() -> void:
	if _scene == null:
		return
	var old := _group_node("collisionshapes")
	var was: int = editor.marker.get_meta("shape", -1) if editor.marker != null and is_instance_valid(editor.marker) and editor.marker.has_meta("shape") else -1
	if was >= 0:
		editor.select_marker(null)
	if old:
		old.free()
	if _shapes.is_empty():
		return
	var top := Node3D.new()
	top.name = "CollisionShapes"
	_scene.add_child(top)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.55, 0.1, 0.45)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	for i in _shapes.size():
		var sh: Array = _shapes[i]
		var z: Vector3 = sh[2] / 100.0   # metres: X, Y (game), height
		var mi := MeshInstance3D.new()
		var lift := z.z / 2.0
		match String(sh[0]):
			"cylinder":
				var c := CylinderMesh.new()
				c.top_radius = 0.5
				c.bottom_radius = 0.5
				c.height = 1.0
				c.radial_segments = 16
				mi.mesh = c
				mi.scale = Vector3(z.x, z.z, z.y)
			"ramp":
				var pr := PrismMesh.new()
				pr.left_to_right = 1.0
				pr.size = Vector3(z.x, z.z, z.y)
				mi.mesh = pr
			"panel":
				var pl := BoxMesh.new()
				pl.size = Vector3(z.x, 0.02, z.y)
				mi.mesh = pl
				lift = z.z
			_:
				var b := BoxMesh.new()
				b.size = Vector3(z.x, z.z, z.y)
				mi.mesh = b
		mi.material_override = mat
		if sh[0] == "cut":   # an opening: red, so it reads as taken away
			var cm := mat.duplicate() as StandardMaterial3D
			cm.albedo_color = Color(1.0, 0.15, 0.15, 0.35)
			mi.material_override = cm
		var bottom := PropEditor.to_godot((sh[1] as Vector3) / 100.0)
		top.add_child(mi)
		mi.position = bottom + Vector3(0, lift, 0)
		mi.rotation.y = deg_to_rad(float(sh[3]))
		mi.set_meta("shape", i)
		mi.set_meta("base_scale", mi.scale)
		mi.set_meta("offset", Vector3(0, lift, 0))
		mi.set_meta("label", ("Collision opening %d" if sh[0] == "cut" else "Collision " + String(sh[0]) + " %d") % (i + 1))
		if i == was:
			editor.select_marker(mi)
	top.visible = true
	if _show["collision"]:
		_refill_keep.call_deferred()


## Adds a shape of a kind (SHAPES) at a point (cm), written into the level's collision, and picks it.
func add_shape(kind: String, at_cm: Vector3, size := Vector3.ZERO, yaw := 0.0, surface := -1) -> void:
	if level == "":
		return
	if size == Vector3.ZERO:
		for sd: Array in SHAPES:
			if sd[0] == kind:
				size = sd[3]
	var sh := [kind, Vector3(snappedf(at_cm.x, 1), snappedf(at_cm.y, 1), snappedf(at_cm.z, 1)), size, yaw, surface]
	editor._run(PackedStringArray(["level", "collision", level, "--shape-add", _shape_text(sh)]), func(code: int, out: String) -> void:
		_after_collision(code, out)
		if code == 0:
			Global.log_message("Added a collision %s to %s (%s). Build and start a New Game to try it." % [kind, level, out.strip_edges().get_slice("\n", 0)])
		_load_shapes(true))


func _write_shape(i: int) -> void:
	editor._run(PackedStringArray(["level", "collision", level, "--shape-set", "%d,%s" % [i, _shape_text(_shapes[i])]]), func(code: int, out: String) -> void:
		_after_collision(code, out)
		_build_shapes())


func remove_shape(i: int) -> void:
	if i < 0 or i >= _shapes.size():
		return
	editor.select_marker(null)
	editor._run(PackedStringArray(["level", "collision", level, "--shape-remove", str(i)]), func(code: int, out: String) -> void:
		_after_collision(code, out)
		_load_shapes())


## Picks a collision shape: the move handles, and its size and turn in the Inspector.
func select_shape(node: Node3D) -> void:
	_select_solid(node)


func _inspect_shape(node: Node3D) -> void:
	_level_inspected = false
	var i: int = node.get_meta("shape")
	if i >= _shapes.size():
		return
	var sh: Array = _shapes[i]
	var p: Vector3 = sh[1]
	var z: Vector3 = sh[2]
	var set_v := func(slot: int, axis: int, t: String, lo: float) -> void:
		if not t.strip_edges().is_valid_float():
			return
		var v: Vector3 = _shapes[i][slot]
		v[axis] = maxf(float(t) * 100.0, lo)
		_shapes[i][slot] = v
		_write_shape(i)
		_inspect_shape.call_deferred(node)
	var kinds := SHAPES.map(func(sd: Array) -> String: return sd[0])
	var rows := [
		["Kind", sh[0], "", func(k: int) -> void:
			_shapes[i][0] = kinds[k]
			_write_shape(i), kinds, kinds.find(sh[0])],
		["X (m)", "%.2f" % (p.x / 100), "The middle of its bottom: the game's X", set_v.bind(1, 0, -INF)],
		["Y (m)", "%.2f" % (p.y / 100), "The game's Y", set_v.bind(1, 1, -INF)],
		["Z (m)", "%.2f" % (p.z / 100), "Up: where its bottom is", set_v.bind(1, 2, -INF)],
		["Length X (m)", "%.2f" % (z.x / 100), "Along its own X (the ramp rises this way)", set_v.bind(2, 0, 1.0)],
		["Width Y (m)", "%.2f" % (z.y / 100), "Along its own Y", set_v.bind(2, 1, 1.0)],
		["Height (m)", "%.2f" % (z.z / 100), "How high it is (a panel: how far above its point it floats)", set_v.bind(2, 2, 1.0)],
		["Turn (degrees)", ScriptMarkers._num(sh[3]), "About the vertical", func(t: String) -> void:
			if t.strip_edges().is_valid_float():
				_shapes[i][3] = fposmod(float(t), 360.0)
				_write_shape(i)],
		["Surface", str(sh[4]), "The surface type (what footsteps on it sound like, as numbered in Collision > Save Collision as OBJ: surface_19 is 19). -1: the level's most common", func(t: String) -> void:
			if t.strip_edges().is_valid_int():
				_shapes[i][4] = clampi(int(t), -1, 255)
				_write_shape(i)],
	]
	Global.inspect_info({"title": "Collision %s %d" % [sh[0], i + 1], "sections": [
		{"name": "Collision Shape", "text": "A solid you added to the level's collision: the player and characters stand on it and bump into it. Drag it with the move handles (W) or type its place and size here. Build, then start a New Game to try it.", "rows": rows},
		{"name": "Actions", "buttons": [
			["Duplicate  (Ctrl+D)", func() -> void: add_shape(sh[0], (sh[1] as Vector3) + Vector3(100, 0, 0), sh[2], sh[3], sh[4]), "Another like it, 1 m to the side"],
			["Remove It  (Delete)", remove_shape.bind(i), "Take it out of the level's collision"],
			["Show the Collision", func() -> void:
				if not _show["collision"]:
					_on_view_menu(ViewMenu.COLLISION), "View > Collision: the level's collision lines, with this shape"]]}]}, self)


# ---- loose collision pieces (dcotemod level collision --pieces) --------------------------------------------

## The game's collision on nothing the level draws (an invisible wall, a blocker, a step of the collision's own):
## each a see-through cyan solid while View > Collision is on, listed under Collision in the tree, and moved, turned
## or taken out like a collision shape. Collision on props and room parts goes with them and is not listed.
func _load_pieces() -> void:
	if level == "" or _scene == null:
		return
	var lv := level
	_pieces_level = lv
	editor._run(PackedStringArray(["level", "collision", level, "--pieces", "--tris"]), func(code: int, out: String) -> void:
		if lv != level or _scene == null:
			return
		_pieces = _parse_pieces(out) if code == 0 else []
		if code != 0:
			Global.log_error("Reading the loose collision pieces of %s failed. See the Output panel." % lv)
		_build_pieces()
		_refill_keep()
		_test_pieces.call_deferred())


## Lines of dcotemod level collision --pieces --tris: ID, triangles, box (cm), state, surface; then a line (starting
## with a tab) of the piece's corners where the game has them.
static func _parse_pieces(out: String) -> Array:
	var r := []
	for raw in out.split("\n", false):
		var l := raw.trim_suffix("\r")
		if l.begins_with("\t"):
			if r.is_empty():
				continue
			var f := l.strip_edges().split_floats(",")
			var c := PackedVector3Array()
			for k in range(0, f.size() - 2, 3):
				c.append(Vector3(f[k], f[k + 1], f[k + 2]))
			(r[-1] as Dictionary)["corners"] = c
			continue
		var t := l.split("\t")
		if t.size() < 5 or not t[0].is_valid_int():
			continue
		var b := t[2].split_floats(",")
		if b.size() != 6:
			continue
		var lo := Vector3(b[0], b[1], b[2])
		var hi := Vector3(b[3], b[4], b[5])
		var p := {"id": int(t[0]), "tris": int(t[1]), "min": lo, "max": hi, "surface": int(t[4]),
			"pivot": Vector3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z), "move": Vector3.ZERO, "yaw": 0.0, "removed": false,
			"corners": PackedVector3Array()}
		if t[3] == "removed":
			p["removed"] = true
		elif t[3] != "game":
			var m := t[3].split_floats(",")
			if m.size() >= 3:
				p["move"] = Vector3(m[0], m[1], m[2])
			if m.size() >= 4:
				p["yaw"] = m[3]
		r.append(p)
	return r


## What a piece looks like from its box: a floor (flat), a wall (thin) or a block.
static func _piece_label(p: Dictionary) -> String:
	var z: Vector3 = (p["max"] as Vector3) - (p["min"] as Vector3)
	var kind := "Floor" if z.z < 5.0 else "Wall" if minf(z.x, z.y) < 15.0 else "Block"
	return "%s %d" % [kind, p["id"]]


func _build_pieces() -> void:
	if _scene == null:
		return
	var old := _group_node("collisionpieces")
	var was: int = editor.marker.get_meta("piece", -1) if editor.marker != null and is_instance_valid(editor.marker) and editor.marker.has_meta("piece") else -1
	if was >= 0:
		editor.select_marker(null)
	if old:
		old.free()
	if _pieces.is_empty():
		return
	var top := Node3D.new()
	top.name = "CollisionPieces"
	_scene.add_child(top)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.2, 0.85, 1.0, 0.2)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for p: Dictionary in _pieces:
		var pivot: Vector3 = p["pivot"]
		var verts := PackedVector3Array()
		for c: Vector3 in p["corners"]:
			verts.append(PropEditor.to_godot((c - pivot) / 100.0))
		var mi := MeshInstance3D.new()
		if verts.size() >= 3:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Piece %d" % p["id"]
		top.add_child(mi)
		mi.set_meta("piece", p["id"])
		mi.set_meta("label", _piece_label(p))
		var lo: Vector3 = p["min"]
		var hi: Vector3 = p["max"]
		mi.set_meta("box", AABB(PropEditor.to_godot(lo / 100.0), Vector3.ZERO).expand(PropEditor.to_godot(hi / 100.0)))
		p["node"] = mi
		_place_piece(p)
		if p["id"] == was:
			editor.select_marker(mi)
	top.visible = _show["collision"]


## A piece where its move and turn put it (hidden when taken out).
func _place_piece(p: Dictionary) -> void:
	var mi: MeshInstance3D = p.get("node")
	if mi == null or not is_instance_valid(mi):
		return
	mi.position = PropEditor.to_godot(((p["pivot"] as Vector3) + (p["move"] as Vector3)) / 100.0)
	mi.rotation = Vector3(0, deg_to_rad(float(p["yaw"])), 0)
	mi.scale = Vector3.ONE
	mi.visible = not p["removed"]


func _piece_of(node: Node3D) -> Dictionary:
	if node == null or not is_instance_valid(node) or not node.has_meta("piece"):
		return {}
	var id := int(node.get_meta("piece"))
	for p: Dictionary in _pieces:
		if p["id"] == id:
			return p
	return {}


static func _piece_changed(p: Dictionary) -> bool:
	return p.get("removed", false) or (p.get("move", Vector3.ZERO) as Vector3) != Vector3.ZERO or float(p.get("yaw", 0.0)) != 0.0


## Writes a piece's move and turn (or puts it back, when it has none).
func _write_piece(p: Dictionary) -> void:
	var mv: Vector3 = p["move"]
	var args := ["level", "collision", level, "--piece-set", "%d,%s,%s,%s,%s" % [p["id"], ScriptMarkers._num(mv.x), ScriptMarkers._num(mv.y), ScriptMarkers._num(mv.z), ScriptMarkers._num(p["yaw"])]]
	if not _piece_changed(p):
		args = ["level", "collision", level, "--piece-reset", str(p["id"])]
	_place_piece(p)
	_piece_done(p, PackedStringArray(args))


func _piece_done(p: Dictionary, args: PackedStringArray) -> void:
	editor._run(args, func(code: int, out: String) -> void:
		_after_collision(code, out)
		_mark_tree()
		var mi: Node3D = p.get("node")
		if mi != null and is_instance_valid(mi) and editor.marker == mi:
			_inspect_piece(mi))


## Takes a loose piece out of the level's collision (Bring Back undoes it).
func remove_piece(id: int) -> void:
	for p: Dictionary in _pieces:
		if p["id"] == id:
			p["removed"] = true
			_place_piece(p)
			if editor.marker == p.get("node"):
				editor._update_gizmo()   # still picked (Bring Back), without handles: it is hidden
				_inspect_piece(p["node"])
			Global.log_message("Took collision piece %s out of %s. Build and start a New Game to try it." % [_piece_label(p), level])
			_piece_done(p, PackedStringArray(["level", "collision", level, "--piece-remove", str(id)]))
			return


## A piece back where the game has it (and back in, when it was taken out).
func put_back_piece(id: int) -> void:
	for p: Dictionary in _pieces:
		if p["id"] == id:
			p["removed"] = false
			p["move"] = Vector3.ZERO
			p["yaw"] = 0.0
			_place_piece(p)
			if p.get("node") != null and is_instance_valid(p["node"]):
				editor.select_marker(p["node"])
			_piece_done(p, PackedStringArray(["level", "collision", level, "--piece-reset", str(id)]))
			return


func _inspect_piece(node: Node3D) -> void:
	_level_inspected = false
	var p := _piece_of(node)
	if p.is_empty():
		return
	var mv: Vector3 = p["move"]
	var size: Vector3 = ((p["max"] as Vector3) - (p["min"] as Vector3)) / 100.0
	var pv: Vector3 = p["pivot"]
	var set_axis := func(axis: int, t: String) -> void:
		if not t.strip_edges().is_valid_float():
			return
		var v: Vector3 = p["move"]
		v[axis] = snappedf(float(t) * 100.0, 1.0)
		p["move"] = v
		_write_piece(p)
	var edit := not Global.explore
	var rows := [
		["Triangles", str(p["tris"]), "Its triangles in the game's collision"],
		["Size (m)", "%.2f x %.2f x %.2f" % [size.x, size.y, size.z], "Its box: the game's X, Y and height"],
		["Where (m)", "%.2f, %.2f, %.2f" % [pv.x / 100, pv.y / 100, pv.z / 100], "The middle of its bottom where the game has it: what it turns about"],
		["Surface", str(p["surface"]), "What footsteps on it sound like (as numbered in Collision > Save Collision as OBJ)"],
	]
	if edit and not p["removed"]:
		rows.append(["Moved X (m)", "%.2f" % (mv.x / 100), "How far from where the game has it, along the game's X", set_axis.bind(0)])
		rows.append(["Moved Y (m)", "%.2f" % (mv.y / 100), "Along the game's Y", set_axis.bind(1)])
		rows.append(["Moved Z (m)", "%.2f" % (mv.z / 100), "Up", set_axis.bind(2)])
		rows.append(["Turn (degrees)", ScriptMarkers._num(p["yaw"]), "About the vertical, through the middle of its bottom", func(t: String) -> void:
			if t.strip_edges().is_valid_float():
				p["yaw"] = snappedf(wrapf(float(t), -180.0, 180.0), 0.1)
				_write_piece(p)])
	var state := "Taken out of the level's collision." if p["removed"] else "Moved from where the game has it." if _piece_changed(p) else "Where the game has it."
	var sections := [{"name": "Loose Collision", "rows": rows,
		"text": "Collision of the game's own that lies on nothing the level draws: an invisible wall, a blocker, a step. %s %s" % [state, _edit_note("Bring Back puts it in again." if p["removed"] else "Drag it with the move handles (W), turn it (E), or type the move here. Build, then start a New Game to try it.")]}]
	if edit:
		var buttons := []
		if p["removed"]:
			buttons.append(["Bring Back", put_back_piece.bind(p["id"]), "Put it back in the level's collision, where the game has it"])
		else:
			buttons.append(["Remove It  (Delete)", remove_piece.bind(p["id"]), "Take it out of the level's collision: nothing stops the player there any more"])
			if _piece_changed(p):
				buttons.append(["Put Back", put_back_piece.bind(p["id"]), "Where the game has it, unturned"])
		sections.append({"name": "Actions", "buttons": buttons})
	Global.inspect_info({"title": "Collision %s" % _piece_label(p), "sections": sections}, self)


## A collision shape or loose piece picked: the handles, the Inspector and its row in the tree.
func _select_solid(node: Node3D) -> void:
	editor.select("")
	editor.select_marker(node)
	if node.has_meta("piece"):
		_inspect_piece(node)
	else:
		_inspect_shape(node)
	_solid_row_busy = true
	var it := _row_of(node)
	if it:
		var pa := it.get_parent()
		while pa:
			pa.collapsed = false
			pa = pa.get_parent()
		_tree_pick(it)
		content.scroll_to_item(it)
	else:
		content.deselect_all()
	_solid_row_busy = false


func _row_of(node: Node3D) -> TreeItem:
	var it := content.get_root()
	while it:
		if it.get_metadata(0) == node:
			return it
		it = it.get_next_in_tree()
	return null


## The tree made again (the collision shapes or pieces were rebuilt), the picked shape or piece kept.
func _refill_keep() -> void:
	_fill_tree()
	var m: Node3D = editor.marker
	if m != null and is_instance_valid(m) and (m.has_meta("shape") or m.has_meta("piece")):
		var it := _row_of(m)
		if it:
			content.scroll_to_item(it)


## --piece=first|<id>: pick a loose piece once they are in; --piece-move=X,Y,Z[,TURN] (metres, degrees),
## --piece-remove=1, --piece-back=1 (testing).
func _test_pieces() -> void:
	var want := Global.cmd_arg("piece")
	if want == "" or _pieces.is_empty():
		return
	var p: Dictionary = _pieces[0]
	for q: Dictionary in _pieces:
		if str(q["id"]) == want:
			p = q
	var mi: Node3D = p["node"]
	_select_solid(mi)
	frame_selected()
	print("test pieces: ", _pieces.size(), " loose, picked ", _piece_label(p), " row ", _row_of(mi) != null, " tree ", _tree_collision_rows())
	var mv := Global.cmd_arg("piece-move")
	if mv != "":
		var d := mv.split_floats(",")
		var from := mi.global_position
		var to := from + PropEditor.to_godot(Vector3(d[0], d[1], d[2]))
		mi.global_position = to
		editor.record_marker(mi, from)
		_on_marker_moved(mi, from, to)
		if d.size() >= 4:
			mi.rotation.y = deg_to_rad(d[3])
			_on_shape_handles(mi)
		print("test piece move: ", p["move"], " yaw ", p["yaw"])
	if Global.cmd_arg("piece-remove") != "":
		remove_piece(p["id"])
		print("test piece remove: removed ", p["removed"], " visible ", mi.visible)
	await get_tree().create_timer(4.0).timeout   # after the markers made the list again
	_refill_keep()
	if Global.cmd_arg("piece-back") != "":
		await get_tree().create_timer(3.0).timeout
		put_back_piece(p["id"])
		print("test piece back: ", p["move"], " removed ", p["removed"])


func _tree_collision_rows() -> String:
	var it := content.get_root()
	var r := []
	while it:
		if it.get_text(0) == "Collision":
			for g in it.get_children():
				r.append("%s" % g.get_text(0))
		it = it.get_next_in_tree()
	return ", ".join(r)


## Puts a moved script marker back where the game's own script has it.
func put_back_marker(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	var p: Dictionary = node.get_meta("marker")
	if not p.has("orig"):
		return
	var at := PropEditor.to_godot((p["orig"] as Vector3) / 100.0) + (node.get_meta("offset", Vector3.ZERO) as Vector3)
	var from := node.global_position
	node.global_position = at
	editor.record_marker(node, from)
	_on_marker_moved(node, from, at)


## The script markers moved from where the game has them.
func moved_markers() -> Array:
	var r := []
	var top := markers_node()
	if top:
		for n in top.find_children("*", "Node3D", true, false):
			if n.has_meta("marker") and (n.get_meta("marker") as Dictionary).has("orig"):
				r.append(n)
	return r


## Props, items, room parts and pieces put back, copies deleted, removed things brought back, and (with markers)
## the moved script markers put back: everything this level's Levels screen changed.
func put_back_everything(reset_level: String, work: String) -> void:
	if level != reset_level or work != Global.work_dir() or Global.is_busy() or Workflow.game_running or Global.explore:
		return
	if not Global.save_all_scripts.call():
		return
	for node in moved_markers():
		# Real use points and collision are scoped separately from script markers.
		if String((node.get_meta("marker") as Dictionary).get("use", "")).is_empty():
			put_back_marker(node)
	var groups := _level_reset_groups(work, reset_level)
	while not groups.is_empty():
		var errors := LevelMade.remove(work, groups[0])
		if not errors.is_empty():
			Global.alert("Some additions could not be removed.\n" + "\n".join(errors), "Level Reset Incomplete")
			return
		var remaining := _level_reset_groups(work, reset_level)
		if remaining.size() >= groups.size():
			Global.alert("Some generated scripts remain. See the project scripts before running the game.", "Level Reset Incomplete")
			return
		groups = remaining
	var body_errors := LevelMade.refresh_bodies(work, reset_level)
	if not body_errors.is_empty():
		Global.log_error("Refreshing Bodies After Death: " + "; ".join(body_errors))
	_refresh_added([])
	editor.put_back_all(func(code: int) -> void:
		if code == OK:
			Workflow.invalidate_reset_outputs(true, PackedStringArray([reset_level])))


static func _level_reset_groups(work: String, name: String) -> Array:
	return LevelMade.groups(work, name).filter(func(group: Dictionary) -> bool:
		return group["settings"].get("kind") != "bodies")


## A marker was dragged or typed to a new place: rewrites the MakePoint of each script line that has it (through
## the Scripts screen, so an open script updates too), then updates the marker.
## A collision shape turned or resized with the handles (Rotate, Scale): its turn and size from the node, the
## bottom kept where it was.
func _on_shape_handles(node: Node3D) -> void:
	if is_instance_valid(node) and node.has_meta("piece"):   # a loose piece only turns: never scaled or tilted
		var pc := _piece_of(node)
		if not pc.is_empty():
			pc["yaw"] = snappedf(wrapf(rad_to_deg(node.rotation.y), -180.0, 180.0), 0.1)
			_write_piece(pc)
		return
	if not is_instance_valid(node) or not node.has_meta("shape"):
		return
	var i: int = node.get_meta("shape")
	if i >= _shapes.size():
		return
	var base: Vector3 = node.get_meta("base_scale", Vector3.ONE)
	var k := Vector3(node.scale.x / maxf(base.x, 0.0001), node.scale.y / maxf(base.y, 0.0001), node.scale.z / maxf(base.z, 0.0001))
	var z: Vector3 = _shapes[i][2]
	# the view's X, up and Z are the shape's own length (X), height and width (Y)
	_shapes[i][2] = Vector3(maxf(snappedf(z.x * k.x, 1), 1.0), maxf(snappedf(z.y * k.z, 1), 1.0), maxf(snappedf(z.z * k.y, 1), 1.0))
	_shapes[i][3] = snappedf(wrapf(rad_to_deg(node.rotation.y), -180.0, 180.0), 0.1)
	_write_shape(i)
	_inspect_shape.call_deferred(node)


## A use point: its name, script, where it is, what it moves with, and buttons to turn it off or on and put it back.
func _inspect_use(p: Dictionary) -> void:
	var pos: Vector3 = p["pos"]
	var rel: String = (p["sources"] as Array)[0][0]
	var rows := [["Kind", ScriptMarkers.KINDS["use"][0], ScriptMarkers.KINDS["use"][2]], ["Script", rel.get_file(), rel]]
	if String(p.get("name", "")) != "":
		rows.append(["Name", p["name"], "Its name in the level file (%s)" % p.get("use", "")])
	rows.append_array([["X (m)", "%.2f" % (pos.x / 100)], ["Y (m)", "%.2f" % (pos.y / 100)], ["Z (m)", "%.2f" % (pos.z / 100), "Up"]])
	var on := String(p.get("on", ""))
	rows.append(["Moves with", _prop_label(on) if on != "" else "nothing (stays put)",
		"The item or room part it stands on: moving, turning or removing that takes this use point along"])
	if p.get("off", false):
		rows.append(["State", "Turned off", "The player can't use it in the game"])
	var sections := [{"name": "Use Point", "rows": rows, "text": ScriptMarkers.CONTEXT["use"]}]
	if not p.get("fixed", true):
		var b := []
		if p.get("added", false):
			b.append(["Remove", func() -> void: _use_command(p, "--remove"), "Take this use point out of the level (its script stays in the project)"])
		elif p.get("off", false):
			b.append(["Turn On", func() -> void: _use_command(p, "--restore"), "The player can use it again"])
		else:
			b.append(["Turn Off", func() -> void: _use_command(p, "--remove"), "The player can no longer use it (a comment you don't want, a button on a removed prop)"])
		if p.has("orig") or p.get("off", false):
			b.append(["Put Back", func() -> void: _use_command(p, "--reset"), "Where the game has it (still moving with what it stands on)"])
		if on != "":
			b.append(["Select %s" % _prop_label(on), func() -> void:
				editor.select(on)
				frame_selected(), "Pick what it stands on"])
		sections.append({"name": "Edit", "buttons": b, "text": "Drag it with the move handle to put it somewhere else, such as beside a prop you moved yourself."})
	if FileAccess.file_exists(Global.work_dir().path_join(rel)):
		sections.append({"name": "Scripts", "buttons": [["Open %s" % rel.get_file(), func() -> void: Global.open_script(rel, 1), rel]]})
	Global.inspect_info({"title": marker_label(p), "sections": sections}, self)


func _on_marker_moved(node: Node3D, _from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(node):
		return
	if String((node.get_meta("marker", {}) as Dictionary).get("kind", "")) == "path":
		_build_walk_paths.call_deferred()
	if node.has_meta("piece"):
		var pc := _piece_of(node)
		if not pc.is_empty():
			pc["move"] = (PropEditor.to_game(to) * 100.0 - (pc["pivot"] as Vector3)).snapped(Vector3.ONE)
			_write_piece(pc)
		return
	if node.has_meta("shape"):
		var i: int = node.get_meta("shape")
		if i < _shapes.size():
			var cm := PropEditor.to_game(to - (node.get_meta("offset", Vector3.ZERO) as Vector3)) * 100.0
			_shapes[i][1] = Vector3(snappedf(cm.x, 1), snappedf(cm.y, 1), snappedf(cm.z, 1))
			_write_shape(i)
		return
	var p: Dictionary = node.get_meta("marker")
	var at := to - (node.get_meta("offset", Vector3.ZERO) as Vector3)
	var cm := PropEditor.to_game(at) * 100.0
	cm = Vector3(snappedf(cm.x, 0.01), snappedf(cm.y, 0.01), snappedf(cm.z, 0.01))
	if String(p.get("use", "")) != "":   # a use point: its place is in the level file, moved like a prop
		var delta := cm - (p["pos"] as Vector3)
		if delta.length() >= 0.5:
			node.set_meta("point", at)
			_use_command(p, "", delta)
		return
	var se := get_tree().get_first_node_in_group("script_editor")
	var errors := []
	for s: Array in p["sources"]:
		var e: String = se.set_point(s[0], s[1], cm) if se else ScriptMarkers.set_point(Global.work_dir().path_join(s[0]), s[1], cm)
		if e != "":
			errors.append(e)
	if not errors.is_empty():
		Global.log_error("Moving the point: " + "; ".join(errors))
	if not p.get("yours", false) and not p.has("orig"):
		p["orig"] = p["pos"]   # the game's own place, for Put Back
	var was_cm: Vector3 = p["pos"]
	p["pos"] = cm
	if String(p["kind"]) == "look":
		_face_target_moved(was_cm, cm)   # whoever faces this point turns with it
	# a spawn of Add turned a set way: the point it faces moves with it, so it keeps facing that way
	var g := added_of(node)
	var face := String((g.get("settings", {}) as Dictionary).get("face", ""))
	if face.is_valid_float():
		for fresh: Dictionary in LevelMade.groups(Global.work_dir(), level):
			if String(fresh["main"]) == String(g["main"]):
				var fe := LevelMade.change(Global.work_dir(), level, fresh, (fresh["settings"] as Dictionary).duplicate(true))
				if not fe.is_empty():
					Global.log_error("Turning it again: " + "; ".join(fe))
		var fd := ScriptMarkers.deg_dir(float(face))
		if p.has("face"):
			(p["face"] as Dictionary)["to"] = cm + Vector3(fd.x, fd.y, 0.0) * 100.0
	_set_face_arrow(node)
	if p.has("orig") and (p["orig"] as Vector3).distance_to(cm) < 0.5:
		p.erase("orig")   # back where the game has it
		p["yours"] = false
		node.set_meta("label", marker_label(p))
		for l in node.get_children():
			if l is Label3D:
				(l as Label3D).text = marker_label(p)
	elif not p.get("yours", false):
		p["yours"] = true
		node.set_meta("label", marker_label(p))
		for l in node.get_children():
			if l is Label3D:
				(l as Label3D).text = marker_label(p)
	node.set_meta("point", at)
	Global.refresh_script_status()
	Global.log_message("Moved the point to %s, %s, %s cm in %d script line(s). Build to try it." % [ScriptMarkers._num(cm.x), ScriptMarkers._num(cm.y), ScriptMarkers._num(cm.z), (p["sources"] as Array).size()], Global.LogKind.SCRIPT)
	_inspect_marker(node)
	_mark_tree()


# ---- moving props ------------------------------------------------------------------------------------

func _setup_editing() -> void:
	editor = PropEditor.new(self, camera, world_root)
	editor.name = "PropEditor"
	add_child(editor)
	editor.selection_changed.connect(_on_prop_selected)
	editor.marker_pick = _pick_marker
	editor.marker_moved = _on_marker_moved
	editor.marker_shaped = _on_shape_handles
	editor.moves_changed.connect(_on_moves_changed)
	editor.moves_written.connect(func() -> void:   # the collision and the use points follow moved things: read them again
		_collision_level = ""
		if _show["collision"]:
			_build_collision()
		if _uses_level == level:
			_refresh_use_places())
	editor.built.connect(func() -> void:
		if Global.cmd_arg("view-axis") != "":   # --view-axis=top|front|right|...|ortho: an axis view (testing)
			if Global.cmd_arg("view-axis") == "ortho":
				camera.use_orthographic(true)
			else:
				camera.view_axis(Global.cmd_arg("view-axis"))
			_sync_view_menu()
		_load_shapes()
		_removed_seen = _removed_now()
		_removed_level = level
		_fill_tree()
		if _pending_pick != "":
			editor.select(_pending_pick)
			if Global.cmd_arg("props") != "":   # --props=<id>,<id>,...: select several (testing)
				editor.select_many(Array(Global.cmd_arg("props").split(",")))
			frame_selected()
			_pending_pick = ""
			var test := Global.cmd_arg("prop-move")   # --prop-move=X,Y,Z,TURN,SCALE (testing)
			if test != "" and editor.selected != "":
				var m := []
				for v in test.split(","):
					m.append(float(v))
				_set_with_selection(m)
			if Global.cmd_arg("drop") != "":   # --drop=1: Drop Selected to the Floor on the picked prop (testing)
				_test_drop.call_deferred()
			if Global.cmd_arg("floor-at") != "":   # --floor-at=x,y,z;x,y,z: the floor under each point, in cm (testing)
				for pt in Global.cmd_arg("floor-at").split(";"):
					var v := pt.split(",")
					var at := Vector3(float(v[0]), float(v[1]), float(v[2]))
					var f := floor_below_cm(at)
					print("test floor: %s -> %s (%.1f cm down)" % [at, f, at.z - f.z])
			if Global.cmd_arg("test-add") != "":   # --test-add=dup|spawn|sound:<rel>: the Add menu, confirmed (testing)
				_test_add.call_deferred(Global.cmd_arg("test-add"))
			if Global.cmd_arg("refs-test") != "":   # --refs-test=1|undo: remove the picked prop, turning off its script lines (testing)
				_refs_test.call_deferred()
			if Global.cmd_arg("prop-drag") != "":   # --prop-drag=x|ring|scale: drag a handle with the mouse (testing)
				_test_drag.call_deferred(Global.cmd_arg("prop-drag")))
	# the tools, at the start of the toolbar, like the Godot editor's
	var bar := view_menu.get_parent()
	var group := ButtonGroup.new()
	var i := 0
	for t: Array in TOOLS:
		var b := Button.new()
		b.icon = load(t[1])
		b.tooltip_text = t[2]
		b.toggle_mode = true
		b.button_group = group
		b.theme_type_variation = &"FlatButton"
		b.focus_mode = Control.FOCUS_NONE
		var mode: int = t[0]
		b.pressed.connect(func() -> void: set_tool(mode))
		bar.add_child(b)
		bar.move_child(b, i)
		_tool_buttons[mode] = b
		i += 1
	_snap_button = Button.new()
	_snap_button.text = "Snap"
	_snap_button.toggle_mode = true
	_snap_button.theme_type_variation = &"FlatButton"
	_snap_button.focus_mode = Control.FOCUS_NONE
	_snap_button.tooltip_text = "Snap moves, turns and scales to steps (or hold Ctrl while dragging). The steps are in Editor > Editor Settings > Levels"
	_snap_button.toggled.connect(func(on: bool) -> void: editor.snap = on)
	_snap_button.button_pressed = Global.get_flag("levels_snap", false)
	bar.add_child(_snap_button)
	bar.move_child(_snap_button, i)
	_undo_button = _tool_button(bar, "res://assets/graphics/icons/Undo.svg", "Undo (Ctrl+Z)", editor.undo)
	bar.move_child(_undo_button, i + 1)
	_redo_button = _tool_button(bar, "res://assets/graphics/icons/Redo.svg", "Redo (Ctrl+Shift+Z or Ctrl+Y)", editor.redo)
	bar.move_child(_redo_button, i + 2)
	_map_button = Button.new()
	_map_button.text = "Map"
	_map_button.toggle_mode = true
	_map_button.button_pressed = Global.get_flag("levels_map", true)
	_map_button.tooltip_text = "Show or hide the map overview (M). Hover the map for corner and size controls."
	_map_button.toggled.connect(func(on: bool) -> void: map.visible = on and _scene != null)
	bar.add_child(_map_button)
	bar.move_child(_map_button, isolate_button.get_index() + 1)
	_controls_button = ViewControls.toggle()
	bar.add_child(_controls_button)
	bar.move_child(_controls_button, _map_button.get_index() + 1)
	Global.settings_changed.connect(func(key: String) -> void:
		if key == ViewControls.KEY:
			_update_overlay())
	var props_menu := MenuButton.new()
	props_menu.text = "Props"
	props_menu.flat = false
	props_menu.tooltip_text = "The props you moved"
	Global.drop_below(props_menu.get_popup(), props_menu)
	var pp := props_menu.get_popup()
	pp.add_item("Put Back Everything in This Level...", 3)
	pp.set_item_tooltip(pp.get_item_index(3), "Every moved prop, item, room part and piece where the game has it, copies deleted, removed things back, and every moved script marker back in its script")
	pp.add_item("Put Back All Props and Parts...", 0)
	pp.add_item("Put Back All Script Markers...", 4)
	pp.add_item("Remove All Added...", 7)
	pp.set_item_tooltip(pp.get_item_index(7), "Everything you added to this level: the spawns, sounds and points Add wrote into the scripts (their scripts and RunScript lines) and every copy of a prop")
	pp.add_separator()
	pp.add_item("Remove Selected from the Level  (Delete)", 5)
	pp.set_item_tooltip(pp.get_item_index(5), "Takes the selected props, items, room parts or pieces out of the game's level (they show in red in the list); copies are deleted")
	pp.add_item("Bring Back Selected", 6)
	pp.add_item("Drop Selected to the Floor", 8)
	pp.set_item_tooltip(pp.get_item_index(8), "Moves the selected props, items and parts straight down (or up) until their lowest point rests on what is under them")
	pp.add_separator()
	pp.add_item("Check for Problems...", 9)
	pp.set_item_tooltip(pp.get_item_index(9), "Lists what is likely to break this level: spawns in the air, things added that nothing starts, scripts that are missing, and script lines that name something you removed")
	pp.add_separator()
	pp.add_item("Undo  (Ctrl+Z)", 1)
	pp.add_item("Redo  (Ctrl+Shift+Z)", 2)
	props_menu.get_popup().id_pressed.connect(_on_props_menu)
	bar.add_child(props_menu)
	bar.move_child(props_menu, _controls_button.get_index() + 1)
	var add_menu := MenuButton.new()
	add_menu.text = "Add"
	add_menu.flat = false
	add_menu.tooltip_text = "Add a character, a sound or any object of this level, where the view is looking"
	var ap := add_menu.get_popup()
	Global.drop_below(ap, add_menu)
	for ki in LevelMade.ORDER.size():
		var k: String = LevelMade.ORDER[ki]
		ap.add_item(LevelMade.KINDS[k][0], 10 + ki)
		ap.set_item_tooltip(ap.get_item_index(10 + ki), "%s, at the point in the middle of the view: when the level starts or when an event fires, as you choose. Written into the level's scripts; pick its marker to change or remove it" % LevelMade.KINDS[k][1])
	ap.add_separator()
	for si in SHAPES.size():
		ap.add_item(SHAPES[si][1], 30 + si)
		ap.set_item_tooltip(ap.get_item_index(30 + si), SHAPES[si][2])
	ap.add_item("Use Point Here...", 4)
	ap.set_item_tooltip(ap.get_item_index(4), "A spot the player can use (the use button), at the point in the middle of the view: it runs one of this level's use scripts, or a new script of yours that can have the player say a line. Written into the level file's copy (experimental)")
	ap.add_separator()
	ap.add_item("Object from This Level Here...", 3)
	ap.set_item_tooltip(ap.get_item_index(3), "Pick any object or item this level places (a door, a lamp, a crate) from a searchable list: a copy goes where the view is looking (experimental: drawn, without collision)")
	ap.id_pressed.connect(_on_add_menu)
	bar.add_child(add_menu)
	bar.move_child(add_menu, props_menu.get_index() + 1)
	var col_menu := MenuButton.new()
	col_menu.text = "Collision"
	col_menu.flat = false
	col_menu.tooltip_text = "Change what the player walks on and bumps into: save the level's collision as an OBJ, edit it in Blender, bring it back"
	var cp := col_menu.get_popup()
	Global.drop_below(cp, col_menu)
	cp.add_item("Save Collision as OBJ...", 0)
	cp.set_item_tooltip(0, "The level's collision triangles as a Wavefront OBJ, in metres, Z up, one material per surface (the sound of footsteps)")
	cp.add_item("Import Collision OBJ...", 1)
	cp.set_item_tooltip(1, "Your collision for the level, written into its copy in the mods folder. Moving corners keeps the game's tree; adding or removing triangles builds a new one (experimental: check it in game)")
	cp.add_item("Use the Game's Collision", 2)
	cp.set_item_tooltip(cp.get_item_index(2), "Drops the collision you imported and the shapes you added")
	cp.add_separator()
	for si in SHAPES.size():
		cp.add_item(SHAPES[si][1], 10 + si)
		cp.set_item_tooltip(cp.get_item_index(10 + si), SHAPES[si][2])
	cp.id_pressed.connect(_on_collision_menu)
	bar.add_child(col_menu)
	bar.move_child(col_menu, add_menu.get_index() + 1)
	_dup_button = _tool_button(bar, "res://assets/graphics/icons/Duplicate.svg", "Duplicate (Ctrl+D): a copy of the selected object or item, 1 m to the side, picked so you can move it. Add > Object from This Level Here places any object of the level", func() -> void:
		if editor.marker != null and is_instance_valid(editor.marker):
			duplicate_marker(editor.marker)
		else:
			editor.duplicate_selected())
	_dup_button.text = "Duplicate"
	_remove_button = _tool_button(bar, "res://assets/graphics/icons/godot/Close.svg", "Remove (Delete): take the selected props, items, room parts or pieces out of the level (listed in red; Ctrl+Z or Props > Bring Back Selected returns them). A copy is deleted", func() -> void:
		if editor.marker != null and is_instance_valid(editor.marker):
			if editor.marker.has_meta("shape"):
				remove_shape(int(editor.marker.get_meta("shape")))
				return
			var g := added_of(editor.marker)
			if not g.is_empty():
				remove_added(g)
			elif String((editor.marker.get_meta("marker", {}) as Dictionary).get("kind", "")) == "use":
				_use_command(editor.marker.get_meta("marker"), "--remove")
			else:
				turn_off_marker(editor.marker)
		else:
			editor.remove_selection())
	_remove_button.text = "Remove"
	_layout_toolbar(bar, [props_menu, add_menu, col_menu])
	set_tool(Gizmo.Mode.MOVE)

	# the map, in the bottom right corner of the view
	map = LevelMap.new()
	map.editor = editor
	map.visible = false
	viewport_container.add_child(map)
	viewport_container.resized.connect(_place_map)
	overlay.resized.connect(_place_map)   # the help text above a top left map
	map.corner_requested.connect(func(c: int) -> void: Global.set_setting("levels_map_corner", str(c)))
	map.size_dragged.connect(_on_map_dragged)
	map.hide_requested.connect(func() -> void: _map_button.button_pressed = false)
	# Editor Settings, the View menu and the map's own strip all change these: placed again at once
	Global.settings_changed.connect(func(key: String) -> void:
		if key in ["levels_map_corner", "levels_map_size", "levels_map_height"]:
			_place_map())

	# the list: only what is moved
	_moved_only = CheckBox.new()
	_moved_only.text = "Moved"
	_moved_only.tooltip_text = "List only what you changed: moved, copied and removed props and parts, and moved or added script markers"
	_moved_only.toggled.connect(func(_on: bool) -> void: _fill_tree())
	var frow := HBoxContainer.new()
	var fbox := filter_edit.get_parent()
	var at := filter_edit.get_index()
	fbox.remove_child(filter_edit)
	frow.add_child(filter_edit)
	filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(_moved_only)
	fbox.add_child(frow)
	fbox.move_child(frow, at)

	# the numbers of the picked prop, under the view
	_edit_bar = HFlowContainer.new()
	_edit_bar.add_theme_constant_override("h_separation", 10)
	_edit_bar.add_theme_constant_override("v_separation", 4)
	_edit_bar.visible = false
	var right := viewport_container.get_parent()
	right.add_child(_edit_bar)
	right.move_child(_edit_bar, viewport_container.get_index() + 1)
	_edit_name = Label.new()
	_edit_name.custom_minimum_size.x = 120
	_edit_bar.add_child(_edit_name)
	for f: Array in [["x", "X", 0.01, " m", "Moved along the game's X (east)"], ["y", "Y", 0.01, " m", "Moved along the game's Y (north)"],
			["z", "Z", 0.01, " m", "Moved up (+) or down (-)"], ["turn", "Turn", 1.0, "°", "Turned about the vertical, anticlockwise seen from above"],
			["tilt", "Tilt", 1.0, "°", "Tipped about the game's X axis (the red ring)"], ["roll", "Roll", 1.0, "°", "Tipped about the game's Y axis (the blue ring)"],
			["scale", "Scale", 0.01, "×", "1 is the game's own size. The game may not scale what it uses to collide"]]:
		var pair := HBoxContainer.new()   # a label and its box stay together when the bar wraps
		pair.add_theme_constant_override("separation", 4)
		_edit_bar.add_child(pair)
		var l := Label.new()
		l.text = f[1]
		l.modulate = Color(1, 1, 1, 0.65)
		pair.add_child(l)
		var sp := SpinBox.new()
		sp.step = f[2]
		sp.allow_greater = true
		sp.allow_lesser = true
		sp.min_value = -100000 if f[0] != "scale" else 0.05
		sp.max_value = 100000 if f[0] != "scale" else 20
		sp.suffix = f[3]
		sp.tooltip_text = f[4]
		sp.custom_minimum_size.x = 78
		if f[0] in ["tilt", "roll"]:
			sp.min_value = -180
			sp.max_value = 180
		sp.select_all_on_focus = true
		sp.value_changed.connect(func(_v: float) -> void: _on_spin_changed())
		pair.add_child(sp)
		_spins[f[0]] = sp
	var back := Button.new()
	back.text = "Put Back"
	back.tooltip_text = "Where the game has it"
	back.tooltip_text = "Where the game has it (every selected prop)"
	back.pressed.connect(func() -> void: if editor.selected != "": editor.put_back_selection())
	_edit_bar.add_child(back)


## The toolbar, in groups as the Godot editor's 3D toolbar has them, separated by lines: how you pick and move
## (tools, Snap), history (Undo, Redo), the selection (Duplicate, Remove), the level's menus (Add, Props,
## Collision), what you see (View, Isolate, Map), then at the right the level as a whole (convert again, export).
## Everything is flat like Godot's: a button shows its frame on hover, a toggle while it is on.
func _layout_toolbar(bar: Container, menus: Array) -> void:
	_menus = menus
	var tools: Array = []
	for mode in [Gizmo.Mode.SELECT, Gizmo.Mode.MOVE, Gizmo.Mode.ROTATE, Gizmo.Mode.SCALE]:
		if _tool_buttons.has(mode):
			tools.append(_tool_buttons[mode])
	var add_menu: Control = menus[1]
	var groups := [tools + [_snap_button], [_undo_button, _redo_button], [_dup_button, _remove_button],
		[add_menu, menus[0], menus[2]], [view_menu, isolate_button, _map_button, _controls_button]]
	for c in bar.get_children():
		if c is VSeparator:
			c.queue_free()
	var at := 0
	for gi in groups.size():
		if gi > 0:
			var sep := VSeparator.new()
			bar.add_child(sep)
			bar.move_child(sep, at)
			at += 1
		for c: Control in groups[gi]:
			bar.move_child(c, at)
			at += 1
			if c is MenuButton:
				(c as MenuButton).flat = true
			elif c is Button and c != export_button:
				(c as Button).theme_type_variation = &"FlatButton"
	_sync_selection_buttons("")
	_fit_toolbar.call_deferred()


## On a small screen (under 1800 interface pixels across) Duplicate and Remove show only their icons, with their
## tooltips saying what they do, so the Levels screen needs no wider a window than the other screens.
func _fit_toolbar() -> void:
	var screen := DisplayServer.screen_get_usable_rect(get_window().current_screen).size.x
	var wide := screen / maxf(Global.ui_scale(), 0.01) >= 1800 and Global.cmd_arg("narrow-toolbar") == ""
	_dup_button.text = "Duplicate" if wide else ""
	_remove_button.text = "Remove" if wide else ""


## Duplicate and Remove work on the selection: greyed out without one (Duplicate also for rooms and pieces).
func _sync_selection_buttons(id: String) -> void:
	if _dup_button == null:
		return
	if id == "" and editor.marker != null and is_instance_valid(editor.marker):
		var added := editor.marker.has_meta("shape") or not added_of(editor.marker).is_empty()
		_dup_button.disabled = false
		_dup_button.tooltip_text = "Duplicate (Ctrl+D): another point like this one, 1 m to the side, written into the scripts as Add does"
		var kind := String((editor.marker.get_meta("marker", {}) as Dictionary).get("kind", ""))
		var can_off := kind == "use" or (TURN_OFF_KINDS.has(kind) and not marker_off_lines(editor.marker).is_empty())
		_remove_button.disabled = not added and not can_off
		_remove_button.tooltip_text = ("Remove (Delete): delete what Add wrote for it (its scripts and RunScript line)" if added
			else "Remove (Delete): turn off the use point, so the player can no longer use it" if kind == "use"
			else "Remove (Delete): turn off the script line that uses this point (Turn Back On in the Inspector returns it)" if can_off
			else "This point can't be removed: the script needs it (a character's place or a value other lines read). Move it instead")
		return
	_remove_button.disabled = id == ""
	_dup_button.disabled = id == "" or (editor.is_room(id) and not id.contains("."))
	_dup_button.tooltip_text = ("Duplicate (Ctrl+D): a copy of the selected object, item or room part, 1 m to the side, picked so you can move it" if not _dup_button.disabled
		else ("A whole room can't be copied: pick one of its parts. " if id != "" else "Pick an object, item or room part to duplicate. ")
			+ "Add > Object from This Level Here places a copy of any object of the level")


func _tool_button(bar: Node, icon_path: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	if ResourceLoader.exists(icon_path):
		b.icon = load(icon_path)
	b.theme_type_variation = &"FlatButton"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.disabled = true
	b.pressed.connect(action)
	bar.add_child(b)
	return b


func _on_props_menu(id: int) -> void:
	var ask := func(text: String, ok: String, action: Callable) -> void:
		if Global.get_flag("confirm_put_back_all", true):
			Global.confirm.call(text, ok, action)
		else:
			action.call()
	if id == 0:
		ask.call("Put every moved prop and part of %s back where the game has it, and delete its copies?" % level, "Put Back All", editor.put_back_all)
	elif id == 3:
		Global.confirm.call("Reset props, room parts, moved script markers and Studio-added scripts in %s? The affected script bundles are removed until rebuilt. Manual script edits, Game Settings, separate collision and use-point edits are kept." % level, "Put Back Everything", put_back_everything.bind(level, Global.work_dir()))
	elif id == 4:
		ask.call("Put %d moved script marker(s) of %s back where the game's scripts have them?" % [moved_markers().size(), level], "Put Back Markers", func() -> void:
			for n in moved_markers():
				put_back_marker(n))
	elif id == 7:
		var gs := LevelMade.groups(Global.work_dir(), level) if Global.has_project else []
		var copies := editor.pivots.keys().filter(func(k: String) -> bool: return editor.is_copy(k)).size()
		if gs.is_empty() and copies == 0:
			Global.alert("Nothing has been added to %s: no spawns, sounds or points from Add, and no copies of props." % level, "Remove All Added")
			return
		Global.confirm.call("Remove everything added to %s: %d thing(s) Add wrote into the scripts (their scripts and RunScript lines are deleted) and %d copied prop(s)? This can't be undone with Ctrl+Z." % [level, gs.size(), copies], "Remove All Added", remove_all_added)
	elif id == 5:
		editor.remove_selection(true)
	elif id == 6:
		editor.remove_selection(false)
	elif id == 8:
		drop_selection_to_floor()
	elif id == 9:
		check_problems()
	elif id == 1:
		editor.undo()
	elif id == 2:
		editor.redo()


func _on_add_menu(id: int) -> void:
	if _scene == null:
		Global.log_message("Open a level first.")
		return
	if id == 2:
		editor.duplicate_selected()
		return
	if id == 3:
		LevelObjectPicker.open(self, view_point_cm() / 100.0)
		return
	if id == 4:
		if not Global.has_project or Global.explore or not Global.is_extracted():
			Global.log_error("Adding a use point needs a project with the scripts extracted (Scripts screen).")
			return
		_add_use_point(view_point_cm())
		return
	if id >= 30 and id < 30 + SHAPES.size():
		_on_collision_menu(id - 20)
		return
	if not Global.has_project or not Global.is_extracted():
		Global.log_error("Adding to the scripts needs a project with the scripts extracted (Scripts screen).")
		return
	var kind: String = "spawn" if id == 0 else ("sound" if id == 1 else LevelMade.ORDER[clampi(id - 10, 0, LevelMade.ORDER.size() - 1)])
	# a character goes on the floor under the view's point, never in the air or on a wall (see floor_below_cm)
	LevelAdd.open(self, kind, floor_below_cm(view_point_cm()) if kind == "spawn" else view_point_cm())


## The point in the middle of the view: where the ray from the camera through it first meets the level (a room or an
## object), else 4 m in front of the camera. In the game's centimetres.
func view_point_cm() -> Vector3:
	var at := viewport.get_visible_rect().size / 2
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	var best := _ray_level(from, dir)
	var p := from + dir * 4.0
	if best < 20000.0:
		p = from + dir * best
	else:
		# nothing under the middle of the view: where the ray meets the level's lowest floor, if in front
		var rooms := _group_node("rooms")
		var floor_y := _bounds(rooms if rooms else _scene).position.y
		var hit = Plane(Vector3.UP, floor_y).intersects_ray(from, dir)
		if hit != null:
			p = hit
	var cm := PropEditor.to_game(p) * 100.0
	return Vector3(snappedf(cm.x, 0.01), snappedf(cm.y, 0.01), snappedf(cm.z, 0.01))


## How far a ray goes before it meets the level drawn (rooms and objects, not markers): INF when it meets nothing.
func _ray_level(from: Vector3, dir: Vector3) -> float:
	var best := INF
	for mi: MeshInstance3D in _scene.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null or mi.has_meta("copy_placeholder") or (markers_node() and markers_node().is_ancestor_of(mi)):
			continue
		var box := mi.global_transform * mi.get_aabb()
		var hit = box.intersects_ray(from, dir)
		if hit == null and not box.has_point(from):
			continue
		if hit != null and from.distance_to(hit) >= best:
			continue
		best = minf(best, editor._ray_mesh(mi, from, dir))
	return best


## A point dropped onto what is under it (the game's centimetres). A character must start on ground its AI can walk:
## one put in the air or on a wall (where the view's point often is) has no place on the game's walk mesh, and the
## game crashes as soon as it moves (MoveToPosition with an invalid start). Unchanged when nothing is under it.
func floor_below_cm(cm: Vector3) -> Vector3:
	var from := PropEditor.to_godot(cm / 100.0) + Vector3.UP * 0.05
	var d := _ray_level(from, Vector3.DOWN)
	if d > 30.0:
		return cm
	var g := PropEditor.to_game(from + Vector3.DOWN * d) * 100.0
	return Vector3(snappedf(g.x, 0.01), snappedf(g.y, 0.01), snappedf(g.z, 0.01))


func _test_drop() -> void:
	await get_tree().create_timer(3.0).timeout   # the moved prop drawn where it went
	if Global.cmd_arg("drop") == "list":   # --drop=list: some ids and their sizes, to pick one (testing)
		for k: String in editor.pivots.keys():
			var b := _bounds(editor.pivots[k])
			if b.size.y > 0.1 and b.size.y < 2.0 and b.position.y > -20.0 and b.position.y < 10.0:
				print("test drop id: ", k, " ", b)
		return
	var before := editor.move_of(editor.selected)
	var box := _bounds(editor.pivots[editor.selected])
	var n := drop_selection_to_floor()
	await get_tree().create_timer(3.0).timeout
	print("test drop: %d moved, %s -> %s, bottom %.2f -> %.2f m" % [n, before, editor.move_of(editor.selected), box.position.y, _bounds(editor.pivots[editor.selected]).position.y])


## Drop Selected to the Floor: each selected prop moves straight down (or up, when sunk in) until its lowest point rests
## on the first surface under it. One undo step. Ones with nothing under them stay.
func drop_selection_to_floor() -> int:
	if editor.selected == "":
		Global.log_message("Select a prop, item or part first.")
		return 0
	var changes := []
	for id: String in [editor.selected] + editor.also:
		var node: Node3D = editor.pivots.get(id)
		if node == null:
			continue
		var box := _bounds(node)
		var bottom := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		# hide it while the ray looks, so its own faces are not the floor
		var was := node.visible
		node.visible = false
		# rays down from a grid under it (its middle and toward its edges), the nearest surface counts
		var from := bottom + Vector3.UP * minf(box.size.y * 0.5, 0.5)
		var d := INF
		for gx in [-0.4, 0.0, 0.4]:
			for gz in [-0.4, 0.0, 0.4]:
				d = minf(d, _ray_level(from + Vector3(box.size.x * gx, 0, box.size.z * gz), Vector3.DOWN))
		node.visible = was
		if d > 30.0:
			continue
		var dz := from.y - d - bottom.y   # game Z is Godot Y; moves are in metres
		if absf(dz) < 0.005:
			continue
		var m := editor.move_of(id)
		m[2] = snappedf(float(m[2]) + dz, 0.0001)
		changes.append([id, m])
	if changes.is_empty():
		Global.log_message("Already on the floor, or nothing under it.")
		return 0
	editor.set_moves(changes)
	Global.log_message("Dropped %d to the floor." % changes.size())
	return changes.size()


func markers_node() -> Node3D:
	return _group_node("markers")


## LevelAdd wrote new scripts: show their markers (and pick the first new one).
func scripts_added(made: Array, _target: String, _line: int) -> void:
	ScriptMarkers.clear_cache(level)
	_select_sources = made
	await Global.script_status_changed   # the new scripts are listed as yours first
	_build_markers()


## A copy was made or deleted: the list shows it.
func copies_changed() -> void:
	_fill_tree()
	_mark_tree()


func _test_add(what: String) -> void:
	await get_tree().create_timer(1.0).timeout
	if what.begins_with("pick:"):   # --test-add=pick:<id>: Add > Object from This Level Here, that object (testing)
		var d = LevelObjectPicker.open(self, view_point_cm() / 100.0)
		await get_tree().create_timer(1.0).timeout
		print("test pick list: ", d._ids.size(), " objects and items")
		var shot := Global.cmd_arg("screenshot")
		if shot != "":
			d.get_texture().get_image().save_png(shot.get_basename() + "_pick.png")
		d._list.select(d._ids.find(what.get_slice(":", 1)))
		d._list.item_selected.emit(d._ids.find(what.get_slice(":", 1)))
		await get_tree().create_timer(1.0).timeout
		if shot != "":
			d.get_texture().get_image().save_png(shot.get_basename() + "_pick2.png")
		d._place()
		print("test pick: ", editor.selected, " ", editor.move_of(editor.selected), " at ", view_point_cm() / 100.0)
		return
	if what.begins_with("shape:"):   # --test-add=shape:<kind>: Collision > <kind> Here, resized, then removed unless --keep (testing)
		add_shape(what.get_slice(":", 1), view_point_cm())
		await get_tree().create_timer(6.0).timeout
		print("test shapes: ", _shapes.map(func(x: Array) -> String: return _shape_text(x)), " picked ", editor.marker.get_meta("shape", -1) if editor.marker else "none")
		if _shapes.is_empty():
			return
		_shapes[-1][2] = Vector3(250, 120, 60)
		_shapes[-1][3] = 30.0
		_write_shape(_shapes.size() - 1)
		await get_tree().create_timer(5.0).timeout
		select_shape(_group_node("collisionshapes").get_child(_shapes.size() - 1))
		var shot := Global.cmd_arg("screenshot")
		if shot != "":
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png(shot.get_basename() + "_shape.png")
		print("test shapes after resize: ", _shapes.map(func(x: Array) -> String: return _shape_text(x)))
		if Global.cmd_arg("keep") == "":
			remove_shape(_shapes.size() - 1)
			await get_tree().create_timer(5.0).timeout
			print("test shapes after remove: ", _shapes.size())
		return
	if what.begins_with("tweak:"):   # --test-add=tweak:<name>[:off]: hunting and can't be hurt on a character (testing)
		var who := what.get_slice(":", 1)
		var on := what.get_slice(":", 2) != "off"
		var errs := LevelMade.set_tweak(Global.work_dir(), level, who, "hunt", on)
		errs.append_array(LevelMade.set_tweak(Global.work_dir(), level, who, "immune", on))
		var tw := LevelMade.tweak_of(LevelMade.groups(Global.work_dir(), level), who)
		print("test tweak %s: errors %s, group %s" % [who, str(errs), str(tw.get("files", [])) + " starts=" + str((tw.get("starts", []) as Array).size())])
		return
	if what.begins_with("bodies:"):   # --test-add=bodies:<seconds, 0 for good, -1 as the game> (testing)
		var keep := int(what.get_slice(":", 1))
		var errs := LevelMade.set_bodies(Global.work_dir(), level, keep)
		var bg := LevelMade.bodies_of(LevelMade.groups(Global.work_dir(), level))
		print("test bodies %d: errors %s, group %s, names %s" % [keep, str(errs), str(bg.get("files", [])) + " starts=" + str((bg.get("starts", []) as Array).size()),
			str(LevelMade.body_names(Global.work_dir(), level))])
		_inspect_prop("")
		return
	if what == "dup":
		var id := editor.duplicate_selected()
		var m := editor.move_of(id)
		m[2] += 3.0
		editor.set_move(id, m)
		print("test add dup: ", id, " ", editor.move_of(id), " pivots ", editor.pivots.has(id))
		return
	var add_kind := what.get_slice(":", 0).trim_suffix("-open")
	var d = LevelAdd.open(self, add_kind, floor_below_cm(view_point_cm()) if add_kind == "spawn" else view_point_cm())
	# --add-wait=<s>: how long the dialog stays open before OK (a quick OK while its lists still read)
	await get_tree().create_timer(float(Global.cmd_arg("add-wait")) if Global.cmd_arg("add-wait") != "" else 4.0).timeout
	var filtered := Global.cmd_arg("add-filter") != "" or Global.cmd_arg("add-others") != ""
	if d._model_filter and filtered:
		# --add-filter=<words> --add-others=1: filter the character list, with the other levels' (testing)
		await get_tree().create_timer(6.0).timeout
		d._other_levels.button_pressed = Global.cmd_arg("add-others") != ""
		if d._other_levels.button_pressed:
			await get_tree().create_timer(8.0).timeout   # the other levels' characters read
		d._model_filter.text = Global.cmd_arg("add-filter")
		d._fill_models()
		if Global.cmd_arg("add-pick") != "":   # --add-pick=<row>: click a row of the character list (testing)
			d._model.select(int(Global.cmd_arg("add-pick")))
			d._on_model_picked(int(Global.cmd_arg("add-pick")))
			await get_tree().create_timer(6.0).timeout
		if Global.cmd_arg("add-hunt") != "":   # --add-hunt=1: tick Hunts the Player and Can't Be Hurt (testing)
			d._hunt.button_pressed = true
			d._immune.button_pressed = true
		if Global.cmd_arg("add-like") != "":   # --add-like=<row>: choose that Behaves Like row, 0 for none (testing)
			d._like.select(int(Global.cmd_arg("add-like")))
		if Global.cmd_arg("add-weapon") != "":   # --add-weapon=<name>: choose that weapon (testing)
			d._weapon.select(maxi(LevelMade.WEAPONS.find(Global.cmd_arg("add-weapon")), 0))
		await get_tree().create_timer(1.0).timeout
		print("test add characters: ", d._model.item_count, " rows, chosen ", d._chosen, ", behaves like ", d._like.get_item_text(d._like.selected), ", scripts ", d._idle.get_item_text(d._idle.selected))
	if what.ends_with("-open"):   # spawn-open / sound-open: show the dialog (and a list), save its picture, write nothing
		print("test add dialog: size ", d.size, " window ", get_window().size, " screen ", DisplayServer.screen_get_usable_rect().size)
		var shot := Global.cmd_arg("screenshot")
		if shot != "":
			d.get_texture().get_image().save_png(shot.get_basename() + "_add.png")
		if Global.cmd_arg("open-list") != "":   # --open-list=1: also open the dialog's Nth dropdown
			var obs: Array = d.find_children("*", "OptionButton", true, false)
			var ob: OptionButton = obs[int(Global.cmd_arg("open-list")) - 1]
			ob.show_popup()
			await get_tree().create_timer(1.0).timeout
			print("test add list: ", ob.item_count, " items, size ", ob.get_popup().size, " at ", ob.get_popup().position)
			if shot != "":
				ob.get_popup().get_texture().get_image().save_png(shot.get_basename() + "_list.png")
		return
	if what.begins_with("sound:"):
		d._set_sound(what.get_slice(":", 1))
	elif d._like and d._like.item_count > 1 and not filtered:
		d._like.select(1)
		d._weapon.select(1)
	var shot2 := Global.cmd_arg("screenshot")
	if shot2 != "":
		d.get_texture().get_image().save_png(shot2.get_basename() + "_add.png")
	d._write()
	print("test add %s at %s" % [what, str(d.at_cm)])
	if Global.cmd_arg("then") == "":
		return
	# --then=change|dup|remove|removeall: what to do with what was added, as the Inspector does it (testing)
	await get_tree().create_timer(3.0).timeout
	var gs := LevelMade.groups(Global.work_dir(), level)
	print("test added groups: ", gs.size(), " ", gs.map(func(g: Dictionary) -> String: return "%s %s starts=%d settings=%s" % [g["main"].get_file(), g["files"].size(), g["starts"].size(), g["settings"].get("kind", "-")]))
	if gs.is_empty():
		return
	var g: Dictionary = gs[-1]
	var which := Global.cmd_arg("then-group")   # --then-group=<text>: the group whose main script has it (testing)
	for x: Dictionary in gs:
		if which != "" and String(x["main"]).contains(which):
			g = x
	match Global.cmd_arg("then"):
		"change":
			var ns: Dictionary = g["settings"].duplicate(true)
			ns["delay"] = "2.5"
			var st := LevelMade.starts(Global.work_dir(), level, LevelMade.level_folder(Global.work_dir(), level))
			if st.size() > 1:
				ns["target"] = st[1][2]
				ns["when"] = st[1][1]
			_change_added(g, ns)
		"dup":
			var marker: Node3D = null
			for n: Node in markers_node().find_children("*", "MeshInstance3D", true, false):
				if n.has_meta("marker") and not added_of(n).is_empty():
					marker = n
			if marker:
				select_marker_node(marker)
				await get_tree().create_timer(1.0).timeout
				duplicate_marker(marker)
			else:
				print("test then dup: no marker of it")
		"reselect":   # the picked marker, then a prop, then the marker again by a click in the view and in the list
			var mk: Node3D = editor.marker
			var info := func() -> String:
				var i: Dictionary = Global.inspected
				return "%s [%s]" % [i.get("title", ""), ", ".join((i.get("sections", []) as Array).map(func(s: Dictionary) -> String: return String(s.get("name", ""))))]
			print("test reselect first: ", info.call())
			editor.select("4")
			await get_tree().create_timer(1.0).timeout
			print("test reselect prop: ", info.call())
			if mk == null or not is_instance_valid(mk):
				print("test reselect: no marker picked")
				return
			camera.frame(_bounds(mk).grow(3.0))
			await get_tree().create_timer(1.0).timeout
			var at := camera.unproject_position(mk.global_position)
			for pressed in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = pressed
				e.position = at
				_on_viewport_input(e)
			await get_tree().create_timer(1.0).timeout
			print("test reselect click: ", info.call())
			editor.select("4")
			await get_tree().create_timer(1.0).timeout
			var it := content.get_root()
			while it and it.get_metadata(0) != mk:
				it = it.get_next_in_tree()
			if it:
				_tree_pick(it)
			await get_tree().create_timer(1.0).timeout
			print("test reselect list: ", info.call(), " row found ", it != null)
		"remove":
			remove_added(g)
		"removeall":
			remove_all_added()
	await get_tree().create_timer(3.0).timeout
	gs = LevelMade.groups(Global.work_dir(), level)
	print("test after then: ", gs.size(), " ", gs.map(func(x: Dictionary) -> String: return "%s starts=%s" % [x["main"].get_file(), str(x["starts"].map(func(t: Array) -> String: return "%s:%d" % [String(t[0]).get_file(), t[1]]))]))


func _test_drag(what: String) -> void:
	await get_tree().create_timer(1.0).timeout
	if what == "click":   # a click on the middle of the picked prop picks it again
		var at := camera.unproject_position((editor.pivots[editor.selected] as Node3D).global_position)
		editor.select("")
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = at
			_on_viewport_input(e)
		print("test click: ", editor.selected)
		return
	set_tool({"x": Gizmo.Mode.MOVE, "ring": Gizmo.Mode.ROTATE, "scale": Gizmo.Mode.SCALE}[what])
	var g := editor.gizmo
	var o := g.global_position
	var L: float = g.length
	var start := camera.unproject_position(o + (Vector3.RIGHT * L * 0.9 if what != "ring" else Vector3.BACK * L))
	var to := start + Vector2(120, 0) if what != "ring" else start + Vector2(140, -60)
	var send := func(e: InputEvent) -> void: _on_viewport_input(e)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = start
	send.call(down)
	for i in 6:
		var mm := InputEventMouseMotion.new()
		mm.position = start.lerp(to, (i + 1) / 6.0)
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		send.call(mm)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	send.call(up)
	print("test drag %s: %s" % [what, str(editor.move_of(editor.selected))])


func _map_corner() -> int:
	return clampi(int(Global.get_number("levels_map_corner", 3)), 0, 3)


## The map's width, as a share of the view's (%): a preset, or what dragging its corner left.
func _map_width() -> float:
	return clampf(Global.get_number("levels_map_size", 28), 5, 95)


## The map's height as a share of the view's (%), or 0: three quarters of its width.
func _map_height() -> float:
	return clampf(Global.get_number("levels_map_height", 0), 0, 95)


## The size preset the map is at, or -1 when it was dragged to another size.
func _map_size_index() -> int:
	if _map_height() > 0:
		return -1
	for i in MAP_SIZES.size():
		if absf(MAP_SIZES[i][0] - _map_width()) < 0.5:
			return i
	return -1


## The map was dragged to a new size: kept as shares of the view, so it scales with the window.
func _on_map_dragged(new_size: Vector2) -> void:
	var view := viewport_container.size
	if view.x < 1 or view.y < 1:
		return
	Global.set_setting("levels_map_height", "%.1f" % (new_size.y / view.y * 100.0))
	Global.set_setting("levels_map_size", "%.1f" % (new_size.x / view.x * 100.0))


## The map in its corner of the view (Editor Settings > Levels > Map, View > Map, or the strip on the map), its
## width a share of the view's. Under the help text when it is in the top left.
func _place_map() -> void:
	if map == null:
		return
	var view := viewport_container.size
	var w := clampf(view.x * _map_width() / 100.0, 160, maxf(view.x - 20, 160))
	var h := clampf(view.y * _map_height() / 100.0 if _map_height() > 0 else w * 0.75, 120, maxf(view.y - 20, 120))
	map.size = Vector2(w, h)
	var corner := _map_corner()
	var top := 10.0
	if corner == 0 and overlay.visible and overlay.text != "":
		top = minf(overlay.get_rect().end.y + 8, maxf(view.y - h - 10, 10))
	map.position = Vector2(10 if corner % 2 == 0 else view.x - w - 10, top if corner < 2 else view.y - h - 10)
	map.set_corner(corner)


func set_tool(mode: int) -> void:
	editor.gizmo.mode = mode
	editor.gizmo.hover = Gizmo.Handle.NONE
	if _tool_buttons.has(mode):
		(_tool_buttons[mode] as Button).button_pressed = true   # unpresses the others of its group
	editor._update_gizmo()   # what the handles do depends on the tool (a loose piece has no Scale)


func _process(_delta: float) -> void:
	if editor and editor.gizmo.visible and is_visible_in_tree():
		editor.refresh_gizmo()   # the handles keep their size on screen as the camera moves
	if _undo_button and editor:
		if _undo_button.disabled != editor.undo_text().is_empty():
			_undo_button.disabled = editor.undo_text().is_empty()
		if _redo_button.disabled != editor.redo_text().is_empty():
			_redo_button.disabled = editor.redo_text().is_empty()
		var ut := "Undo %s (Ctrl+Z)" % editor.undo_text() if not editor.undo_text().is_empty() else "Nothing to undo"
		if _undo_button.tooltip_text != ut:
			_undo_button.tooltip_text = ut
		var rt := "Redo %s (Ctrl+Shift+Z)" % editor.redo_text() if not editor.redo_text().is_empty() else "Nothing to redo"
		if _redo_button.tooltip_text != rt:
			_redo_button.tooltip_text = rt


## Opens a level with one of its props picked (from the Models screen and other screens).
func open_prop(name: String, id: String) -> void:
	if _level_loading:
		return
	_clear_filters()
	_pending_pick = id
	if level.to_lower() == name.to_lower() and _scene and editor.pivots.has(id):
		editor.select(id)
		frame_selected()
		_pending_pick = ""
	elif not _levels_loaded:
		_pending_open = name
		load_levels()
	else:
		open_level(name)


func _on_prop_selected(id: String) -> void:
	_edit_bar.visible = id != "" and not Global.explore
	_sync_selection_buttons(id)
	if id != "":
		_tree_follow(id)
		show_move(id, editor.move_of(id))
	_inspect_prop(id)


## The list picks every selected prop, with the one that has the handles in view.
func _tree_follow(id: String) -> void:
	var nodes := {}
	for sid: String in editor.selection():
		if editor.pivots.has(sid):
			nodes[editor.pivots[sid]] = sid == id
	var it := content.get_root()
	var focus: TreeItem = null
	var picked := []
	while it:
		var n = it.get_metadata(0)
		if n != null and nodes.has(n):
			var p := it.get_parent()
			while p:
				p.collapsed = false
				p = p.get_parent()
			picked.append(it)
			if nodes[n]:
				focus = it
		if n == null or not nodes.has(n):
			if it.is_selected(0):
				picked.append(null)   # something else is picked: pick again
		it = it.get_next_in_tree()
	var same := not picked.has(null)
	for pi in picked:
		if pi != null and not (pi as TreeItem).is_selected(0):
			same = false
	if not same:
		_filling = true
		content.deselect_all()
		for pi in picked:
			if pi != null and pi != focus:
				(pi as TreeItem).select(0)
		if focus:
			focus.select(0)
		_filling = false
	if focus:
		content.scroll_to_item(focus)


## The numbers in the bar under the view.
func show_move(id: String, m: Array) -> void:
	_edit_name.text = _prop_label(id)
	_setting_spins = true
	m = PropEditor.full(m)
	for k: String in SPIN_KEYS:
		(_spins[k] as SpinBox).set_value_no_signal(m[MOVE_INDEX[k]])
	_setting_spins = false


func _on_spin_changed() -> void:
	if _setting_spins or editor.selected == "":
		return
	var m := PropEditor.NO_MOVE.duplicate()
	for k: String in SPIN_KEYS:
		m[MOVE_INDEX[k]] = (_spins[k] as SpinBox).value
	_set_with_selection(m)


## Sets the move of the prop with the handles; the other selected props change by as much (scale: as many times).
func _set_with_selection(m: Array) -> void:
	var id := editor.selected
	if editor.also.is_empty():
		editor.set_move(id, m)
		return
	var old := editor.move_of(id)
	m = PropEditor.full(m)
	var changes := [[id, m]]
	for oid: String in editor.also:
		var om := editor.move_of(oid)
		for i in 7:
			if i == 4:
				om[4] = clampf(float(om[4]) * float(m[4]) / maxf(float(old[4]), 0.01), 0.05, 20.0)
			else:
				om[i] = float(om[i]) + float(m[i]) - float(old[i])
		changes.append([oid, om])
	editor.set_moves(changes)


func _on_moves_changed() -> void:
	_mark_tree()
	_check_removed_scripts()
	if editor.selected != "":
		show_move(editor.selected, editor.move_of(editor.selected))
		_inspect_prop(editor.selected)
	elif _level_inspected:
		_inspect_prop("")


func _prop_label(id: String) -> String:
	return editor.label(id)


func _inspect_prop(id: String) -> void:
	if id == "":
		if level != "" and _scene:
			var counts := {"moved": 0, "copies": 0, "removed": 0}
			for k: String in editor.level_moves():
				if PropEditor.is_copy(k):
					counts["copies"] += 1
				elif editor.is_removed(k):
					counts["removed"] += 1
				else:
					counts["moved"] += 1
			var nm := moved_markers().size()
			var any: bool = counts["moved"] + counts["copies"] + counts["removed"] + nm > 0
			Global.inspect_info({"title": level, "sections": [{"name": "Level", "rows": [["Rooms", str(_count("rooms"))],
				["Objects", str(_count("objects"))], ["Moved", str(counts["moved"]), "Props, items, room parts and pieces (amber in the list)"],
				["Copies", str(counts["copies"]), "Added copies (green in the list)"], ["Removed", str(counts["removed"]), "Taken out of the level (red in the list)"],
				["Markers moved", str(nm), "Script markers moved from where the game's scripts have them"]],
				"text": "Click a prop, or a part of a room (a barrier, a rock, a wall), in the view, on the map or in the list to move, turn or scale it. Changes to props and parts show in the game in a New Game: a saved game keeps where things were."}
				] + _level_story() + ([{"name": "Put Back", "buttons": [["Put Back Everything...", _on_props_menu.bind(3), "Everything in this level as the game has it"]]}] if any else [])}, self)
			_level_inspected = true
		return
	_level_inspected = false
	if not editor.also.is_empty():
		_inspect_selection()
		return
	var p := editor.entry(id)
	var m := editor.move_of(id)
	var lv := level
	var back_button := ["Put Back", func() -> void: editor.put_back(id), "Where the game has it (Ctrl+Z undoes it)"]
	var removed := editor.is_removed(id)
	var remove_button := ["Bring Back" if removed else "Remove from Level", func() -> void:
		editor.remove_selection(not removed), "Put it back in the level" if removed else "Take it out of the game's level, with its collision (Delete; Ctrl+Z brings it back). It shows in red in the list"]
	var set_value := func(index: int, t: String) -> void:
		t = t.strip_edges().trim_suffix("°").trim_suffix("m").strip_edges()
		if not t.is_valid_float() or editor.selected != id:
			return
		var nm := editor.move_of(id)
		nm[index] = float(t)
		_set_with_selection(nm)
	var room := PropEditor.is_room(id)
	var rows := [["Level", level], ["Number", id, "Room R<n> or room part R<n>.<k> (dcotemod model move)" if room else "Object, or object.node for one item (dcotemod model move)"],
		["Triangles" if room else "Parts", str(p.get("shapes", 0))],
		["Middle (m)", "%.1f, %.1f, %.1f" % [p.get("mid", Vector3.ZERO).x, p.get("mid", Vector3.ZERO).y, p.get("mid", Vector3.ZERO).z], "Where the game has it (X, Y, Z up)"],
		["Size (m)", "%.1f, %.1f, %.1f" % [p.get("size", Vector3.ZERO).x, p.get("size", Vector3.ZERO).y, p.get("size", Vector3.ZERO).z]],
		["Move X (m)", "%.2f" % m[0], "Moved along the game's X", set_value.bind(0)],
		["Move Y (m)", "%.2f" % m[1], "Moved along the game's Y", set_value.bind(1)],
		["Move Z (m)", "%.2f" % m[2], "Moved up (+) or down (-)", set_value.bind(2)],
		["Turn (°)", "%.1f" % m[3], "About the vertical (the green ring)", set_value.bind(3)],
		["Tilt (°)", "%.1f" % m[5], "About the game's X (the red ring)", set_value.bind(5)],
		["Roll (°)", "%.1f" % m[6], "About the game's Y (the blue ring)", set_value.bind(6)],
		["Scale", "%.2f" % m[4], "1 is the game's own size", set_value.bind(4)]]
	if not id.contains("."):
		rows.insert(2, ["Parts" if room else "Items", str(editor.groups.get(id, 0)), "Moving the room moves all of them" if room else "Moving the object moves all of them"])
	var g := id.get_slice(".", 0)
	if PropEditor.is_copy(id):
		var src := PropEditor.copy_of(id)
		var sp := editor.entry(src)
		rows[1] = ["Number", id, "Copy k of object n, C<n>-<k>, or of item n.i, C<n>.<i>-<k> (dcotemod model move)"]
		rows[2] = ["Parts", str(sp.get("shapes", 0))]
		rows[3] = ["Copy of (m)", "%.1f, %.1f, %.1f" % [sp.get("mid", Vector3.ZERO).x, sp.get("mid", Vector3.ZERO).y, sp.get("mid", Vector3.ZERO).z], "Where the game has the object it copies; the move is from there"]
		rows[4] = ["Size (m)", "%.1f, %.1f, %.1f" % [sp.get("size", Vector3.ZERO).x, sp.get("size", Vector3.ZERO).y, sp.get("size", Vector3.ZERO).z]]
		rows.insert(0, ["Name", _prop_label(id), "Type a name for the copy and press Enter (kept in the project). Empty: the original's name and its number", func(t: String) -> void: editor.set_custom_name(id, t)])
		var of_part := PropEditor.is_room(src)
		if of_part:
			rows[2] = ["Number", id, "Copy k of room part R<n>.<p>, CR<n>.<p>-<k> (dcotemod model move)"]
		var more: Array = ([["Textures of the Level Geometry", func() -> void:
				Global.main_screen_requested.emit("Textures")
				get_tree().call_group("textures_screen", "show_file", "Backgrounds\\%s\\NifExport.pc.naf" % lv, 0, ""),
				"The textures of this level's rooms"]] if of_part else
			[["Object %s in Models" % src.get_slice(".", 0), func() -> void:
				Global.main_screen_requested.emit("Models")
				get_tree().call_group("models_screen", "show_object", lv, src.get_slice(".", 0), "Object %s" % src.get_slice(".", 0)),
				"The whole object in 3D, with its textures and export"]])
		Global.inspect_info({"title": _prop_label(id), "sections": [{"name": "Copy", "rows": rows,
			"text": ("A copy of %s: its triangles drawn again in the same room, from new vertices added to the level's NifExport files in the mods folder, with the same textures and baked lighting." if of_part
				else "A copy of %s, added to the end of the level's object list in its copy in the mods folder. It draws the same meshes in another place.") % _prop_label(src)
				+ " The game's collision and scripts don't know it, so you walk through it and nothing moves it. Start a New Game to see it."},
			{"name": "Links", "buttons": [
				["Duplicate  (Ctrl+D)", func() -> void: editor.duplicate_selected(), "Another copy, 1 m to the side of this one"],
				["Delete This Copy", func() -> void: editor.delete_copy(id), "Remove it from the level (Ctrl+Z brings it back)"],
				[_prop_label(src), func() -> void:
					editor.select(src)
					frame_selected(), "Pick what it copies"]] + more}]}, self)
		return
	if room:
		Global.inspect_info({"title": _prop_label(id), "sections": [{"name": "Room Part" if id.contains(".") else "Room", "rows": rows,
			"text": ("Removed from the level: the game draws it shrunk to nothing, and its collision goes with it. " if removed else "") + "A connected piece of the level's scenery." + _edit_note(" Type a value and press Enter, or drag the handles in the view. Moves are saved at once, in copies of the level's NifExport files in the game's mods folder. Its baked lighting and its collision move with it (see Collision in the docs). Start a New Game to see it.")},
			{"name": "Links", "buttons": ([back_button] if editor.is_moved(id) else []) + [remove_button]
				+ ([["Duplicate  (Ctrl+D)", func() -> void: editor.duplicate_selected(), "A copy of this part 1 m to the side, to move anywhere"]] if id.contains(".") else []) + [
				["Textures of the Level Geometry", func() -> void:
					Global.main_screen_requested.emit("Textures")
					get_tree().call_group("textures_screen", "show_file", "Backgrounds\\%s\\NifExport.pc.naf" % lv, 0, ""),
					"The textures of this level's rooms"]]}] + _carving_sections(lv, id)}, self)
		return
	rows.append_array(editor.name_rows(id))
	var links := []
	var gname: String = editor.names.get(PropEditor.copy_of(id), [[ "", ""]])[0][1]
	if gname != "":
		rows.append(["Id", id, "The id dcotemod model move uses for it"])
		links.append(["Find %s in Scripts" % gname, func() -> void:
			Global.main_screen_requested.emit("Scripts")
			get_tree().call_group("script_editor", "find_in_files", gname),
			"Every script line that names it (opening, locking or hiding it)"])
	Global.inspect_info({"title": _prop_label(id), "sections": [{"name": "Prop", "rows": rows,
		"text": ("Removed from the level: the game draws it shrunk to nothing, and its collision goes with it. " if removed else "") + _edit_note("Type a value and press Enter, or drag the handles in the view. Moves are saved at once, in the level's copy in the game's mods folder. Start a New Game to see them: a saved game keeps where things were.")},
		{"name": "Links", "buttons": ([back_button] if editor.is_moved(id) else []) + [remove_button, ["Duplicate  (Ctrl+D)", func() -> void: editor.duplicate_selected(), "A copy of it 1 m to the side, to move anywhere (experimental)"]] + links + [
			["Object %s in Models" % g, func() -> void:
				Global.main_screen_requested.emit("Models")
				get_tree().call_group("models_screen", "show_object", lv, g, "Object %s" % g),
				"The whole object in 3D, with its textures and export"],
			["Textures of the Level", func() -> void:
				Global.main_screen_requested.emit("Textures")
				get_tree().call_group("textures_screen", "show_file", "Resources\\Xbox\\%s.pc.xbd" % lv, 0, ""),
				"The textures of this level's characters and props"]]}] + _story_sections(lv, g)}, self)


## What a prop's textures tell (the project's notes, the writing read on them) and the Lore pages they belong to.
func _story_sections(lv: String, object: String) -> Array:
	if not TextureInfo.is_ready():
		_read_texture_info()
		return []
	var texs := TextureInfo.textures_of_object(lv, object)
	var rows := []
	var seen := {}
	for t: Array in texs:
		var what := String(TextureInfo.note(t[0], t[1]).get("what", ""))
		var w := TextureInfo.writing(t[0], t[1]).replace(String.chr(10), " / ")
		for x: String in [what, w]:
			if x != "" and not seen.has(x):
				seen[x] = true
				rows.append(["Shows" if x == what else "Writing", x, "Texture %d of %s" % [t[1], t[0]]])
	var buttons := []
	for l: String in TextureInfo.object_lore(lv, object):
		var e := LoreDb.get_entry(l)
		if not e.is_empty():
			buttons.append(["Lore: %s" % e["title"], func() -> void:
				Global.main_screen_requested.emit("Wiki")
				get_tree().call_group("lore_screen", "open", l), String(e.get("summary", ""))])
	if rows.is_empty() and buttons.is_empty():
		return []
	return [{"name": "What It Shows", "rows": rows.slice(0, 8), "buttons": buttons,
		"text": "From its textures: the project's notes and the writing Windows' text recognition read on them."}]


## The idols and carvings a room holds (LoreData.STATUES), and the Lore pages that show them turning.
func _carving_sections(lv: String, id: String) -> Array:
	var n := id.trim_prefix("R").get_slice(".", 0)
	if not n.is_valid_int():
		return []
	var rows := []
	var buttons := []
	var seen := {}
	for x: Array in LoreDb.statues_in_room(lv, int(n)):
		var s: Dictionary = x[0]
		rows.append(["Carving", String(s["title"]), String(s["caption"])])
		for l: String in x[1]:
			var e := LoreDb.get_entry(l)
			if e.is_empty() or seen.has(l):
				continue
			seen[l] = true
			buttons.append(["Lore: %s" % e["title"], func() -> void:
				Global.main_screen_requested.emit("Wiki")
				get_tree().call_group("lore_screen", "open", l), String(e.get("summary", ""))])
	if rows.is_empty():
		return []
	return [{"name": "Carvings Here", "rows": rows, "buttons": buttons,
		"text": "This room holds carvings the Lore screen shows turning beside the pages they depict."}]


func _level_story() -> Array:
	if not TextureInfo.is_ready():
		_read_texture_info()
	var ids := []
	var page := LoreDb.for_level(level)
	if not page.is_empty():
		ids.append(page["id"])
	for t: Array in TextureInfo.lettered_in_level(level):
		for l: String in TextureInfo.lore_of(t[0], t[1]):
			if not ids.has(l):
				ids.append(l)
	for sid: String in LoreData.STATUES:   # the pages of the idols and carvings that stand here
		if String(LoreData.STATUES[sid]["level"]).to_lower() == level.to_lower():
			for e: Dictionary in LoreDb.entries():
				if (e.get("statues", []) as Array).has(sid) and not ids.has(e["id"]):
					ids.append(e["id"])
	var buttons := []
	for l: String in ids.slice(0, 16):
		var e := LoreDb.get_entry(l)
		if not e.is_empty():
			buttons.append([("Lore: %s" % e["title"]) if l != String(page.get("id", "")) else "About This Level: %s" % e["title"], func() -> void:
				Global.main_screen_requested.emit("Wiki")
				get_tree().call_group("lore_screen", "open", l), String(e.get("summary", ""))])
	if buttons.is_empty():
		return []
	return [{"name": "Story", "text": String(page.get("summary", "")) + ("" if TextureInfo.is_ready() else " (Open the Textures screen once to read the level's signs.)"), "buttons": buttons}]


var _reading_textures := false

## Reads the texture scan if there is one (it is made on the Textures screen), then shows the Inspector again.
func _read_texture_info() -> void:
	if _reading_textures or not TextureInfo.has_scan():
		return
	_reading_textures = true
	TextureInfo.ensure(func() -> void:
		_reading_textures = false
		if is_visible_in_tree():
			_inspect_prop(editor.selected if editor else ""), false)


## Several props selected: what they are, and putting them back together.
func _inspect_selection() -> void:
	var ids := editor.selection()
	var rows := []
	var moved := 0
	for sid: String in ids:
		rows.append([sid, _prop_label(sid) + ("  (moved)" if editor.is_moved(sid) else "")])
		if editor.is_moved(sid):
			moved += 1
	Global.inspect_info({"title": "%d Selected" % ids.size(), "sections": [{"name": "Selection", "rows": rows,
		"text": "They move, turn and scale together: drag the handles on %s, or type a value in the bar under the view and the others change by as much. Ctrl or Shift click in the view or the list adds or takes out one." % _prop_label(editor.selected)},
		{"name": "Links", "buttons": [
			["Put Back All %d" % ids.size(), editor.put_back_selection, "Where the game has them, as one step (Ctrl+Z undoes it). %d of them are moved" % moved],
			["Remove All %d from Level" % ids.size(), editor.remove_selection.bind(true), "Take them out of the game's level (copies are deleted). Ctrl+Z brings them back"],
			["Bring Back All %d" % ids.size(), editor.remove_selection.bind(false), "Put removed ones back in the level"],
			["Frame Them", frame_selected, "Show them all in the view"]]}]}, self)


func _on_visibility_changed() -> void:
	# the 3D view is drawn only while Levels is on screen: other screens don't pay for a big level
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if is_visible_in_tree() and not _levels_loaded:
		load_levels()


## Another project (or none): nothing of the last one stays on screen or in memory. The open level closes, its
## moves, copies, removed props, added things, use points and collision shapes are forgotten, and the list is read
## again (the new project's game state, and its own converted levels).
func _on_project_changed() -> void:
	if _level_loading:   # discard either a pending conversion or a scene still loading
		_drop_loaded = true
	_close_level()
	_levels_loaded = false
	level_list.clear()
	if Global.has_project and is_visible_in_tree():
		load_levels()


func _close_level() -> void:
	if _scene:
		_scene.queue_free()
		_scene = null
	_isolated = null
	isolate_button.set_pressed_no_signal(false)
	editor.forget_project()
	level = ""
	_shapes = []
	_shapes_level = ""
	_pieces = []
	_pieces_level = ""
	_collision_level = ""
	_uses = []
	_uses_level = ""
	_triggers = {}
	ScriptMarkers.clear_all()
	_level_inspected = false
	content.clear()
	map.visible = false
	_set_loaded(false)
	status_label.text = ""


func load_levels() -> void:
	if not Global.is_game_valid():
		status_label.text = "Set the game folder first (Project > Project Settings)."
		return
	_levels_loaded = true
	# The runner takes one task at a time: wait for one already going (the changed-scripts check at startup)
	while Global.is_busy():
		await Global.busy_changed
	Global.run(PackedStringArray(["level", "list"]) + Global.game_args(), _on_levels, true)


func _on_levels(code: int, out: String) -> void:
	level_list.clear()
	if code != 0:
		_levels_loaded = false
		status_label.text = "Could not list the levels. See the Output panel."
		return
	for l in out.split("\n", false):
		var name := l.strip_edges().get_slice(" ", 0)
		if name == "" or name.begins_with("Note"):
			continue
		var i := level_list.add_item(_level_label(name), ROOM_ICON)
		level_list.set_item_metadata(i, name)
		level_list.set_item_tooltip(i, l.strip_edges())
		level_list.set_item_disabled(i, _level_loading)
	status_label.text = "%d levels. Pick one to view it." % level_list.item_count
	var wanted := Global.cmd_arg("level")
	if not _pending_point.is_empty():
		_next_point_level()
		return
	if Global.cmd_arg("prop") != "":   # --prop=<n[.k]> (testing)
		_pending_pick = Global.cmd_arg("prop")
	if _pending_open != "":
		wanted = _pending_open
		_pending_open = ""
	if wanted != "":
		open_level(wanted)


static func _level_label(id: String) -> String:
	var key := id.to_lower()
	var part := key.rfind("_pt")
	if part >= 0 and key.substr(part + 3).is_valid_int():
		return "%s, Part %s" % [key.left(part).capitalize(), key.substr(part + 3)]
	return key.capitalize()


func _cache_path(name: String) -> String:
	return Global.work_dir().path_join(CACHE_FOLDER).path_join(name + ".glb")


## Converts the level if it is not cached yet, then loads it.
## The list's search and Moved, cleared for a link from another screen so what it opens is in the list.
func _clear_filters() -> void:
	if filter_edit.text == "" and not (_moved_only and _moved_only.button_pressed):
		return
	filter_edit.text = ""
	if _moved_only:
		_moved_only.set_pressed_no_signal(false)
	if _scene:
		_fill_tree()


func open_level(name: String, reconvert := false) -> void:
	if _level_loading or Global.is_busy():
		# opened once the Studio is free, so the level picked in the list is the one that loads
		_queued_level = [name, reconvert]
		status_label.text = "Opens %s when the Studio is done with what it is doing." % name
		return
	_queued_level = []
	level = name
	# a Play from Here start left when the Studio closed during a run that never ended: take it out of the scripts
	if Global.has_project and not Workflow.level_run_active and not Global.explore:
		var left := LevelMade.play_here_groups(Global.work_dir(), name)
		if not left.is_empty() and LevelMade.remove_play_here(Global.work_dir(), name).is_empty():
			Global.log_message("Took out a Play from Here start left in %s from an earlier run. Install to take it out of the game too." % name, Global.LogKind.SCRIPT)
			Global.refresh_script_status()
		var older := LevelProblems.stale(Global.work_dir(), name, LevelMade.groups(Global.work_dir(), name))
		if not older.is_empty():
			Global.log_message("%d thing(s) added to %s were written by an older version of the Studio. Props > Check for Problems lists them, and Write Again writes them as this version does." % [older.size(), name])
	for i in level_list.item_count:
		if String(level_list.get_item_metadata(i)).nocasecmp_to(name) == 0:
			level_list.select(i)
	_set_level_loading(true)
	var path := _cache_path(name)
	if reconvert or not FileAccess.file_exists(path):
		status_label.text = "Converting %s..." % name
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if not Global.run(PackedStringArray(["level", "export", name, "--unmoved", "--parts", "--out", path]) + Global.game_args(),
				_on_converted.bind(name, path)):
			_on_converted(FAILED, "", name, path)
	else:
		_load(path)


func _on_converted(code: int, _out: String, name: String, path: String) -> void:
	if _drop_loaded:
		_drop_loaded = false
	elif code == OK:
		_load(path)
		return
	else:
		status_label.text = "Converting %s failed. See the Output panel." % name
	_set_level_loading(false)


func _load(path: String) -> void:
	status_label.text = "Loading %s..." % level
	_set_loaded(false)
	_load_thread = Thread.new()
	var err := _load_thread.start(_load_work.bind(path))
	if err != OK:
		_load_thread = null
		status_label.text = "Could not start loading %s (error %d)." % [level, err]
		_set_level_loading(false)


func _load_work(path: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	var scene: Node3D = doc.generate_scene(state) if err == OK else null
	call_deferred("_on_loaded", scene, state, err)


func _on_loaded(scene: Node3D, state: GLTFState, err: int) -> void:
	_load_thread.wait_to_finish()
	_load_thread = null
	if _drop_loaded:   # the project changed while it loaded
		_drop_loaded = false
		if scene:
			scene.queue_free()
		_set_level_loading(false)
		return
	if _scene:
		_scene.queue_free()
		_scene = null
	_isolated = null
	isolate_button.set_pressed_no_signal(false)
	editor.setup(null, "")
	map.visible = false
	if scene == null:
		status_label.text = "Could not load the converted level (error %d). Try Reconvert." % err
		_set_level_loading(false)
		return
	_scene = scene
	_state = state
	world_root.add_child(scene)
	if _ruler:
		_ruler.clear()   # its points were in the last level
	_prepare_materials()
	_apply_view()
	_fill_tree()
	var rooms := _group_node("rooms")
	camera.frame(_bounds(rooms if rooms else scene))
	_restore_camera()
	if Global.cmd_arg("bookmark-test") != "":   # --bookmark-test=1: keep a bookmark, look elsewhere, go back (testing)
		var before: Array = camera.view_state()
		var key := KEY_9
		for ctrl in [true, false]:
			if not ctrl:
				camera.set_view_state([0.0, 0.0, 0.0, 0.0, 0.0, before[5], before[6]])
				print("test bookmark moved away: ", camera.view_state() != before)
			var e := InputEventKey.new()
			e.keycode = key
			e.pressed = true
			e.ctrl_pressed = ctrl
			_on_viewport_input(e)
		print("test bookmark back: ", camera.view_state() == before, " ", _bookmark(9) != null)
	_set_loaded(true)
	editor.setup(_group_node("objects"), level, _group_node("rooms"))
	map.visible = _map_button.button_pressed
	_place_map()
	if Global.cmd_arg("map-test") != "":   # --map-test=1: the View > Map menu, and its corner and size items (testing)
		_sync_map_menu()
		var items := []
		for i in _map_menu.item_count:
			items.append("%s%s" % ["[x] " if _map_menu.is_item_checked(i) else "", _map_menu.get_item_text(i)])
		print("test map menu: ", items)
		_on_map_menu(11)
		_on_map_menu(22)
		print("test map: corner ", _map_corner(), " size ", Global.get_number("levels_map_size", 0), " at ", map.position, " ", map.size, " view ", viewport_container.size)
	if Global.cmd_arg("map-drag") != "":   # --map-drag=DX,DY: drag the map's inner corner by that much (testing)
		await get_tree().process_frame
		var d := Global.cmd_arg("map-drag").split_floats(",")
		var right := _map_corner() % 2 == 1
		var bottom := _map_corner() >= 2
		var at := Vector2(0.0 if right else map.size.x, 0.0 if bottom else map.size.y)
		var steps := 20
		var t_idle := Time.get_ticks_usec()
		for k in steps:
			await get_tree().process_frame
		print("test map idle: %.1f ms a frame" % ((Time.get_ticks_usec() - t_idle) / 1000.0 / steps))
		var g0 := map.get_global_transform() * at   # global positions in the events: the real mouse is not moved
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = at
		press.global_position = g0
		map._gui_input(press)
		var t0 := Time.get_ticks_usec()
		for k in steps:
			var mm := InputEventMouseMotion.new()
			mm.button_mask = MOUSE_BUTTON_MASK_LEFT
			mm.global_position = g0 + Vector2(d[0], d[1]) * (k + 1) / steps
			map._gui_input(mm)
			await get_tree().process_frame
		var frame_ms := (Time.get_ticks_usec() - t0) / 1000.0 / steps
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		map._gui_input(up)
		await get_tree().process_frame
		print("test map drag: ", map.position, " ", map.size, " width ", Global.get_number("levels_map_size", 0), "% height ", Global.get_number("levels_map_height", 0), "% ", "%.1f ms a frame" % frame_ms)
	status_label.text = "%s: %d rooms, %d objects, %s triangles. %s" % [level, _count("rooms"), _count("objects"), _tri_text(), "Click anything to see what it is." if Global.explore else "Click a prop to move it."]
	_build_markers()
	if _collision:
		_collision.queue_free()
		_collision = null
	_collision_level = ""
	if _show["collision"]:
		_build_collision()
	_update_overlay()
	var room := Global.cmd_arg("room")
	if room != "":
		_select_by_name(room)
	_set_level_loading(false)


## Editor Settings > Levels: what a level shows when it opens.
## Editor Settings > Levels changed what the view shows (the FPS Counter, Collision, ...): shown now, not only the
## next time the app starts.
func _setting_to_view(k: String) -> void:
	var default := false
	for v: Array in preload("res://src/UI/Dialogs/EditorSettings.gd").LEVEL_VIEW:
		if v[0] == k:
			default = v[3]
	var on := Global.get_flag("levels_" + k, default)
	if _show[k] == on:
		return
	_show[k] = on
	if k == "collision":
		if on:
			_build_collision()
		_refill_keep.call_deferred()
	_sync_view_menu()
	_apply_view()


func _view_defaults() -> void:
	for v: Array in preload("res://src/UI/Dialogs/EditorSettings.gd").LEVEL_VIEW:
		if _show.has(v[0]):
			_show[v[0]] = Global.get_flag("levels_" + v[0], v[3])
	camera.look_speed = Global.get_number("levels_mouse_look", 1.0)


## Where you last looked from in this level (Editor Settings > Remember Where You Were), and the fly speed.
func _restore_camera() -> void:
	var speed := Global.get_number("levels_fly_speed", 0.0)
	if speed > 0:
		camera.fly_speed = speed
		camera.speed_changed.emit(speed)
	_kept_camera = []
	if Global.get_flag("levels_remember_camera", true) and Global.cmd_arg("prop") == "" and Global.cmd_arg("room") == "":
		var st = Global.get_kept("camera", level.to_upper(), null)
		if st is Array and (st as Array).size() >= 7:
			camera.set_view_state(st)
			_kept_camera = st


## Every couple of seconds: keeps where the camera is, when it moved.
func _keep_camera() -> void:
	if _scene == null or level == "" or not is_visible_in_tree() or not Global.get_flag("levels_remember_camera", true):
		return
	var st: Array = camera.view_state()
	if st != _kept_camera:
		_kept_camera = st
		Global.set_kept("camera", level.to_upper(), st)


func _set_level_loading(loading: bool) -> void:
	_level_loading = loading
	for i in level_list.item_count:
		level_list.set_item_disabled(i, loading)
	reconvert_button.disabled = loading or level == ""
	_update_level_run()
	if not loading:
		_open_queued.call_deferred()


func _on_busy_for_queue(busy: bool) -> void:
	if not busy:
		_open_queued.call_deferred()


## Opens the level picked while the Studio was busy, once it is free. The level already open is only picked again.
func _open_queued() -> void:
	if _queued_level.is_empty() or _level_loading or Global.is_busy():
		return
	var q: Array = _queued_level
	_queued_level = []
	if String(q[0]) == level and _scene and not bool(q[1]):
		for i in level_list.item_count:
			if String(level_list.get_item_metadata(i)).nocasecmp_to(level) == 0:
				level_list.select(i)
		status_label.text = ""
		return
	open_level(String(q[0]), bool(q[1]))


func _set_loaded(loaded: bool) -> void:
	export_button.disabled = not loaded
	reconvert_button.disabled = _level_loading or level == ""
	isolate_button.disabled = not loaded
	view_menu.disabled = not loaded
	_update_level_run()


func _update_level_run() -> void:
	run_from_level.visible = not Global.explore
	run_from_level.disabled = level.is_empty() or _level_loading or Global.is_busy() or Workflow.game_running
	if play_here_button:
		play_here_button.visible = run_from_level.visible
		play_here_button.disabled = run_from_level.disabled or not is_instance_valid(_scene)


# ---- Play from Here ---------------------------------------------------------------------------------

## Levels > Play from Here: writes a short start that moves the player to the floor under the middle of the view, runs
## the level as Run from This Level does, and takes the start out again when the game closes.
func play_from_here() -> void:
	if level.is_empty() or not is_instance_valid(_scene):
		return
	var at := floor_below_cm(view_point_cm())
	var look := play_here_look_cm(at)
	var lvl := level
	var work := Global.work_dir()
	Workflow.play_from_here(lvl, write_play_here.bind(work, lvl, at, look), end_play_here.bind(work, lvl))


## The point the player turns to face after Play from Here moves them to at: 5 m ahead the way the view looks, at
## eye height (the game's centimetres).
func play_here_look_cm(at: Vector3) -> Vector3:
	var b := camera.global_transform.basis
	var ahead := PropEditor.to_game(-b.z)
	var flat := Vector2(ahead.x, ahead.y)
	if flat.length() < 0.1:   # looking straight down: the top of the view is ahead
		var up := PropEditor.to_game(b.y)
		flat = Vector2(up.x, up.y)
	flat = flat.normalized() if flat.length() > 0.001 else Vector2(0.0, 1.0)
	return at + Vector3(flat.x, flat.y, 0.0) * 500.0 + Vector3(0.0, 0.0, 160.0)


## Writes the Play from Here start into a level's scripts (any left from before goes first). False: it could not.
func write_play_here(work: String, lvl: String, at: Vector3, look: Vector3) -> bool:
	var errors := LevelMade.remove_play_here(work, lvl)
	if not errors.is_empty():
		Global.log_error("Taking out the last Play from Here start: " + "; ".join(errors))
		return false
	var r := LevelMade.add(work, lvl, LevelMade.play_here_settings(look), at)
	if r.has("error"):
		Global.log_error("Play from Here: " + String(r["error"]))
		if r.has("made"):
			LevelMade.remove_play_here(work, lvl)
		return false
	Global.log_message("Play from Here: choose New Game. %s second after %s starts, the player is moved to where the view looked. The script that does it (%s) is taken out when the game closes." % [
		ScriptMarkers._num(LevelMade.PLAY_HERE_DELAY), lvl, ", ".join((r["made"] as Array).map(func(f: String) -> String: return f.get_file()))], Global.LogKind.SCRIPT)
	if lvl == level:
		scripts_added(r["made"], "", 0)   # its marker shows where the player will start
	return true


## The game closed (or the run did not start): takes the Play from Here start out, and installs the scripts again
## without it when the game's mods folder had it.
func end_play_here(installed: bool, work: String, lvl: String) -> void:
	var errors := LevelMade.remove_play_here(work, lvl)
	if not errors.is_empty():
		Global.log_error("Taking out the Play from Here start: %s. Remove it in Levels (its marker), then Install." % "; ".join(errors))
		return
	Global.log_message("Took out the Play from Here start%s." % (": installing the scripts again without it" if installed else ""), Global.LogKind.SCRIPT)
	Workflow.invalidate_reset_outputs(true, PackedStringArray([lvl]))
	if lvl == level and is_inside_tree():
		_refresh_added([])
	else:
		Global.refresh_script_status()
	if installed:
		Workflow.reinstall_scripts()


# ---- materials --------------------------------------------------------------------------------------

## The glTF materials carry the game's blend mode and lightmap in their extras ("dcote").
func _prepare_materials() -> void:
	_materials.clear()
	_lightmaps.clear()
	var json: Dictionary = _state.json
	var extras_by_name := {}
	for md in json.get("materials", []):
		var d := md as Dictionary
		extras_by_name[String(d.get("name", ""))] = d.get("extras", {}).get("dcote", {})
	var textures := _state.get_textures()
	var images := _state.get_images()
	var seen := {}
	for mi in _scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s) as BaseMaterial3D
			if m == null or seen.has(m):
				continue
			seen[m] = true
			_materials.append(m)
			var extras: Dictionary = extras_by_name.get(m.resource_name, {})
			# the game's lighting is baked into vertex colours and lightmaps: draw without scene lights
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match String(extras.get("blend", "opaque")):
				"multiply":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				"add":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				"alpha":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.set_meta("albedo_texture", m.albedo_texture)
			# surfaces with no texture are mostly invisible helpers (portals, occluders)
			m.set_meta("helper", m.albedo_texture == null)
			m.set_meta("blend", String(extras.get("blend", "opaque")))
			if extras.has("lightmap"):
				var t: int = extras["lightmap"]
				if t < textures.size():
					var img := textures[t].src_image
					if img >= 0 and img < images.size():
						_lightmaps[m] = images[img]


func _apply_view() -> void:
	_apply_marker_kinds()
	if _fps_label:
		_fps_label.visible = _show["fps"]
		_update_fps()
	var walks := _group_node("walkpaths")
	if walks:
		walks.visible = _show["paths"] and _show["markers"]
	for m in _materials:
		m.albedo_texture = m.get_meta("albedo_texture") if _show["textures"] else null
		# additive glows take their strength from the vertex colours, so they always use them; multiply decals carry
		# overbright vertex colours meant for the game's 2x modulate, so they never do
		var blend: String = m.get_meta("blend", "")
		m.vertex_color_use_as_albedo = blend == "add" or (_show["lighting"] and blend != "multiply")
		if m.get_meta("helper", false):
			m.albedo_color.a = 0.6 if _show["helpers"] else 0.0
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var lm: Texture2D = _lightmaps.get(m)
		m.detail_enabled = lm != null and _show["lightmaps"]
		if m.detail_enabled:
			m.detail_albedo = lm
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	viewport.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME if _show["wireframe"] else Viewport.DEBUG_DRAW_OVERDRAW if _show["overdraw"] else Viewport.DEBUG_DRAW_DISABLED
	if _collision:
		_collision.visible = _show["collision"]
	if _scene:
		var pn := _group_node("collisionpieces")
		if pn:
			pn.visible = _show["collision"]
		for group in ["rooms", "objects", "markers"]:
			var n := _group_node(group)
			if n:
				n.visible = _show[group]
		var objects := _group_node("objects")
		if objects:
			for mi in objects.find_children("*(animated)*", "MeshInstance3D", true, false):
				mi.visible = _show["animated"]
			if editor and _isolated == null:
				editor.update_copy_previews()


## Explore mode: the level lit, no markers or collision, and only what looks (pick, View, Isolate, Map, export):
## the move tools, Snap, Undo, Duplicate, Remove and the Add, Props and Collision menus go, and nothing moves.
func _apply_explore() -> void:
	var on := Global.explore
	if editor == null:
		return
	editor.view_only = on
	if on:
		set_tool(Gizmo.Mode.SELECT)
	var edit: Array = [_snap_button, _undo_button, _redo_button, _dup_button, _remove_button, _moved_only] + _menus
	for mode in [Gizmo.Mode.MOVE, Gizmo.Mode.ROTATE, Gizmo.Mode.SCALE]:
		if _tool_buttons.has(mode):
			edit.append(_tool_buttons[mode])
	for c in edit:
		if c is Control:
			(c as Control).visible = not on
	if on and _moved_only and _moved_only.button_pressed:
		_moved_only.button_pressed = false
	if _edit_bar and on:
		_edit_bar.visible = false
	# separators only between groups that show
	var bar := view_menu.get_parent()
	var prev_sep := true
	for c in bar.get_children():
		if c is VSeparator:
			(c as Control).visible = not prev_sep
			prev_sep = true
		elif c is Control and (c as Control).visible:
			prev_sep = false
	if on and _view_before_explore.is_empty():
		_view_before_explore = _show.duplicate()
		_show["lighting"] = true
		_show["markers"] = false
		_show["collision"] = false
		_show["helpers"] = false
	elif not on and not _view_before_explore.is_empty():
		for k in _view_before_explore:
			if k in ["lighting", "markers", "collision", "helpers"]:
				_show[k] = _view_before_explore[k]
		_view_before_explore = {}
	_sync_view_menu()
	_apply_view()
	_update_overlay()
	if _scene != null:
		_fill_tree()


## Text on how to move a thing, left out in Explore mode (nothing moves there).
func _edit_note(t: String) -> String:
	return "" if Global.explore else t


## View > FPS Counter: frames each second and the time of one, in the view's corner.
func _update_fps() -> void:
	if _fps_label == null or not _fps_label.visible or not is_visible_in_tree():
		return
	var fps := Engine.get_frames_per_second()
	_fps_label.text = "%d FPS  %.1f ms  %s" % [fps, 1000.0 / maxf(fps, 1.0), QUALITY[_quality()][0]]
	# what the last frame drew, as Godot's View Information shows it
	var objects := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
	var prims := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var calls := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	_fps_label.text += "\n%d objects  %s triangles  %d draw calls" % [objects, ("%.1f M" % (prims / 1000000.0)) if prims >= 1000000 else ("%.0f K" % (prims / 1000.0)) if prims >= 10000 else str(prims), calls]


func _quality() -> int:
	return clampi(int(Global.get_number("levels_quality", 0)), 0, QUALITY.size() - 1)


## View > Quality: the view's render scale, edge smoothing and draw distance.
func _apply_quality() -> void:
	var q: Array = QUALITY[_quality()]
	viewport.scaling_3d_scale = q[2]
	viewport.msaa_3d = q[3]
	camera.draw_distance = q[4]
	camera.far = camera.far_for()
	if _quality_menu:
		for i in QUALITY.size():
			_quality_menu.set_item_checked(i, i == _quality())
	_update_fps()


func _on_view_menu(id: int) -> void:
	match id:
		ViewMenu.TEXTURES: _show["textures"] = not _show["textures"]
		ViewMenu.LIGHTING: _show["lighting"] = not _show["lighting"]
		ViewMenu.LIGHTMAPS: _show["lightmaps"] = not _show["lightmaps"]
		ViewMenu.ROOMS: _show["rooms"] = not _show["rooms"]
		ViewMenu.OBJECTS: _show["objects"] = not _show["objects"]
		ViewMenu.WIREFRAME:
			_show["wireframe"] = not _show["wireframe"]
			_show["overdraw"] = false
		ViewMenu.OVERDRAW:
			_show["overdraw"] = not _show["overdraw"]
			_show["wireframe"] = false
		ViewMenu.ORTHO:
			camera.use_orthographic(not camera.is_orthographic())
		ViewMenu.NORMAL:
			camera.use_orthographic(false)
		ViewMenu.VIEW_TOP: camera.view_axis("top")
		ViewMenu.VIEW_FRONT: camera.view_axis("front")
		ViewMenu.VIEW_SIDE: camera.view_axis("right")
		ViewMenu.HELPERS: _show["helpers"] = not _show["helpers"]
		ViewMenu.ANIMATED: _show["animated"] = not _show["animated"]
		ViewMenu.MARKERS: _show["markers"] = not _show["markers"]
		ViewMenu.PATHS: _show["paths"] = not _show["paths"]
		ViewMenu.FPS: _show["fps"] = not _show["fps"]
		ViewMenu.COLLISION:
			_show["collision"] = not _show["collision"]
			if _show["collision"]:
				_build_collision()
			_refill_keep.call_deferred()   # the Collision group comes and goes with it
		ViewMenu.FRAME:
			frame_selected()
			return
		ViewMenu.MEASURE:
			set_measuring(not _measuring)
			return
		ViewMenu.LOGIC:
			show_logic()
			return
	_sync_view_menu()
	_apply_view()


var _logic: LevelLogicPanel


## View > Level Logic: the level's script logic and what multiplayer shares of it, in a window of its own.
func show_logic() -> void:
	if level == "":
		Global.log_message("Open a level first: Level Logic shows the logic of the level in the view.")
		return
	if Global.explore:
		Global.log_message("Level Logic reads the project's scripts, which are not part of Explore mode: turn off Explore (the title bar) to see it.")
		return
	if _logic == null:
		_logic = LevelLogicPanel.new()
		_logic.runner = editor._run
		add_child(_logic)
	_logic.popup_centered()
	_logic.show_level(level)


func _sync_view_menu() -> void:
	var p := view_menu.get_popup()
	var keys := {ViewMenu.TEXTURES: "textures", ViewMenu.LIGHTING: "lighting", ViewMenu.LIGHTMAPS: "lightmaps",
		ViewMenu.ROOMS: "rooms", ViewMenu.OBJECTS: "objects", ViewMenu.HELPERS: "helpers", ViewMenu.WIREFRAME: "wireframe", ViewMenu.OVERDRAW: "overdraw", ViewMenu.ANIMATED: "animated", ViewMenu.MARKERS: "markers", ViewMenu.COLLISION: "collision", ViewMenu.FPS: "fps", ViewMenu.PATHS: "paths"}
	for id in keys:
		if p.get_item_index(id) >= 0:
			p.set_item_checked(p.get_item_index(id), _show[keys[id]])
	p.set_item_checked(p.get_item_index(ViewMenu.ORTHO), camera.is_orthographic())
	p.set_item_checked(p.get_item_index(ViewMenu.MEASURE), _measuring)
	_sync_marker_kinds_menu()
	_update_normal_button()


# ---- View > Script Item Types: each kind of script item shown or not (kept between runs) -------------------

func _hidden_kinds() -> PackedStringArray:
	return String(Global.get_setting("levels_hidden_markers", "")).split(",", false)


func _fill_marker_kinds_menu() -> void:
	_marker_kinds_menu.clear()
	var i := 0
	for kind: String in ScriptMarkers.KINDS:
		_marker_kinds_menu.add_check_item(String(ScriptMarkers.KINDS[kind][0]), i)
		_marker_kinds_menu.set_item_metadata(_marker_kinds_menu.item_count - 1, kind)
		i += 1
	_marker_kinds_menu.add_separator()
	_marker_kinds_menu.add_check_item("Walk-to Paths", PATHS_KIND)
	_marker_kinds_menu.set_item_tooltip(_marker_kinds_menu.item_count - 1, "Dotted lines from each walk-to point to the next one the same character walks to in the same script, in script order, so you can see the way they go")
	_marker_kinds_menu.add_separator()
	_marker_kinds_menu.add_item("Show All", PATHS_KIND + 1)
	_marker_kinds_menu.add_item("Hide All", PATHS_KIND + 2)
	_sync_marker_kinds_menu()


func _sync_marker_kinds_menu() -> void:
	if _marker_kinds_menu == null:
		return
	var hidden := _hidden_kinds()
	for k in _marker_kinds_menu.item_count:
		var kind = _marker_kinds_menu.get_item_metadata(k)
		if kind is String:
			_marker_kinds_menu.set_item_checked(k, not hidden.has(kind))
		elif _marker_kinds_menu.get_item_id(k) == PATHS_KIND:
			_marker_kinds_menu.set_item_checked(k, _show["paths"])


func _on_marker_kind(id: int) -> void:
	var hidden := _hidden_kinds()
	if id == PATHS_KIND:
		_show["paths"] = not _show["paths"]
	elif id == PATHS_KIND + 1:
		hidden.clear()
		_show["paths"] = true
		_show["markers"] = true
	elif id == PATHS_KIND + 2:
		_show["markers"] = false
	else:
		var kind := String(_marker_kinds_menu.get_item_metadata(_marker_kinds_menu.get_item_index(id)))
		if hidden.has(kind):
			hidden.remove_at(hidden.find(kind))
		else:
			hidden.append(kind)
		_show["markers"] = true   # picking a kind means script items should show
	Global.set_setting("levels_hidden_markers", ",".join(hidden))
	_sync_view_menu()
	_apply_view()


## Shows or hides each kind's folder under Markers.
func _apply_marker_kinds() -> void:
	var top := _group_node("markers")
	if top == null:
		return
	var hidden := _hidden_kinds()
	for k in top.get_children():
		if k is Node3D:
			var kind := String(k.get_meta("kind", ""))
			(k as Node3D).visible = not hidden.has(kind)


## A button on the view while it is orthographic, so there is always a plain way back.
func _update_normal_button() -> void:
	if _normal_button == null:
		_normal_button = Button.new()
		_normal_button.text = "Orthographic: Back to Normal View"
		_normal_button.tooltip_text = "Back to the usual 3D view (Numpad 5 swaps too)"
		_normal_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_normal_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_normal_button.position.y = 8
		_normal_button.pressed.connect(func() -> void: _on_view_menu(ViewMenu.NORMAL))
		viewport_container.add_child(_normal_button)
	_normal_button.visible = camera.is_orthographic()


# ---- content tree -----------------------------------------------------------------------------------

func _group_node(group: String) -> Node3D:
	if _scene == null:
		return null
	for c in _scene.get_children():
		if c is Node3D and String(c.name).to_lower() == group:
			return c
	return null


func _count(group: String) -> int:
	var n := _group_node(group)
	return n.get_child_count() if n else 0


func _tri_text() -> String:
	var tris := 0
	var markers := _group_node("markers")
	for m in _scene.find_children("*", "MeshInstance3D", true, false):
		if markers and markers.is_ancestor_of(m) or String(m.get_parent().name) == "WalkPaths":
			continue
		var mesh: Mesh = (m as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3
	return _thousands(tris)


func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


func _fill_tree() -> void:
	_filling = true
	content.clear()
	if _scene == null:
		_filling = false
		return
	var filter := filter_edit.text.strip_edges().to_lower()
	var root := content.create_item()
	for group in ["rooms", "objects", "markers"]:
		var g := _group_node(group)
		if g == null:
			continue
		var gi := content.create_item(root)
		_check_item(gi, group.capitalize(), g, FOLDER_ICON)
		if group == "objects":
			var copies: TreeItem
			for child in g.get_children():
				if child.has_meta("copy"):
					var label := _label(child)
					var id := String(child.get_meta("prop_id"))
					if filter != "" and not label.to_lower().contains(filter) and not id.to_lower().contains(filter):
						continue
					if copies == null:
						copies = content.create_item(gi)
						copies.set_text(0, "Placed Copies")
						copies.set_icon(0, FOLDER_ICON)
						copies.set_selectable(0, false)
						copies.set_selectable(1, false)
					_check_item(content.create_item(copies), label, child, OBJECT_ICON)
		for child in g.get_children():
			var node := child as Node3D
			if node.has_meta("copy"):
				continue
			var children := node.get_children().filter(func(c: Node) -> bool: return c is Node3D and not c.has_meta("copy"))
			var label := _label(node)
			var moved_only := _moved_only != null and _moved_only.button_pressed
			var gid := String(node.get_meta("prop_id", ""))
			if group == "objects" and moved_only and not editor.group_touched(gid):
				continue
			if group == "rooms" and moved_only and not editor.group_touched(String(node.get_meta("prop_id", "-"))):
				continue
			if group == "markers" and moved_only and not node.find_children("*", "Node3D", true, false).any(func(c: Node) -> bool: return c.has_meta("marker") and ((c.get_meta("marker") as Dictionary).get("yours", false))):
				continue
			if group == "rooms":
				# a room's parts sit under its pivot ("Pivot R3"), one pivot each
				var pivot := node.get_node_or_null("Pivot " + String(node.get_meta("prop_id", "-")))
				children = pivot.get_children().filter(func(c: Node) -> bool: return c is Node3D) if pivot else []
			if group in ["objects", "markers", "rooms"] and not children.is_empty():
				var oi := content.create_item(gi)
				# the count says what it counts: "(1)" would read like a copy's number
				var noun: String = {"rooms": "part", "markers": "marker"}.get(group, "item")
				_check_item(oi, "%s  · %d %s%s" % [label, children.size(), noun, "" if children.size() == 1 else "s"], node, ROOM_ICON if group == "rooms" else OBJECT_ICON)
				var any := filter == "" or label.to_lower().contains(filter)
				for c in children:
					var cl := _label(c)
					if filter != "" and not cl.to_lower().contains(filter) and not label.to_lower().contains(filter):
						continue
					var cid := String(c.get_meta("prop_id", ""))
					if moved_only and not editor.is_moved(cid) \
							and not (c.has_meta("marker") and (c.get_meta("marker") as Dictionary).get("yours", false)):
						continue
					any = true
					_check_item(content.create_item(oi), cl, c, OBJECT_ICON)
				oi.collapsed = filter == "" and not moved_only
				if not any:
					oi.free()
			else:
				if filter != "" and not label.to_lower().contains(filter):
					continue
				_check_item(content.create_item(gi), label, node, ROOM_ICON)
	_fill_collision(root, filter)
	_filling = false
	_mark_tree()
	var m: Node3D = editor.marker if editor else null
	if m != null and is_instance_valid(m) and (m.has_meta("shape") or m.has_meta("piece")):   # the picked shape or piece keeps its row
		var it := _row_of(m)
		if it:
			var pa := it.get_parent()
			while pa:
				pa.collapsed = false
				pa = pa.get_parent()
			_solid_row_busy = true
			_tree_pick(it)
			_solid_row_busy = false
	if editor and editor.selected != "":
		_tree_follow.call_deferred(editor.selected)   # a list made again picks the selection again


## While View > Collision is on: a Collision group with the shapes you added and the game's loose pieces, each picked,
## moved and removed from its row.
func _fill_collision(root: TreeItem, filter: String) -> void:
	if not _show["collision"]:
		return
	var moved_only := _moved_only != null and _moved_only.button_pressed
	var groups := [[_group_node("collisionshapes"), "Added Shapes", "The collision boxes, cylinders, ramps, panels and openings you added (Collision menu)"],
		[_group_node("collisionpieces"), "Loose Pieces", "The game's collision that lies on no prop or room part: invisible walls, blockers, steps. Move, turn or remove them"]]
	var ci: TreeItem = null
	for g: Array in groups:
		var gn: Node3D = g[0]
		if gn == null:
			continue
		var kids := gn.get_children().filter(func(c: Node) -> bool:
			return c is Node3D and (filter == "" or _label(c).to_lower().contains(filter)) \
				and (not moved_only or c.has_meta("shape") or _piece_changed(_piece_of(c))))
		if kids.is_empty():
			continue
		if ci == null:
			ci = content.create_item(root)
			ci.set_text(0, "Collision")
			ci.set_icon(0, FOLDER_ICON)
			ci.set_tooltip_text(0, "What the player walks on and bumps into (View > Collision): the shapes you added and the game's loose pieces")
		var gi := content.create_item(ci)
		_check_item(gi, "%s  · %d" % [g[1], kids.size()], gn, FOLDER_ICON)
		gi.set_tooltip_text(0, g[2])
		for c: Node3D in kids:
			var it := content.create_item(gi)
			_check_item(it, _label(c), c, OBJECT_ICON)
			if c.has_meta("piece") and _piece_of(c).get("removed", false):
				it.set_editable(1, false)   # taken out: Bring Back in the Inspector shows it again
		gi.collapsed = filter == "" and not moved_only and kids.size() > 40


## Moved props and script markers in amber, copies in green, removed things in red, with what changed in the tooltip.
func _mark_tree() -> void:
	if editor == null:
		return
	var it := content.get_root()
	while it:
		var node = it.get_metadata(0)
		if node is Node3D and (node as Node3D).has_meta("prop_id"):
			var id := String(node.get_meta("prop_id"))
			var moved := editor.is_moved(id) or (not id.contains(".") and editor.group_touched(id))
			var state := "new" if PropEditor.is_copy(id) else "removed" if editor.is_removed(id) else "changed" if moved else ""
			Global.mark_state(it, state)
			if state == "new" and it.get_text(0) != _label(node):
				it.set_text(0, _label(node))   # renamed
			var tip := "Double-click to frame it. Click it in the view to move it"
			if state == "removed":
				tip = "Removed from the level (Bring Back in the Inspector or the Props menu)\n" + tip
			elif state == "new":
				tip = "A copy you added (rename it in the Inspector)\n" + tip
				var placeholder: MeshInstance3D = node.get_meta("preview_placeholder")
				if placeholder.visible:
					tip = "Preview geometry is unavailable. Move the blue placement box to edit the copy.\n" + tip
			if editor.is_moved(id) and state != "removed":
				var m := editor.move_of(id)
				tip = "Moved %.2f, %.2f, %.2f m, turned %d°, tilted %d°, rolled %d°, scale %.2f\n" % [m[0], m[1], m[2], int(m[3]), int(m[5]), int(m[6]), m[4]] + tip
			it.set_tooltip_text(0, tip)
		elif node is Node3D and is_instance_valid(node) and (node as Node3D).has_meta("piece"):
			var pc := _piece_of(node)
			var st := "" if pc.is_empty() else "removed" if pc["removed"] else "changed" if _piece_changed(pc) else ""
			Global.mark_state(it, st)
			it.set_tooltip_text(0, {"removed": "Taken out of the level's collision (Bring Back in the Inspector)", "changed": "Moved from where the game has it (Put Back in the Inspector)"}.get(st, "The game's own collision, on nothing the level draws") + "\nDouble-click to frame it. Click it to move it")
		elif node is Node3D and is_instance_valid(node) and (node as Node3D).has_meta("shape"):
			Global.mark_state(it, "new")
			it.set_tooltip_text(0, "A collision shape you added\nDouble-click to frame it. Click it to move it")
		elif node is Node3D and (node as Node3D).has_meta("marker"):
			var p: Dictionary = node.get_meta("marker")
			Global.mark_state(it, "changed" if p.has("orig") else "new" if p.get("yours", false) else "")
			if p.has("orig"):
				it.set_tooltip_text(0, "Moved from where the game's script has it (Put Back in the Inspector)")
		it = it.get_next_in_tree()
	if map:
		map.queue_redraw()


## Room names come as NDLRM_HOUSE_MORGUE_01: drop the prefix the game gives every room.
func _label(node: Node) -> String:
	if node.has_meta("label"):
		return String(node.get_meta("label"))
	if node.has_meta("copy") and editor:
		return editor.label(String(node.get_meta("prop_id")))
	var n := String(node.name)
	# props and items: the game's name when it has one (dcotemod level names)
	if n.begins_with("Item "):
		return editor.label(n.substr(5).replace("-", ".")) if editor else n.replace("-", ".")
	if n.begins_with("Object "):
		return editor.label(n.substr(7)) if editor and n.substr(7).is_valid_int() else n
	for prefix in ["NDLRM_", "NDLRM"]:
		if n.begins_with(prefix):
			n = n.substr(prefix.length())
	return n.replace("_", " ").strip_edges()


func _check_item(item: TreeItem, text: String, node: Node3D, icon: Texture2D) -> void:
	item.set_cell_mode(1, TreeItem.CELL_MODE_CHECK)
	item.set_editable(1, true)
	item.set_selectable(1, false)
	item.set_checked(1, node.visible)
	item.set_tooltip_text(1, "Show or hide it in the view")
	item.set_text(0, text)
	item.set_icon(0, icon)
	item.set_metadata(0, node)
	item.set_tooltip_text(0, "Double-click to frame it")


func _on_item_edited() -> void:
	if _filling:
		return
	var item := content.get_edited()
	var node: Node3D = item.get_metadata(0)
	if node and content.get_edited_column() == 1:
		node.visible = item.is_checked(1)


func _on_item_activated() -> void:
	frame_selected()


## Picks one row of the list, as a click without Ctrl or Shift does.
func _tree_pick(it: TreeItem) -> void:
	content.deselect_all()
	it.select(0)
	# a row picked from code does not always send multi_selected (SELECT_MULTI): show it in the Inspector here,
	# or a marker picked again in the view after a prop left the Inspector on the level
	if not _filling:
		_on_item_selected()


## The rows picked in the list: several props are selected together (they move as one), else as one row.
func _on_item_selected() -> void:
	_tree_sync_queued = false
	var ids := []
	var it := content.get_next_selected(null)
	while it:
		var n = it.get_metadata(0)
		if n is Node3D and (n as Node3D).has_meta("prop_id") and not ids.has(String(n.get_meta("prop_id"))):
			ids.append(String(n.get_meta("prop_id")))
		it = content.get_next_selected(it)
	if ids.size() > 1:
		var focus := _selected_node()
		if focus and focus.has_meta("prop_id"):   # the row clicked last gets the handles
			ids.erase(String(focus.get_meta("prop_id")))
			ids.append(String(focus.get_meta("prop_id")))
		editor.select_many(ids)
		overlay.text = "%d selected" % ids.size()
		return
	var node := _selected_node()
	if node == null or not content.get_selected() or not content.get_selected().is_selected(0):
		node = null
		it = content.get_next_selected(null)
		if it:
			node = it.get_metadata(0)
	if node == null:
		return
	if is_instance_valid(node) and (node.has_meta("shape") or node.has_meta("piece")):
		if not _filling and not _solid_row_busy and editor:
			_select_solid(node)
		overlay.text = _label(node)
		return
	if not _filling and editor:
		editor.select(String(node.get_meta("prop_id", "")) if node.has_meta("prop_id") else "")
	if node.has_meta("marker"):
		if not _filling and editor:
			editor.select_marker(node)
		_inspect_marker(node)
	if isolate_button.button_pressed:
		_isolate(node)
	var box := _bounds(node)
	overlay.text = "%s\nSize %.1f x %.1f x %.1f m" % [_label(node), box.size.x, box.size.y, box.size.z]


func _selected_node() -> Node3D:
	var item := content.get_selected()
	return item.get_metadata(0) if item else null


func _select_by_name(text: String) -> void:
	var item := content.get_root()
	while item:
		if item.get_text(0).to_lower().contains(text.to_lower()) and item.get_metadata(0) != null and item.get_parent() != content.get_root():
			_tree_pick(item)
			content.scroll_to_item(item)
			frame_selected()
			return
		item = item.get_next_in_tree()


func frame_selected() -> void:
	if editor and not editor.also.is_empty():
		var box := AABB()
		var first := true
		for sid: String in editor.selection():
			var b := _bounds(editor.pivots[sid])
			box = b if first else box.merge(b)
			first = false
		camera.frame(box)
		return
	var node: Node3D = editor.pivots.get(editor.selected) if editor and editor.selected != "" else _selected_node()
	if node == null and _scene:
		node = _scene
	if node:
		var box := _bounds(node)
		camera.frame(box.grow(2.0) if box.size.length() < 3.0 else box)   # a marker or a small item: some room around it


func _bounds(node: Node3D) -> AABB:
	if node.has_meta("box") and not node.is_visible_in_tree():   # a loose piece taken out: where the game has it
		return node.get_meta("box")
	var box := AABB()
	var first := true
	for m in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and (m as MeshInstance3D).is_visible_in_tree():
			var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box


# ---- isolate ----------------------------------------------------------------------------------------

func _on_isolate_toggled(on: bool) -> void:
	if on:
		var node := _selected_node()
		if node == null:
			isolate_button.set_pressed_no_signal(false)
			status_label.text = "Select a room or object in the list to isolate it."
			return
		_isolate(node)
		camera.frame(_bounds(node))
	else:
		_isolated = null
		for m in _scene.find_children("*", "MeshInstance3D", true, false):
			(m as Node3D).set_meta("isolated_hidden", false)
			(m as GeometryInstance3D).visible = true
		_fill_tree()
		_apply_view()


func _isolate(node: Node3D) -> void:
	_isolated = node
	for m in _scene.find_children("*", "MeshInstance3D", true, false):
		var inside := m == node or node.is_ancestor_of(m)
		(m as Node3D).visible = inside
	# Reapply preview visibility for the copies inside the isolated subtree.
	var objects := _group_node("objects")
	if objects:
		for copy: Node3D in objects.get_children():
			if copy.has_meta("copy") and (copy == node or node.is_ancestor_of(copy)):
				editor._update_copy_preview(copy)
	var n: Node = node
	while n and n != _scene:
		(n as Node3D).visible = true
		n = n.get_parent()


# ---- export -----------------------------------------------------------------------------------------

func _on_export_pressed() -> void:
	export_dialog.current_file = level + ".glb"
	export_dialog.popup_centered_ratio(0.6)


func _on_export_file(path: String) -> void:
	var src := _cache_path(level)
	var err := DirAccess.copy_absolute(src, path)
	if err == OK:
		Global.log_message("Exported %s to %s. It contains the game's geometry and textures: keep it on your own PC." % [level, path])
		status_label.text = "Exported to " + path
	else:
		Global.log_error("Could not write %s (error %d)." % [path, err])


# ---- input ------------------------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_visible_in_tree() or _scene == null or not key or not key.pressed or key.echo:
		return
	if key.keycode != KEY_M or key.get_modifiers_mask() != 0:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	_on_map_menu(0)
	get_viewport().set_input_as_handled()


func _on_viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		viewport_container.grab_focus()
	if _measuring and _measure_input(event):
		viewport_container.accept_event()
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and editor.handle_input(event):
		viewport_container.accept_event()
		return
	if camera.handle_input(event):
		if _normal_button and _normal_button.visible != camera.is_orthographic():   # orbiting left an axis view
			_update_normal_button()
		viewport_container.accept_event()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_F:
		frame_selected()
		viewport_container.accept_event()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := event as InputEventKey
		# the number pad, as in Godot: 5 perspective or orthographic, 7 top, 1 front, 3 side (Ctrl: the other side)
		var axis := {KEY_KP_7: ["top", "bottom"], KEY_KP_1: ["front", "back"], KEY_KP_3: ["right", "left"]}
		if k.keycode == KEY_KP_5 or axis.has(k.keycode):
			if k.keycode == KEY_KP_5:
				camera.use_orthographic(not camera.is_orthographic())
			else:
				camera.view_axis(axis[k.keycode][1 if k.ctrl_pressed else 0])
			_sync_view_menu()
			_update_overlay()
			viewport_container.accept_event()
			return
		if k.keycode >= KEY_1 and k.keycode <= KEY_9 and not k.alt_pressed and not k.shift_pressed:
			if k.ctrl_pressed:
				bookmark_view(k.keycode - KEY_0)
			else:
				go_to_bookmark(k.keycode - KEY_0)
			viewport_container.accept_event()


# ---- View > Measure ------------------------------------------------------------------------------

## Turns measuring on or off: while on, a left click in the view puts an end of the ruler on the level.
func set_measuring(on: bool) -> void:
	if on and _scene == null:
		return
	_measuring = on
	if on and _ruler == null:
		_ruler = Ruler.new()
		world_root.add_child(_ruler)
	if _ruler:
		_ruler.visible = on
		if not on:
			_ruler.clear()
	overlay.visible = on or ViewControls.shown()   # the ruler's words show even with the help hidden
	_sync_view_menu()
	_update_overlay()


## A click or key while measuring: true when it was the ruler's.
func _measure_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key and key.pressed and key.keycode == KEY_ESCAPE:
		set_measuring(false)
		return true
	var mb := event as InputEventMouseButton
	if _scene == null or mb == null or mb.button_index != MOUSE_BUTTON_LEFT or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return false
	if not mb.pressed:
		return true   # the release of a click the ruler took
	var from := camera.project_ray_origin(mb.position)
	var dir := camera.project_ray_normal(mb.position)
	var t := _ray_level(from, dir)
	if t >= 20000.0:
		overlay.text = "Measure: nothing of the level under the mouse there. Click on a floor, wall or object."
		return true
	_ruler.pick(from + dir * t)
	if _ruler.points.size() == 2:
		Global.log_message("Measured in %s: %s" % [level, _ruler.text()])
	_update_overlay()
	return true


# ---- camera bookmarks -------------------------------------------------------------------------------

func _bookmark(n: int) -> Variant:
	return Global.get_kept("bookmarks", "%s/%d" % [level.to_upper(), n], null) if level != "" else null


## Keeps where the camera is as bookmark n (1 to 9) of this level.
func bookmark_view(n: int) -> void:
	if _scene == null:
		return
	Global.set_kept("bookmarks", "%s/%d" % [level.to_upper(), n], camera.view_state())
	Global.log_message("Bookmark %d kept for %s: press %d in the view to come back here." % [n, level, n])


## Moves the camera to bookmark n of this level, if there is one.
func go_to_bookmark(n: int) -> void:
	var st = _bookmark(n)
	if st is Array and (st as Array).size() >= 7:
		camera.set_view_state(st)
		_update_overlay()
	elif _scene != null:
		Global.log_message("No bookmark %d in %s yet: Ctrl+%d keeps the view as one." % [n, level, n])


func _sync_map_menu() -> void:
	_map_menu.clear()
	_map_menu.add_check_item("Show Map", 0)
	_map_menu.set_item_checked(0, _map_button != null and _map_button.button_pressed)
	_map_menu.add_separator("Corner")
	for c in 4:
		_map_menu.add_radio_check_item("%s  %s" % [LevelMap.ARROWS[c], LevelMap.CORNERS[c]], 10 + c)
		_map_menu.set_item_checked(_map_menu.get_item_index(10 + c), c == _map_corner())
	_map_menu.add_separator("Size (or drag the map's inner corner)")
	for i in MAP_SIZES.size():
		_map_menu.add_radio_check_item("%s  (%d%% of the view)" % [MAP_SIZES[i][1], MAP_SIZES[i][0]], 20 + i)
		_map_menu.set_item_checked(_map_menu.get_item_index(20 + i), i == _map_size_index())


func _on_map_menu(id: int) -> void:
	if id == 0:
		_map_button.button_pressed = not _map_button.button_pressed
	elif id >= 10 and id < 14:
		Global.set_setting("levels_map_corner", str(id - 10))
	elif id >= 20 and id < 20 + MAP_SIZES.size():
		Global.set_setting("levels_map_height", "0")
		Global.set_setting("levels_map_size", str(MAP_SIZES[id - 20][0]))


func _sync_bookmarks_menu() -> void:
	_bookmarks_menu.clear()
	var any := false
	for n in range(1, 10):
		if _bookmark(n) != null:
			any = true
			_bookmarks_menu.add_item("Go to Bookmark %d  (%d)" % [n, n], n)
	if not any:
		_bookmarks_menu.add_item("No bookmarks yet", 0)
		_bookmarks_menu.set_item_disabled(0, true)
	_bookmarks_menu.add_separator()
	var free := 0
	for n in range(1, 10):
		if _bookmark(n) == null:
			free = n
			break
	_bookmarks_menu.add_item("Keep This View as a Bookmark  (Ctrl+1..9)", 100)
	_bookmarks_menu.set_item_disabled(_bookmarks_menu.get_item_index(100), free == 0 or _scene == null)
	_bookmarks_menu.set_item_metadata(_bookmarks_menu.get_item_index(100), free)
	if any:
		_bookmarks_menu.add_item("Forget All Bookmarks of This Level", 101)


func _on_bookmarks_menu(id: int) -> void:
	if id >= 1 and id <= 9:
		go_to_bookmark(id)
	elif id == 100:
		bookmark_view(int(_bookmarks_menu.get_item_metadata(_bookmarks_menu.get_item_index(100))))
	elif id == 101:
		for n in range(1, 10):
			if _bookmark(n) != null:
				Global.config.erase_section_key("bookmarks", "%s/%d" % [level.to_upper(), n])
		Global.config.save(Global.SETTINGS_PATH)


func _update_overlay() -> void:
	if _scene == null:
		overlay.text = "Pick a level on the left.\nThe first time, it is converted from the game's files (a few seconds)."
		return
	if _measuring:
		overlay.text = _ruler.text()
		if ViewControls.shown():
			overlay.text += "\nRight mouse: look, W A S D Q E: fly (Shift faster), wheel: speed %.1f m/s" % camera.fly_speed
		return
	if not ViewControls.shown():
		overlay.text = ""
		return
	overlay.text = "Right mouse: look, W A S D Q E: fly (Shift faster), wheel: speed %.1f m/s\nMiddle mouse: orbit, Shift + middle: pan, wheel: zoom, F: frame selection, Ctrl+1..9 / 1..9: bookmark / go back\n%s" % [camera.fly_speed,
		"Left click: see what something is." if Global.explore else "Left click: pick a prop. Q W E R: select, move, turn, scale. Ctrl+Z: undo"]


func _exit_tree() -> void:
	if _load_thread and _load_thread.is_started():
		_load_thread.wait_to_finish()


# ---- Props > Check for Problems ------------------------------------------------------------------

var _problems_dialog: AcceptDialog
var _problems_list: ItemList
var _problems_why: Label
var _problems_fix: Button
var _problems: Array = []


## What in this level is likely to break it, from LevelProblems and the level drawn. Each row says what to do.
func find_problems() -> Array:
	if _scene == null or not Global.has_project:
		return []
	var work := Global.work_dir()
	var groups := LevelMade.groups(work, level)
	var r := []
	for g: Dictionary in groups:
		var s: Dictionary = g["settings"]
		if String(s.get("kind", "")) != "spawn" or String(s.get("clone", "")) == "1" or g["at"] == null:
			continue
		# from a little above the point, so a point just under the floor still finds it
		var from := PropEditor.to_godot((g["at"] as Vector3) / 100.0) + Vector3.UP * 0.3
		var d := _ray_level(from, Vector3.DOWN)
		r.append_array(LevelProblems.air(g, INF if d > 30.0 else maxf(d - 0.3, 0.0) * 100.0))
	r.append_array(LevelProblems.added(groups))
	r.append_array(LevelProblems.stale(work, level, groups))
	r.append_array(LevelProblems.missing_scripts(work, LevelProblems.level_texts(work, level)))
	var se := get_tree().get_first_node_in_group("script_editor")
	var names := _script_names(_removed_now().keys())
	r.append_array(LevelProblems.removed(work, level, names, Callable(se, "open_text") if se else Callable()))
	for n: Node3D in moved_markers():
		var p: Dictionary = n.get_meta("marker")
		var src: Array = (p.get("sources", []) as Array)
		r.append_array(LevelProblems.moved(marker_label(p), String(p.get("kind", "")), p["pos"], p["orig"],
			String(src[0][0]) if not src.is_empty() else "", int(src[0][1]) if not src.is_empty() else 0))
	return r


## Props > Check for Problems: the list, each row selecting the marker or opening the script line.
func check_problems() -> void:
	if _scene == null:
		Global.log_message("Open a level first.")
		return
	if not Global.has_project:
		Global.log_message("Check for Problems looks at a project's scripts: open a project first.")
		return
	_problems = find_problems()
	if Global.cmd_arg("problems-test") != "":
		print("PROBLEMS ", JSON.stringify(_problems.map(func(p: Dictionary) -> String: return p["text"])))
		return
	if _problems_dialog == null:
		_problems_dialog = AcceptDialog.new()
		_problems_dialog.title = "Check for Problems"
		_problems_dialog.min_size = Vector2i(int(720 * Global.ui_scale()), int(420 * Global.ui_scale()))
		_problems_dialog.ok_button_text = "Close"
		var box := VBoxContainer.new()
		_problems_list = ItemList.new()
		_problems_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_problems_list.item_selected.connect(func(i: int) -> void:
			_problems_why.text = String(_problems[i]["why"])
			_problems_fix.disabled = not _problems[i].has("fix"))
		_problems_list.item_activated.connect(_go_to_problem)
		box.add_child(_problems_list)
		_problems_why = Label.new()
		_problems_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_problems_why.custom_minimum_size.y = 48 * Global.ui_scale()
		box.add_child(_problems_why)
		_problems_dialog.add_child(box)
		_problems_dialog.add_button("Go to It", false, "go")
		_problems_fix = _problems_dialog.add_button("Write Again", false, "fix")
		_problems_fix.tooltip_text = "For a thing added by an older Studio: write its scripts as this version does, with the same settings and place"
		_problems_dialog.add_button("Check Again", false, "again")
		_problems_dialog.custom_action.connect(func(action: StringName) -> void:
			if action == &"go" and not _problems_list.get_selected_items().is_empty():
				_go_to_problem(_problems_list.get_selected_items()[0])
			elif action == &"fix" and not _problems_list.get_selected_items().is_empty():
				_fix_problem(_problems_list.get_selected_items()[0])
			elif action == &"again":
				_problems = find_problems()
				_fill_problems())
		add_child(_problems_dialog)
	_fill_problems()
	_problems_dialog.popup_centered()


func _fill_problems() -> void:
	_problems_list.clear()
	_problems_fix.disabled = true
	for p: Dictionary in _problems:
		_problems_list.add_item(String(p["text"]))
	if _problems.is_empty():
		_problems_why.text = "No problems found in %s." % level
	else:
		_problems_why.text = "%d possible problem(s) in %s. Pick one to see what to do; double-click or Go to It to see it." % [_problems.size(), level]
	Global.log_message("Check for Problems in %s: %s." % [level, "none found" if _problems.is_empty() else "%d found" % _problems.size()])


## Write Again on a row of Check for Problems: a thing added by an older Studio, written as this version does.
func _fix_problem(i: int) -> void:
	if i < 0 or i >= _problems.size() or not _problems[i].has("fix") or Global.is_busy() or Workflow.game_running:
		return
	var work := Global.work_dir()
	for g: Dictionary in LevelMade.groups(work, level):
		if String(g["main"]) == String(_problems[i]["main"]):
			var errors := LevelMade.change(work, level, g, (g["settings"] as Dictionary).duplicate(true))
			if not errors.is_empty():
				Global.log_error("Writing it again: " + "; ".join(errors))
			else:
				Global.log_message("Wrote %s again as this version of the Studio does. Build to try it in the game." % g["what"], Global.LogKind.SCRIPT)
			_refresh_added([])
			break
	_problems = find_problems()
	_fill_problems()


## Selects the marker of a thing made with Add, or opens the script at the line.
func _go_to_problem(i: int) -> void:
	if i < 0 or i >= _problems.size():
		return
	var p: Dictionary = _problems[i]
	if p.has("orig"):   # a moved script point: its marker
		for n: Node3D in moved_markers():
			if ((n.get_meta("marker") as Dictionary)["orig"] as Vector3).distance_to(p["orig"]) < 0.5:
				_problems_dialog.hide()
				_select_marker_node(n)
				frame_selected()
				return
	var main := String(p["main"])
	if main != "" and markers_node():
		for n in markers_node().find_children("*", "Node3D", true, false):
			if n.has_meta("marker") and String(added_of(n as Node3D).get("main", "")) == main:
				_problems_dialog.hide()
				_select_marker_node(n as Node3D)
				frame_selected()
				return
	if String(p["rel"]) != "":
		_problems_dialog.hide()
		Global.open_script(String(p["rel"]), int(p["line"]))


# ---- scripts that name a removed object ---------------------------------------------------------

func _removed_now() -> Dictionary:
	var r := {}
	for id: String in editor.level_moves():
		if not PropEditor.is_copy(id) and editor.is_removed(id):
			r[id] = true
	return r


## The game's names of things (with _), for the scripts.
func _script_names(ids: Array) -> PackedStringArray:
	var r := PackedStringArray()
	for id: String in ids:
		for n: Array in editor.names.get(PropEditor.copy_of(id), []):
			var name := String(n[1]).strip_edges()
			if name != "" and not r.has(name):
				r.append(name)
	return r


## After a removal or a bring-back (any way: the button, Delete, undo, Put Back): asks about the script lines that
## name what was removed, and turns back on the lines turned off for what came back.
func _check_removed_scripts() -> void:
	if level == "" or not Global.has_project:
		return
	var now := _removed_now()
	if _removed_level != level:
		_removed_seen = now
		_removed_level = level
		return
	var gone := []
	var back := []
	for id: String in now:
		if not _removed_seen.has(id):
			gone.append(id)
	for id: String in _removed_seen:
		if not now.has(id):
			back.append(id)
	_removed_seen = now
	var se := get_tree().get_first_node_in_group("script_editor")
	var text_of := Callable(se, "open_text") if se else Callable()
	if not back.is_empty():
		var names := _script_names(back)
		# still removed under another id with the same name: leave its lines off
		for id: String in now:
			for n in _script_names([id]):
				if names.has(n):
					names.remove_at(names.find(n))
		var on := ScriptRefs.find_turned_off(Global.work_dir(), level, names, text_of)
		var errors := []
		for h: Dictionary in on:
			var e := _replace_line(se, h["rel"], h["line"], h["text"], ScriptRefs.turned_on(h["text"], h["name"]))
			if e != "":
				errors.append(e)
		if not on.is_empty():
			Global.log_message("Turned %d script line(s) back on for %s, brought back." % [on.size() - errors.size(), ", ".join(names)], Global.LogKind.SCRIPT)
			Global.refresh_script_status()
		if not errors.is_empty():
			Global.log_error("Turning script lines back on: " + "; ".join(errors))
	if not gone.is_empty() and Global.get_setting("removed_script_check", "true") != "false":
		var names := _script_names(gone)
		var refs := ScriptRefs.find(Global.work_dir(), level, names, text_of)
		if not refs.is_empty():
			_ask_about_refs(names, refs)


func _replace_line(se: Node, rel: String, line: int, old: String, new: String) -> String:
	return se.replace_line(rel, line, old, new) if se else ScriptRefs.replace_line_in_file(Global.work_dir().path_join(rel), line, old, new)


func _ask_about_refs(names: PackedStringArray, refs: Array) -> void:
	var can := refs.filter(func(h: Dictionary) -> bool: return h["kind"] != ScriptRefs.CHECK)
	var look := refs.filter(func(h: Dictionary) -> bool: return h["kind"] != ScriptRefs.ACT)
	var t := "%d line(s) in %s's scripts name %s:\n\n" % [refs.size(), level, ", ".join(names)]
	var shown := 0
	for h: Dictionary in refs:
		if shown == 14:
			t += "  ... and %d more\n" % (refs.size() - shown)
			break
		var tag: String = {ScriptRefs.ACT: "acts on it", ScriptRefs.SET: "sets %s from it" % h.get("var", ""), ScriptRefs.CHECK: "tests it, or does more: look"}[h["kind"]]
		t += "  %s:%d  %s   (%s)\n" % [String(h["rel"]).get_file(), h["line"], String(h["text"]).strip_edges().left(70), tag]
		shown += 1
	t += "\nThe game still has it (shrunk to nothing), so these calls do no harm by themselves. What matters is what the script waits for: a door to open, an item to pick up."
	if not can.is_empty():
		t += " Turning lines off comments them out with a mark, and bringing it back turns them on again."
	if not look.is_empty():
		t += " Lines that test it or set a variable need a look: Show in Scripts finds them."
	_refs_pending = can
	_refs_names = names
	if Global.cmd_arg("refs-test") != "":
		print("REFS ", JSON.stringify(refs.map(func(h: Dictionary) -> Array: return [String(h["rel"]).get_file(), h["line"], h["kind"]])))
		_turn_off_refs()
		return
	if _refs_dialog == null:
		_refs_dialog = ConfirmationDialog.new()
		_refs_dialog.title = "Scripts That Name It"
		_refs_dialog.min_size = Vector2i(int(640 * Global.ui_scale()), 0)
		_refs_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_refs_dialog.add_button("Show in Scripts", false, "show")
		_refs_dialog.confirmed.connect(_turn_off_refs)
		_refs_dialog.custom_action.connect(func(action: StringName) -> void:
			if action == &"show":
				_refs_dialog.hide()
				Global.main_screen_requested.emit("Scripts")
				get_tree().call_group("script_editor", "find_in_files", "\"%s\"" % _refs_names[0]))
		add_child(_refs_dialog)
	_refs_dialog.dialog_text = t
	_refs_dialog.ok_button_text = "Turn Off %d Line(s)" % can.size() if not can.is_empty() else "OK"
	_refs_dialog.cancel_button_text = "Leave Them" if not can.is_empty() else "Close"
	_refs_dialog.get_cancel_button().visible = not can.is_empty()
	_refs_dialog.popup_centered()


func _turn_off_refs() -> void:
	var se := get_tree().get_first_node_in_group("script_editor")
	var errors := []
	var done := 0
	# from the bottom up, so line numbers stay right
	var hits := _refs_pending.duplicate()
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["line"] > b["line"])
	var sets := []
	for h: Dictionary in hits:
		var e := _replace_line(se, h["rel"], h["line"], h["text"], ScriptRefs.turned_off(h["text"], h["name"]))
		if e != "":
			errors.append(e)
		else:
			done += 1
			if h["kind"] == ScriptRefs.SET:
				sets.append("%s (%s:%d)" % [h.get("var", ""), String(h["rel"]).get_file(), h["line"]])
	_refs_pending = []
	if Global.cmd_arg("refs-test") != "":
		print("REFS TURNED OFF ", done, " ", errors)
	if done > 0:
		Global.log_message("Turned off %d script line(s) naming %s. Bringing it back turns them on again." % [done, ", ".join(_refs_names)], Global.LogKind.SCRIPT)
		Global.refresh_script_status()
	if not sets.is_empty():
		Global.log_message("Check where these are used, now that nothing sets them: " + ", ".join(sets), Global.LogKind.SCRIPT)
	if not errors.is_empty():
		Global.log_error("Turning script lines off: " + "; ".join(errors))


func _refs_test() -> void:
	var id := editor.selected
	var names := _script_names([id])
	if editor.is_removed(id):   # left removed by an earlier run
		editor.remove_selection(false)
		await get_tree().process_frame
	editor.remove_selection(true)
	await get_tree().process_frame
	print("REFS OFF ", ScriptRefs.find_turned_off(Global.work_dir(), level, names).size(), " ", names)
	if Global.cmd_arg("refs-test") == "undo":
		editor.undo()
		await get_tree().process_frame
		print("REFS STILL OFF AFTER UNDO ", ScriptRefs.find_turned_off(Global.work_dir(), level, names).size())
