## The bar under the code that knows what the caret's line is about and links to it: a point (show it in its
## level), a sound (play it, show it in Sounds, choose another from a searchable list), a character (open it), a
## script (open it) and a line of text (open it in Text). links_of() reads a whole script for the Inspector.
extends HBoxContainer

const Links := preload("res://src/Classes/Links.gd")
const Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")
const SoundPicker := preload("res://src/Classes/SoundPicker.gd")
const LoreDb := preload("res://src/Classes/LoreDb.gd")

static var _rx_string := RegEx.create_from_string("\"([^\"]*)\"")
static var _rx_ident := RegEx.create_from_string("\\b([A-Za-z_]\\w*)\\b")
static var _rx_say := RegEx.create_from_string("(\\w*Say\\w*)\\s*\\(([^()]*)\\)")
static var _rx_char := RegEx.create_from_string("(?:GetCharacterByName|AddCharacter|D_GetCharacterByName)\\s*\\(\\s*\"([^\"]+)\"")

var editor: Node        # the Scripts screen
var _label: Label
var _timer: Timer


func _ready() -> void:
	add_to_group("script_context")
	add_theme_constant_override("separation", 4)
	_label = Label.new()
	_label.theme_type_variation = &"DimLabel"
	_label.text = "Line links:"
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = 0.12
	_timer.timeout.connect(refresh)
	add_child(_timer)


## Called when the caret moves: the bar is rebuilt a moment later, not on every key.
func queue_refresh() -> void:
	_timer.start()


func refresh() -> void:
	for c in get_children():
		if c != _timer:
			c.queue_free()
	var ed: CodeEdit = editor._editor() if editor else null
	if ed == null:
		visible = false
		return
	var rel: String = editor.current
	var line := ed.get_caret_line()
	var text := ed.get_line(line)
	var items := line_links(text, ed.text, rel)
	visible = not items.is_empty()
	if items.is_empty():
		return
	var l := _label.duplicate() as Label
	add_child(l)
	for it: Array in items:
		var b := Button.new()
		b.text = it[0]
		b.tooltip_text = it[2]
		b.theme_type_variation = &"FlatButton"
		b.focus_mode = Control.FOCUS_NONE
		if it.size() > 3 and it[3] != null:
			b.icon = it[3]
		b.pressed.connect(it[1])
		add_child(b)
	var press := Global.cmd_arg("link")   # --link=<n>: press the n-th link of the first line shown (testing)
	if press.is_valid_int() and not _pressed_test and int(press) < items.size():
		_pressed_test = true
		(items[int(press)][1] as Callable).call()


var _pressed_test := false


## The links of one line: [[text, Callable, tooltip, icon], ...].
func line_links(text: String, whole: String, rel: String) -> Array:
	var r := []
	var ed: CodeEdit = editor._editor()
	var line := ed.get_caret_line()
	# a point made on this line, or a point variable used on it
	var m := Markers._rx_make.search(text)
	if m:
		var pos := Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3)))
		r.append(["Show Point in Level", Links.open_point.bind(rel, pos), "Opens %s in Levels with this point's marker picked, to see or drag it" % Markers.level_folder_of(rel)])
	else:
		for v in _point_vars(text, whole):
			r.append(["Show %s in Level" % v[0], Links.open_point.bind(rel, v[1]), "The point %s is made on line %d" % [v[0], v[2]]])
	# strings: sounds, scripts, characters
	var seen := {}
	for s in _rx_string.search_all(text):
		var sv := s.get_string(1)
		if seen.has(sv):
			continue
		seen[sv] = true
		var snd := Links.sound_rel(sv)
		if snd != "":
			var start := s.get_start(1)
			var end := s.get_end(1)
			r.append(["Play", func() -> void: Global.play_sound(snd), "Play " + snd, preload("res://assets/graphics/icons/godot/Play.svg")])
			r.append(["Show in Sounds", Links.open_sound.bind(snd), "Sounds, with %s picked: its description, replace or record it" % snd])
			r.append(["Choose Another Sound...", func() -> void: _choose_sound(line, start, end, snd), "Pick a sound from a searchable list; the name on this line is replaced"])
		elif sv.to_lower().ends_with(".hfs"):
			r.append(["Open %s" % sv.get_file(), func() -> void: Links.open_script_ref(sv), "Opens the script " + sv])
	for c in _rx_char.search_all(text):
		r.append(["Character %s" % c.get_string(1), Links.open_character.bind(c.get_string(1)), "The Characters screen: model, voice lines, scripts"])
	# names on the line that have a Lore page (a character, a place, a group)
	var said := PackedStringArray()
	for s in _rx_string.search_all(text):
		said.append(s.get_string(1).replace("_", " "))
	if not said.is_empty():
		for id: String in LoreDb.ids_in_text(" ".join(said)).slice(0, 3):
			var e := LoreDb.get_entry(id)
			r.append(["Wiki: %s" % e["title"], func() -> void:
				Global.main_screen_requested.emit("Lore")
				get_tree().call_group("lore_screen", "open", id), String(e.get("summary", "")) + "\nOpens it in Lore > Wiki"])
	# a line of text said or shown
	for sm in _rx_say.search_all(text):
		for a in sm.get_string(2).split(","):
			a = a.strip_edges()
			if a.is_valid_int() and int(a) > 0:
				# the words themselves, from the text tables, and editing them here
				var id := int(a)
				var ts := get_tree().get_first_node_in_group("text_screen") if is_inside_tree() else null
				var w: String = ts.words(id) if ts else ""
				if ts and w == "":
					ts.ensure_loaded()
				var shown := w.replace("\n", " ")
				if shown.length() > 40:
					shown = shown.left(38) + "..."
				r.append([("Text %s: \"%s\"" % [a, shown]) if w != "" else "Text %s" % a, Links.open_text.bind(id),
					(w + "\n\n" if w != "" else "") + "The Text screen, with line %s picked: edit its words, play its voice" % a])
				if w != "":
					r.append(["Edit Words", _edit_words.bind(id, w), "Change what line %s says, here (it goes into the text tables, as on the Text screen)" % a])
				break
	return r


