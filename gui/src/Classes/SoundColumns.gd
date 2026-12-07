## What the Sounds screen and Choose a Sound show about a sound, a column each instead of one long description:
## its note or text, the scripts that play it and the levels it belongs to. A filter matches any of them; the
## names that match come first in their cell, so they are in sight, and the matching text is highlighted.
extends RefCounted

const HIGHLIGHT := Color(0.95, 0.75, 0.2, 0.35)


## Your note, else what the game's text or dcotemod says it is ("" when nothing is known).
static func note(rel: String) -> String:
	if Global.sound_notes.has(rel):
		return Global.sound_notes[rel]
	var i: Dictionary = Global.sound_info.get(rel, {})
	if i.has("description"):
		return i["description"]
	if i.has("text"):
		return "“%s”" % i["text"]
	return ""


## The scripts that play it (file names without .hfs), the ones matching needle first.
static func scripts(rel: String, needle := "") -> PackedStringArray:
	var seen := {}
	var out := PackedStringArray()
	for u in Global.sound_info.get(rel, {}).get("uses", []):
		var n := String(u[0]).get_file().get_basename()
		if not seen.has(n):
			seen[n] = true
			out.append(n)
	return _matching_first(out, needle)


## Voice and music: the folder under the category (01_HOUSE). Sound effects: the levels whose sound bank holds it.
static func levels(rel: String, needle := "") -> PackedStringArray:
	var out := PackedStringArray()
	if rel.begins_with("SFX/"):
		for b in Global.sound_info.get(rel, {}).get("banks", []):
			out.append(String(b))
	else:
		var parts := rel.split("/")
		if parts.size() > 2:
			out.append(parts[1])
	return _matching_first(out, needle)


static func _matching_first(names: PackedStringArray, needle: String) -> PackedStringArray:
	if needle == "":
		return names
	var hit := PackedStringArray()
	var rest := PackedStringArray()
	for n in names:
		(hit if n.to_lower().contains(needle) else rest).append(n)
	return hit + rest


## Whether needle (lower case) is in the sound's name, speaker, note, scripts or levels.
static func matches(rel: String, needle: String) -> bool:
	if needle == "":
		return true
	var i: Dictionary = Global.sound_info.get(rel, {})
	if rel.to_lower().contains(needle) or String(i.get("speaker", "")).to_lower().contains(needle) or note(rel).to_lower().contains(needle):
		return true
	for n in scripts(rel) + levels(rel):
		if n.to_lower().contains(needle):
			return true
	return false


## Makes column col of item draw a highlight behind each place needle_of() is in its text (needle_of: () -> String,
## so a filter typed later is used). Not for a column with an icon: a custom cell draws no icon.
static func highlight(tree: Tree, item: TreeItem, col: int, needle_of: Callable) -> void:
	item.set_cell_mode(col, TreeItem.CELL_MODE_CUSTOM)
	item.set_custom_draw_callback(col, _draw.bind(tree, col, needle_of))


static func _draw(item: TreeItem, rect: Rect2, tree: Tree, col: int, needle_of: Callable) -> void:
	var needle: String = needle_of.call()
	if needle == "":
		return
	var text := item.get_text(col)
	var low := text.to_lower()
	var at := low.find(needle)
	if at < 0:
		return
	var font := tree.get_theme_font("font")
	var fs := tree.get_theme_font_size("font_size")
	var x0 := rect.position.x   # the rect starts where the cell's text does
	match item.get_text_alignment(col):
		HORIZONTAL_ALIGNMENT_RIGHT, HORIZONTAL_ALIGNMENT_CENTER:
			return   # only left-aligned text is highlighted
	while at >= 0:
		var x := x0 + font.get_string_size(text.substr(0, at), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var w := font.get_string_size(text.substr(at, needle.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(x, rect.position.y + 2, w, rect.size.y - 4).intersection(rect)
		if r.size.x > 0:
			tree.draw_rect(r, HIGHLIGHT)
		at = low.find(needle, at + needle.length())
