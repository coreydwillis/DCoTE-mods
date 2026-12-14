class_name ProjectFile
## Reads a project.dcotemod. Projects are shared between people, and Godot's ConfigFile can make any object a file asks
## for, also one with a script, which then runs. A project file only holds text, numbers, lists and switches, so a file
## with an object in it is refused before ConfigFile sees it.

const OBJECTS := "\\b(Object|Resource|SubResource|ExtResource)\\b"


## Reads file into cfg. False, with cfg as it was, if the file can't be read or asks for an object.
static func read(file: String, cfg: ConfigFile) -> bool:
	var text := FileAccess.get_file_as_string(file)
	if FileAccess.get_open_error() != OK or not is_safe(text):
		return false
	# the text that was checked, not the file again
	return cfg.parse(text) == OK


static func is_safe(text: String) -> bool:
	var objects := RegEx.create_from_string(OBJECTS)
	if objects.search(text) == null:
		return true
	# The word may just be in a description. Leave out the texts in quotes, and refuse what could make this see other
	# quotes than Godot does: a comment, or a section name with a quote in it. Mod Studio writes neither.
	var outside := PackedStringArray()
	var start := 0
	var i := 0
	while i < text.length():
		if text[i] != "\"":
			i += 1
			continue
		outside.append(text.substr(start, i - start))
		if outside[-1].get_slice("\n", outside[-1].count("\n")).strip_edges().begins_with("["):
			return false
		i += 1
		while i < text.length() and text[i] != "\"":
			i += 2 if text[i] == "\\" else 1
		i += 1
		start = i
	outside.append(text.substr(start))
	var rest := " ".join(outside)
	return not rest.contains(";") and objects.search(rest) == null