## A small editor for a line's words: saved through the text tables (dcotemod text set), as the Text screen does.
func _edit_words(id: int, w: String) -> void:
	var d := ConfirmationDialog.new()
	d.title = "Text line %d" % id
	d.ok_button_text = "Save"
	var box := TextEdit.new()
	box.text = w
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.custom_minimum_size = Vector2(520, 140) * Global.ui_scale()
	d.add_child(box)
	add_child(d)
	d.confirmed.connect(func() -> void:
		if box.text.strip_edges() != "" and box.text.strip_edges() != w.strip_edges():
			Workflow.set_text(id, box.text, queue_refresh))
	d.visibility_changed.connect(func() -> void:
		if not d.visible:
			d.queue_free())
	d.popup_centered()
	box.grab_focus()


## Point variables a line uses (ptVar787 in TeleportToPosition(ptVar787)): [name, point (cm), line made], where the
## script makes them with MakePoint.
static func _point_vars(text: String, whole: String) -> Array:
	var r := []
	for im in _rx_ident.search_all(text):
		var v := im.get_string(1)
		if not v.begins_with("pt") and not v.to_lower().contains("point"):
			continue
		var rx := RegEx.create_from_string("(?m)^\\s*" + v + "\\s*=\\s*MakePoint\\(\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?\\s*,\\s*(-?[\\d.]+)F?")
		var m := rx.search(whole)
		if m:
			var ln := whole.substr(0, m.get_start()).count("\n") + 1
			r.append([v, Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))), ln])
	return r


func _choose_sound(line: int, start: int, end: int, current: String) -> void:
	SoundPicker.pick(self, func(rel: String) -> void:
		var ed: CodeEdit = editor._editor()
		var t := ed.get_line(line)
		if end > t.length():
			return
		var was := t.substr(start, end - start)
		# keep the script's way of writing it: "Sound/SFX/x.wav" or "Sound\sfx\x.wav"
		var new_name := Links.script_sound(rel)
		if was.contains("\\"):
			new_name = new_name.replace("/", "\\")
		ed.begin_complex_operation()
		ed.set_line(line, t.substr(0, start) + new_name + t.substr(end))
		ed.end_complex_operation()
		Global.log_message("Line %d now plays %s. Save and build to hear it in the game." % [line + 1, rel], Global.LogKind.SCRIPT)
		refresh(), current)


## Everything a script links to, for the Inspector: {points: [[name, pos, line]], sounds: [[rel, line]],
## characters: [name], scripts: [ref], texts: [id]}.
static func links_of(text: String) -> Dictionary:
	var points := []
	var sounds := []
	var chars := {}
	var scripts := {}
	var texts := {}
	var lines := text.split("\n")
	for i in lines.size():
		var l := lines[i]
		var pm := Markers._rx_point.search(l)
		if pm:
			points.append([pm.get_string(1), Vector3(float(pm.get_string(2)), float(pm.get_string(3)), float(pm.get_string(4))), i + 1])
		if l.contains("\""):
			for s in _rx_string.search_all(l):
				var v := s.get_string(1)
				var snd := Links.sound_rel(v)
				if snd != "":
					sounds.append([snd, i + 1])
				elif v.to_lower().ends_with(".hfs"):
					scripts[v] = i + 1
		for c in _rx_char.search_all(l):
			chars[c.get_string(1)] = i + 1
		if l.contains("Say"):
			for sm in _rx_say.search_all(l):
				for a in sm.get_string(2).split(","):
					a = a.strip_edges()
					if a.is_valid_int() and int(a) > 0:
						texts[int(a)] = i + 1
						break
	return {"points": points, "sounds": sounds, "characters": chars, "scripts": scripts, "texts": texts}
