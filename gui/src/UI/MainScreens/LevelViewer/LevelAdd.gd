## The Levels screen's Add menu: a new character spawn or a new positional sound at a place in the level, written
## into the level's scripts the way the game's own scripts do it, then shown as a script marker you can drag.
##
## A spawn is two new scripts in <level folder>/dcote/:
##   <Name>Spawn.hfs  CreateModel + AddCharacter + ActivateCharacter (what the game's level scripts do)
##   <Name>Start.hfs  the character's start script: its setup (copied from a character it should behave like, or
##                    a weapon), then TeleportToPosition to the point
## and one RunScript line that starts <Name>Spawn.hfs: in the level's main script (when the level starts) or at the
## top of a script that an event runs (when that event fires). A sound is one new script with D_PlaySoundPositional,
## started the same way. build puts new scripts into the level's bundle by itself.
extends ConfirmationDialog

const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const SoundPicker := preload("res://src/Classes/SoundPicker.gd")
const Links := preload("res://src/Classes/Links.gd")
const WEAPONS := ["", "coltrevolver", "coltsemi", "tommygun", "shotgundouble", "springfieldrifle", "knife", "axe",
	"nightstick", "torch", "claws", "fist"]
## the lines of a character's start script that set it up (copied for "behaves like"); not where it goes or waits
const SETUP := "^\\s*(RunScript\\w*|SetStatus\\w*|AddWeapon|SelectWeapon|SetEventResponse|SetFaction\\w*|SetTeam\\w*|SetAI\\w*|D_SetAI\\w*|SetHealth\\w*|D_SetCharacter\\w*)\\s*\\("
const HEADER := "// Made by the DCoTE Mod Studio (Levels > Add): %s"

var viewer: Node
var kind := "spawn"           # "spawn" or "sound"
var at_cm := Vector3.ZERO     # the point, in the game's centimetres
var level := ""
var _work := ""
var _folder := ""             # src/scripts/01_house
var _files := {}              # script key (lower case, under scripts/) -> work-relative path
var _name: LineEdit
var _model: OptionButton
var _like: OptionButton
var _weapon: OptionButton
var _trigger: OptionButton
var _sound := ""
var _sound_button: Button
var _range: SpinBox
var _volume: SpinBox
var _record: Button
var _note: Label
var _models := []             # [label, class, variant]
var _likes := []              # [label, start script rel]
var _starts := []             # [label, "level" | "script", rel]


## Opens the dialog over the viewer for a new spawn ("spawn") or sound ("sound") at a point (game centimetres).
static func open(v: Node, what: String, point_cm: Vector3) -> ConfirmationDialog:
	var d := new()
	d.viewer = v
	d.kind = what
	d.at_cm = point_cm
	d.level = v.level
	v.add_child(d)
	d._open()
	return d


func _init() -> void:
	min_size = Vector2i(560, 0)
	confirmed.connect(_write)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)


