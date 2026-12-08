## Lore > Wiki: the game's story as a wiki, from LoreDb (the Studio's own write-ups, no game text). Each page links
## other pages, the character on the Characters screen, the level on the Levels screen, and the lines of your copy of
## the game's text that name it (the Text screen). Back and Forward go through the pages you read.
extends HSplitContainer

const LoreDb := preload("res://src/Classes/LoreDb.gd")
const Links := preload("res://src/Classes/Links.gd")
const TextureInfo := preload("res://src/Classes/TextureInfo.gd")
const LorePortrait := preload("res://src/UI/MainScreens/LoreScreen/LorePortrait.gd")
const MAX_TEXTURES := 14   # textures listed on a page
const MAX_PICTURES := 6    # of them, printed as pictures (posters, papers and signs first)
const ACCENT := Color("57a0ff")
## The newspaper look: ink on newsprint, the paper's name across the top.
const PAPER := Color("efe7d4")
const INK := Color("231e18")
const INK_LINK := Color("6e2412")
const PAPER_NAME := "Arkham Advertiser"   # the name of one of the papers cut out and pinned up in the game
const SECTIONS := {"character": "Persons of Note", "group": "Societies and Bodies", "creature": "Strange Matters",
	"place": "About the Commonwealth", "event": "From the Files", "symbol": "Signs and Marks", "trade": "Commerce and Advertising",
	"level": "The Case in Chapters"}
const PICTURE_KINDS := ["poster", "document", "sign", "symbols"]

var filter_edit: LineEdit
var type_option: OptionButton
var tree: Tree
var page: RichTextLabel
var paper: PanelContainer        # the page's background: newsprint in the newspaper look
var portrait: LorePortrait       # a character page's picture, beside the article
var newspaper_button: Button
var note: Label
var _serif: SystemFont
var _serif_bold: SystemFont
var _serif_italic: SystemFont
var _masthead_font: SystemFont
var _wide := false               # the page was wide enough for two columns when last shown
var _pictured := {}               # list keys (_list_key) of the textures the page shows as pictures
var _pictures_for := ""          # the page whose pictures are being made, so they are made once
var _figures: Array = []         # groups of [rel, id]: the pictures set into the article, in order (FIGURE marks each)
var _columns := false            # the article is set in two columns
var _fig_at := 0                 # the next of _figures to print
var edition_button: Button       # the Full Edition: every page in one paper, in order (_show_edition)
var _edition_key := ""           # the look and width the Full Edition was made for
var _anchors := {}               # entry id -> its headline's paragraph in the Full Edition
var _edition_pages := {}         # page number of the Full Edition -> its first paragraph (the front page's index)
var _edition_top := true         # show the Full Edition from its front page: just turned on, or opened with it on
var _edition_shown := ""         # the page the Full Edition was last scrolled to
var back_button: Button
var forward_button: Button
var _current := ""
var _history: Array[String] = []
var _at := -1


func _ready() -> void:
	add_to_group("lore_screen")
	Global.sound_info_changed.connect(func() -> void:   # the quotes come from the voice lines
		if _current != "" and is_inside_tree():
			_show(LoreDb.get_entry(_current)))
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
	newspaper_button = Button.new()
	newspaper_button.text = "Newspaper"
	newspaper_button.toggle_mode = true
	newspaper_button.button_pressed = bool(Global.get_kept("lore", "newspaper", true)) and Global.cmd_arg("lore-plain") == ""   # --lore-plain=1 (testing)
	newspaper_button.tooltip_text = "Print the pages as a newspaper of the 1920s. Off: the Studio's own look"
	newspaper_button.toggled.connect(func(on: bool) -> void:
		Global.set_kept("lore", "newspaper", on)
		_apply_look()
		if _current != "":
			_show(LoreDb.get_entry(_current)))
	bar.add_child(newspaper_button)
	edition_button = Button.new()
	edition_button.text = "Full Edition"
	edition_button.toggle_mode = true
	edition_button.button_pressed = bool(Global.get_kept("lore", "edition", false)) or Global.cmd_arg("lore-edition") != ""   # --lore-edition=1 (testing)
	edition_button.tooltip_text = "Every page in one long newspaper, in the order things happened, a page of the paper for each period. It opens on the front page; picking a page in the list scrolls to it"
	edition_button.toggled.connect(func(on: bool) -> void:
		Global.set_kept("lore", "edition", on)
		_edition_key = ""
		_edition_top = true
		if _current != "":
			_show(LoreDb.get_entry(_current)))
	bar.add_child(edition_button)
	note = Label.new()
	note.text = "Blue words are links"
	note.theme_type_variation = &"DimLabel"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.tooltip_text = "Written for the Studio in its own words: no game text is copied here. The game's own lines are a link away (In the game)"
	note.clip_text = true
	note.resized.connect(_fit_note)
	bar.add_child(note)
	page = RichTextLabel.new()
	page.bbcode_enabled = true
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.custom_minimum_size.x = 320
	page.selection_enabled = true
	page.context_menu_enabled = true
	page.meta_underlined = false
	page.add_theme_constant_override("line_separation", 6)
	page.meta_clicked.connect(func(m: Variant) -> void: follow(String(m)))
	page.resized.connect(func() -> void:   # two columns only where they fit
		if _current != "" and (_newspaper() or _edition()) and (page.size.x >= 620) != _wide:
			_show.call_deferred(LoreDb.get_entry(_current)))
	paper = PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(paper)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	paper.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	margin.add_child(row)
	row.add_child(page)
	portrait = LorePortrait.new()
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.visible = false
	row.add_child(portrait)
	_serif = _font(false, false)
	_serif_bold = _font(true, false)
	_serif_italic = _font(false, true)
	_masthead_font = SystemFont.new()
	_masthead_font.font_names = PackedStringArray(["Old English Text MT", "Engravers MT", "Times New Roman", "serif"])
	_apply_look()
	_fill()
	var first := Global.cmd_arg("lore")   # --lore=<id or name> (testing)
	open(first if first != "" else "innsmouth")
	if Global.cmd_arg("lore-follow") != "":   # --lore-follow=<link>: follow a page's link once the screens are up (testing)
		(func() -> void:
			await get_tree().create_timer(3.0).timeout
			follow(Global.cmd_arg("lore-follow"))).call()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and _current != "":
			_inspect()
			_read_textures(false))


