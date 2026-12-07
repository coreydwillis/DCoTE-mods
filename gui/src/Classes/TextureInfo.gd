## What is known about each of the game's textures, for every screen: what it looks like (its kind), the writing
## Windows' text recognition read on it, the project's note about it (TextureNotes) and the Lore pages it belongs
## to, from the note and from names in its writing. Also which textures each prop uses (dcotemod texture index), so
## a prop can be named from what is written or drawn on it.
##
## The scan (dcotemod texture scan) is kept in the app's data folder: it holds words read from the game's pictures,
## so it stays on this PC. It is made once (about a minute) and then only checks for changed files.
extends RefCounted

const TextureNotes := preload("res://src/Classes/TextureNotes.gd")
const LoreDb := preload("res://src/Classes/LoreDb.gd")

const SCAN_FILE := "user://texture-scan.json"

## kind -> [name, what it means]
const KINDS := {
	"surface": ["Surface", "Paint for a wall, floor, model or prop"],
	"sign": ["Sign", "A sign or lettering on a building or object"],
	"poster": ["Poster", "A poster or advert"],
	"document": ["Document", "A newspaper, letter, record or chart"],
	"symbols": ["Symbols", "Symbols, glyphs or signs drawn by hand"],
	"lettering": ["Lettering", "A sheet of letters or numbers, cut up for signs and dials"],
	"decal": ["Decal", "A cut-out laid over another surface: dirt, blood, cracks, plants"],
	"effect": ["Effect", "A particle or glow: smoke, fire, sparks, bubbles, light"],
	"mask": ["Mask", "A grey picture: a light map, a mask or dirt"],
	"normal map": ["Normal Map", "Bumps for lighting, not seen as a picture"],
	"flat colour": ["Flat Colour", "One colour, or nearly"],
	"swatch": ["Swatch", "A tiny block of colour"],
	"font": ["Font", "The letters of a font"],
	"menu": ["Menu", "A menu or screen picture"],
}

static var _scan := {}          # rel (lower case) -> {id -> entry}
static var _rel_of := {}        # rel lower case -> rel as dcotemod writes it
static var _scan_loaded := false
static var _notes := {}         # hash -> note
static var _by_lore := {}       # lore id -> [[rel, id], ...]
static var _objects := {}       # "level|N" (level upper case) -> [[rel, id], ...]
static var _index_loaded := false
static var _busy := false
static var _waiting: Array[Callable] = []


static func scan_path() -> String:
	var test := Global.cmd_arg("texture-scan")   # --texture-scan=<file>: a test scan, so test runs keep the real one
	return test if test != "" else ProjectSettings.globalize_path(SCAN_FILE)


static func has_scan() -> bool:
	return _scan_loaded or FileAccess.file_exists(scan_path())


static func is_ready() -> bool:
	return _scan_loaded


## Scans (or checks) the textures and reads who uses them, then calls then. With make false, only what is already
## on disk is read: no scan is started.
static func ensure(then := Callable(), make := true) -> void:
	if then.is_valid():
		_waiting.append(then)
	if _busy:
		return
	if not make and not FileAccess.file_exists(scan_path()):
		_finish()
		return
	if not Global.is_game_valid():
		_finish()
		return
	_busy = true
	while Global.is_busy():
		await Global.busy_changed
	if make:
		Global.run(PackedStringArray(["texture", "scan", "--out", scan_path()]) + Global.game_args(), func(_c: int, _o: String) -> void:
			_load_scan()
			_read_index(), true)
	else:
		_load_scan()
		_read_index()


static func _read_index() -> void:
	if _index_loaded:
		_busy = false
		_finish()
		return
	while Global.is_busy():
		await Global.busy_changed
	Global.run(PackedStringArray(["texture", "index"]) + Global.game_args(), func(code: int, out: String) -> void:
		if code == 0:
			set_index_text(out)
		_busy = false
		_finish(), true)


static func _finish() -> void:
	var w := _waiting.duplicate()
	_waiting.clear()
	for c: Callable in w:
		if c.is_valid():
			c.call()


## Reads the output of dcotemod texture index (the Textures screen reads it too and hands it here).
static func set_index_text(out: String) -> void:
	_objects.clear()
	for l in out.split("\n", false):
		var p := l.strip_edges().split("\t")
		if p.size() < 5 or p[2] != "object":
			continue
		var key := "%s|%s" % [p[3].to_upper(), p[4].trim_prefix("o")]
		if not _objects.has(key):
			_objects[key] = []
		var t := [p[0], int(p[1])]
		if not (_objects[key] as Array).has(t):
			_objects[key].append(t)
	_index_loaded = true