func _open() -> void:
	_work = Global.work_dir()
	_folder = level_folder(_work, level)
	if _folder == "":
		Global.log_error("No script folder of %s in the project: extract the scripts first (Scripts screen)." % level)
		queue_free()
		return
	for f: String in ScriptMarkers.folders_for(_work, level):
		_index(f)
	title = "New Character Spawn" if kind == "spawn" else "New Positional Sound"
	ok_button_text = "Add to Scripts"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var where := Label.new()
	where.text = "At %s, %s, %s m (the game's X, Y and Z), in %s. You can drag the marker afterwards." % [
		_m(at_cm.x), _m(at_cm.y), _m(at_cm.z), level]
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(where)
	box.add_child(grid)
	if kind == "spawn":
		_name = _row(grid, "Name", LineEdit.new(), "The character's name: what GetCharacterByName and the scripts call it") as LineEdit
		_name.text = "Visitor"
		_model = _row(grid, "Character", OptionButton.new(), "Which of the level's character models: only models this level loads can be spawned in it") as OptionButton
		_model.add_item("(reading the level...)")
		_model.disabled = true
		_like = _row(grid, "Behaves like", OptionButton.new(), "Copies the setup lines (status values, weapons, the behaviour scripts it starts) of a character the game spawns in this level. Its walks, waits and cutscene lines are not copied") as OptionButton
		_like.add_item("(nobody: just stands there)")
		_likes = [["", ""]]
		for key: Array in _character_starts():
			_likes.append(key)
		for l: Array in _likes.slice(1):
			_like.add_item(l[0])
		_weapon = _row(grid, "Weapon", OptionButton.new(), "Given with AddWeapon and SelectWeapon") as OptionButton
		for w: String in WEAPONS:
			_weapon.add_item(w if w != "" else "(none, or the one it behaves like has)")
		viewer.editor._run(PackedStringArray(["model", "list", level]) + Global.game_args(), _on_models)
	else:
		var row := HBoxContainer.new()
		_sound_button = Button.new()
		_sound_button.text = "Choose a Sound..."
		_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sound_button.pressed.connect(func() -> void: SoundPicker.pick(self, _set_sound, _sound))
		row.add_child(_sound_button)
		var play := Button.new()
		play.icon = preload("res://assets/graphics/icons/godot/Play.svg")
		play.tooltip_text = "Play it"
		play.pressed.connect(func() -> void: if _sound != "": Global.play_sound(_sound))
		row.add_child(play)
		_row(grid, "Sound", row, "")
		_range = _row(grid, "Heard within", SpinBox.new(), "How far away it can be heard, in metres (the script has centimetres)") as SpinBox
		_range.min_value = 1
		_range.max_value = 500
		_range.value = 50
		_range.suffix = "m"
		_volume = _row(grid, "Volume", SpinBox.new(), "1 is the sound's own loudness") as SpinBox
		_volume.min_value = 0.05
		_volume.max_value = 4
		_volume.step = 0.05
		_volume.value = 1
		var rec := HBoxContainer.new()
		_record = Button.new()
		_record.text = "Record Over It..."
		_record.tooltip_text = "Record your own take of the chosen sound with the microphone (it replaces that sound everywhere the game plays it)"
		_record.disabled = true
		_record.pressed.connect(func() -> void: get_tree().call_group("inspector", "open_recorder", _sound))
		rec.add_child(_record)
		var open := Button.new()
		open.text = "Open in Sounds"
		open.tooltip_text = "Show it on the Sounds screen: its uses, its text, replace it with a file"
		open.pressed.connect(func() -> void: if _sound != "": Links.open_sound(_sound))
		rec.add_child(open)
		_row(grid, "", rec, "")
	_trigger = _row(grid, "Happens", OptionButton.new(), "What makes it happen: the level starting, or an event the level's scripts already answer (a spot the player walks into, a door, a death, the end of a cutscene)") as OptionButton
	_starts = [["When the level starts", "level", main_script(_work, _folder)]]
	var seen := {}
	var trig := ScriptMarkers.triggers_cached(_work, level)
	for key: String in trig:
		if not _files.has(key) or seen.has(key):
			continue
		for e: Dictionary in trig[key]:
			if e["how"] == "event":
				seen[key] = true
				_starts.append(["When event \"%s\" fires (%s)" % [e["name"], key.get_file()], "script", _files[key]])
				break
	_starts = _starts.slice(0, 1) + _sorted(_starts.slice(1))
	for s: Array in _starts:
		_trigger.add_item(s[0])
	_note = Label.new()
	_note.theme_type_variation = &"DimLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 520
	_note.text = ("The Studio writes new scripts in %s/dcote and one RunScript line in the script you pick under Happens. Open them on the Scripts screen to change anything; Build puts them into the level's bundle." % _folder.trim_prefix("src/"))
	box.add_child(_note)
	add_child(box)
	var scale := get_tree().root.content_scale_factor
	content_scale_factor = scale
	popup_centered(Vector2i(Vector2(640, 0) * scale))
	get_ok_button().disabled = kind == "sound"
	if _name:
		_name.grab_focus.call_deferred()
		_name.select_all.call_deferred()


func _row(grid: GridContainer, text: String, c: Control, tip: String) -> Control:
	var l := Label.new()
	l.text = text
	grid.add_child(l)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.tooltip_text = tip
	grid.add_child(c)
	return c


static func _sorted(a: Array) -> Array:
	a.sort_custom(func(x: Array, y: Array) -> bool: return String(x[0]).naturalnocasecmp_to(y[0]) < 0)
	return a


static func _m(cm: float) -> String:
	return "%.2f" % (cm / 100.0)


func _set_sound(rel: String) -> void:
	_sound = rel
	_sound_button.text = rel
	_record.disabled = false
	get_ok_button().disabled = false


func _on_models(code: int, out: String) -> void:
	if not is_instance_valid(_model):
		return
	_model.clear()
	_models.clear()
	var rx := RegEx.create_from_string("^c\\d+\\s+(.+?)\\s{2}.*class (\\d+) variant (\\d+)")
	for l in out.split("\n", false):
		var m := rx.search(l.strip_edges())
		if m and int(m.get_string(2)) > 0:
			_models.append([m.get_string(1), int(m.get_string(2)), int(m.get_string(3))])
	if code != 0 or _models.is_empty():
		_model.add_item("(no characters in this level)")
		get_ok_button().disabled = true
		return
	for c: Array in _models:
		_model.add_item("%s  (class %d)" % [c[0], c[1]])
	_model.disabled = false


