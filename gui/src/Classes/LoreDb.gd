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
	"place": ["Places", "places"], "event": ["Events", "events"], "level": ["Levels", "levels"],
}

static var _by_id := {}
static var _by_name := {}       # lowercased title, alias, character or level name -> id
static var _by_character := {}  # Characters screen name, lowercased -> id
static var _by_level := {}      # level name, lowercased -> id
static var _names: Array = []   # [name, id], longest first, for linking names in text
static var _built := false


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