static func _load_scan() -> void:
	_scan.clear()
	_by_lore.clear()
	_build_notes()
	var f := FileAccess.open(scan_path(), FileAccess.READ)
	if f == null:
		return
	var doc: Variant = JSON.parse_string(f.get_as_text())
	if typeof(doc) != TYPE_DICTIONARY or typeof(doc.get("files")) != TYPE_DICTIONARY:
		return
	for rel: String in doc["files"]:
		var tex: Variant = doc["files"][rel].get("textures", {})
		if typeof(tex) != TYPE_DICTIONARY:
			continue
		var m := {}
		for k: String in tex:
			m[int(k)] = tex[k]
		_scan[rel.to_lower()] = m
		_rel_of[rel.to_lower()] = rel
		for id: int in m:
			for l: String in lore_of(rel, id):
				if not _by_lore.has(l):
					_by_lore[l] = []
				_by_lore[l].append([rel, id])
	_scan_loaded = true


static func _build_notes() -> void:
	if not _notes.is_empty():
		return
	for n: Dictionary in TextureNotes.NOTES:
		for h: String in n["hashes"]:
			_notes[h] = n


## The scan's entry for a texture: {w, h, alpha, color, kind, hash, format, text}, or {}.
static func scanned(rel: String, id: int) -> Dictionary:
	return (_scan.get(rel.to_lower(), {}) as Dictionary).get(id, {})


## The ids of a file's scanned textures.
static func ids_of(rel: String) -> Array:
	return (_scan.get(rel.to_lower(), {}) as Dictionary).keys()


## The project's note on a texture ({label, kind, what, lore}), or {}.
static func note(rel: String, id: int) -> Dictionary:
	_build_notes()
	return _notes.get(String(scanned(rel, id).get("hash", "")), {})


## The texture's kind: the note's when it gives one, else the scan's guess ("" when not scanned).
static func kind_of(rel: String, id: int) -> String:
	var n := note(rel, id)
	if String(n.get("kind", "")) != "":
		return n["kind"]
	return String(scanned(rel, id).get("kind", ""))


static func kind_name(kind: String) -> String:
	return KINDS.get(kind, [kind.capitalize()])[0]


## The writing read on it, one line per line found ("" when none).
static func writing(rel: String, id: int) -> String:
	return String(scanned(rel, id).get("text", ""))


## A short name for it: the note's label ("" when there is no note).
static func label(rel: String, id: int) -> String:
	return String(note(rel, id).get("label", ""))


## The Lore pages it belongs to: the note's, then pages whose names its writing has.
static func lore_of(rel: String, id: int) -> Array:
	var out: Array = (note(rel, id).get("lore", []) as Array).duplicate()
	var w := writing(rel, id)
	if w != "":
		for l: String in LoreDb.ids_in_text(w):
			if not out.has(l):
				out.append(l)
	return out


## The textures that belong to a Lore page: [[rel, id], ...].
static func textures_of_lore(lore_id: String) -> Array:
	return _by_lore.get(lore_id, [])


## Everything searchable about a texture, lower case: its kind, writing, label, note and Lore titles.
static func search_text(rel: String, id: int) -> String:
	var parts := PackedStringArray([kind_name(kind_of(rel, id)), writing(rel, id), label(rel, id), String(note(rel, id).get("what", ""))])
	for l: String in lore_of(rel, id):
		parts.append(String(LoreDb.get_entry(l).get("title", "")))
	return " ".join(parts).to_lower()


