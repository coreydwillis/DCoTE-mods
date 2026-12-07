## The script lines that name a level's object (a door, a prop, an item), for when it is taken out of the level:
## the lines that only act on it can be turned off (commented out, with a mark), and are turned back on when it is
## brought back. Lines that test it (an if or while) or mix it with other code are listed for a person to look at.
##
## The game draws a removed object shrunk to nothing, so it is still there for the scripts and a call on it does no
## harm by itself: what matters is what the script expected, such as a door the player has to open, an item to pick
## up or a wait for it to be used. That is why nothing is changed without asking.
extends RefCounted

const Markers := preload("res://src/UI/MainScreens/LevelViewer/ScriptMarkers.gd")

const ACT := "act"          # the line is one call on the object: it can be turned off
const SET := "set"          # a variable is set from it: can be turned off, but where the variable is used needs a look
const CHECK := "check"      # it is tested, or the line does more: listed only

static var _rx_call := RegEx.create_from_string("^\\s*[A-Za-z_]\\w*\\s*\\(.*\\)\\s*;\\s*$")
static var _rx_set := RegEx.create_from_string("^\\s*([A-Za-z_]\\w*)\\s*=\\s*[A-Za-z_]\\w*\\s*\\(.*\\)\\s*;\\s*$")
static var _rx_bare_head := RegEx.create_from_string("^\\s*(if|while)\\b.*\\)\\s*$|^\\s*else\\s*$")


## The mark a turned-off line starts with (after its indent).
static func mark(name: String) -> String:
	return "// [dcotemod: removed %s] " % name


## Every line in the level's scripts that names one of names (the game's names, with _), each
## {rel, line (1-based), text, name, kind}, plus "var" for SET. text_of(rel) gives the text of a script open
## in the editor ("" for none), so unsaved changes count.
static func find(work: String, level: String, names: PackedStringArray, text_of := Callable()) -> Array:
	var r := []
	if names.is_empty():
		return r
	var quoted := PackedStringArray()
	for n in names:
		quoted.append("\"" + n.to_upper() + "\"")
	for rel: String in scripts(work, level):
		var text := ""
		if text_of.is_valid():
			text = text_of.call(rel)
		if text == "":
			text = TextCodec.read_file(work.path_join(rel))
		var lines := text.replace("\r\n", "\n").split("\n")
		for i in lines.size():
			var up := lines[i].to_upper()
			for k in quoted.size():
				if not up.contains(quoted[k]):
					continue
				var code := _code(lines[i])
				if not code.to_upper().contains(quoted[k]):
					continue   # only in a comment (or a line already turned off)
				var hit := {"rel": rel, "line": i + 1, "text": lines[i], "name": names[k], "kind": CHECK}
				var bare := _after_bare_head(lines, i)
				if _rx_call.search(code) and _one_statement(code) and not bare:
					hit["kind"] = ACT
				else:
					var m := _rx_set.search(code)
					if m and _one_statement(code) and not bare:
						hit["kind"] = SET
						hit["var"] = m.get_string(1)
				r.append(hit)
				break
	return r


## The lines turned off for names: {rel, line, text, name}.
static func find_turned_off(work: String, level: String, names: PackedStringArray, text_of := Callable()) -> Array:
	var r := []
	for rel: String in scripts(work, level):
		var text := ""
		if text_of.is_valid():
			text = text_of.call(rel)
		if text == "":
			text = TextCodec.read_file(work.path_join(rel))
		if not text.contains("// [dcotemod: removed "):
			continue
		var lines := text.replace("\r\n", "\n").split("\n")
		for i in lines.size():
			for n in names:
				if lines[i].strip_edges().begins_with(mark(n)):
					r.append({"rel": rel, "line": i + 1, "text": lines[i], "name": n})
					break
	return r


## The line turned off: its indent, the mark, then the line.
static func turned_off(text: String, name: String) -> String:
	var indent := text.substr(0, text.length() - text.strip_edges(true, false).length())
	return indent + mark(name) + text.strip_edges(true, false)


## A turned-off line as it was.
static func turned_on(text: String, name: String) -> String:
	var at := text.find(mark(name))
	return text if at < 0 else text.substr(0, at) + text.substr(at + mark(name).length())


## The level's scripts, relative to the work folder, with /.
static func scripts(work: String, level: String) -> PackedStringArray:
	var r := PackedStringArray()
	for top: String in Markers.folders_for(work, level):
		_walk(work, top, r)
	return r


static func _walk(work: String, rel: String, out: PackedStringArray) -> void:
	var dir := work.path_join(rel)
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "hfs":
			out.append(rel.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_walk(work, rel.path_join(d), out)


## The line without its comment.
static func _code(l: String) -> String:
	var in_str := false
	for i in l.length() - 1:
		if l[i] == "\"":
			in_str = not in_str
		elif not in_str and l[i] == "/" and l[i + 1] == "/":
			return l.substr(0, i)
	return l


## One statement: a single ; at the end (outside strings), no braces.
static func _one_statement(code: String) -> bool:
	var in_str := false
	var semis := 0
	for c in code:
		if c == "\"":
			in_str = not in_str
		elif not in_str and (c == "{" or c == "}"):
			return false
		elif not in_str and c == ";":
			semis += 1
	return semis == 1


## The line is the body of an if, while or else without braces: turning it off would make the next line the body.
static func _after_bare_head(lines: PackedStringArray, i: int) -> bool:
	var k := i - 1
	while k >= 0:
		var c := _code(lines[k]).strip_edges()
		if c != "":
			return _rx_bare_head.search(c) != null
		k -= 1
	return false


## Changes one line of a script file that isn't open (old: what it must still be). Returns "" or what went wrong.
static func replace_line_in_file(path: String, line: int, old: String, new: String) -> String:
	if not FileAccess.file_exists(path):
		return "%s is missing" % path.get_file()
	# split on \n only, keeping each line's own \r: files can mix line endings
	var lines := TextCodec.read_file(path).split("\n")
	if line < 1 or line > lines.size() or lines[line - 1].trim_suffix("\r") != old:
		return "line %d of %s has changed" % [line, path.get_file()]
	lines[line - 1] = new + ("\r" if lines[line - 1].ends_with("\r") else "")
	if TextCodec.write_file(path, "\n".join(lines)) != OK:
		return "could not write " + path.get_file()
	return ""