static func _font(bold: bool, italic: bool) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Times New Roman", "Liberation Serif", "serif"])
	f.font_weight = 700 if bold else 400
	f.font_italic = italic
	return f


func _newspaper() -> bool:
	return newspaper_button.button_pressed


func _edition() -> bool:
	return edition_button.button_pressed


## The newspaper look, or the Studio's: the paper behind the page, its type and ink.
func _apply_look() -> void:
	var on := _newspaper()
	if on:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PAPER
		sb.border_color = Color("b9ac8f")
		sb.set_border_width_all(1)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 6
		paper.add_theme_stylebox_override("panel", sb)
		page.add_theme_color_override("default_color", INK)
		page.add_theme_color_override("selection_color", Color(0.6, 0.5, 0.3, 0.4))
		page.add_theme_font_override("normal_font", _serif)
		page.add_theme_font_override("bold_font", _serif_bold)
		page.add_theme_font_override("italics_font", _serif_italic)
		page.add_theme_font_override("bold_italics_font", _serif_italic)
		page.add_theme_font_size_override("normal_font_size", 16)
		page.add_theme_font_size_override("bold_font_size", 16)
		page.add_theme_font_size_override("italics_font_size", 16)
		page.meta_underlined = true
		_ink_scrollbar(true)
		page.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		page.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		note.text = "Underlined words are links"
		_fit_note()
	else:
		paper.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		for c in ["default_color", "selection_color"]:
			page.remove_theme_color_override(c)
		for f in ["normal_font", "bold_font", "italics_font", "bold_italics_font"]:
			page.remove_theme_font_override(f)
		for f in ["normal_font_size", "bold_font_size", "italics_font_size"]:
			page.remove_theme_font_size_override(f)
		page.meta_underlined = false
		_ink_scrollbar(false)
		page.remove_theme_stylebox_override("normal")
		page.remove_theme_stylebox_override("focus")
		note.text = "Blue words are links"
		_fit_note()
	portrait.set_newspaper(on)


## The page's scroll bar in ink on the newsprint (the dark theme's bar hardly shows there), or the theme's own.
func _ink_scrollbar(on: bool) -> void:
	var bar := page.get_v_scroll_bar()
	var names := {"scroll": 0.10, "grabber": 0.45, "grabber_highlight": 0.65, "grabber_pressed": 0.8}
	for n: String in names:
		if not on:
			bar.remove_theme_stylebox_override(n)
			continue
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(INK, names[n])
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 5
		sb.content_margin_right = 5
		bar.add_theme_stylebox_override(n, sb)


## The hint in the bar shows only when it fits whole (cut short, the right-aligned words lost their beginning).
func _fit_note() -> void:
	var width := note.get_theme_font(&"font").get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, note.get_theme_font_size(&"font_size")).x
	var room := note.size.x - note.get_theme_stylebox(&"normal").get_minimum_size().x - 2.0   # inside its padding
	note.self_modulate.a = 1.0 if room >= width else 0.0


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


