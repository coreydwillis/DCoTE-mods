## The Levels screen's Add menu: something new at a place in the level (a character spawn, a positional sound, a
## player teleport, a look-at, a walk-to, a named point or a glance point), written into the level's scripts the
## way the game's own scripts do it (LevelMade writes them), then shown as a script marker you can drag. What starts
## it (Happens) and a delay are set here, and can be changed later in the Inspector.
##
## A spawn is two new scripts in <level folder>/dcote/:
##   <Name>Spawn.hfs  CreateModel + AddCharacter + ActivateCharacter (what the game's level scripts do)
##   <Name>Start.hfs  the character's start script: its setup (copied from a character it should behave like, or
##                    a weapon), then TeleportToPosition to the point
## and one RunScript line that starts <Name>Spawn.hfs: in the level's main script (when the level starts) or at the
## top of a script that an event runs (when that event fires). The others are one new script each, started the same
## way. build puts new scripts into the level's bundle by itself.
extends ConfirmationDialog

const ScriptMarkers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")
const ModelPreview := preload("res://src/UI/MainScreens/LevelViewer/ModelPreview.gd")
const SoundPicker := preload("res://src/Classes/SoundPicker.gd")
const Links := preload("res://src/Classes/Links.gd")
const ScriptSnippets := preload("res://src/UI/MainScreens/ScriptEditor/ScriptSnippets.gd")
const WEAPONS := LevelMade.WEAPONS
const HEADER := LevelMade.HEADER

var viewer: Node
var kind := "spawn"           # a key of LevelMade.KINDS
var at_cm := Vector3.ZERO     # the point, in the game's centimetres
var level := ""
var prefill := {}             # settings to start from (Duplicate): LevelMade settings
var _work := ""
var _folder := ""             # src/scripts/01_house
var _name: LineEdit
var _model: ItemList
var _model_filter: LineEdit
var _other_levels: CheckBox
var _like: OptionButton
var _idle: OptionButton
var _hunt: CheckBox
var _immune: CheckBox
var _weapon: OptionButton
var _face: OptionButton       # Game's default, Toward the camera, An angle
var _face_deg: SpinBox
var _who: OptionButton
var _run: OptionButton
var _trigger: OptionButton
var _delay: SpinBox
var _sound := ""
var _sound_button: Button
var _range: SpinBox
var _volume: SpinBox
var _loop: CheckBox
var _time: SpinBox
var _record: Button
var _note: Label
var _event: OptionButton
var _line: LineEdit
var _events := []             # [title, line] of ScriptSnippets.EVENTS
var _preview: ModelPreview
var _models := []             # [label, class, variant, id ("c3"), made by the level's scripts]
var _others := []             # characters only other levels have: [label, class, variant, [archives], id in the first]
var _shown := []              # per row of _model: an index into _models, -2 - an index into _others, or -1 (a note)
var _other := -1              # the other level's character picked (an index into _others): OK copies it in first
var _pick_note: Label         # under the list: why another level's character can't be added
static var _all_out := ""     # model list --all, read once (it reads every level's archive: slow) when first asked
static var _all_reading := false
var _chosen := -1             # the index into _models chosen
var _likes := []              # [label, start script rel]
var _like_models := []        # per _likes: the "class/variant" (from 0) that character is made with, or ""
var _whos := []               # [name, start script rel]
var _starts := []             # [label, "level" | "script", rel]


