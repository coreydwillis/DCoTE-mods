## Lore > Wiki: the game's story as a wiki, from LoreDb (the Studio's own write-ups, no game text). Each page links
## other pages, the character on the Characters screen, the level on the Levels screen, and the lines of your copy of
## the game's text that name it (the Text screen). Back and Forward go through the pages you read.
extends HSplitContainer

const LoreDb := preload("res://src/Classes/LoreDb.gd")
const Links := preload("res://src/Classes/Links.gd")
const TextureInfo := preload("res://src/Classes/TextureInfo.gd")
const MAX_TEXTURES := 14   # textures listed on a page
const ACCENT := Color("57a0ff")

var filter_edit: LineEdit
var type_option: OptionButton
var tree: Tree
var page: RichTextLabel
var back_button: Button
var forward_button: Button
var _current := ""
var _history: Array[String] = []
var _at := -1


func _ready() -> void:
	add_to_group("lore_screen")
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 230
	add_child(left)
	filter_edit = LineEdit.new()
	filter_edit.placeholder_text = "Search the lore"
	filter_edit.clear_button_enabled = true
	filter_edit.text_changed.connect(func(_t: String) -> void: _fill())
	left.add_child(filter_edit)
	type_option = OptionButton.new()
	type_option.add_item("Everything")
	type_option.set_item_metadata(0, "")
	for t: String in LoreDb.TYPES:
		type_option.add_item(LoreDb.TYPES[t][0])
		type_option.set_item_metadata(type_option.item_count - 1, t)
	type_option.item_selected.connect(func(_i: int) -> void: _fill())
	left.add_child(type_option)
	tree = Tree.new()
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.item_selected.connect(func() -> void:
		var it := tree.get_selected()
		if it and it.get_metadata(0) != null:
			open(String(it.get_metadata(0))))
	left.add_child(tree)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	var bar := HBoxContainer.new()
	right.add_child(bar)
	back_button = Button.new()
	back_button.text = "<  Back"
	back_button.tooltip_text = "The page you read before (Alt+Left)"
	back_button.pressed.connect(func() -> void: _go(_at - 1))
	bar.add_child(back_button)
	forward_button = Button.new()
	forward_button.text = "Forward  >"
	forward_button.tooltip_text = "Alt+Right"
	forward_button.pressed.connect(func() -> void: _go(_at + 1))
	bar.add_child(forward_button)
	var note := Label.new()
	note.text = "Blue words open another page"
	note.theme_type_variation = &"DimLabel"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.tooltip_text = "Written for the Studio in its own words: no game text is copied here. The game's own lines are a link away (In the game)"
	note.clip_text = true
	bar.add_child(note)
	page = RichTextLabel.new()
	page.bbcode_enabled = true
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.selection_enabled = true
	page.context_menu_enabled = true
	page.meta_underlined = false
	page.add_theme_constant_override("line_separation", 6)
	page.meta_clicked.connect(func(m: Variant) -> void: follow(String(m)))
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	margin.add_child(page)
	right.add_child(margin)
	_fill()
	var first := Global.cmd_arg("lore")   # --lore=<id or name> (testing)
	open(first if first != "" else "innsmouth")
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and _current != "":
			_inspect()
			_read_textures(false))


## Reads the texture scan (making it only when asked, or checking it when there is one), then shows the page again.
func _read_textures(make: bool) -> void:
	if TextureInfo.is_ready() and not make:
		return
	TextureInfo.ensure(func() -> void:
		if _current != "":
			_show(LoreDb.get_entry(_current)), make or TextureInfo.has_scan())


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and k.alt_pressed and is_visible_in_tree():
		if k.keycode == KEY_LEFT:
			_go(_at - 1)
		elif k.keycode == KEY_RIGHT:
			_go(_at + 1)


func _fill() -> void:
	tree.clear()
	var root := tree.create_item()
	var type := String(type_option.get_item_metadata(type_option.selected))
	var found := LoreDb.search(filter_edit.text, type)
	for t: String in LoreDb.TYPES:
		var of_type := found.filter(func(e: Dictionary) -> bool: return e["type"] == t)
		if of_type.is_empty():
			continue
		var g := tree.create_item(root)
		g.set_text(0, "%s (%d)" % [LoreDb.TYPES[t][0], of_type.size()])
		g.set_selectable(0, false)
		g.set_custom_color(0, Color(1, 1, 1, 0.6))
		of_type.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["title"]).naturalnocasecmp_to(b["title"]) < 0 if t != "level" else String(a.get("levels", [""])[0]).naturalnocasecmp_to(b.get("levels", [""])[0]) < 0)
		for e: Dictionary in of_type:
			var it := tree.create_item(g)
			it.set_text(0, e["title"] + ("  (stub)" if e.get("stub", false) else ""))
			it.set_tooltip_text(0, e.get("summary", ""))
			it.set_metadata(0, e["id"])
			if e["id"] == _current:
				it.select(0)


## Opens a page by id or by any of its names (Characters and Levels link here by name).
func open(what: String, remember := true) -> void:
	var e := LoreDb.get_entry(what)
	if e.is_empty():
		e = LoreDb.find(what)
	if e.is_empty():
		return
	_current = e["id"]
	if remember:
		_history.resize(_at + 1)
		if _history.is_empty() or _history.back() != _current:
			_history.append(_current)
		_at = _history.size() - 1
	_show(e)
	_select_in_tree()
	_inspect()


func _go(i: int) -> void:
	if i < 0 or i >= _history.size():
		return
	_at = i
	open(_history[i], false)


func _select_in_tree() -> void:
	var it := tree.get_root().get_first_child() if tree.get_root() else null
	while it:
		var c := it.get_first_child()
		while c:
			if c.get_metadata(0) == _current:
				c.select(0)
				tree.scroll_to_item(c)
				return
			c = c.get_next()
		it = it.get_next()


