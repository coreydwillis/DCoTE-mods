## Moving, turning and scaling the props of the level open in the Levels viewer, with handles like the Godot
## editor's. dcotemod model places lists each prop (a group, often a whole floor's furniture) and the single items in
## it, with the meshes each item draws; here every group and item gets a pivot node at its middle, and its meshes go
## under it, so a move is just the pivot's transform. Each change is saved at once with dcotemod model move --set,
## which writes the moved copy of the level into the game's mods folder (the game's own files are not changed).
## An item that draws several separate things with one mesh (the light pools of a car's lamps) is split again into
## pieces, 4.62/0, 4.62/1, with a pivot each under the item's (dcotemod model places --pieces; "Piece 4.62/1" nodes
## in the level file). Rooms are split the same way: dcotemod model places --rooms lists each room (R3) and its parts
## (R3.12, a connected piece of the scenery such as a road barrier or a rock), and the level file has a node per part
## ("Part R3.12", which Godot names Part R3_12).
## Moves are in the game's units: metres along its X, Y and Z (Z up), degrees about the vertical (turn), a scale,
## and degrees about the game's X (tilt) and Y (roll), and 1 when it is removed from the level:
## [x, y, z, turn, scale, tilt, roll, removed].
extends Node

signal selection_changed(id: String)
signal moves_changed
signal moves_written   ## the moves are in the level's copy (after the last "model move" run in a row)
signal built

const Gizmo := preload("res://src/UI/MainScreens/LevelViewer/Gizmo.gd")
const TextureInfo := preload("res://src/Classes/TextureInfo.gd")
const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const NO_MOVE := [0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0]
# snap steps: Editor Settings > Levels
static func _snap_move() -> float: return maxf(Global.get_number("snap_move", 0.1), 0.001)
static func _snap_turn() -> float: return maxf(Global.get_number("snap_turn", 15.0), 0.1)
static func _snap_scale() -> float: return maxf(Global.get_number("snap_scale", 0.1), 0.001)

var viewer: Node             # the Levels viewer
var camera: Camera3D
var level := ""
var props: Array = []        # {id, group, is_group, mid (game metres), size, shapes, meshes}
var groups := {}             # group id -> its item count
var moves := {}              # level -> {id: [x, y, z, turn, scale]}
var pivots := {}             # id -> Node3D
var base := {}               # id -> its pivot's Transform3D before any move
var selected := ""
var also: Array = []         # the other selected props (Shift or Ctrl click): they move with the selected one
var snap := false
var view_only := false        # Explore mode: click to pick and look; nothing moves
var gizmo: Node3D
var marker_pick := Callable()   # (at: Vector2) -> bool: a click on a script marker, which the viewer handles
var marker: Node3D = null       # the script marker being moved, instead of a prop (select_marker)
var marker_moved := Callable()  # (node, from, to: Vector3 in the view) -> void: writes the point into the scripts
var marker_shaped := Callable() # (node) -> void: a collision shape was turned or resized with the handles

var _queue := []
var _undo := []              # [id, the move before]
var _redo := []
var _drag := {}
var _press_at := Vector2.ZERO
var _pressed := false
var _box: Panel = null        # the box dragged with the select tool (Q) to pick many things at once
var _faces := {}             # Mesh -> PackedVector3Array, for picking
var _rx_object := RegEx.create_from_string("^Object (\\d+)$")
var _rx_mesh := RegEx.create_from_string("^Object \\d+ mesh (\\d+)")
var _rx_part := RegEx.create_from_string("^Part (R\\d+)[._](\\d+)$")
var _rx_piece := RegEx.create_from_string("^Piece (\\d+)[._](\\d+)[/_](\\d+)$")
var pieced := {}             # item id (4.62) -> true when it is split into pieces (4.62/0, 4.62/1, ...)
var room_names := {}         # room id (R3) -> the room's name
var names := {}              # prop or item id -> [[KIND, NAME], ...], the game's own names (dcotemod level names)

## What the game's kinds of dynamic object are (the DOBS chunk), for the Inspector.
const KINDS := {
	"DOOR": ["Door", "A door the player can open (scripts lock, unlock and open it by this name)"],
	"FAKEDOOR": ["Locked Door", "A door that never opens: it only says it is locked"],
	"MAXPICKUP": ["Pickup", "An item the player can pick up (ammunition, a weapon, a key, a document)"],
	"STATICPHYSICS": ["Physics Prop", "A loose object that falls and can be knocked about"],
	"GLASSSHATTER": ["Breakable Glass", "Glass that shatters when shot or hit"],
	"CORONA": ["Light Glow", "The glow around a lamp"],
	"SCENERYMORPH": ["Animated Scenery", "Scenery that changes shape (a scripted animation)"],
	"ANIMATEDUV": ["Moving Texture", "A surface whose texture scrolls (water, fire, smoke)"],
	"TAGGEDGEOMETRY": ["Tagged Geometry", "Geometry scripts show, hide or move by this name"],
	"CLOTH": ["Cloth", "Cloth that moves in the wind (curtains, flags)"],
	"LADDER": ["Ladder", "A ladder the player can climb"],
	"LIGHTBEAM": ["Light Beam", "A visible beam of light"],
	"LIGHTCONE": ["Light Cone", "A cone of light"],
	"HEATHAZE": ["Heat Haze", "A shimmer over a hot surface"],
	"ELDERSIGN": ["Save Point", "An Elder Sign: the player saves the game here. Its save logic is the node above the symbol, which moves with it"],
	"WATERPATCH": ["Water", "A patch of water"],
	"ANIMATEDREACHTARGET": ["Reach Target", "Something the player reaches out to (a handle, a lever)"],
	"ANIMATEDREACHTARGETMULTI": ["Reach Target", "Something the player reaches out to (a handle, a lever)"],
	"PLAYERARMSANDCAMERA": ["Player Arms", "The player's arms and camera in a scripted moment"],
	"FLOCK": ["Flock", "A flock of birds or fish"],
	"PARTICLESYSTEMSTORE": ["Particles", "Smoke, sparks or other particle effects"],
}


## The game's name for a prop or item ("HOUSE BACKDOOR 01"), or "".
func game_name(id: String) -> String:
	var n: Array = names.get(copy_of(id), [])
	return String(n[0][1]).replace("_", " ").strip_edges() if not n.is_empty() else ""


## Rows for the Inspector: each game name and kind the prop or item has.
func name_rows(id: String) -> Array:
	var r := []
	for n: Array in names.get(copy_of(id), []):
		var k: Array = KINDS.get(n[0], [String(n[0]).capitalize(), "A kind of object the game names " + n[0]])
		r.append([k[0], String(n[1]).replace("_", " "), k[1] + ". Its name in the level's DOBS chunk, which its scripts use."])
	return r
var _objects: Node3D          # the level's Objects node, where copies go


func _init(v: Node, cam: Camera3D, world: Node3D) -> void:
	viewer = v
	camera = cam
	gizmo = Gizmo.new()
	gizmo.visible = false
	world.add_child(gizmo)


static func to_godot(v: Vector3) -> Vector3:
	return Vector3(v.x, v.z, -v.y)


static func to_game(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.z, v.y)


# ---- the dcotemod runs, one at a time --------------------------------------------------------------