func _tree_has(id: String) -> bool:
	var it := tree.get_root()
	while it:
		if it.get_metadata(0) == id:
			return true
		it = it.get_next_in_tree()
	return false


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
	if not _tree_has(_current) and (filter_edit.text != "" or type_option.selected != 0):
		# the list's search or kind hides the page: cleared, so the page opened is in the list
		filter_edit.text = ""
		type_option.select(0)
		tree.set_block_signals(true)
		_fill()
		tree.set_block_signals(false)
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
	if _edition():
		_show_edition(e)
		return
	var np := _newspaper()
	_figures = []
	var b := _article(e, np)
	# where it is in the game
	var game := PackedStringArray()
	if String(e.get("character", "")) != "":
		game.append("[url=char:%s]%s on the Characters screen[/url]" % [e["character"], e["character"]])
	for l: String in e.get("levels", []):
		game.append("[url=level:%s]%s in the Levels screen[/url]" % [l, l])
	game.append_array(_cast_lines(e))
	game.append("[url=text:%s]Lines of the game's text that name %s[/url]" % [_text_words(e).uri_encode(), _text_words(e)])
	var spoken := _spoken_lines(e)
	if not spoken.is_empty():
		game.append("[url=textby:%s]Lines spoken by %s (%d) on the Text screen[/url]" % [e["id"], _speaker_name(e), spoken[1]])
		game.append("[url=voice:%s]Voice lines of %s on the Sounds screen[/url]" % [String(spoken[0]).uri_encode(), _speaker_name(e)])
	b += _heading("In the game") + "\n".join(Array(game).map(func(s: String) -> String: return "  •  " + s)) + "\n\n"
	var picks := _picture_picks(e, _figures.reduce(func(all: Array, g: Array) -> Array: return all + g, []))
	_pictured = {}
	for t: Array in picks:
		if FileAccess.file_exists(_picture_path(t[0], t[1])):
			_pictured[_list_key(t[0], t[1])] = true
	b += PICTURES + _textures_bbcode(e)
	var from := LoreDb.linked_from(e["id"])
	if not from.is_empty():
		b += _heading("Pages that link here") + "  ·  ".join(from.map(func(x: Dictionary) -> String: return "[url=lore:%s]%s[/url]" % [x["id"], x["title"]])) + "\n"
	page.clear()
	if np:
		_masthead()
	_fig_at = 0
	_print(b, np, e, picks)
	page.scroll_to_line(0)
	if Global.cmd_arg("lore-scroll") != "":   # --lore-scroll=<0..1>: scroll down the page (testing)
		(func() -> void:
			await get_tree().process_frame
			var sb := page.get_v_scroll_bar()
			sb.value = sb.max_value * float(Global.cmd_arg("lore-scroll"))).call()
	b = b.replace(PICTURES, "").replace(FIGURE, "")
	# a character's picture beside the article
	# or its idols and carvings, turning
	var statues: Array = []
	for id: String in e.get("statues", []):
		if LoreDb.LoreData.STATUES.has(id):
			statues.append(LoreDb.LoreData.STATUES[id])
	var who := String(e.get("character", ""))
	portrait.visible = (who != "" or not statues.is_empty()) and Global.is_game_valid()
	if portrait.visible and who != "" and (portrait._name != who or portrait.style != LoreDb.portrait_style(e)):
		portrait.show_character(who, e.get("levels", []), LoreDb.portrait_style(e), LoreDb.portrait_pose(e))
	elif portrait.visible and who == "" and portrait._name != "statues:" + String(e["id"]):
		portrait.show_statues("statues:" + String(e["id"]), statues)
	if Global.cmd_arg("lore-dump") != "":   # --lore-dump=<file>: the page's BBCode, for testing
		var f := FileAccess.open(Global.cmd_arg("lore-dump"), FileAccess.WRITE)
		if f:
			f.store_string(b)