## Opens the dialog over the viewer for a new thing of a kind (a key of LevelMade.KINDS) at a point (game
## centimetres), its fields filled from settings when given (Duplicate).
static func open(v: Node, what: String, point_cm: Vector3, settings := {}) -> ConfirmationDialog:
	var d := new()
	d.viewer = v
	d.kind = what
	d.at_cm = point_cm
	d.level = v.level
	d.prefill = settings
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
	_folder = LevelMade.level_folder(_work, level)
	if _folder == "":
		Global.log_error("No script folder of %s in the project: reset the scripts (Project > Reset Scripts to the Game's)." % level)
		queue_free()
		return
	title = "New: " + String(LevelMade.KINDS[kind][0]).trim_suffix(" Here...")
	ok_button_text = "Add to Level"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var where := Label.new()
	where.text = "%s. At %s, %s, %s m (the game's X, Y and Z), in %s. You can drag the marker afterwards." % [
		LevelMade.KINDS[kind][1], _m(at_cm.x), _m(at_cm.y), _m(at_cm.z), level]
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(where)
	box.add_child(grid)
	match kind:
		"spawn":
			_name = _row(grid, "Name", LineEdit.new(), "The character's name: what GetCharacterByName and the scripts call it") as LineEdit
			_name.text = "Visitor"
			var pick := VBoxContainer.new()
			var filter_row := HBoxContainer.new()
			_model_filter = LineEdit.new()
			_model_filter.placeholder_text = "Filter by name, class or level"
			_model_filter.clear_button_enabled = true
			_model_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_model_filter.text_changed.connect(func(_t: String) -> void: _fill_models())
			filter_row.add_child(_model_filter)
			_other_levels = CheckBox.new()
			_other_levels.text = "Other Levels"
			_other_levels.tooltip_text = "Also list the characters of the other levels. Picking one copies its body into this level's mods copies first (dcotemod character copy), with the animations of a character of this level that has its skeleton"
			_other_levels.toggled.connect(func(on: bool) -> void:
				if on:
					_read_all_models()
				_fill_models())
			filter_row.add_child(_other_levels)
			pick.add_child(filter_row)
			_model = ItemList.new()
			_model.custom_minimum_size.y = 140
			_model.add_item("(reading the level...)", null, false)
			_model.item_selected.connect(_on_model_picked)
			pick.add_child(_model)
			_pick_note = Label.new()
			_pick_note.theme_type_variation = &"DimLabel"
			_pick_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_pick_note.custom_minimum_size.x = 420
			_pick_note.visible = false
			pick.add_child(_pick_note)
			_row(grid, "Character", pick, "Which of the level's character models: only models this level loads can be spawned in it")
			_like = _row(grid, "Behaves like", OptionButton.new(), "A character with a numbered script folder of its own (Police1) is copied whole, as the next free number (Police7): its folder of scripts is copied with every name in it changed to the new one, it starts where you clicked, and it is added in the level's script right after the one it copies, the way the game adds its own. Name and Weapon are then not used.\nOthers: copies the setup lines (status values, weapons, the behaviour scripts it starts). Their walks, waits and cutscene lines are not copied") as OptionButton
			_like.add_item("(nobody: just stands there)")
			_likes = [["", ""]]
			_like_models = [""]
			var made_with := LevelMade.character_models(_work, level)
			for c: Array in LevelMade.characters(_work, level):
				_likes.append(["%s (%s)" % [c[0], String(c[1]).get_file().get_basename()], c[1]])
				_like_models.append(String(made_with.get(LevelMade.script_name(String(c[1])).replace("\\", "/").to_lower(), "")))
			for l: Array in _likes.slice(1):
				_like.add_item(l[0])
			# the character chosen sets it (Rebecca behaves like Rebecca): see _match_like
			_idle = _row(grid, "Scripts", OptionButton.new(), "Idle: a clean character that only stands where you put it. It gets the name text, stats and weapons of the one it behaves like, but none of its behaviour scripts or event answers, so no script of the game's moves or talks to it.\nIts own: it also runs the behaviour scripts of the one it behaves like (a numbered one, such as Police1, is copied whole as Police7)") as OptionButton
			_idle.add_item("Idle: stands there, no scripts of the game's")
			_idle.add_item("Its own: behaves like the one chosen")
			_hunt = CheckBox.new()
			_hunt.text = "Hunts the Player"
			_hunt.tooltip_text = "It turns on the player, sees far, keeps track of them and attacks until one of them dies, as the game's own scripts turn the marines on Jack. A character with no weapon fights with its hands, if its body can. Give it a weapon above"
			_immune = CheckBox.new()
			_immune.text = "Can't Be Hurt"
			_immune.tooltip_text = "The player's attacks don't hurt it (Hittable 0, as the game sets it for characters in its scenes)"
			var checks := HBoxContainer.new()
			checks.add_theme_constant_override("separation", 16)
			checks.add_child(_hunt)
			checks.add_child(_immune)
			_row(grid, "Changes", checks, "")
			_weapon = _row(grid, "Weapon", OptionButton.new(), "Given with AddWeapon and SelectWeapon") as OptionButton
			for w: String in WEAPONS:
				_weapon.add_item(w if w != "" else "(none, or the one it behaves like has)")
			var face_row := HBoxContainer.new()
			_face = OptionButton.new()
			for t: String in ["Game's default", "Toward the camera", "An angle"]:
				_face.add_item(t)
			_face_deg = SpinBox.new()
			_face_deg.min_value = 0
			_face_deg.max_value = 359
			_face_deg.step = 1
			_face_deg.suffix = "°"
			_face_deg.tooltip_text = "0 is the level's +Y (the green axis), 90 is +X (the red axis)"
			_face_deg.value = viewer.camera_face_deg(at_cm)
			_face_deg.visible = false
			_face.item_selected.connect(func(i: int) -> void: _face_deg.visible = i == 2)
			face_row.add_child(_face)
			face_row.add_child(_face_deg)
			_row(grid, "Faces", face_row, "Which way it looks when it appears: a PointAtLocation(Me, point, 0.5F, 2) line toward a point 1 m ahead. The arrow on its marker shows it, and the Inspector can change it later. Game's default writes no line. Not used for a full copy (Police7), which keeps the facing of the one it copies")
			viewer.editor._run(PackedStringArray(["model", "list", level]) + Global.game_args(), _on_models)
		"sound":
			var row := HBoxContainer.new()
			_sound_button = Button.new()
			_sound_button.text = "Choose a Sound..."
			_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_sound_button.pressed.connect(func() -> void: SoundPicker.pick(self, _set_sound, _sound, level))
			row.add_child(_sound_button)
			var play := Button.new()
			play.icon = preload("res://assets/graphics/icons/godot/Play.svg")
			play.tooltip_text = "Play it"
			play.pressed.connect(func() -> void: if _sound != "": Global.play_sound(_sound))
			row.add_child(play)
			_row(grid, "Sound", row, "")
			_range = _spin(grid, "Heard within", 1, 500, 1, 50, "m", "How far away it can be heard, in metres (the script has centimetres)")
			_volume = _spin(grid, "Volume", 0.05, 1, 0.05, 1, "", "1 is the sound's own loudness, and the most: the game's scripts never go above 1, and a sound above it is not heard")
			_loop = CheckBox.new()
			_loop.text = "Loop"
			_loop.tooltip_text = "Play it over and over until a script stops it. The Inspector shows the line that stops it under Stop With"
			_row(grid, "Repeat", _loop, "")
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
		"look":
			_time = _spin(grid, "Turn time", 0, 10, 0.1, 0, "s", "How long the view takes to turn (the game's scripts use 0 to 2)")
		"path":
			_who = _row(grid, "Who", OptionButton.new(), "A character of this level (by the name its script gives it). It must be in the level when this runs") as OptionButton
			_whos = LevelMade.characters(_work, level)
			for c: Array in _whos:
				_who.add_item(c[0])
			if _whos.is_empty():
				_who.add_item("(no characters in this level's scripts)")
				_who.disabled = true
			_run = _row(grid, "How", OptionButton.new(), "Walks or runs there (the last value of MoveToPositionEx)") as OptionButton
			_run.add_item("Walks")
			_run.add_item("Runs")
		"stored", "glance":
			_name = _row(grid, "Name", LineEdit.new(), "The name scripts use for it" + (": D_GetGlobalPoint(\"Name\") gives the point" if kind == "stored" else "")) as LineEdit
			_name.text = "MyPoint" if kind == "stored" else "MyGlance"
			if kind == "glance":
				_range = _spin(grid, "Noticed within", 0.5, 50, 0.5, 4, "m", "How near a character must come to glance at it (the game's scripts mostly use 4 m)")
				_time = _spin(grid, "Strength", 0, 1, 0.05, 0.7, "", "The game's scripts mostly use 0.7")
		"event":
			_event = _row(grid, "Event", OptionButton.new(), "What happens: the common events of the Scripts screen (Edit > Insert Common Event)") as OptionButton
			for e: Array in ScriptSnippets.EVENTS:
				if e.size() >= 5:
					_events.append([e[0], String(e[4][0])])
					_event.add_item(e[0])
					_event.set_item_tooltip(_event.item_count - 1, e[1])
			_line = _row(grid, "Script line", LineEdit.new(), "The line the script runs: change its numbers or names (an item, a door) here") as LineEdit
			_line.text = _events[0][1]
			_line.custom_minimum_size.x = 360
			_event.item_selected.connect(func(i: int) -> void: _line.text = _events[i][1])
			_range = _spin(grid, "Player within", 0, 100, 0.5, 3, "m", "It happens when the player comes this close to the point (0: at once, when Happens starts it)")
	_trigger = _row(grid, "Happens", OptionButton.new(), "What makes it happen: the level starting, or an event the level's scripts already answer (a spot the player walks into, a door, a death, the end of a cutscene)") as OptionButton
	_starts = LevelMade.starts(_work, level, _folder)
	for s: Array in _starts:
		_trigger.add_item(s[0])
	_delay = _spin(grid, "After", 0, 600, 0.1, 0, "s", "A wait before it happens, in seconds (a Wait line at the top of its script)")
	_note = Label.new()
	_note.theme_type_variation = &"DimLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 420
	_note.text = ("Add to Level makes it happen through the level's scripts: it writes new scripts in %s/dcote and adds one RunScript line to the script you pick under Happens. Build puts them into the level's bundle. Pick its marker afterwards to change these settings in the Inspector, or to remove it." % _folder.trim_prefix("src/"))
	box.add_child(_note)
	var wide := kind == "spawn"
	if wide:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.add_child(box)
		_preview = ModelPreview.new()
		_preview.custom_minimum_size = Vector2(380, 380)
		h.add_child(_preview)
		add_child(h)
	else:
		add_child(box)
	_apply_prefill()
	var scale := get_tree().root.content_scale_factor
	content_scale_factor = scale
	popup_centered(Vector2i(Vector2(1180 if wide else 860, 0) * scale))
	get_ok_button().disabled = (kind == "sound" and _sound == "") or (kind == "path" and _whos.is_empty())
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