func _run(args: PackedStringArray, on_done: Callable) -> void:
	_queue.append([args + Global.game_args(), on_done])
	if _queue.size() == 1:
		_next()


func _next() -> void:
	if _queue.is_empty() or not is_inside_tree():
		return
	if Global.is_busy():
		get_tree().create_timer(0.2).timeout.connect(_next, CONNECT_ONE_SHOT)
		return
	var job: Array = _queue[0]
	var started := Global.run(job[0], func(code: int, out: String) -> void:
		_queue.pop_front()
		# a job's caller may be gone (a dialog closed while its list was read): the queue goes on all the same
		if (job[1] as Callable).is_valid():
			(job[1] as Callable).call(code, out)
		var args: PackedStringArray = job[0]
		if args.size() > 1 and args[0] == "model" and args[1] == "move" and not _queue.any(func(j: Array) -> bool: return (j[0] as PackedStringArray).slice(0, 2) == PackedStringArray(["model", "move"])):
			moves_written.emit()
		_next(), true)
	if not started:
		get_tree().create_timer(0.2).timeout.connect(_next, CONNECT_ONE_SHOT)


# ---- setting up a level ---------------------------------------------------------------------------

## Called when the viewer has loaded a level: reads where its props are and what is moved, then makes the pivots.
func _enter_tree() -> void:
	add_to_group("prop_editor")


func setup(objects: Node3D, lvl: String, rooms: Node3D = null) -> void:
	flush_moves()   # the last level's moves not written yet
	level = lvl.to_upper()
	_objects = null
	props.clear()
	groups.clear()
	room_names.clear()
	names.clear()
	pieced.clear()
	pivots.clear()
	base.clear()
	_faces.clear()
	_undo.clear()
	_redo.clear()
	select("")
	if objects == null:
		return
	_run(PackedStringArray(["model", "places", level, "--pieces", "--rooms"]), func(code: int, out: String) -> void:
		if level != lvl.to_upper() or not is_instance_valid(objects):
			return
		_parse(out if code == 0 else "")
		_run(PackedStringArray(["level", "names", level]), func(c2: int, o2: String) -> void:
			if c2 == 0:
				for l in o2.split("\n", false):
					var f := l.strip_edges().split("\t")
					if f.size() >= 3:
						if not names.has(f[0]):
							names[f[0]] = []
						names[f[0]].append([f[1], f[2]]))
		load_moves(func() -> void:
			if not is_instance_valid(objects):
				return
			_build(objects)
			_objects = objects
			if rooms != null and is_instance_valid(rooms):
				_build_rooms(rooms)   # first: copies of room parts are made from the parts' pivots
			for id: String in level_moves():
				if is_copy(id):
					_make_copy(id)
			apply_all()
			built.emit()
			moves_changed.emit()))


func load_moves(then := Callable()) -> void:
	_run(PackedStringArray(["model", "moves", "--json"]), func(code: int, out: String) -> void:
		var j = JSON.parse_string(out.strip_edges()) if code == 0 else null
		moves = j if j is Dictionary else {}
		if then.is_valid():
			then.call())


func _parse(out: String) -> void:
	for line in out.split("\n", false):
		var p := line.strip_edges().split("\t")
		if p.size() < 4:
			continue
		var id := p[0]
		var meshes := []
		if p.size() > 4:
			for m in p[4].split(",", false):
				meshes.append(int(m))
		var e := {"id": id, "group": id.get_slice(".", 0), "is_group": not id.contains("."),
			"mid": _vec(p[1]), "size": _vec(p[2]), "shapes": int(p[3]), "meshes": meshes}
		props.append(e)
		if id.contains("/"):
			pieced[id.get_slice("/", 0)] = true
		elif e["is_group"]:
			groups[id] = groups.get(id, 0)
		else:
			groups[e["group"]] = groups.get(e["group"], 0) + 1


static func _vec(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO


## The level file has one node per prop ("Object n") with its meshes ("Object n mesh m") placed in the level. Each
## becomes a pivot at the prop's middle, with a pivot per item under it holding that item's meshes.
func _build(objects: Node3D) -> void:
	var items_of := {}
	var entry := {}
	for p: Dictionary in props:
		entry[p["id"]] = p
		if not p["is_group"] and not String(p["id"]).contains("/"):
			if not items_of.has(p["group"]):
				items_of[p["group"]] = []
			items_of[p["group"]].append(p)
	for o in objects.get_children():
		var om := _rx_object.search(String(o.name))
		if om == null:
			continue
		var gid := om.get_string(1)
		var meshes := {}
		var pieces := {}
		for c in o.get_children():
			var mm := _rx_mesh.search(String(c.name))
			if mm and c is Node3D:
				meshes[int(mm.get_string(1))] = c
			var pm := _rx_piece.search(String(c.name))
			if pm and c is Node3D:
				pieces["%s.%s/%s" % [pm.get_string(1), pm.get_string(2), pm.get_string(3)]] = c
		var g := Node3D.new()
		objects.add_child(g)
		var gp: Dictionary = entry.get(gid, {})
		g.position = to_godot(gp["mid"]) if not gp.is_empty() else Vector3.ZERO
		g.set_meta("prop_id", gid)
		for it: Dictionary in items_of.get(gid, []):
			var n := Node3D.new()
			n.name = "Item " + String(it["id"]).replace(".", "-")
			g.add_child(n)
			n.position = to_godot(it["mid"]) - g.position
			n.set_meta("prop_id", it["id"])
			for m: int in it["meshes"]:
				if meshes.has(m):
					(meshes[m] as Node3D).reparent(n, true)
					meshes.erase(m)
			pivots[it["id"]] = n
			base[it["id"]] = n.transform
		# the pieces of a split item, each with a pivot under the item's
		for pid: String in pieces:
			var item: Node3D = pivots.get(pid.get_slice("/", 0))
			if item == null or not entry.has(pid):
				(pieces[pid] as Node3D).reparent(g, true)
				continue
			var pn := Node3D.new()
			pn.name = "Piece " + pid.replace(".", "-").replace("/", "-")
			item.add_child(pn)
			pn.global_position = item.global_position + to_godot(entry[pid]["mid"]) - to_godot(entry[pid.get_slice("/", 0)]["mid"])
			pn.set_meta("prop_id", pid)
			(pieces[pid] as Node3D).reparent(pn, true)
			pivots[pid] = pn
			base[pid] = pn.transform
		for rest: Node3D in meshes.values():
			rest.reparent(g, true)
		pivots[gid] = g
		base[gid] = g.transform
		var keep := o.name
		o.name = "_old"
		g.name = keep
		o.free()


## Each room with parts ("Part R3.12" nodes under the room's node) gets a pivot at its middle, with a pivot per part
## at the part's middle holding its mesh, like a prop and its items.
func _build_rooms(rooms: Node3D) -> void:
	var entry := {}
	for p: Dictionary in props:
		entry[p["id"]] = p
	for room in rooms.get_children():
		var parts := []
		var rid := ""
		for c in room.get_children():
			var m := _rx_part.search(String(c.name))
			if m and c is Node3D:
				rid = m.get_string(1)
				parts.append([rid + "." + m.get_string(2), c])
		if parts.is_empty() or not entry.has(rid):
			continue
		room_names[rid] = String(room.name)
		room.set_meta("prop_id", rid)
		var g := Node3D.new()
		g.name = "Pivot " + rid
		room.add_child(g)
		g.position = to_godot(entry[rid]["mid"])
		g.set_meta("prop_id", rid)
		for pc: Array in parts:
			var pid: String = pc[0]
			var n := Node3D.new()
			n.name = "Item " + pid.replace(".", "-")
			g.add_child(n)
			n.position = (to_godot(entry[pid]["mid"]) if entry.has(pid) else g.position) - g.position
			n.set_meta("prop_id", pid)
			n.set_meta("label", "Part " + pid.get_slice(".", 1))
			(pc[1] as Node3D).reparent(n, true)
			pivots[pid] = n
			base[pid] = n.transform
		pivots[rid] = g
		base[rid] = g.transform


## What to call a prop, item, room or room part: "Object 4", "Item 4.62", "Room HOUSE CLIFFROAD 01", "Part 3 of
## HOUSE CLIFFROAD 01".
func label(id: String) -> String:
	if is_copy(id):
		var own := custom_name(id)
		return own if own != "" else "Copy of %s (%s)" % [label(copy_of(id)), id.get_slice("-", 1)]
	if id.contains("/"):
		return "Piece %s of Item %s" % [id.get_slice("/", 1), id.get_slice("/", 0)]
	if is_room(id):
		var rid := id.get_slice(".", 0)
		var nm := String(room_names.get(rid, rid)).trim_prefix("NDLRM_").replace("_", " ")
		return ("Part %s of %s" % [id.get_slice(".", 1), nm]) if id.contains(".") else ("Room " + nm)
	var gn := game_name(id)
	if gn != "":
		return gn
	if id.contains("."):
		return "Item " + id
	# a whole prop: what the game names in it, most common first ("Object 3: Doors, Pickups")
	var kinds := {}
	for k: String in names:
		if k.get_slice(".", 0) == id and k.contains("."):
			var kind: String = KINDS.get(names[k][0][0], [String(names[k][0][0]).capitalize()])[0]
			kinds[kind] = kinds.get(kind, 0) + 1
	if kinds.is_empty():
		# none named by the game: what its textures show, when the texture scan knows ("Object 12: Wanted Poster")
		var hint := TextureInfo.object_hint(level, id)
		return ("Object %s: %s" % [id, hint]) if hint != "" else "Object " + id
	var order := kinds.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return kinds[a] > kinds[b])
	var said := []
	for kind: String in order.slice(0, 2):
		said.append(kind + ("s" if kinds[kind] > 1 and not kind.ends_with("s") else ""))
	return "Object %s: %s" % [id, ", ".join(said)]