func _show(e: Dictionary) -> void:
	back_button.disabled = _at <= 0
	forward_button.disabled = _at >= _history.size() - 1
	var b := "[font_size=26]%s[/font_size]\n" % e["title"]
	b += "[color=#ffffff99]%s%s[/color]\n\n" % [String(e["type"]).capitalize(), "  ·  little written yet" if e.get("stub", false) else ""]
	b += "[i]%s[/i]\n\n" % e.get("summary", "")
	for para: String in LoreDb.body_bbcode(e).split("\n\n"):
		b += para + "\n\n"
	# where it is in the game
	var game := PackedStringArray()
	if String(e.get("character", "")) != "":
		game.append("[url=char:%s]%s on the Characters screen[/url]" % [e["character"], e["character"]])
	for l: String in e.get("levels", []):
		game.append("[url=level:%s]%s in the Levels screen[/url]" % [l, l])
	game.append("[url=text:%s]Lines of the game's text that name %s[/url]" % [_text_words(e), _text_words(e)])
	b += "[font_size=18]In the game[/font_size]\n" + "\n".join(Array(game).map(func(s: String) -> String: return "  •  " + s)) + "\n\n"
	b += _textures_bbcode(e)
	var from := LoreDb.linked_from(e["id"])
	if not from.is_empty():
		b += "[font_size=18]Pages that link here[/font_size]\n" + "  ·  ".join(from.map(func(x: Dictionary) -> String: return "[url=lore:%s]%s[/url]" % [x["id"], x["title"]])) + "\n"
	page.text = b.replace("[url=", "[color=#%s][url=" % ACCENT.to_html(false)).replace("[/url]", "[/url][/color]")
	page.scroll_to_line(0)
	if Global.cmd_arg("lore-dump") != "":   # --lore-dump=<file>: the page's BBCode, for testing
		var f := FileAccess.open(Global.cmd_arg("lore-dump"), FileAccess.WRITE)
		if f:
			f.store_string(b)


## The textures that show something of this page (from the project's notes and the writing read on them), each a
## link to the Textures screen.
func _textures_bbcode(e: Dictionary) -> String:
	var head := "[font_size=18]On textures[/font_size]\n"
	if not TextureInfo.is_ready():
		return head + "  •  [url=scan:]Read the game's textures for writing and signs[/url] (once, about a minute)\n\n"
	var all := TextureInfo.textures_of_lore(e["id"])
	if all.is_empty():
		return ""
	# one row per picture: the same sign is copied into many levels
	var seen := {}
	var rows := PackedStringArray()
	var more := 0
	for t: Array in all:
		var rel: String = t[0]
		var id: int = t[1]
		var what := TextureInfo.label(rel, id)
		var key := what if what != "" else TextureInfo.writing(rel, id)
		if seen.has(key):
			continue
		seen[key] = true
		if rows.size() >= MAX_TEXTURES:
			more += 1
			continue
		var where := rel.get_slice("\\", 1) if rel.begins_with("Backgrounds") else rel.get_file().get_basename().get_basename()
		var shown := what if what != "" else "Writing: " + TextureInfo.writing(rel, id).replace("\n", " / ").left(60)
		rows.append("  •  [url=tex:%s|%d]%s[/url]  [color=#ffffff88](%s, texture %d)[/color]" % [rel, id, shown.replace("[", "(").replace("]", ")"), where, id])
	return head + "\n".join(rows) + ("\n  •  and %d more" % more if more > 0 else "") + "\n\n"


## The words to look for in the game's text: the plainest name (a character's own, else the title without notes).
static func _text_words(e: Dictionary) -> String:
	var t := String(e["title"])
	if t.contains(" ("):
		t = t.left(t.find(" ("))
	return t.trim_prefix("The ")


## A link in a page: another page, a character, a level or a search of the game's text.
func follow(link: String) -> void:
	var kind := link.get_slice(":", 0)
	var arg := link.substr(kind.length() + 1)
	match kind:
		"lore":
			open(arg)
		"char":
			Links.open_character(arg)
		"level":
			Global.main_screen_requested.emit("Levels")
			get_tree().call_group("levels_screen", "open_level", arg)
		"text":
			Global.main_screen_requested.emit("Text")
			get_tree().call_group("text_screen", "search", arg)
		"tex":
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_texture", arg.get_slice("|", 0), int(arg.get_slice("|", 1)))
		"scan":
			_read_textures(true)


func _inspect() -> void:
	var e := LoreDb.get_entry(_current)
	if e.is_empty() or not is_visible_in_tree():
		return
	var rows := [["Kind", String(e["type"]).capitalize()]]
	if not (e.get("aliases", []) as Array).is_empty():
		rows.append(["Also called", ", ".join(e["aliases"])])
	if String(e.get("character", "")) != "":
		rows.append(["Character", e["character"]])
	if not (e.get("levels", []) as Array).is_empty():
		rows.append(["Level files", ", ".join(e["levels"])])
	var buttons := []
	if String(e.get("character", "")) != "":
		buttons.append(["Open in Characters", func() -> void: follow("char:" + String(e["character"])), "Its model, levels, textures, voice lines and scripts"])
	for l: String in e.get("levels", []):
		buttons.append(["Open %s" % l, func() -> void: follow("level:" + l), "In the Levels screen"])
	buttons.append(["Find in the Game's Text", func() -> void: follow("text:" + _text_words(e)), "The lines of your copy of the game's text that name it"])
	Global.inspect_info({"title": e["title"], "sections": [{"name": "Lore", "rows": rows, "text": e.get("summary", "")},
		{"name": "Links", "buttons": buttons}]}, self)