func _spin(grid: GridContainer, text: String, lo: float, hi: float, step: float, value: float, suffix: String, tip: String) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.suffix = suffix
	return _row(grid, text, s, tip) as SpinBox


static func _m(cm: float) -> String:
	return "%.2f" % (cm / 100.0)


## Fills the fields from the settings given (Duplicate), a new name for one that has a name.
func _apply_prefill() -> void:
	var s := prefill
	if s.is_empty():
		return
	if _name and s.has("name"):
		_name.text = _next_name(String(s["name"]))
	if _like and s.has("like"):
		for i in _likes.size():
			if String(_likes[i][1]).to_lower() == String(s["like"]).to_lower():
				_like.select(i)
	if _idle:
		_idle.select(0 if String(s.get("idle", "0")) == "1" else 1)
	if _hunt:
		_hunt.button_pressed = String(s.get("hunt", "0")) == "1"
		_immune.button_pressed = String(s.get("immune", "0")) == "1"
	if _weapon and s.has("weapon"):
		_weapon.select(maxi(WEAPONS.find(String(s["weapon"])), 0))
	if _face and String(s.get("face", "")).is_valid_float():
		_face.select(2)
		_face_deg.value = fposmod(float(s["face"]), 360.0)
		_face_deg.visible = true
	if String(s.get("sound", "")) != "" and _sound_button:
		_set_sound(String(s["sound"]))
	if _range and s.has("range"):
		_range.value = float(s["range"])
	if _volume and s.has("volume"):
		_volume.value = float(s["volume"])
	if _loop:
		_loop.button_pressed = String(s.get("loop", "0")) == "1"
	if _time and s.has("time"):
		_time.value = float(s["time"])
	if _who and s.has("who"):
		for i in _whos.size():
			if String(_whos[i][0]).to_lower() == String(s["who"]).to_lower():
				_who.select(i)
	if _run and s.has("run"):
		_run.select(1 if s["run"] == "1" else 0)
	if _line and s.has("line"):
		_line.text = String(s["line"])
		for i in _events.size():
			if String(_events[i][1]).get_slice("(", 0) == String(s["line"]).strip_edges().get_slice("(", 0):
				_event.select(i)
	if s.has("target"):
		for i in _starts.size():
			if String(_starts[i][2]).to_lower() == String(s["target"]).to_lower():
				_trigger.select(i)
	if s.has("delay"):
		_delay.value = float(s["delay"])