static func is_room(id: String) -> bool:
	return id.begins_with("R")


## A copy of a prop ("C4-1": copy 1 of object 4), made with Duplicate.
static func is_copy(id: String) -> bool:
	return id.begins_with("C") and id.contains("-")


## The prop a copy is of ("C4-1" -> "4"), or the id itself.
static func copy_of(id: String) -> String:
	return id.substr(1).get_slice("-", 0) if is_copy(id) else id


# ---- copies -----------------------------------------------------------------------------------------

## A copy's pivot: the prop's pivot cloned with its meshes, placed from where the game has the prop.
func _make_copy(id: String) -> Node3D:
	var source := copy_of(id)
	var src: Node3D = pivots.get(source)
	var e := entry(source)
	if not is_instance_valid(_objects) or (src == null and e.is_empty()):
		return null
	var n := src.duplicate() as Node3D if src else Node3D.new()
	for c in n.find_children("*", "", true, false):
		if c.has_meta("prop_id"):
			c.remove_meta("prop_id")   # its items are moved with the copy, not on their own
	n.name = "Copy " + id.substr(1).replace(".", "-")
	n.set_meta("prop_id", id)
	n.set_meta("copy", true)
	n.remove_meta("removed_hidden")
	_objects.add_child(n)
	pivots[id] = n
	# an item's pivot sits in its prop's: a copy sits in the level, at the item's middle
	base[id] = Transform3D(Basis(), to_godot(e["mid"])) if not e.is_empty() else base[source]
	n.visible = true
	var placeholder := MeshInstance3D.new()
	var box := BoxMesh.new()
	var size := to_godot(e.get("size", Vector3.ZERO)).abs()
	box.size = size.max(Vector3.ONE * 0.15)
	placeholder.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.28, 0.72, 1.0, 0.45)
	placeholder.material_override = material
	placeholder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	placeholder.set_meta("copy_placeholder", true)
	n.add_child(placeholder)
	n.set_meta("preview_placeholder", placeholder)
	_update_copy_preview(n)
	_place(id, move_of(id))
	return n


func update_copy_previews() -> void:
	for id: String in level_moves():
		var copy: Node3D = pivots.get(id)
		if is_copy(id) and is_instance_valid(copy):
			_update_copy_preview(copy)


func _update_copy_preview(copy: Node3D) -> void:
	var placeholder: MeshInstance3D = copy.get_meta("preview_placeholder")
	placeholder.visible = true
	for mesh: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		if mesh == placeholder or mesh.mesh == null:
			continue
		var ancestor: Node3D = mesh
		while ancestor != copy and ancestor.visible:
			ancestor = ancestor.get_parent_node_3d()
		if ancestor != copy:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			if material == null or not material.get_meta("helper", false) or material.albedo_color.a > 0.0:
				placeholder.visible = false
				return