## Every .hfs of a folder, by its script key.
func _index(rel: String) -> void:
	for d in DirAccess.get_directories_at(_work.path_join(rel)):
		_index(rel.path_join(d))
	for f in DirAccess.get_files_at(_work.path_join(rel)):
		if f.get_extension().to_lower() == "hfs":
			_files[ScriptMarkers.script_key(rel.path_join(f))] = rel.path_join(f)


## The characters the level's scripts add, with their start scripts: [label, rel].
func _character_starts() -> Array:
	var r := []
	var trig := ScriptMarkers.triggers_cached(_work, level)
	var seen := {}
	for key: String in trig:
		for e: Dictionary in trig[key]:
			if e["how"] == "character" and _files.has(key) and not seen.has(key):
				seen[key] = true
				r.append(["%s (%s)" % [e["name"], key.get_file().get_basename()], _files[key]])
	return _sorted(r)


# ---- where the scripts go --------------------------------------------------------------------------

## The level's own script folder: under src/scripts when it has one there, else under src/gamescripts.
static func level_folder(work: String, lvl: String) -> String:
	var all := ScriptMarkers.folders_for(work, lvl)
	for f: String in all:
		if f.begins_with("src/scripts/"):
			return f
	return all[0] if not all.is_empty() else ""


## The level's main script: the one that adds the most characters (house1.hfs and the like), else the biggest
## script at the top of the folder.
static func main_script(work: String, folder: String) -> String:
	var best := ""
	var most := 0
	var stack := [folder]
	while not stack.is_empty():
		var rel: String = stack.pop_back()
		for d in DirAccess.get_directories_at(work.path_join(rel)):
			if d.to_lower() != "dcote":
				stack.append(rel.path_join(d))
		for f in DirAccess.get_files_at(work.path_join(rel)):
			if f.get_extension().to_lower() != "hfs":
				continue
			var n := TextCodec.read_file(work.path_join(rel.path_join(f))).count("AddCharacter(")
			if n > most:
				most = n
				best = rel.path_join(f)
	if best != "":
		return best
	var size := -1
	for f in DirAccess.get_files_at(work.path_join(folder)):
		if f.get_extension().to_lower() == "hfs":
			var s := TextCodec.read_file(work.path_join(folder.path_join(f))).length()
			if s > size:
				size = s
				best = folder.path_join(f)
	return best


## How scripts name a script: its path under src/scripts, the level folder in capitals ("01_HOUSE/dcote/x.hfs").
static func script_name(rel: String) -> String:
	var p := rel.replace("\\", "/")
	for top in ["src/scripts/", "src/gamescripts/"]:
		if p.begins_with(top):
			p = p.substr(top.length())
	var parts := p.split("/")
	parts[0] = parts[0].to_upper()
	return "/".join(parts)


## A free file name in the folder: base + suffix, or base2 + suffix, ...
func _free_rel(folder: String, base: String, suffix: String) -> String:
	var n := 1
	while true:
		var rel := folder.path_join("%s%s%s" % [base, "" if n == 1 else str(n), suffix])
		if not FileAccess.file_exists(_work.path_join(rel)) and not _files.has(ScriptMarkers.script_key(rel)):
			return rel
		n += 1
	return ""


static func _point(cm: Vector3) -> String:
	return "MakePoint(%sF, %sF, %sF)" % [ScriptMarkers._num(cm.x), ScriptMarkers._num(cm.y), ScriptMarkers._num(cm.z)]