## "Visitor" -> "Visitor2", "Visitor2" -> "Visitor3".
static func _next_name(n: String) -> String:
	var m := RegEx.create_from_string("^(.*?)(\\d+)$").search(n)
	return "%s%d" % [m.get_string(1), int(m.get_string(2)) + 1] if m else n + "2"


func _set_sound(rel: String) -> void:
	_sound = rel
	var plays := SoundPicker.plays_in(rel, level)
	_sound_button.text = rel if plays else "%s  (not in this level's sound bank: silent here)" % rel
	_sound_button.tooltip_text = "" if plays else SoundPicker.NOT_HERE % SoundPicker.level_bank(level)
	_record.disabled = false
	get_ok_button().disabled = false


func _on_models(code: int, out: String) -> void:
	if not is_instance_valid(_model):
		return
	_model.clear()
	_models.clear()
	_shown.clear()
	_chosen = -1
	var rx := RegEx.create_from_string("^(c\\d+)\\s+(.+?)\\s{2}.*class (\\d+) variant (\\d+)")
	for l in out.split("\n", false):
		var m := rx.search(l.strip_edges())
		if m and int(m.get_string(3)) > 0:
			_models.append([m.get_string(2), int(m.get_string(3)), int(m.get_string(4)), m.get_string(1)])
	if code != 0 or _models.is_empty():
		_model.add_item("(no characters in this level)", null, false)
		get_ok_button().disabled = true
		if _preview:
			_preview.show_text("No characters in this level")
		return
	# the models the level's scripts make come first; one they never make (often the player's own) may not work
	var made := LevelMade.classes_made(_work, level)
	for c: Array in _models:
		c.append(made.has("%d/%d" % [c[1], maxi(int(c[2]) - 1, 0)]))
	var first := _models.filter(func(c: Array) -> bool: return c[4])
	_models = first + _models.filter(func(c: Array) -> bool: return not c[4])
	_chosen = 0
	var want: Array = prefill.get("model", [])
	if want.size() >= 3:
		for i in _models.size():
			if int(_models[i][1]) == int(want[1]) and int(_models[i][2]) == int(want[2]):
				_chosen = i
	_fill_models()
	if prefill.is_empty():
		_match_like()
	_show_model()
	if _all_out != "":
		_on_all_models(0, _all_out)