## Duplicate (Ctrl+D): a copy of the picked prop, item or room part, 1 m to the side of where it is now, picked so it
## can be moved at once. A piece copies the item it is part of. Returns the copy's id, or "".
func duplicate_selected() -> String:
	if selected == "":
		Global.alert("Pick what to copy first: click it in the view or in the list.

To place a copy of any object of this level where you are looking, use Add > Object from This Level Here...", "Duplicate")
		return ""
	var what := selected.get_slice("/", 0)   # a piece: the item it is part of
	if is_room(what) and not what.contains("."):
		Global.alert("%s is a whole room. Pick one of its parts (a wall, a crate, a fence) to copy that." % label(what), "Duplicate")
		return ""
	var m := move_of(what if is_copy(what) else copy_of(what))
	m[0] += 1.0
	m[7] = 0.0
	return duplicate_of(copy_of(what), m)


## A copy of object or item src (an id the game has, such as 4 or 4.62), placed by move m from where src is in the
## game, or with its middle at at_m (the game's metres, its bottom resting there) when m is empty. Picked, so it can
## be moved at once. Returns the copy's id, or "".
func duplicate_of(src: String, m: Array = [], at_m: Variant = null) -> String:
	if not pivots.has(src) or not is_instance_valid(_objects):
		Global.alert("There is no object or item %s in this level to copy." % src, "Duplicate")
		return ""
	if m.is_empty():
		m = NO_MOVE.duplicate()
		var e := entry(src)
		if at_m is Vector3 and not e.is_empty():
			var to: Vector3 = at_m + Vector3(0, 0, (e["size"] as Vector3).z / 2)
			var d: Vector3 = to - (e["mid"] as Vector3)
			m[0] = d.x
			m[1] = d.y
			m[2] = d.z
	var k := 1
	while level_moves().has("C%s-%d" % [src, k]):
		k += 1
	var id := "C%s-%d" % [src, k]
	_write_copy(id, m)
	_undo.append(["@copy", id, m, true])
	_redo.clear()
	if _make_copy(id) == null:
		return ""
	viewer.call("copies_changed")
	select(id)
	Global.log_message("Made %s. Move it with the handles; it is saved in the level's copy in the mods folder (experimental: see Duplicating in the docs)." % label(id))
	return id


## Deletes a copy (the Inspector's Delete Copy).
func delete_copy(id: String, record := true) -> void:
	if not is_copy(id):
		return
	if record:
		_undo.append(["@copy", id, move_of(id), false])
		_redo.clear()
	if selected == id:
		select("")
	var n: Node3D = pivots.get(id)
	if n:
		n.queue_free()
	pivots.erase(id)
	base.erase(id)
	if moves.has(level):
		(moves[level] as Dictionary).erase(id)
	_run(PackedStringArray(["model", "move", level, id, "--reset"]), func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Deleting %s failed. See the Output panel." % id))
	viewer.call("copies_changed")
	moves_changed.emit()


func _write_copy(id: String, m: Array) -> void:
	if not moves.has(level):
		moves[level] = {}
	moves[level][id] = full(m)
	_run(PackedStringArray(["model", "move", level, id, "--set", set_text(m)]), func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Saving %s failed. See the Output panel." % id)
		get_tree().call_group("home_screen", "refresh"))


## Undo or redo of making or deleting a copy: entry ["@copy", id, move, made].
func _copy_back(entry: Array, other: Array) -> void:
	var id: String = entry[1]
	if entry[3]:   # it was made: delete it
		other.append(["@copy", id, move_of(id), false])
		delete_copy(id, false)
	else:          # it was deleted: make it again
		other.append(["@copy", id, entry[2], true])
		_write_copy(id, entry[2])
		_make_copy(id)
		viewer.call("copies_changed")
		select(id)
		moves_changed.emit()


# ---- moves ------------------------------------------------------------------------------------------

func level_moves() -> Dictionary:
	return moves.get(level, {})


func is_moved(id: String) -> bool:
	return level_moves().has(id)


## A group with something moved in it (the whole group or one of its items).
func group_touched(group: String) -> bool:
	for k: String in level_moves():
		if k == group or k.begins_with(group + "."):
			return true
	return false


func move_of(id: String) -> Array:
	var m = level_moves().get(id)
	if m is Array and m.size() >= 4:
		return [float(m[0]), float(m[1]), float(m[2]), float(m[3]), float(m[4]) if m.size() >= 5 else 1.0,
			float(m[5]) if m.size() >= 7 else 0.0, float(m[6]) if m.size() >= 7 else 0.0, float(m[7]) if m.size() >= 8 else 0.0]
	return NO_MOVE.duplicate()


## A move with any missing values filled in (older callers pass [x, y, z, turn] or five values).
static func full(m: Array) -> Array:
	var r := NO_MOVE.duplicate()
	for i in mini(m.size(), 8):
		r[i] = float(m[i])
	return r


## What dcotemod model move --set takes for a move.
static func set_text(m: Array) -> String:
	m = full(m)
	var set := "%.4f,%.4f,%.4f,%.3f,%.4f" % m.slice(0, 5)
	if not is_zero_approx(m[5]) or not is_zero_approx(m[6]) or m[7] != 0.0:
		set += ",%.3f,%.3f" % [m[5], m[6]]
	if m[7] != 0.0:
		set += ",1"
	return set


func is_removed(id: String) -> bool:
	return move_of(id)[7] != 0.0


## Takes the selected props, items, parts or pieces out of the level (shrunk to nothing where they are, with their
## collision), or brings them back: one step to undo. Copies are deleted instead.
func remove_selection(on := true) -> void:
	var changes := []
	for id: String in selection():
		if is_copy(id):
			if on:
				delete_copy(id)
			continue
		var m := move_of(id)
		m[7] = 1.0 if on else 0.0
		changes.append([id, m])
	if not changes.is_empty():
		set_moves(changes)


## A copy's own name (the Inspector's Name), kept in the project, or "".
func custom_name(id: String) -> String:
	return String(Global.project.get_value("names", level + "/" + id, "")) if Global.has_project and Global.project.has_section_key("names", level + "/" + id) else ""


func set_custom_name(id: String, text: String) -> void:
	if not Global.has_project:
		Global.log_message("Names are kept in the project: open one first.")
		return
	text = text.strip_edges()
	if text == "":
		if Global.project.has_section_key("names", level + "/" + id):
			Global.project.erase_section_key("names", level + "/" + id)
	else:
		Global.project.set_value("names", level + "/" + id, text)
	Global.save_project()
	moves_changed.emit()


## The turn of a move in the view: tilt about the game's X, roll about its Y, then the turn about the vertical.
static func basis_of(m: Array) -> Basis:
	var r := Basis(Vector3.UP, deg_to_rad(m[3])) * Basis(Vector3.FORWARD, deg_to_rad(m[6])) * Basis(Vector3.RIGHT, deg_to_rad(m[5]))
	return r * Basis.from_scale(Vector3.ONE * maxf(m[4], 0.01))


func entry(id: String) -> Dictionary:
	for p: Dictionary in props:
		if p["id"] == id:
			return p
	return {}


func _place(id: String, m: Array) -> void:
	var node: Node3D = pivots.get(id)
	if node == null:
		return
	var t: Transform3D = base[id]
	m = full(m)
	node.transform = Transform3D(basis_of(m), t.origin + to_godot(Vector3(m[0], m[1], m[2])))
	# a removed thing is out of the game's level: hidden here too (its row in the list stays, in red)
	if m[7] != 0.0:
		node.visible = false
	elif node.has_meta("removed_hidden"):
		node.visible = true
	if m[7] != 0.0:
		node.set_meta("removed_hidden", true)
	elif node.has_meta("removed_hidden"):
		node.remove_meta("removed_hidden")


func apply_all() -> void:
	for id: String in pivots:
		_place(id, move_of(id))
	_update_gizmo()


static func _same(a: Array, b: Array) -> bool:
	a = full(a)
	b = full(b)
	for i in 8:
		if not is_equal_approx(snappedf(a[i], 0.0001), snappedf(b[i], 0.0001)):
			return false
	return true


## Sets a prop's whole move and saves it (dcotemod model move --set, or --reset for none).
func set_move(id: String, m: Array, record := true) -> void:
	var old := move_of(id)
	m = full(m)
	if _same(old, m):
		_place(id, m)
		return
	if record:
		_undo.append([id, old])
		_redo.clear()
	m = m.duplicate()
	m[3] = fposmod(m[3], 360.0)
	m[5] = wrapf(m[5], -180.0, 180.0)
	m[6] = wrapf(m[6], -180.0, 180.0)
	if not moves.has(level):
		moves[level] = {}
	if _same(m, NO_MOVE) and not is_copy(id):
		(moves[level] as Dictionary).erase(id)
	else:
		moves[level][id] = m
	_place(id, m)
	_update_gizmo()
	var args := PackedStringArray(["model", "move", level, id])
	if _same(m, NO_MOVE) and not is_copy(id):
		args.append("--reset")
	else:
		args += PackedStringArray(["--set", set_text(m)])
	# written a moment after the last change (each write makes the level's copy again, which takes a while): moving
	# a thing several times in a row writes it once, and the view never waits
	_pending[id] = args
	if _flush_timer == null:
		_flush_timer = Timer.new()
		_flush_timer.one_shot = true
		_flush_timer.wait_time = SAVE_DELAY
		_flush_timer.timeout.connect(flush_moves)
		add_child(_flush_timer)
	_flush_timer.start()
	moves_changed.emit()


const SAVE_DELAY := 2.0   # seconds after the last move before it is written
var _pending := {}         # id -> the model move arguments not written yet
var _flush_timer: Timer


## Writes the moves not written yet. then: called once they are in the level's copy (Build, Install, Run and Export
## call this first). Returns true when there were some (then is called later), false when none (then is not called).
func flush_moves(then := Callable()) -> bool:
	if _flush_timer:
		_flush_timer.stop()
	if _pending.is_empty():
		return false
	var jobs := _pending.duplicate()
	_pending.clear()
	var left := [jobs.size()]
	for id: String in jobs:
		_run(jobs[id], func(code: int, _out: String) -> void:
			if code != 0:
				Global.log_error("Saving the move of %s failed. See the Output panel." % id)
			left[0] -= 1
			if left[0] == 0:
				get_tree().call_group("home_screen", "refresh")
				if then.is_valid():
					then.call())
	return true


## Another project is open: moves not written yet belonged to the last one, and are dropped rather than written
## into this one (leaving a project writes them first, so this only catches a switch that didn't).
func forget_project() -> void:
	if _flush_timer:
		_flush_timer.stop()
	if not _pending.is_empty():
		push_warning("Dropped %d move(s) of the last project that were not written" % _pending.size())
	_pending.clear()
	setup(null, "")
	moves = {}


func has_unsaved_moves() -> bool:
	return not _pending.is_empty()


func put_back(id: String) -> void:
	set_move(id, NO_MOVE.duplicate())


## Puts every selected prop back where the game has it, as one step to undo.
func put_back_selection() -> void:
	var changes := []
	for id: String in selection():
		changes.append([id, NO_MOVE.duplicate()])
	set_moves(changes)


## Sets several props' moves as one step to undo: [[id, move], ...].
func set_moves(changes: Array) -> void:
	if changes.size() == 1:
		set_move(changes[0][0], changes[0][1])
		return
	var before := []
	for c: Array in changes:
		if not _same(move_of(c[0]), c[1]):
			before.append([c[0], move_of(c[0])])
	if before.is_empty():
		return
	for c: Array in changes:
		set_move(c[0], c[1], false)
	_undo.append(["@group", before])
	_redo.clear()


## Undo or redo of a move of several props: puts them back, and records the way back on the other list.
func _group_back(entry: Array, other: Array) -> void:
	var now := []
	var ids := []
	for c: Array in entry[1]:
		now.append([c[0], move_of(c[0])])
		ids.append(c[0])
	other.append(["@group", now])
	for c: Array in entry[1]:
		set_move(c[0], c[1], false)
	select_many(ids)


func put_back_all(on_done := Callable()) -> void:
	if level_moves().is_empty():
		if on_done.is_valid():
			on_done.call(OK)
		return
	_undo.clear()
	_redo.clear()
	moves.erase(level)
	for id: String in pivots.keys():
		if is_copy(id):
			(pivots[id] as Node3D).queue_free()
			pivots.erase(id)
			base.erase(id)
	select("")
	viewer.call("copies_changed")
	apply_all()
	_run(PackedStringArray(["model", "move", level, "--all"]), func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Putting the props back failed. See the Output panel.")
		get_tree().call_group("home_screen", "refresh")
		if on_done.is_valid():
			on_done.call(code))
	moves_changed.emit()


func undo() -> void:
	if _undo.is_empty():
		return
	var u: Array = _undo.pop_back()
	if String(u[0]) == "@group":
		_group_back(u, _redo)
		return
	if String(u[0]) == "@marker":
		_marker_back(u, _redo)
		return
	if String(u[0]) == "@face":
		_face_back(u, _redo)
		return
	if String(u[0]) == "@copy":
		_copy_back(u, _redo)
		return
	_redo.append([u[0], move_of(u[0])])
	set_move(u[0], u[1], false)
	select(u[0])


func redo() -> void:
	if _redo.is_empty():
		return
	var r: Array = _redo.pop_back()
	if String(r[0]) == "@group":
		_group_back(r, _undo)
		return
	if String(r[0]) == "@marker":
		_marker_back(r, _undo)
		return
	if String(r[0]) == "@face":
		_face_back(r, _undo)
		return
	if String(r[0]) == "@copy":
		_copy_back(r, _undo)
		return
	_undo.append([r[0], move_of(r[0])])
	set_move(r[0], r[1], false)
	select(r[0])


## What the next undo or redo would change, for the toolbar's tooltips; "" when there is nothing.
func undo_text() -> String:
	return _entry_text(_undo)


func redo_text() -> String:
	return _entry_text(_redo)


func _entry_text(list: Array) -> String:
	if list.is_empty():
		return ""
	var e: Array = list[-1]
	if String(e[0]) == "@group":
		return "the move of %d props" % (e[1] as Array).size()
	if String(e[0]) == "@marker":
		return "the script marker's move"
	if String(e[0]) == "@face":
		return "the spawn's turn"
	if String(e[0]) == "@copy":
		return ("making " if e[3] else "deleting ") + label(String(e[1]))
	return "the move of %s" % label(String(e[0]))


## Records a marker move made outside a drag (typed in the Inspector), for undo.
func record_marker(node: Node3D, from: Vector3) -> void:
	_undo.append(["@marker", node, from])
	_redo.clear()


## Records a turn of a spawn (by its key from turnable_spawn), for undo: face is the Faces setting it had, or for a
## spawn of the game's scripts the change that puts its line back.
func record_face(main: String, face: String) -> void:
	_undo.append(["@face", main, face])
	_redo.clear()


## Undo or redo of a spawn's turn: its Faces setting goes back (its scripts are written again), and the way back is
## recorded on the other list.
func _face_back(entry: Array, other: Array) -> void:
	var now: String = viewer.call("set_added_face", entry[1], entry[2])
	other.append(["@face", entry[1], now])


## Turns the selected marker's spawn by step degrees ([ and ]). Returns false for a marker that can't be turned.
func turn_marker(step: float) -> bool:
	if marker == null or not is_instance_valid(marker):
		return false
	var main: String = viewer.call("turnable_spawn", marker)
	if main == "":
		return false
	var deg := fposmod(roundf(float(viewer.call("added_face", main)) + step), 360.0)
	var was: String = viewer.call("set_added_face", main, ScriptMarkers._num(deg))
	record_face(main, was)
	return true


## Undo or redo of a marker move: puts it back where it was (rewriting the scripts again), and records the way
## back on the other list.
func _marker_back(entry: Array, other: Array) -> void:
	var node: Node3D = entry[1]
	if not is_instance_valid(node):
		return
	var now := node.global_position
	other.append(["@marker", node, now])
	node.global_position = entry[2]
	if marker_moved.is_valid():
		marker_moved.call(node, now, entry[2])
	select_marker(node)


# ---- selection and picking --------------------------------------------------------------------------

func select(id: String) -> void:
	if id != "" and not pivots.has(id):
		id = ""
	selected = id
	also = []
	marker = null
	_update_gizmo()
	selection_changed.emit(id)


## Selects several props: the last gets the handles, the others move with it.
func select_many(ids: Array) -> void:
	var ok := []
	for i in ids:
		if pivots.has(String(i)) and not ok.has(String(i)):
			ok.append(String(i))
	if ok.size() <= 1:
		select(ok[0] if ok.size() == 1 else "")
		return
	selected = ok[-1]
	also = ok.slice(0, ok.size() - 1)
	marker = null
	_update_gizmo()
	selection_changed.emit(selected)


## Adds a prop to the selection, or takes it out of it (Shift or Ctrl click in the view).
func toggle(id: String) -> void:
	if id == "":
		return
	var all := selection()
	if all.has(id):
		all.erase(id)
	else:
		all.append(id)
	select_many(all)


## Every selected prop, the one with the handles last.
func selection() -> Array:
	return also + ([selected] if selected != "" else [])


## Selects a script marker to move with the handles (move only). null: none.
func select_marker(node: Node3D) -> void:
	if selected != "":
		selected = ""
		selection_changed.emit("")
	marker = node
	_update_gizmo()
	if viewer.has_method("_sync_selection_buttons"):
		viewer.call("_sync_selection_buttons", "")


## What the handles move: the selected prop's pivot, or a script marker.
func _target() -> Node3D:
	if marker != null and is_instance_valid(marker):
		return marker
	return pivots.get(selected)


func _update_gizmo() -> void:
	var node := _target()
	gizmo.visible = node != null and node.is_visible_in_tree() \
		and not (node == marker and (marker.get_meta("marker", {}) as Dictionary).get("fixed", false))   # a use point stays put
	var shape := marker != null and is_instance_valid(marker) and marker.has_meta("shape")
	var piece := marker != null and is_instance_valid(marker) and marker.has_meta("piece")   # a loose collision piece: moves and turns
	# a spawn made with Add: the Turn tool's green ring turns it (its Faces setting)
	var turn: bool = marker != null and is_instance_valid(marker) and not shape and not piece and gizmo.mode == Gizmo.Mode.ROTATE \
		and viewer.has_method("turnable_spawn") and String(viewer.call("turnable_spawn", marker)) != ""
	gizmo.move_only = marker != null and not shape and not (piece and gizmo.mode != Gizmo.Mode.SCALE) and not turn
	gizmo.axis_scale = shape
	gizmo.turn_only = shape or piece or turn
	if not gizmo.visible:
		return
	gizmo.global_position = node.global_position
	gizmo.box = viewer._bounds(node)
	gizmo.extra_boxes = []
	for id: String in also:
		if pivots.has(id) and (pivots[id] as Node3D).is_visible_in_tree():
			gizmo.extra_boxes.append(viewer._bounds(pivots[id]))
	refresh_gizmo()


func refresh_gizmo() -> void:
	if gizmo.visible:
		gizmo.refresh(camera, camera.get_viewport().get_visible_rect().size.y)


## The item under the mouse: the nearest one whose triangles the ray hits (rooms are not props, so they don't block).
func pick(at: Vector2) -> String:
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	var best := ""
	var best_t := INF
	for id: String in pivots:
		if not id.contains(".") and groups.get(id, 0) > 0:
			continue   # a group's items are picked one by one; the list picks the group
		if pieced.has(id):
			continue   # the same for an item split into pieces
		var node: Node3D = pivots[id]
		if not node.is_visible_in_tree():
			continue
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var box := mi.global_transform * mi.get_aabb()
			var hit = box.intersects_ray(from, dir)
			if hit == null and not box.has_point(from):
				continue
			if hit != null and from.distance_to(hit) >= best_t:
				continue
			var t := _ray_mesh(mi, from, dir)
			if t < best_t:
				best_t = t
				best = id
	return best


## The props, items and room parts whose middle is inside this box on the screen (the view's pixels).
## What pick() leaves out is left out here too: a group with items, an item split into pieces, and what is hidden.
func box_pick(rect: Rect2) -> Array:
	var r := []
	for id: String in pivots:
		if not id.contains(".") and groups.get(id, 0) > 0:
			continue
		if pieced.has(id):
			continue
		var node: Node3D = pivots[id]
		if not node.is_visible_in_tree():
			continue
		var b: AABB = viewer._bounds(node)
		if b.size == Vector3.ZERO:
			continue   # nothing of it shows
		var mid := b.get_center()
		if camera.is_position_behind(mid):
			continue
		if rect.has_point(camera.unproject_position(mid)):
			r.append(id)
	return r


func _show_box(rect: Rect2) -> void:
	if _box == null:
		_box = Panel.new()
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.35, 0.6, 1.0, 0.15)
		sb.border_color = Color(0.45, 0.7, 1.0, 0.9)
		sb.set_border_width_all(1)
		_box.add_theme_stylebox_override("panel", sb)
		(viewer.get("viewport_container") as Control).add_child(_box)
	_box.position = rect.position
	_box.size = rect.size
	_box.visible = true


func _ray_mesh(mi: MeshInstance3D, from: Vector3, dir: Vector3) -> float:
	var faces: PackedVector3Array = _faces.get(mi.mesh, PackedVector3Array())
	if faces.is_empty():
		faces = mi.mesh.get_faces()
		_faces[mi.mesh] = faces
	var gt := mi.global_transform
	var inv := gt.affine_inverse()
	var lf := inv * from
	var ld := inv.basis * dir
	var best := INF
	for i in range(0, faces.size() - 2, 3):
		var p = Geometry3D.ray_intersects_triangle(lf, ld, faces[i], faces[i + 1], faces[i + 2])
		if p != null:
			best = minf(best, from.distance_to(gt * (p as Vector3)))
	return best


# ---- the mouse and keys in the viewport --------------------------------------------------------------

## Returns true when it used the event (the viewer's camera gets the rest).
func handle_input(event: InputEvent) -> bool:
	if pivots.is_empty():
		return false
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			var h: int = gizmo.pick(camera, mb.position) if _target() != null and not view_only else Gizmo.Handle.NONE
			if h != Gizmo.Handle.NONE:
				_start_drag(h, mb.position)
			else:
				_pressed = true
				_press_at = mb.position
			return true
		if not _drag.is_empty():
			_end_drag()
			return true
		if _box != null and _box.visible:
			_box.visible = false
			_pressed = false
			var inside := box_pick(Rect2(_press_at, mb.position - _press_at).abs())
			if mb.shift_pressed or mb.ctrl_pressed or mb.meta_pressed:
				var all := selection()
				for id: String in inside:
					if not all.has(id):
						all.append(id)
				select_many(all)
			else:
				select_many(inside)
			return true
		if _pressed and mb.position.distance_to(_press_at) < 5:
			if mb.shift_pressed or mb.ctrl_pressed or mb.meta_pressed:
				toggle(pick(mb.position))   # add to the selection, or take out
			elif not (marker_pick.is_valid() and marker_pick.call(mb.position)):
				select(pick(mb.position))
		_pressed = false
		return true
	var mm := event as InputEventMouseMotion
	if mm:
		if not _drag.is_empty():
			_drag_to(mm.position, mm.ctrl_pressed != snap)
			return true
		if _pressed and gizmo.mode == Gizmo.Mode.SELECT and not view_only \
				and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) and mm.position.distance_to(_press_at) >= 5:
			_show_box(Rect2(_press_at, mm.position - _press_at).abs())
			return true
		if mm.button_mask == 0 and _target() != null:
			var h: int = gizmo.pick(camera, mm.position)
			if h != gizmo.hover:
				gizmo.hover = h
				refresh_gizmo()
		return false
	var k := event as InputEventKey
	if k and view_only:
		return false   # Explore mode: no edit keys (W A S D Q E fly)
	if k and k.pressed and not k.echo:
		if k.keycode == KEY_ESCAPE and _box != null and _box.visible:
			_box.visible = false
			_pressed = false
			return true
		if k.keycode == KEY_ESCAPE and not _drag.is_empty():
			if _drag.has("turn"):
				viewer.call("end_face_preview", _drag["marker"], true)
			elif _drag.has("marker"):
				(_drag["marker"] as Node3D).global_position = _drag["o"]
			else:
				_place(_drag["id"], _drag["m0"])
			_drag.clear()
			gizmo.active = Gizmo.Handle.NONE
			_update_gizmo()
			return true
		if k.ctrl_pressed and k.keycode == KEY_Z:
			if k.shift_pressed:
				redo()
			else:
				undo()
			return true
		if k.ctrl_pressed and k.keycode == KEY_Y:
			redo()
			return true
		if k.ctrl_pressed and k.keycode == KEY_D:
			if marker != null and is_instance_valid(marker):
				viewer.call("duplicate_marker", marker)
			else:
				duplicate_selected()
			return true
		if k.keycode == KEY_DELETE and marker != null and is_instance_valid(marker) and marker.has_meta("piece"):
			viewer.call("remove_piece", int(marker.get_meta("piece")))
			return true
		if k.keycode == KEY_DELETE and marker != null and is_instance_valid(marker) and marker.has_meta("shape"):
			viewer.call("remove_shape", int(marker.get_meta("shape")))
			return true
		if k.keycode == KEY_DELETE and marker != null and is_instance_valid(marker):
			var g: Dictionary = viewer.call("added_of", marker)
			if g.is_empty():
				Global.log_message("Only what you added with Add can be removed: this point is in the game's own scripts (drag it, or turn its script line off on the Scripts screen).")
			else:
				viewer.call("remove_added", g)
			return true
		if k.keycode == KEY_DELETE and selected != "" and marker == null:
			remove_selection()   # copies are deleted; the game's own things are removed (Ctrl+Z brings them back)
			return true
		if (k.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BRACELEFT, KEY_BRACERIGHT] or k.physical_keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]) \
				and marker != null and is_instance_valid(marker) and not k.ctrl_pressed and _drag.is_empty():
			# [ turns the selected spawn left, ] right: the Turn snap step, or 1 degree with Shift
			var right := k.keycode in [KEY_BRACKETRIGHT, KEY_BRACERIGHT] or k.physical_keycode == KEY_BRACKETRIGHT
			var step := 1.0 if k.shift_pressed else _snap_turn()
			if not turn_marker(step if right else -step):
				Global.log_message("Only a spawn can be turned here ([ and ]): a character or the player put somewhere by a script. A spawn whose script line is inside a condition with no braces, or a full copy made with Add, can't be: open its script to turn it there.")
			return true
		if k.ctrl_pressed or k.alt_pressed or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			return false   # W A S D Q E fly while the right button is held
		var modes := {KEY_Q: Gizmo.Mode.SELECT, KEY_W: Gizmo.Mode.MOVE, KEY_E: Gizmo.Mode.ROTATE, KEY_R: Gizmo.Mode.SCALE}
		if modes.has(k.keycode):
			viewer.set_tool(modes[k.keycode])
			return true
	return false