func _write() -> void:
	var dcote := _folder.path_join("dcote")
	DirAccess.make_dir_recursive_absolute(_work.path_join(dcote))
	var made := []   # rel of each new script
	var run_rel := ""
	var what := ""
	if kind == "spawn":
		if _models.is_empty() or _model.disabled:
			return
		var shown := _name.text.strip_edges().replace("\"", "")
		if shown == "":
			shown = "Visitor"
		var safe := RegEx.create_from_string("[^A-Za-z0-9_]").sub(shown, "", true)
		if safe == "":
			safe = "Visitor"
		var c: Array = _models[_model.selected]
		var start_rel := _free_rel(dcote, safe, "Start.hfs")
		var spawn_rel := _free_rel(dcote, safe, "Spawn.hfs")
		var start := PackedStringArray([HEADER % ("where %s starts" % shown), "Print(\"%s\");" % start_rel.get_file()])
		var like_rel: String = _likes[_like.selected][1]
		var setup_rx := RegEx.create_from_string(SETUP)
		var name_rx := RegEx.create_from_string("SetStatusString\\(\\s*Me\\s*,\\s*\"Name\"\\s*,\\s*\"[^\"]*\"")
		var has_name := false
		if like_rel != "":
			start.append("// Set up like %s" % like_rel.get_file())
			for l in TextCodec.read_file(_work.path_join(like_rel)).split("\n"):
				if setup_rx.search(l):
					var t := l.strip_edges()
					if name_rx.search(t):
						t = name_rx.sub(t, "SetStatusString(Me, \"Name\", \"%s\"" % shown)
						has_name = true
					start.append(t)
		if not has_name:
			start.append("SetStatusString(Me, \"Name\", \"%s\");" % shown)
		var w: String = WEAPONS[_weapon.selected]
		if w != "":
			start.append("AddWeapon(Me, \"%s\", 100);" % w)
			start.append("SelectWeapon(Me, \"%s\");" % w)
		start.append("Point ptStart;")
		start.append("ptStart = %s;" % _point(at_cm))
		start.append("TeleportToPosition(ptStart);")
		var model := safe + "Model"
		var spawn := PackedStringArray([HEADER % ("spawns %s (%s)" % [shown, c[0]]), "Print(\"%s\");" % spawn_rel.get_file(),
			"Character cNew;",
			"CreateModel(\"%s\", %d, %d);" % [model, c[1], maxi(int(c[2]) - 1, 0)],
			"cNew = AddCharacter(\"%s\", \"%s\", \"%s\");" % [shown, model, script_name(start_rel)],
			"ActivateCharacter(cNew);"])
		if not _save(start_rel, start) or not _save(spawn_rel, spawn):
			return
		made = [spawn_rel, start_rel]
		run_rel = spawn_rel
		what = "spawn %s" % shown
	else:
		if _sound == "":
			return
		var base := RegEx.create_from_string("[^A-Za-z0-9_]").sub(_sound.get_file().get_basename(), "", true)
		var rel := _free_rel(dcote, "Sound" + base.capitalize().replace(" ", ""), ".hfs")
		var s := PackedStringArray([HEADER % ("plays %s here" % _sound), "Print(\"%s\");" % rel.get_file(),
			"Point ptSound;",
			"ptSound = %s;" % _point(at_cm),
			"D_PlaySoundPositional(\"%s\", ptSound, %sF, %sF, 1);" % [Links.script_sound(_sound), ScriptMarkers._num(_volume.value), ScriptMarkers._num(_range.value * 100.0)]])
		if not _save(rel, s):
			return
		made = [rel]
		run_rel = rel
		what = "play %s" % _sound.get_file()
	# start it
	var st: Array = _starts[_trigger.selected]
	var target: String = st[2]
	var call := "RunScript(\"%s\", 1F, 3);   // %s (DCoTE Mod Studio)" % [script_name(run_rel), what]
	var at := 0
	if st[1] == "level":
		# after the level is set up: past D_CloseLoadingScreen (or D_SetLevelName) when the script has it
		var lines := TextCodec.read_file(_work.path_join(target)).split("\n")
		for i in lines.size():
			if lines[i].contains("D_CloseLoadingScreen") or (at == 0 and lines[i].contains("D_SetLevelName")):
				at = i + 1
	var se := get_tree().get_first_node_in_group("script_editor")
	var err: String = se.insert_line(target, at, call) if se and se.has_method("insert_line") else insert_line_in_file(_work.path_join(target), at, call)
	if err != "":
		Global.log_error("Adding the RunScript line: " + err)
	Global.log_message("Added: %s. New script(s) %s; started from %s, line %d. Build to try it in the game." % [
		what, ", ".join(made.map(func(r: String) -> String: return r.get_file())), target.get_file(), at + 1], Global.LogKind.SCRIPT)
	viewer.call("scripts_added", made, target, at + 1)   # waits for the script status, which this refresh brings
	Global.refresh_script_status()
	queue_free()


func _save(rel: String, lines: PackedStringArray) -> bool:
	if TextCodec.write_file(_work.path_join(rel), "\r\n".join(lines) + "\r\n") != OK:
		Global.log_error("Could not write %s" % rel)
		return false
	return true


## Puts a line into a script file before line index at (0: the top).
static func insert_line_in_file(path: String, at: int, text: String) -> String:
	if not FileAccess.file_exists(path):
		return "%s is missing" % path.get_file()
	var whole := TextCodec.read_file(path)
	var eol := "\r\n" if whole.contains("\r\n") else "\n"
	var lines := whole.split(eol)
	lines.insert(clampi(at, 0, lines.size()), text)
	if TextCodec.write_file(path, eol.join(lines)) != OK:
		return "could not write " + path.get_file()
	return ""