## Other Levels: every level's characters, read once for all dialogs and only when asked, so the slow read never
## holds up what the Levels screen runs after adding (the marker and its model).
func _read_all_models() -> void:
	if _all_out != "":
		_on_all_models(0, _all_out)
		return
	if _all_reading:
		return
	_all_reading = true
	if _preview:
		_preview.show_text("Reading the other levels' characters...")
	viewer.editor._run(PackedStringArray(["model", "list", "--all"]) + Global.game_args(), _on_all_models)


## The characters of every level (model list --all): the ones this level's archive lacks go to _others.
func _on_all_models(code: int, out: String) -> void:
	_all_reading = false
	if code == 0 and out != "":
		_all_out = out
	if code != 0 or not is_instance_valid(_model) or _models.is_empty():
		return
	var here := {}
	for c: Array in _models:
		here["%d/%d" % [c[1], c[2]]] = true
	var by := {}
	var rx := RegEx.create_from_string("^(c\\d+)\\s+(.+?)\\s{2}.*class (\\d+) variant (\\d+)")
	for l in out.split("\n", false):
		var tab := l.find("\t")
		if tab < 0:
			continue
		var m := rx.search(l.substr(tab + 1).strip_edges())
		if m == null or int(m.get_string(3)) <= 0:
			continue
		var key := "%s/%s" % [m.get_string(3), m.get_string(4)]
		if here.has(key):
			continue
		if not by.has(key):
			by[key] = [m.get_string(2), int(m.get_string(3)), int(m.get_string(4)), [], m.get_string(1)]
		by[key][3].append(l.left(tab))
	_others = by.values()
	_others.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).naturalnocasecmp_to(b[0]) < 0)
	_fill_models()
	_show_model()