func _start_drag(h: int, at: Vector2) -> void:
	var node := _target()
	if marker != null:
		_drag = {"marker": marker, "id": "", "handle": h, "o": node.global_position, "at": at,
			"mode": gizmo.mode if marker.has_meta("shape") or (marker.has_meta("piece") and gizmo.mode == Gizmo.Mode.ROTATE) else Gizmo.Mode.MOVE, "rot0": node.rotation.y, "scale0": node.scale}
		var main: String = viewer.call("turnable_spawn", marker) if viewer.has_method("turnable_spawn") else ""
		if h == Gizmo.Handle.RING and gizmo.mode == Gizmo.Mode.ROTATE and main != "":
			_drag["mode"] = Gizmo.Mode.ROTATE
			_drag["turn"] = main
			_drag["face0"] = float(viewer.call("added_face", main))
	else:
		_drag = {"id": selected, "handle": h, "m0": move_of(selected), "o": node.global_position, "at": at,
			"parent": (node.get_parent() as Node3D).global_transform.basis.inverse(), "others": {}}
		for oid: String in also:
			var on: Node3D = pivots.get(oid)
			if on:
				_drag["others"][oid] = {"m0": move_of(oid), "o": on.global_position,
					"parent": (on.get_parent() as Node3D).global_transform.basis.inverse()}
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	match h:
		Gizmo.Handle.X, Gizmo.Handle.Y, Gizmo.Handle.Z:
			_drag["t0"] = _axis_param(_drag["o"], Gizmo.AXES[h], from, dir)
		Gizmo.Handle.PLANE:
			var hit = Plane(Vector3.UP, (_drag["o"] as Vector3).y).intersects_ray(from, dir)
			_drag["hit0"] = hit if hit != null else _drag["o"]
		Gizmo.Handle.RING, Gizmo.Handle.RING_X, Gizmo.Handle.RING_Z:
			var axis: Vector3 = Gizmo.RING_AXES[h]
			var hit = Plane(axis, axis.dot(_drag["o"])).intersects_ray(from, dir)
			_drag["hit0"] = hit if hit != null else (_drag["o"] as Vector3) + Gizmo._ring_frame(axis)[0]
		Gizmo.Handle.UNIFORM:
			_drag["d0"] = maxf(at.distance_to(camera.unproject_position(_drag["o"])), 6.0)
	gizmo.active = h
	refresh_gizmo()