## Who is where, from the models of every level in your copy of the game (LorePortrait._models): on a level's page
## the people and creatures in it, on a page with a character the level pages it is seen in. Names with a page of
## their own link to it, the rest to the Characters screen. Until the list is read, nothing; the page is shown again
## when it is.
func _cast_lines(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not Global.is_game_valid():
		return out
	if not LorePortrait._listed:
		var id := String(e["id"])
		LorePortrait._list_models(func() -> void:
			if is_inside_tree() and _current == id and not _edition() and LorePortrait._listed:
				var sb := page.get_v_scroll_bar()
				var at := sb.value
				_show(LoreDb.get_entry(id))
				await get_tree().process_frame
				sb.value = at)
		return out
	var at_level := func(archive: String, levels: Array) -> bool:
		return levels.any(func(l: String) -> bool: return archive.nocasecmp_to(l) == 0)
	if String(e["type"]) == "level":
		var levels: Array = e.get("levels", [])
		var names := {}   # shown name -> link
		for base: String in LorePortrait._models:
			for v: Array in LorePortrait._models[base]:
				if not at_level.call(String(v[0]), levels):
					continue
				var name := LorePortrait._base_name(String(v[2]))
				var page_of := LoreDb.for_character(name)
				if not page_of.is_empty() and page_of["id"] != e["id"]:
					names[String(page_of["title"])] = "[url=lore:%s]%s[/url]" % [page_of["id"], page_of["title"]]
				elif not names.has(name):
					names[name] = "[url=char:%s]%s[/url]" % [name, name]
				break
		if not names.is_empty():
			var keys := names.keys()
			keys.sort()
			out.append("Persons appearing: " + ", ".join(keys.map(func(k: String) -> String: return names[k])))
	else:
		var who := {}   # model names of this page: its character and any alias the game lists
		for n: String in [String(e.get("character", ""))] + Array(e.get("aliases", [])):
			if n != "" and LorePortrait._models.has(n.to_lower()) and LoreDb.for_character(n).get("id", "") == e["id"]:
				who[n.to_lower()] = true
		var seen := {}   # level page id -> its first place in the game, for the order
		for base: String in who:
			for v: Array in LorePortrait._models[base]:
				var lv := LoreDb.for_level(String(v[0]))
				if not lv.is_empty() and lv["id"] != e["id"]:
					seen[lv["id"]] = mini(int(seen.get(lv["id"], 1 << 30)), _level_order(String(v[0])))
		if not seen.is_empty():
			var ids := seen.keys()
			ids.sort_custom(func(a: String, b: String) -> bool: return seen[a] < seen[b])
			out.append("Seen in: " + ", ".join(ids.map(func(i: String) -> String:
				return "[url=lore:%s]%s[/url]" % [i, LoreDb.get_entry(i)["title"]])))
	return out


## A level file's place in the story, for ordering: its chapter number, the side levels last.
static func _level_order(archive: String) -> int:
	var n := archive.get_slice("_", 0)
	return int(n) * 10 + int(archive.right(1)) if n.is_valid_int() else 1000


## One article: its headline and summary, the story (in two columns when long and the page is wide, with the
## pictures it names set in: their groups are added to _figures, a FIGURE marker for each) and its quote.
## In the Full Edition (full) an article is a page's lead, or one of a grid of them (cell: a smaller headline, one
## column, its pictures sized for half the page).
func _article(e: Dictionary, np: bool, full := false, cell := false) -> String:
	var b := ""
	if np:
		var section := String(SECTIONS.get(String(e["type"]), "General News")).to_upper()
		b += "[center][font_size=12]%s[/font_size][/center]\n" % (section if full else section + "   ·   MASSACHUSETTS   ·   PRICE TWO CENTS")
		b += "[center][font_size=%d][b]%s[/b][/font_size][/center]\n" % [20 if cell else 34 if full else 30, String(e["title"]).to_upper()]
		b += "[center][i]%s[/i][/center]\n" % e.get("summary", "")
		if e.get("stub", false):
			b += "[center][font_size=13]Further particulars are expected.[/font_size][/center]\n"
		b += "\n"
		var paras := LoreDb.body_bbcode(e).split("\n\n")
		var quote := _quote(e)
		if quote != "":
			paras.append(quote)
		# a poster or a paper the article names is set in after the paragraph that names it
		var figs := _figure_picks(e, paras)
		var total := 0
		for i in paras.size():
			total += paras[i].length()
			if figs.has(i):
				_figures.append(figs[i])
				paras[i] += "[/p]" + FIGURE + JUSTIFIED
				total += 300
		_wide = page.size.x >= 620
		_columns = total > 900 and paras.size() > 1 and _wide and not cell
		if cell:
			_columns = true   # pictures sized for a half-page cell
			b += JUSTIFIED + "\n\n".join(paras) + "[/p]\n"
		elif _columns:
			# two columns, split near the middle
			var left := PackedStringArray()
			var right := PackedStringArray()
			var run := 0
			for para in paras:
				if run < total * 0.5:
					left.append(para)
				else:
					right.append(para)
				run += para.length() + (300 if para.contains(FIGURE) else 0)
			b += "[table=2][cell padding=0,0,18,0]%s%s[/p][/cell][cell padding=0,0,0,0]%s%s[/p][/cell][/table]\n\n" % [JUSTIFIED, "\n\n".join(left), JUSTIFIED, "\n\n".join(right)]
		elif page.size.x >= 900 and not full:
			# a short article in a column of its own, as a paper would set it, not stretched across the page
			b += "[table=3][cell expand=1 shrink=false] [/cell][cell expand=3 shrink=false]%s%s[/p][/cell][cell expand=1 shrink=false] [/cell][/table]\n\n" % [JUSTIFIED, "\n\n".join(paras)]
		else:
			b += JUSTIFIED + "\n\n".join(paras) + "[/p]\n\n"
	else:
		b += "[font_size=26]%s[/font_size]\n" % e["title"]
		b += "[color=#ffffff99]%s%s[/color]\n\n" % [String(e["type"]).capitalize(), "  ·  little written yet" if e.get("stub", false) else ""]
		b += "[i]%s[/i]\n\n" % e.get("summary", "")
		for para: String in LoreDb.body_bbcode(e).split("\n\n"):
			b += para + "\n\n"
		var quote := _quote(e)
		if quote != "":
			b += quote + "\n\n"
	return b


const PICTURES := "\u0001pictures\u0001"   # where _show prints the pictures
const FIGURE := "\u0001figure\u0001"       # where it sets the next of _figures into the article
## Prints BBCode on the page: links in the look's colour, the pictures where the markers are.
func _print(b: String, np: bool, e: Dictionary = {}, picks: Array = []) -> void:
	var link := (INK_LINK if np else ACCENT).to_html(false)
	var shown := b.replace("[url=", "[color=#%s][url=" % link).replace("[/url]", "[/url][/color]")
	if np:   # the dim notes in ink, not the dark theme's grey
		shown = shown.replace("[color=#ffffff88]", "[color=#6b5d4c]").replace("[color=#ffffff99]", "[color=#6b5d4c]")
	var parts := shown.split("\u0001")
	for k in parts.size():
		if k % 2 == 0:
			page.append_text(parts[k])
		elif parts[k] == "pictures":
			_pictures(e, picks)
		elif parts[k] == "figure" and _fig_at < _figures.size():
			_figure(_figures[_fig_at])
			_fig_at += 1


## The Full Edition: every page in one long paper, in the order things happened (LoreDb.edition). In the newspaper
## look, a front page (the paper's name between its ears, the dateline, an index of the pages), then a page of the
## paper for each period: its folio line, a banner, the lead story across the page and the rest two to a row; the
## notices three to a row, boxed. Made once for a look and width. It opens on the front page; opening a page from the
## list scrolls to its article.
func _show_edition(e: Dictionary) -> void:
	back_button.disabled = _at <= 0
	forward_button.disabled = _at >= _history.size() - 1
	portrait.visible = false
	var np := _newspaper()
	var key := "%s|%s|%d" % [np, page.size.x >= 620, Global.sound_info.size()]
	var bar := page.get_v_scroll_bar()
	var was := bar.value / maxf(bar.max_value, 1.0)
	var rebuilt := key != _edition_key
	if rebuilt:
		_edition_key = key
		_build_edition(np)
	var id := String(e.get("id", ""))
	if _edition_top:
		_edition_top = false
		page.scroll_to_line.call_deferred(0)
	elif id != _edition_shown and _anchors.has(id):
		page.scroll_to_paragraph.call_deferred(int(_anchors[id]))
	elif rebuilt:   # a new width or look: stay at the same place in the paper
		(func() -> void:
			await get_tree().process_frame
			bar.value = was * bar.max_value).call()
	_edition_shown = id
	if Global.cmd_arg("lore-scroll") != "":   # --lore-scroll=<0..1>: scroll down the paper (testing)
		(func() -> void:
			await get_tree().create_timer(0.5).timeout
			bar.value = bar.max_value * float(Global.cmd_arg("lore-scroll"))).call()


func _build_edition(np: bool) -> void:
	_wide = page.size.x >= 620
	page.clear()
	_figures = []
	_fig_at = 0
	_anchors = {}
	_edition_pages = {1: 0}
	var pages := LoreDb.edition()
	if np:
		_front_page(pages)
	for n in pages.size():
		var title := String(pages[n][0])
		var list: Array = pages[n][1]
		if n > 0:
			_edition_pages[n + 1] = page.get_paragraph_count()
		if not np:
			_print("[font_size=22]%s[/font_size]\n[color=#ffffff99]Page %d[/color]\n\n" % [title, n + 1], np)
			for a: Dictionary in list:
				_anchors[a["id"]] = page.get_paragraph_count()
				_print(_article(a, np, true) + "\n", np)
			continue
		if n > 0:
			_folio(n + 1)
		_print("[hr height=4 width=100%%][center][font_size=24][b]%s[/b][/font_size][/center][hr height=1 width=100%%]\n" % title.to_upper(), np)
		var notices := n == pages.size() - 1 and title.begins_with("Notices")
		var k := 0
		if not notices and not list.is_empty():
			_anchors[list[0]["id"]] = page.get_paragraph_count()
			_print(_article(list[0], np, true) + "[hr height=1 width=100%%]\n", np)
			k = 1
		var per_row := (3 if notices else 2) if _wide else 1
		while k < list.size():
			var row := list.slice(k, k + per_row)
			var at := page.get_paragraph_count()
			var cells := ""
			for i in per_row:
				if i >= row.size():
					cells += "[cell expand=1 shrink=false] [/cell]"
					continue
				var a: Dictionary = row[i]
				_anchors[a["id"]] = at
				if notices:
					cells += "[cell expand=1 shrink=false border=#%s padding=10,8,10,8]%s[/cell]" % [INK.to_html(false), _notice(a)]
				else:
					cells += "[cell expand=1 shrink=false padding=0,4,%d,4]%s[/cell]" % [18 if i < per_row - 1 else 0, _article(a, np, true, true)]
			_print("[table=%d]%s[/table]\n" % [per_row, cells] + ("\n" if notices else "[hr height=1 width=100%%]\n"), np)
			k += per_row
		if n < pages.size() - 1:
			_print("[right][font_size=12][i]Turn to Page %d[/i][/font_size][/right][hr height=4 width=100%%][hr height=1 width=100%%]\n\n" % (n + 2), np)


## The front page's head: the paper's name between its ears (the weather and the price, where it is wide enough),
## the dateline between rules, and an index of the edition's pages, each a link to it.
func _front_page(pages: Array) -> void:
	if _wide:
		page.push_table(3)
		page.set_table_column_expand(0, true, 2, false)
		page.set_table_column_expand(1, true, 7, false)
		page.set_table_column_expand(2, true, 2, false)
		for ear in 3:
			page.push_cell()
			if ear == 1:
				page.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
				page.push_font(_masthead_font, 50)
				page.add_text(PAPER_NAME)
				page.pop()
				page.pop()
			else:
				page.set_cell_border_color(INK)
				page.set_cell_padding(Rect2(6, 6, 6, 6))
				page.append_text("[center][font_size=11]%s[/font_size][/center]" % (
					"[b]THE WEATHER[/b]\nFog along the coast, colder by night; rain off the sea" if ear == 0
					else "[b]FINAL EDITION[/b]\nPrice Two Cents"))
			page.pop()
		page.pop()
		page.append_text("\n")
	else:
		page.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
		page.push_font(_masthead_font, 38)
		page.add_text(PAPER_NAME)
		page.pop()
		page.pop()
	page.append_text("[hr height=3 width=100%%][center][font_size=12]VOL. XLVII   ·   No. 112   ·   ARKHAM, MASSACHUSETTS, 1922   ·   ALL THE NEWS OF THE CASE[/font_size][/center][hr height=1 width=100%%]\n")
	var rows := ""
	for n in pages.size():
		rows += "[cell expand=4 shrink=false padding=6,1,16,1][url=edpage:%d]%s[/url][/cell][cell expand=1 shrink=false padding=0,1,6,1][right]Page %d[/right][/cell]" % [n + 1, pages[n][0], n + 1]
	var index := "[center][b]IN THIS EDITION[/b][/center]\n[font_size=14][table=2]%s[/table][/font_size]" % rows
	if _wide:
		index = "[table=3][cell expand=1 shrink=false] [/cell][cell expand=3 shrink=false border=#%s padding=10,8,10,8]%s[/cell][cell expand=1 shrink=false] [/cell][/table]" % [INK.to_html(false), index]
	_print(index + "\n\n", true)


## The line at the head of each inside page: its number, the paper and the year.
func _folio(n: int) -> void:
	_print("[font_size=12][table=3][cell expand=1]%d[/cell][cell expand=4][center]%s   ·   ARKHAM, MASS.[/center][/cell][cell expand=1][right]1922[/right][/cell][/table][/font_size]\n" % [n, PAPER_NAME.to_upper()], true)


## A notice or an advertisement, boxed on the last page: its name in capitals, its summary and its story, small.
func _notice(e: Dictionary) -> String:
	var body := "\n\n".join(LoreDb.body_bbcode(e).split("\n\n"))
	return "[center][font_size=17][b]%s[/b][/font_size]\n[font_size=13][i]%s[/i][/font_size][/center]\n[font_size=13]%s%s[/p][/font_size]" % [
		String(e["title"]).to_upper(), e.get("summary", ""), JUSTIFIED, body]


## Newspaper paragraphs: justified, but a paragraph's last line (and a one-line paragraph) is set ragged, not stretched.
const JUSTIFIED := "[p align=fill jst=w,k,tr,sl]"


func _heading(text: String) -> String:
	if _newspaper():
		return "[font_size=15][b]%s[/b][/font_size]\n" % text.to_upper()
	return "[font_size=18]%s[/font_size]\n" % text


## The paper's name across the top, between rules.
func _masthead() -> void:
	page.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	page.push_font(_masthead_font, 40)
	page.add_text(PAPER_NAME)
	page.pop()
	page.pop()
	page.append_text("[hr height=3 width=100%%][center][font_size=12]VOL. XLVII   ·   ARKHAM, MASS., 1922   ·   ALL THE NEWS OF THE CASE[/font_size][/center][hr height=1 width=100%%]\n")


## Up to MAX_PICTURES of the page's textures as pictures with captions, each a link to the Textures screen: posters,
## papers and signs first. A picture not made yet is made (dcotemod texture export), then the page is shown again.
func _picture_picks(e: Dictionary, first: Array = []) -> Array:
	var picks := []
	if not TextureInfo.is_ready():
		return picks
	var seen := {}
	for t: Array in first:   # the pictures set into the article
		var fk := TextureInfo.label(t[0], t[1])
		seen[fk if fk != "" else String(TextureInfo.scanned(t[0], t[1]).get("hash", ""))] = true
		picks.append(t)
	var all: Array = TextureInfo.textures_of_lore(e["id"]).duplicate()
	all.sort_custom(func(a: Array, c: Array) -> bool:
		return int(PICTURE_KINDS.has(TextureInfo.kind_of(a[0], a[1]))) > int(PICTURE_KINDS.has(TextureInfo.kind_of(c[0], c[1]))))
	for t: Array in all:
		var key := TextureInfo.label(t[0], t[1])
		if key == "":
			key = String(TextureInfo.scanned(t[0], t[1]).get("hash", ""))
		if seen.has(key) or TextureInfo.kind_of(t[0], t[1]) in ["lettering", "font", "normal map", "swatch", "flat colour"]:
			continue
		seen[key] = true
		picks.append(t)
		if picks.size() >= MAX_PICTURES:
			break
	return picks


func _pictures(e: Dictionary, picks: Array) -> void:
	if picks.is_empty():
		return
	var missing := {}   # rel -> ids to make
	var images := []
	for t: Array in picks:
		var path := _picture_path(t[0], t[1])
		if FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img:
				images.append([t, ImageTexture.create_from_image(img)])
				continue
		if not missing.has(t[0]):
			missing[t[0]] = []
		missing[t[0]].append(str(t[1]))
	if not missing.is_empty() and _pictures_for != String(e["id"]):
		_pictures_for = e["id"]
		_make_pictures(missing, String(e["id"]))
	if images.is_empty():
		return
	page.append_text(_heading("Pictures") if not _newspaper() else _heading("As Pictured"))
	var w := 170
	page.push_table(mini(images.size(), clampi(int(page.size.x / 200.0), 2, MAX_PICTURES)))
	for x: Array in images:
		var t: Array = x[0]
		var tex: Texture2D = x[1]
		page.push_cell()
		page.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
		page.push_meta("tex:%s|%d" % [t[0], t[1]], RichTextLabel.META_UNDERLINE_NEVER)
		page.add_image(tex, w, int(w * float(tex.get_height()) / maxf(tex.get_width(), 1)), Color.WHITE, INLINE_ALIGNMENT_CENTER, Rect2(), null, false,
			"Open in the Textures screen")
		page.pop()
		var cap := TextureInfo.label(t[0], t[1])
		if cap == "":
			cap = TextureInfo.kind_name(TextureInfo.kind_of(t[0], t[1]))
		page.append_text("\n[font_size=12][i]%s[/i]\n[color=%s]%s #%d[/color][/font_size]\n" % [cap.replace("[", "("),
			"#6b5d4c" if _newspaper() else "#ffffff88", _where(t[0]), t[1]])
		page.pop()
		page.pop()
	page.pop()
	page.append_text("\n")


func _picture_path(rel: String, id: int) -> String:
	return ProjectSettings.globalize_path("user://cache/lore/%s/%d.png" % [rel.replace("\\", "_").replace("/", "_"), id])


func _make_pictures(missing: Dictionary, for_page: String) -> void:
	for rel: String in missing:
		var dir := _picture_path(rel, 0).get_base_dir()
		DirAccess.make_dir_recursive_absolute(dir)
		while Global.is_busy():
			await Global.busy_changed
		var done := [false]   # a lambda's own copy of a plain value would not be seen here
		Global.run(PackedStringArray(["texture", "export", rel, "--out", dir, "--ids", ",".join(PackedStringArray(missing[rel]))]) + Global.game_args(),
			func(_c: int, _o: String) -> void: done[0] = true, true)
		while not done[0]:
			await get_tree().process_frame
	if _current == for_page:
		_show(LoreDb.get_entry(_current))


## The textures that show something of this page (from the project's notes and the writing read on them), each a
## link to the Textures screen.
func _textures_bbcode(e: Dictionary) -> String:
	var head := _heading("Also on textures" if not _pictured.is_empty() else "On textures")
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
		var key := _list_key(rel, id)
		if seen.has(key) or _pictured.has(key):   # a picture above already shows it
			continue
		seen[key] = true
		if rows.size() >= MAX_TEXTURES:
			more += 1
			continue
		var where := _where(rel)
		var shown := what if what != "" else "Writing: " + TextureInfo.writing(rel, id).replace("\n", " / ").left(60)
		rows.append("  •  [url=tex:%s|%d]%s[/url]  [color=#ffffff88](%s, texture %d)[/color]" % [rel, id, shown.replace("[", "(").replace("]", ")"), where, id])
	if rows.is_empty():
		return ""
	return head + "\n".join(rows) + ("\n  •  and %d more" % more if more > 0 else "") + "\n\n"


## One texture as the list counts it: by its note's label, else its writing (the same sign is in many levels).
static func _list_key(rel: String, id: int) -> String:
	var what := TextureInfo.label(rel, id)
	return what if what != "" else TextureInfo.writing(rel, id)


## Where a texture is: its level ("02_STREETS_ONE_PT1"), or its file's name.
static func _where(rel: String) -> String:
	return rel.get_slice("\\", 1) if rel.begins_with("Backgrounds") else rel.get_file().get_basename().get_basename()


## The words to look for in the game's text: the plainest name (a character's own, else the title without notes).
static func _text_words(e: Dictionary) -> String:
	var t := String(e["title"])
	if t.contains(" ("):
		t = t.left(t.find(" ("))
	return t.trim_prefix("The ")


## The page's textures that its article names (a note's phrases, or a poster's or paper's label), set in after the
## first paragraph that names them: paragraph index -> [[rel, id], ...]. Three to a page at most.
func _figure_picks(e: Dictionary, paras: PackedStringArray) -> Dictionary:
	var out := {}
	if not TextureInfo.is_ready():
		return out
	var plain: Array = []
	for para in paras:
		plain.append(_plain(para))
	var used := {}
	var count := 0
	for t: Array in TextureInfo.textures_of_lore(e["id"]):
		var key := _list_key(t[0], t[1])
		if used.has(key) or count >= 3:
			continue
		used[key] = true
		var words := _phrases(t[0], t[1])
		for i in paras.size():
			if words.any(func(w: String) -> bool: return String(plain[i]).contains(w)):
				if not out.has(i):
					out[i] = []
				out[i].append(t)
				count += 1
				break
	return out


## How an article names a texture: its note's phrases, and for a poster, paper, sign or symbols its label (before
## any colon or comma), in lower case.
static func _phrases(rel: String, id: int) -> Array:
	var n := TextureInfo.note(rel, id)
	var out: Array = Array(n.get("phrases", [])).map(func(w: String) -> String: return w.to_lower())
	if PICTURE_KINDS.has(TextureInfo.kind_of(rel, id)):
		var head := TextureInfo.label(rel, id).get_slice(":", 0).get_slice(",", 0).strip_edges().to_lower()
		if head.length() >= 6:
			out.append(head)
	return out


static func _plain(bbcode: String) -> String:
	var re := RegEx.create_from_string("\\[[^\\]]*\\]")
	return re.sub(bbcode, "", true).to_lower()


## Pictures set into the article after a paragraph: side by side, centred in the column, each with its label.
func _figure(group: Array) -> void:
	var shown: Array = []
	for t: Array in group:
		var path := _picture_path(t[0], t[1])
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if img:   # one not made yet is made with the page's other pictures, then the page is shown again
			shown.append([t, ImageTexture.create_from_image(img)])
	if shown.is_empty():
		return
	var column := page.size.x * (0.45 if _columns else 0.55)
	var w := int(clampf(column * 0.85 / shown.size(), 110, 300))
	page.push_table(shown.size())
	for x: Array in shown:
		var t: Array = x[0]
		var tex: Texture2D = x[1]
		page.push_cell()
		page.set_cell_padding(Rect2(8, 4, 8, 4))
		page.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
		page.push_meta("tex:%s|%d" % [t[0], t[1]], RichTextLabel.META_UNDERLINE_NEVER)
		page.add_image(tex, w, int(w * float(tex.get_height()) / maxf(tex.get_width(), 1)), Color.WHITE, INLINE_ALIGNMENT_CENTER, Rect2(), null, false,
			"Open in the Textures screen")
		page.pop()
		var cap := TextureInfo.label(t[0], t[1])
		page.append_text("\n[font_size=12][i]%s[/i][/font_size]\n" % (cap if cap != "" else TextureInfo.kind_name(TextureInfo.kind_of(t[0], t[1]))).replace("[", "("))
		page.pop()
		page.pop()
	page.pop()


## The names a page's person speaks under in the game's voice lines (the Sounds screen's speakers).
static func _speakers(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray(e.get("speakers", []))
	if e["type"] != "character":
		return out
	var who := String(e.get("character", ""))
	if who != "":
		out.append("Player (%s)" % who if who == "Jack" else who)
	for t: String in [String(e["title"])] + Array(e.get("aliases", [])):
		out.append(t)
		out.append(t.replace(" ", ""))
	return out


## [the speaker with the most lines, how many lines all its speakers have], or [] when it has none (or the voice
## lines are not read yet).
func _spoken_lines(e: Dictionary) -> Array:
	var speakers := _speakers(e)
	if speakers.is_empty() or Global.sound_info.is_empty():
		return []
	var count := {}
	var total := 0
	for rel: String in Global.sound_info:
		for sp in str(Global.sound_info[rel].get("speaker", "")).split(", ", false):
			if speakers.has(sp):
				count[sp] = int(count.get(sp, 0)) + 1
				total += 1
	if total == 0:
		return []
	var best: String = count.keys()[0]
	for sp: String in count:
		if count[sp] > count[best]:
			best = sp
	return [best, total]


## Who speaks a page's lines, in a sentence: "Mr. Walters", or for a group its styled name ("the police") or "the" and its title.
static func _speaker_name(e: Dictionary) -> String:
	return _styled(e) if e["type"] == "character" or e.has("styled") else "the " + String(e["title"]).trim_prefix("The ")


## How the paper names a page's person: "Mr. Walters", or the entry's own (styled: "Miss Lawrence").
static func _styled(e: Dictionary) -> String:
	if e.has("styled"):
		return String(e["styled"])
	var t := String(e["title"])
	return "Mr. " + t.get_slice(" ", t.get_slice_count(" ") - 1) if e["type"] == "character" else t


## A line the page's person says in the game, quoted as a paper of the day would: the entry's chosen line (quote: a
## voice line's sound file), else the likeliest of the person's lines. Read from your copy of the game, so the
## words stay in the game. "" when the person says nothing (or the voice lines are not read yet).
func _quote(e: Dictionary) -> String:
	var speakers := _speakers(e)
	if speakers.is_empty() or not Global.is_game_valid():
		return ""
	if Global.sound_info.is_empty():
		Global.load_sound_info.call_deferred()   # sound_info_changed shows the page again (not from inside this one)
		return ""
	var want := String(e.get("quote", ""))
	var best := str(Global.sound_info.get(want, {}).get("text", "")).strip_edges()   # the chosen line, spoken or not
	var best_score := -1e9
	for rel: String in Global.sound_info if best == "" else {}:
		var info: Dictionary = Global.sound_info[rel]
		var text := str(info.get("text", "")).strip_edges()
		if text == "" or not Array(str(info.get("speaker", "")).split(", ", false)).any(func(sp: String) -> bool: return speakers.has(sp)):
			continue
		var score := -absf(text.length() - 110.0)
		if not text.right(1) in [".", "!", "?"]:
			score -= 60
		if text.begins_with("...") or text.begins_with("("):
			score -= 60
		if text.count(" ") < 5:
			score -= 80
		if score > best_score:
			best_score = score
			best = text
	if best == "":
		return ""
	var said := "\u201c%s\u201d" % best.replace("\"", "'").replace("[", "(").replace("]", ")")
	var who := _styled(e)
	if e["type"] != "character":   # a group's page quotes one of them
		who = "one of " + _speaker_name(e)
	var forms := ["%s was heard to remark: %s", "%s is quoted as saying: %s", "In the words of %s: %s",
		"Pressed upon the matter, %s is reported to have said: %s"]
	var q := String(forms[posmod(hash(String(e["id"])), forms.size())]) % [who, said]
	return q.left(1).to_upper() + q.substr(1)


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
			get_tree().call_group("text_screen", "search", arg.uri_decode())
		"textby":   # the lines a page's person says: <page id>
			var e := LoreDb.get_entry(arg)
			Global.main_screen_requested.emit("Text")
			get_tree().call_group("text_screen", "show_speakers", _speakers(e), String(e.get("title", arg)))
		"voice":
			Global.main_screen_requested.emit("Sounds")
			Global.sound_filter_requested.emit("speaker", arg.uri_decode())
		"tex":
			Global.main_screen_requested.emit("Textures")
			get_tree().call_group("textures_screen", "show_texture", arg.get_slice("|", 0), int(arg.get_slice("|", 1)))
		"scan":
			_read_textures(true)
		"edpage":   # a page of the Full Edition, from its front page's index
			if _edition_pages.has(int(arg)):
				page.scroll_to_paragraph(int(_edition_pages[int(arg)]))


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
	if not _spoken_lines(e).is_empty():
		buttons.append(["Lines Spoken by %s" % _speaker_name(e), func() -> void: follow("textby:" + String(e["id"])), "The lines of the game's text spoken by this person or group (Assets > Text)"])
	Global.inspect_info({"title": e["title"], "sections": [{"name": "Lore", "rows": rows, "text": e.get("summary", "")},
		{"name": "Links", "buttons": buttons}]}, self)