## The rows of the character list: this level's characters, then (Other Levels) the other levels', each kept when it
## has the filter's words in its name, class or levels.
func _fill_models() -> void:
	if _models.is_empty():
		return
	_model.clear()
	_shown.clear()
	var words := _model_filter.text.strip_edges().to_lower().split(" ", false)
	var fits := func(t: String) -> bool:
		var low := t.to_lower()
		for w in words:
			if not low.contains(w):
				return false
		return true
	var first := -1
	var chosen_shown := false
	for i in _models.size():
		var c: Array = _models[i]
		var text := "%s  (class %d)%s" % [c[0], c[1], "" if c[4] else "  - never spawned by the level's scripts: may not work"]
		if not fits.call(text):
			continue
		if first < 0:
			first = i
		chosen_shown = chosen_shown or i == _chosen
		_model.add_item(text)
		_shown.append(i)
		if not c[4]:
			_model.set_item_tooltip(_model.item_count - 1, "The level's scripts never make a character of this model (it may be the player's own, or one the level only shows): spawning it may fail or freeze the game")
		if i == _chosen:
			_model.select(_model.item_count - 1)
	var others_shown := 0
	if _other_levels.button_pressed:
		for oi in _others.size():
			var o: Array = _others[oi]
			var levels := ", ".join((o[3] as Array).slice(0, 3)) + (", ..." if (o[3] as Array).size() > 3 else "")
			var text := "%s  (class %d, only in %s)" % [o[0], o[1], levels]
			if not fits.call(text + " " + " ".join(o[3])):
				continue
			# dimmed: picking one copies its body into this level first
			_model.add_item(text)
			_model.set_item_custom_fg_color(_model.item_count - 1, Color(1, 1, 1, 0.45))
			_model.set_item_tooltip(_model.item_count - 1, "Only in %s: OK copies its body into this level first" % ", ".join(o[3]))
			if oi == _other:
				_model.select(_model.item_count - 1)
			_shown.append(-2 - oi)
			others_shown += 1
	if _model.item_count == 0:
		_model.add_item("(no character fits the filter)", null, false)
		_shown.append(-1)
	# the character chosen is always one the list shows: the first that fits when the filter hid it
	if _other >= 0:
		pass   # an other level's character stays picked
	elif not chosen_shown and first >= 0:
		_chosen = first
		_model.select(_shown.find(first))
		_match_like()
		_show_model()
	elif first < 0:
		_chosen = -1
		if _preview:
			_preview.show_text("None of this level's characters fits the filter" if others_shown == 0 else "Pick a character to see it")
	if _other < 0:
		_set_pick_note("" if first >= 0 or others_shown == 0 else "Only other levels have the dimmed characters. Picking one copies its body into %s first." % level)
	get_ok_button().disabled = _chosen < 0 and _other < 0