## Where on the line o + axis * t the mouse ray passes closest.
static func _axis_param(o: Vector3, axis: Vector3, from: Vector3, dir: Vector3) -> float:
	var w := o - from
	var b := axis.dot(dir)
	var denom := 1.0 - b * b
	if denom < 0.0001:
		return 0.0
	return (b * dir.dot(w) - axis.dot(w)) / denom


func _drag_to(at: Vector2, snapping: bool) -> void:
	var id: String = _drag["id"]
	var m: Array = (_drag["m0"] as Array).duplicate() if _drag.has("m0") else NO_MOVE.duplicate()
	var o: Vector3 = _drag["o"]
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	var world := Vector3.ZERO
	match int(_drag["handle"]):
		Gizmo.Handle.X, Gizmo.Handle.Y, Gizmo.Handle.Z:
			var axis: Vector3 = Gizmo.AXES[_drag["handle"]]
			var t := _axis_param(o, axis, from, dir) - float(_drag["t0"])
			world = axis * (snappedf(t, _snap_move()) if snapping else t)
		Gizmo.Handle.PLANE:
			var hit = Plane(Vector3.UP, o.y).intersects_ray(from, dir)
			if hit != null:
				world = (hit as Vector3) - (_drag["hit0"] as Vector3)
				if snapping:
					world = world.snapped(Vector3.ONE * _snap_move())
		Gizmo.Handle.RING, Gizmo.Handle.RING_X, Gizmo.Handle.RING_Z:
			# the angle the mouse went round the ring's axis: the turn (vertical), the tilt (the game's X) or the
			# roll (the game's Y, which is the view's -Z)
			var axis: Vector3 = Gizmo.RING_AXES[_drag["handle"]]
			var hit = Plane(axis, axis.dot(o)).intersects_ray(from, dir)
			if hit != null:
				var d := rad_to_deg(((_drag["hit0"] as Vector3) - o).signed_angle_to((hit as Vector3) - o, axis))
				d = snappedf(d, _snap_turn()) if snapping else d
				match int(_drag["handle"]):
					Gizmo.Handle.RING: m[3] = float(m[3]) + d
					Gizmo.Handle.RING_X: m[5] = float(m[5]) + d
					Gizmo.Handle.RING_Z: m[6] = float(m[6]) - d
		Gizmo.Handle.UNIFORM:
			var k := at.distance_to(camera.unproject_position(o)) / float(_drag["d0"])
			var s := clampf(float(m[4]) * k, 0.05, 20.0)
			m[4] = snappedf(s, _snap_scale()) if snapping else s
	if _drag.has("marker"):
		var mk := _drag["marker"] as Node3D
		match int(_drag["mode"]):
			Gizmo.Mode.SCALE:   # a collision shape: longer, wider or higher along the handle, or all of it
				var s0: Vector3 = _drag["scale0"]
				var h := int(_drag["handle"])
				if h in [Gizmo.Handle.X, Gizmo.Handle.Y, Gizmo.Handle.Z]:
					var t := _axis_param(o, Gizmo.AXES[h], from, dir) - float(_drag["t0"])
					var k := maxf(0.05, 1.0 + t / maxf(gizmo.length, 0.1))
					var axis := 0 if h == Gizmo.Handle.X else 1 if h == Gizmo.Handle.Y else 2
					var s := s0
					s[axis] = s0[axis] * (snappedf(k, 0.05) if snapping else k)
					mk.scale = s
				elif h == Gizmo.Handle.UNIFORM:
					var k := at.distance_to(camera.unproject_position(o)) / float(_drag["d0"])
					mk.scale = s0 * maxf(0.05, snappedf(k, 0.05) if snapping else k)
				_drag["shaped"] = true
			Gizmo.Mode.ROTATE:
				if int(_drag["handle"]) == Gizmo.Handle.RING:
					var hit = Plane(Vector3.UP, o.y).intersects_ray(from, dir)
					if hit != null:
						var d := rad_to_deg(((_drag["hit0"] as Vector3) - o).signed_angle_to((hit as Vector3) - o, Vector3.UP))
						if _drag.has("turn"):
							# a spawn's facing: a turn to the left (counterclockwise from above) is fewer degrees, as
							# 0 is +Y and 90 is +X; whole degrees, or the Turn snap step with Ctrl
							var deg := fposmod(float(_drag["face0"]) - (snappedf(d, _snap_turn()) if snapping else roundf(d)), 360.0)
							_drag["deg"] = deg
							viewer.call("preview_face", mk, deg)
						else:
							mk.rotation.y = float(_drag["rot0"]) + deg_to_rad(snappedf(d, _snap_turn()) if snapping else d)
							_drag["shaped"] = true
			_:
				mk.global_position = o + world
				_drag["to"] = o + world
		_update_gizmo()
		return
	if world != Vector3.ZERO:
		# the move is in the prop's parent's frame: a moved item of a turned group moves with the group
		var local: Vector3 = (_drag["parent"] as Basis) * world
		var by := to_game(to_godot(Vector3(m[0], m[1], m[2])) + local)
		m[0] = by.x
		m[1] = by.y
		m[2] = by.z
	_drag["m"] = m
	_place(id, m)
	_drag_others(m, o, world)
	_update_gizmo()
	viewer.show_move(id, m)


