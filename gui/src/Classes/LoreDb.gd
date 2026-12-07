## The lore database (LoreData) with its indexes, for every screen: find an entry by id, by any name the game or its
## files use (a title, an alias, a Characters screen name, a level name), and turn an entry's text into BBCode with
## links. Built once, on first use; lookups are dictionary reads.
##
## Screens use it to put names to things: LoreDb.find("Zadok Allen"), LoreDb.for_character("Joe Sargent"),
## LoreDb.for_level("09_reef"). The links it writes are "lore:<id>", "char:<name>", "level:<name>", "text:<words>".
extends RefCounted

const LoreData := preload("res://src/Classes/LoreData.gd")

## type -> [heading in the list, plural]
const TYPES := {
	"character": ["Characters", "characters"], "group": ["Groups", "groups"], "creature": ["Creatures", "creatures"],
	"place": ["Places", "places"], "event": ["Events", "events"], "symbol": ["Symbols", "symbols"],
	"trade": ["Trade and Goods", "trade and goods"], "level": ["Levels", "levels"],
}

static var _by_id := {}
static var _by_name := {}       # lowercased title, alias, character or level name -> id
static var _by_character := {}  # Characters screen name, lowercased -> id
static var _by_level := {}      # level name, lowercased -> id
static var _names: Array = []   # [name, id], longest first, for linking names in text
static var _built := false
static var _match_words: Array = []   # [lower-case words, id]: names and "words" to find in texture writing


static func _build() -> void:
	if _built:
		return
	_built = true
	for e: Dictionary in LoreData.ENTRIES:
		var id: String = e["id"]
		_by_id[id] = e
		var names: Array = [String(e["title"])] + Array(e.get("aliases", []))
		for n: String in names:
			if n != "" and not _by_name.has(n.to_lower()):
				_by_name[n.to_lower()] = id
				_names.append([n, id])
		var ch := String(e.get("character", ""))
		if ch != "":
			_by_character[ch.to_lower()] = id
			if not _by_name.has(ch.to_lower()):
				_by_name[ch.to_lower()] = id
		for l: String in e.get("levels", []):
			_by_level[l.to_lower()] = id
			_by_name[l.to_lower()] = id
		# what writing on a texture must have to belong here: the page's names of 5 letters or more, and its
		# "words" (fragments a sign is known to show, such as a surname alone)
		for n: String in names + Array(e.get("words", [])):
			if n.length() >= 5 or e.get("words", []).has(n):
				_match_words.append([n.to_lower(), id])
	# longer names first, so "Gilman House" links before "Gilman"
	_names.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).length() > String(b[0]).length())


static func entries() -> Array:
	_build()
	return LoreData.ENTRIES


static func get_entry(id: String) -> Dictionary:
	_build()
	return _by_id.get(id, {})


## The entry a name stands for (a title, alias, character or level name, any case), or {}.
static func find(name: String) -> Dictionary:
	_build()
	return _by_id.get(_by_name.get(name.strip_edges().to_lower(), ""), {})


static func for_character(name: String) -> Dictionary:
	_build()
	var id: String = _by_character.get(name.to_lower(), _by_name.get(name.to_lower(), ""))
	return _by_id.get(id, {})


static func for_level(level: String) -> Dictionary:
	_build()
	return _by_id.get(_by_level.get(level.to_lower(), ""), {})


## Entries whose title, names or text have all these words.
static func search(words: String, type := "") -> Array:
	_build()
	var ws := words.strip_edges().to_lower().split(" ", false)
	var out := []
	for e: Dictionary in LoreData.ENTRIES:
		if type != "" and e["type"] != type:
			continue
		var hay := ("%s %s %s %s %s" % [e["title"], " ".join(e.get("aliases", [])), e.get("summary", ""), e.get("body", ""), e.get("character", "")]).to_lower()
		if ws.is_empty() or Array(ws).all(func(w: String) -> bool: return hay.contains(w)):
			out.append(e)
	return out


## Other entries that link to this one.
static func linked_from(id: String) -> Array:
	_build()
	var out := []
	for e: Dictionary in LoreData.ENTRIES:
		if e["id"] != id and (String(e.get("body", "")).contains("[[%s]]" % id) or String(e.get("body", "")).contains("[[%s|" % id)):
			out.append(e)
	return out


## An entry's body as BBCode: [[id]] and [[id|words]] become links, and the first mention of each other entry's
## name in plain text is linked too.
static func body_bbcode(e: Dictionary) -> String:
	_build()
	var text := String(e.get("body", "")).replace("[", "\u0001").replace("]", "\u0002")
	# explicit links first, kept out of the name search with placeholders
	var links: Array = []
	var re := RegEx.create_from_string("\u0001\u0001([a-z0-9_]+)(?:\\|([^\u0002]+))?\u0002\u0002")
	var linked := {e["id"]: true}
	for m in re.search_all(text):
		var id := m.get_string(1)
		var target := get_entry(id)
		var words := m.get_string(2) if m.get_string(2) != "" else String(target.get("title", id))
		if m.get_string(2) == "" and words.begins_with("The ") and text.substr(maxi(0, m.get_start() - 4), 4).to_lower() == "the ":
			words = words.substr(4)   # "the [[marsh_family]]" reads "the Marsh Family", not "the The Marsh Family"
		links.append("[url=lore:%s]%s[/url]" % [id, words] if not target.is_empty() else words)
		linked[id] = true
	var k := 0
	for m in re.search_all(text):
		text = text.replace(m.get_string(0), "\u0003%d\u0003" % k)
		k += 1
	# then the first plain mention of each other entry's name
	for pair: Array in _names:
		var id: String = pair[1]
		if linked.has(id):
			continue
		var at := _word_at(text, String(pair[0]))
		if at >= 0:
			var n := String(pair[0]).length()
			links.append("[url=lore:%s]%s[/url]" % [id, text.substr(at, n)])
			text = text.left(at) + "\u0003%d\u0003" % (links.size() - 1) + text.substr(at + n)
			linked[id] = true
	text = text.replace("\u0001", "[lb]").replace("\u0002", "[rb]")
	for i in links.size():
		text = text.replace("\u0003%d\u0003" % i, links[i])
	return text