func _on_model_picked(row: int) -> void:
	if row < 0 or row >= _shown.size() or int(_shown[row]) == -1:
		return
	var k := int(_shown[row])
	if k <= -2:   # another level's: its body from that level's archive, copied into this level on OK
		var o: Array = _others[-2 - k]
		_other = -2 - k
		get_ok_button().disabled = false
		if _preview:
			_preview.show_model(String(o[3][0]), String(o[4]), viewer.editor._run)
		_set_pick_note("%s is only in %s. OK copies its body into %s's mods copies first, with the animations of a character here that has its skeleton (dcotemod character copy), then adds the spawn. Not tested in the game for every character yet." % [o[0], ", ".join(o[3]), level])
		_check_fit(-2 - k)
		return
	_other = -1
	_chosen = k
	get_ok_button().disabled = false
	_set_pick_note("")
	_match_like()
	_show_model()


## Whether a character of this level can lend the other level's character animations (dcotemod character donors):
## a Deep One takes only a Deep One's, so a level without one can't take it. Until the answer, OK stays as it was.
func _check_fit(oi: int) -> void:
	var o: Array = _others[oi]
	var from := String(o[3][0])
	var body := "%d:%d" % [o[1], o[2]]
	viewer.editor._run(PackedStringArray(["character", "donors", from, body, level, "--json"]), func(code: int, out: String) -> void:
		if not is_instance_valid(self) or _other != oi or code != 0:
			return
		var j: Variant = JSON.parse_string(out.substr(out.find("{")))
		if typeof(j) != TYPE_DICTIONARY or (j.get("levels", []) as Array).is_empty():
			return
		for b: Dictionary in (j["levels"][0] as Dictionary).get("bodies", []):
			if b.get("same_bones", false) and b.get("same_kind", true):
				return
		get_ok_button().disabled = true
		_set_pick_note("%s can't come into %s yet: it is a %s, and no character here moves like one, so none can lend it animations the game can draw it with. Pick it in a level that has a %s." % [o[0], level, String(j.get("kind", "body of another kind")), String(j.get("kind", "body of its kind"))]))


func _set_pick_note(t: String) -> void:
	if _pick_note:
		_pick_note.text = t
		_pick_note.visible = t != ""


## Choose a matching character's behavior, or clear the selection from the previous model.
func _match_like() -> void:
	if _like == null or _chosen < 0 or _chosen >= _models.size():
		return
	var c: Array = _models[_chosen]
	var key := "%d/%d" % [c[1], maxi(int(c[2]) - 1, 0)]
	_like.select(0)
	for i in range(1, _like_models.size()):
		if String(_like_models[i]) == key:
			_like.select(i)
			return


func _show_model() -> void:
	if _preview == null or _chosen < 0 or _chosen >= _models.size():
		return
	var c: Array = _models[_chosen]
	_preview.show_model(level, c[3], viewer.editor._run)