## The categories the Textures screen filters by, in its menu's order: [id, name, what it holds]. A texture can be
## in several (a poster that names a cult is in Posters and in Cult and Mythos).
const CATEGORIES := [
	["signs", "Signs and Shop Fronts", "Signs on buildings, shops and streets"],
	["posters", "Posters and Adverts", "Posters, adverts and notices"],
	["papers", "Papers and Records", "Newspapers, letters, records, cards and charts"],
	["mythos", "Cult and Mythos", "Symbols, glyphs and anything tied to the cults, the Deep Ones and what they serve"],
	["story", "Story Clues", "Textures tied to a Lore page: a person, place or event of the story"],
	["writing", "Other Writing", "Other textures with writing read on them"],
	["lettering", "Lettering and Fonts", "Sheets of letters and numbers, and the fonts"],
	["characters", "Characters", "Textures the characters' models use"],
	["props", "Props", "Textures the props use"],
	["blood", "Blood and Gore", "Red cut-outs and effects: blood, wounds, gore"],
	["grime", "Cut-outs, Dirt and Stains", "Other cut-outs and grey masks: dirt, cracks, stains, leaves, light"],
	["effects", "Effects and Glows", "Particles and glows: smoke, fire, sparks, water, light"],
	["surfaces", "Walls, Floors and Surfaces", "Plain paint for walls, floors, models and props"],
	["bump", "Bump Maps", "Normal maps, for lighting: not seen as pictures"],
	["menus", "Menus and Screens", "Menu and screen pictures"],
	["colours", "Colour Swatches", "Flat colours and tiny swatches"],
]
const MYTHOS_LORE := ["esoteric_order_of_dagon", "cultists", "order_hall", "devil_reef", "yha_nthlei", "raid_1915"]


static func category_name(cat: String) -> String:
	for c: Array in CATEGORIES:
		if c[0] == cat:
			return c[1]
	return cat


## The categories of a texture, from its kind, colour, note, writing and Lore pages, and users (its
## [[kind, level, label], ...] from dcotemod texture index: characters and props).
static func categories_of(rel: String, id: int, users: Array = []) -> PackedStringArray:
	var out := PackedStringArray()
	var k := kind_of(rel, id)
	var e := scanned(rel, id)
	var w := writing(rel, id)
	var lore := lore_of(rel, id)
	match k:
		"sign": out.append("signs")
		"poster": out.append("posters")
		"document": out.append("papers")
		"symbols": out.append("mythos")
		"lettering", "font": out.append("lettering")
		"effect": out.append("effects")
		"surface": out.append("surfaces")
		"normal map": out.append("bump")
		"menu": out.append("menus")
		"flat colour", "swatch": out.append("colours")
	if not out.has("mythos"):
		for l: String in lore:
			var t := String(LoreDb.get_entry(l).get("type", ""))
			if t in ["creature", "symbol"] or MYTHOS_LORE.has(l):
				out.append("mythos")
				break
	if not lore.is_empty() and k not in ["lettering", "font", "menu"]:
		out.append("story")
	if w != "" and not out.has("signs") and not out.has("posters") and not out.has("papers") and k not in ["lettering", "font", "menu"]:
		out.append("writing")
	if users.any(func(x: Array) -> bool: return x[0] == "character"):
		out.append("characters")
	if users.any(func(x: Array) -> bool: return x[0] == "object"):
		out.append("props")
	if k in ["decal", "effect", "mask"]:
		var c := Color.html(String(e.get("color", "#808080")))
		var hot: bool = c.r > 0.25 and c.r > c.g * 1.6 and c.r > c.b * 1.6
		if hot and k != "mask":
			out.append("blood")
		elif k != "effect":
			out.append("grime")
	return out


## The textures a prop (object N of a level) uses: [[rel, id], ...].
static func textures_of_object(level: String, object: String) -> Array:
	return _objects.get("%s|%s" % [level.to_upper(), object], [])


## A name for a prop from its textures' notes and writing, or "": the first note's label, else a Lore page its
## textures' writing names ("Sign: Gilman House").
static func object_hint(level: String, object: String) -> String:
	if not _scan_loaded:
		return ""
	var lore := ""
	for t: Array in textures_of_object(level, object):
		var l := label(t[0], t[1])
		if l != "":
			return l
		if lore == "":
			for id: String in lore_of(t[0], t[1]):
				lore = String(LoreDb.get_entry(id).get("title", ""))
				break
	return ("Lettered: " + lore) if lore != "" else ""


## The Lore pages a prop's textures belong to.
static func object_lore(level: String, object: String) -> Array:
	var out := []
	for t: Array in textures_of_object(level, object):
		for l: String in lore_of(t[0], t[1]):
			if not out.has(l):
				out.append(l)
	return out


## Textures of a level's files with writing or a note: [[rel, id], ...], for the level's Inspector.
static func lettered_in_level(level: String) -> Array:
	var out := []
	var lv := level.to_lower()
	for rel: String in _scan:
		if not (rel.contains("\\" + lv + "\\") or rel.get_file().begins_with(lv + ".")):
			continue
		for id: int in _scan[rel]:
			if writing(rel, id) != "" or not note(rel, id).is_empty():
				out.append([_rel_of.get(rel, rel), id])
	return out