## The other selected props follow the one being dragged: moved by as much, turned round its middle, scaled from it.
func _drag_others(m: Array, o: Vector3, world: Vector3) -> void:
	var m0: Array = _drag["m0"]
	for oid: String in _drag.get("others", {}):
		var od: Dictionary = _drag["others"][oid]
		var om: Array = (od["m0"] as Array).duplicate()
		var shift := world
		var off: Vector3 = (od["o"] as Vector3) - o
		match int(_drag["handle"]):
			Gizmo.Handle.RING:
				var d := float(m[3]) - float(m0[3])
				shift = off.rotated(Vector3.UP, deg_to_rad(d)) - off
				om[3] = float(om[3]) + d
			Gizmo.Handle.RING_X:
				om[5] = float(om[5]) + float(m[5]) - float(m0[5])
			Gizmo.Handle.RING_Z:
				om[6] = float(om[6]) + float(m[6]) - float(m0[6])
			Gizmo.Handle.UNIFORM:
				var k := float(m[4]) / maxf(float(m0[4]), 0.01)
				shift = off * k - off
				om[4] = clampf(float(om[4]) * k, 0.05, 20.0)
		if shift != Vector3.ZERO:
			var by := to_game(to_godot(Vector3(om[0], om[1], om[2])) + (od["parent"] as Basis) * shift)
			om[0] = by.x
			om[1] = by.y
			om[2] = by.z
		od["m"] = om
		_place(oid, om)