## The settings of what the dialog says: LevelMade settings.
func settings() -> Dictionary:
	var s := {"kind": kind}
	match kind:
		"spawn":
			var c: Array = _models[_chosen] if _other < 0 else _others[_other]
			var shown := _name.text.strip_edges().replace("\"", "")
			s["name"] = shown if shown != "" else "Visitor"
			s["model"] = [c[0], str(c[1]), str(c[2])]
			s["like"] = _likes[_like.selected][1]
			s["idle"] = "1" if _idle.selected == 0 else "0"
			s["hunt"] = "1" if _hunt.button_pressed else "0"
			s["immune"] = "1" if _immune.button_pressed else "0"
			s["weapon"] = WEAPONS[_weapon.selected]
			match _face.selected:
				1:
					s["face"] = ScriptMarkers._num(roundf(viewer.camera_face_deg(at_cm)))
				2:
					s["face"] = ScriptMarkers._num(fposmod(_face_deg.value, 360.0))
		"sound":
			s["sound"] = _sound
			s["range"] = ScriptMarkers._num(_range.value)
			s["volume"] = ScriptMarkers._num(_volume.value)
			s["loop"] = "1" if _loop.button_pressed else "0"
		"look":
			s["time"] = ScriptMarkers._num(_time.value)
		"path":
			s["who"] = _whos[_who.selected][0]
			s["run"] = "1" if _run.selected == 1 else "0"
		"stored", "glance":
			var n := _name.text.strip_edges().replace("\"", "")
			s["name"] = n if n != "" else ("MyPoint" if kind == "stored" else "MyGlance")
			if kind == "glance":
				s["range"] = ScriptMarkers._num(_range.value)
				s["time"] = ScriptMarkers._num(_time.value)
		"event":
			s["line"] = _line.text.strip_edges()
			s["range"] = ScriptMarkers._num(_range.value)
	var st: Array = _starts[_trigger.selected]
	s["target"] = st[2]
	s["when"] = st[1]
	s["delay"] = ScriptMarkers._num(_delay.value)
	return s


func _write() -> void:
	if kind == "spawn" and _other >= 0 and _other < _others.size():
		_copy_then_add()
		return
	if kind == "spawn" and (_chosen < 0 or _chosen >= _models.size()):
		return
	if kind == "sound" and _sound == "":
		return
	if kind == "path" and _whos.is_empty():
		return
	add_now(viewer, settings(), at_cm)
	queue_free()


## Writes a thing with these settings at a point (cm) and shows its marker. Returns the scripts made.
static func add_now(v: Node, s: Dictionary, at: Vector3) -> Array:
	var r := LevelMade.add(Global.work_dir(), v.level, s, at)
	if r.has("error"):
		Global.log_error(String(r["error"]))
		if not r.has("made"):
			return []
	var made: Array = r.get("made", [])
	if r.has("target"):
		Global.log_message("Added: %s. New script(s) %s; started from %s, line %d. Build to try it in the game." % [
			LevelMade.describe(s), ", ".join(made.map(func(x: String) -> String: return x.get_file())), String(r["target"]).get_file(), r["line"]], Global.LogKind.SCRIPT)
	v.set("_select_near", at)
	v.call("scripts_added", made, r.get("target", ""), r.get("line", 0))   # waits for the script status, which this refresh brings
	Global.refresh_script_status()
	return made


## Puts a line into a script file before line index at (0: the top).
static func insert_line_in_file(path: String, at: int, text: String) -> String:
	return LevelMade.insert_line_in_file(path, at, text)


## An other level's character: copy its body into this level (dcotemod character copy, the donor of its animations
## picked by the tool), then add the spawn. The dialog is hidden meanwhile and goes when it is done.
func _copy_then_add() -> void:
	var o: Array = _others[_other]
	var s := settings()
	var at := at_cm
	var v := viewer
	var from := String(o[3][0])
	var body := "%d:%d" % [o[1], o[2]]
	Global.log_message("Copying %s (%s) from %s into %s..." % [o[0], body, from, level])
	v.editor._run(PackedStringArray(["character", "copy", from, body, level, "--donor", "auto"]), func(code: int, out: String) -> void:
		if code != 0:
			Global.log_error("Could not copy %s into %s: %s" % [o[0], level, out.strip_edges()])
		else:
			Global.log_message(out.strip_edges(), Global.LogKind.SUCCESS)
			_all_out = ""   # the level now holds the body
			add_now(v, s, at)
		queue_free())