## Where a name stands as whole words in text (not inside a link placeholder), or -1.
static func _word_at(text: String, name: String) -> int:
	var from := 0
	while true:
		var at := text.findn(name, from)
		if at < 0:
			return -1
		var before := text[at - 1] if at > 0 else " "
		var after := text[at + name.length()] if at + name.length() < text.length() else " "
		if not _is_word(before) and not _is_word(after) and before != "\u0003":
			return at
		from = at + 1
	return -1


static func _is_word(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "_" or c == "'"


## The pages whose names (or "words") stand as whole words in some text, such as the writing read on a texture.
static func ids_in_text(text: String) -> Array:
	_build()
	var out := []
	var t := " %s " % text.to_lower().replace("
", " ")
	for pair: Array in _match_words:
		if out.has(pair[1]):
			continue
		if _word_at(t, String(pair[0])) >= 0:
			out.append(pair[1])
	return out


const POSES := ["clasped", "behind", "akimbo", "attention"]

## How a page's picture is taken: "mugshot" (an entry's portrait field, for those jailed and the villains), "mystery"
## for creatures and symbols, else "studio".
static func portrait_style(e: Dictionary) -> String:
	if e.has("portrait"):
		return String(e["portrait"])
	return "mystery" if String(e.get("type", "")) in ["creature", "symbol"] else "studio"


## The pose for a page's picture: an entry's pose field, standing to attention for a mug shot, else one of POSES.
static func portrait_pose(e: Dictionary) -> String:
	if e.has("pose"):
		return String(e["pose"])
	if portrait_style(e) == "mugshot":
		return "attention"
	return POSES[posmod(hash(String(e.get("id", ""))), POSES.size())]


## The carvings (LoreData.STATUES) in a level's room, with the pages that show them: [[statue, [entry ids]], ...].
static func statues_in_room(level: String, room: int) -> Array:
	return _statues_where(func(s: Dictionary) -> bool:
		return String(s["level"]).to_lower() == level.to_lower() and int(s["room"]) == room)


## The carvings cut in a texture of a level's scenery (texture id of Backgrounds\<level>\NifExport.pc.naf).
static func statues_of_texture(rel: String, id: int) -> Array:
	var p := rel.replace("\\", "/").split("/")
	if p.size() < 3 or p[0].to_lower() != "backgrounds":
		return []
	return _statues_where(func(s: Dictionary) -> bool:
		return String(s["level"]).to_lower() == p[1].to_lower() and int(s["texture"]) == id)


static func _statues_where(test: Callable) -> Array:
	_build()
	var out := []
	for sid: String in LoreData.STATUES:
		var s: Dictionary = LoreData.STATUES[sid]
		if not test.call(s):
			continue
		var pages := []
		for x: Dictionary in LoreData.ENTRIES:
			if (x.get("statues", []) as Array).has(sid):
				pages.append(x["id"])
		out.append([s, pages])
	return out


## The level page for a script folder ("02_streets_one" finds Streets One, whose files are 02_STREETS_ONE_PT1...).
static func for_folder(folder: String) -> Dictionary:
	var e := for_level(folder)
	if not e.is_empty() or folder == "":
		return e
	for x: Dictionary in LoreData.ENTRIES:
		for l: String in x.get("levels", []):
			if l.to_lower().begins_with(folder.to_lower()):
				return x
	return {}


## The pages a script is about: its level's, its characters', and those whose names its strings have. [id, why].
static func for_script(folder: String, characters: Array, text: String) -> Array:
	var out := []
	var seen := {}
	var page := for_folder(folder)
	if not page.is_empty():
		out.append([page["id"], "Its level"])
		seen[page["id"]] = true
	for c: String in characters:
		var e := for_character(c)
		if not e.is_empty() and not seen.has(e["id"]):
			out.append([e["id"], "A character it uses (%s)" % c])
			seen[e["id"]] = true
	var strings := PackedStringArray()
	for m in RegEx.create_from_string("\"([^\"]{4,})\"").search_all(text):
		strings.append(m.get_string(1).replace("_", " "))
	for id: String in ids_in_text(" ".join(strings)):
		if not seen.has(id):
			out.append([id, "Named in it"])
			seen[id] = true
	return out


## The Full Edition's pages (LoreData.EDITION): [[title, [entries]], ...]. Entries no page names go on the last.
static func edition() -> Array:
	_build()
	var out := []
	var placed := {}
	for p: Array in LoreData.EDITION:
		var list := []
		for id: String in p[1]:
			if _by_id.has(id) and not placed.has(id):
				list.append(_by_id[id])
				placed[id] = true
		out.append([p[0], list])
	for e: Dictionary in LoreData.ENTRIES:
		if not placed.has(e["id"]):
			out.back()[1].append(e)
	return out