static func _angle(v: Vector3) -> float:
	return atan2(-v.z, v.x)


func _end_drag() -> void:
	if _drag.has("marker"):
		var node: Node3D = _drag["marker"]
		var from: Vector3 = _drag["o"]
		var to: Vector3 = _drag.get("to", from)
		var shaped: bool = _drag.get("shaped", false)
		var turn: String = _drag.get("turn", "")
		var face0: float = _drag.get("face0", 0.0)
		var deg: float = _drag.get("deg", face0)
		_drag.clear()
		gizmo.active = Gizmo.Handle.NONE
		if turn != "":
			var changed := absf(angle_difference(deg_to_rad(deg), deg_to_rad(face0))) > deg_to_rad(0.5)
			viewer.call("end_face_preview", node, not changed)
			if changed:
				record_face(turn, viewer.call("set_added_face", turn, ScriptMarkers._num(deg)))
			_update_gizmo()
			return
		if shaped:
			if marker_shaped.is_valid():
				marker_shaped.call(node)
			_update_gizmo()
			return
		if not to.is_equal_approx(from) and marker_moved.is_valid():
			_undo.append(["@marker", node, from])
			_redo.clear()
			marker_moved.call(node, from, to)
		_update_gizmo()
		return
	var id: String = _drag["id"]
	var m: Array = _drag.get("m", _drag["m0"])
	var m0: Array = _drag["m0"]
	var others: Dictionary = _drag.get("others", {})
	_drag.clear()
	gizmo.active = Gizmo.Handle.NONE
	# set_move records the move before the drag for undo
	_place(id, m0)
	if others.is_empty():
		set_move(id, m)
		select(id)
		return
	var changes := [[id, m]]
	for oid: String in others:
		_place(oid, others[oid]["m0"])
		changes.append([oid, others[oid].get("m", others[oid]["m0"])])
	set_moves(changes)
	_update_gizmo()
