## Ready-made checks to put around script lines (Edit > Insert Safety Check), so a step is skipped instead of going
## wrong when a character was killed or is gone, a door isn't in the state the script expects, or a step must run
## only once. Each is written the way the game's own scripts are: the function's result is put in a variable and
## the variable is tested (the game never calls a function inside an if). The variables are declared at the top of
## the script, once, since an undeclared name stops the compiler.
##
## In a snippet, BODY is the selected lines (or the line the caret is on), indented one step; the words in CAPITALS
## that the snippet lists as fields (NAME, DOOR, ITEM, FLAG) are selected together after inserting, to type over.
extends RefCounted

const INDENT := "    "   # the game's scripts indent with four spaces

## [title, tip, fields, variables {name: type}, lines]
const SNIPPETS := [
	["Only If a Character Is Alive", "Runs the lines only while the character is there and alive: for talking, moving or animating someone the player may have killed",
		["NAME"], {"nGuard": "int"}, [
		"nGuard = IsCharacterAliveAndActive(\"NAME\");",
		"if (nGuard == 1)",
		"{",
		"BODY",
		"}"]],
	["Only If a Character Is Dead or Gone", "Runs the lines once the character was killed or has left: for what happens after a fight",
		["NAME"], {"nGuard": "int"}, [
		"nGuard = IsCharacterAliveAndActive(\"NAME\");",
		"if (nGuard == 0)",
		"{",
		"BODY",
		"}"]],
	["Only If a Character Exists", "Runs the lines only when the level has the character (alive or not): for lines that look a character up by name",
		["NAME"], {"nGuard": "int"}, [
		"nGuard = DoesCharacterExist(\"NAME\");",
		"if (nGuard == 1)",
		"{",
		"BODY",
		"}"]],
	["Spawn Only If Not There Yet", "Runs the lines only when no character of that name exists, even an inactive one: put it around a spawn so a second run doesn't make a double",
		["NAME"], {"nGuard": "int"}, [
		"nGuard = DoesCharacterExistIncInactiveEx(\"NAME\");",
		"if (nGuard == 0)",
		"{",
		"BODY",
		"}"]],
	["Say Only If the Speaker Is Alive", "A line of dialog that is skipped when the speaker was killed, instead of a dead body talking",
		["NAME"], {"nGuard": "int"}, [
		"nGuard = IsCharacterAliveAndActive(\"NAME\");",
		"if (nGuard == 1)",
		"{",
		"BODY",
		"}"]],
	["-"],
	["Only If a Door Is Open", "Runs the lines only when the door is open", ["DOOR"], {"nGuard": "int"}, [
		"nGuard = D_GetDoorOpen(\"DOOR\");",
		"if (nGuard == 1)",
		"{",
		"BODY",
		"}"]],
	["Only If a Door Is Closed", "Runs the lines only when the door is shut", ["DOOR"], {"nGuard": "int"}, [
		"nGuard = D_GetDoorOpen(\"DOOR\");",
		"if (nGuard == 0)",
		"{",
		"BODY",
		"}"]],
	["Only If a Door Is Unlocked", "Runs the lines only when the door isn't locked", ["DOOR"], {"nGuard": "int"}, [
		"nGuard = D_GetDoorLocked(\"DOOR\");",
		"if (nGuard == 0)",
		"{",
		"BODY",
		"}"]],
	["Only If the Player Has an Item", "Runs the lines only when the item is in the player's inventory", ["ITEM"], {"nGuard": "int"}, [
		"nGuard = D_GetInventoryItem(\"ITEM\");",
		"if (nGuard > 0)",
		"{",
		"BODY",
		"}"]],
	["Only Once (a Global Flag)", "Runs the lines the first time only: a global number remembers it was done (give the flag a name of your own; whether the game needs a new global made first is not known yet, so test it)",
		["FLAG"], {"nGuard": "int"}, [
		"nGuard = D_GetGlobalInt(\"FLAG\");",
		"if (nGuard == 0)",
		"{",
		INDENT + "D_SetGlobalInt(\"FLAG\", 1);",
		"BODY",
		"}"]],
	["-"],
	["Wait Until a Character Is Dead (at Most 60 s)", "Waits for the character to be killed or gone, but gives up after 60 seconds, so the script can't wait forever",
		["NAME"], {"nGuard": "int", "nGuardWait": "int"}, [
		"nGuardWait = 0;",
		"nGuard = IsCharacterAliveAndActive(\"NAME\");",
		"while (nGuard == 1)",
		"{",
		INDENT + "Wait(0.5F);",
		INDENT + "nGuardWait = nGuardWait + 1;",
		INDENT + "nGuard = IsCharacterAliveAndActive(\"NAME\");",
		INDENT + "if (nGuardWait > 120)",
		INDENT + "{",
		INDENT + INDENT + "nGuard = 0;",
		INDENT + "}",
		"}",
		"BODY"]],
	["Wait Until a Door Is Open (at Most 60 s)", "Waits for the door to open, but gives up after 60 seconds: for a door that was removed or can't be opened any more",
		["DOOR"], {"nGuard": "int", "nGuardWait": "int"}, [
		"nGuardWait = 0;",
		"nGuard = D_GetDoorOpen(\"DOOR\");",
		"while (nGuard == 0)",
		"{",
		INDENT + "Wait(0.5F);",
		INDENT + "nGuardWait = nGuardWait + 1;",
		INDENT + "nGuard = D_GetDoorOpen(\"DOOR\");",
		INDENT + "if (nGuardWait > 120)",
		INDENT + "{",
		INDENT + INDENT + "nGuard = 1;",
		INDENT + "}",
		"}",
		"BODY"]],
]


## First-person shots (Edit > Insert Camera Shot). The game has no free camera a script can place: its cutscenes are
## animations stored in the level (D_PlayDobCutScene), and its scripted moments in the player's own view take control
## away (D_SetInputMode 1), turn the view to a point (D_PlayerLookAtPoint), zoom (D_SetFovOverride: on, from, to, seconds;
## 55 is the normal view) and give control back (D_SetInputMode 0). These are written the way those scripts do it.
const CAMERA_IDS := 1000   # menu ids of the camera snippets start here
const CAMERA := [
	["First-Person Shot: Look at a Point", "Takes the player's control away, turns the view to a point over a second, runs the lines, then gives control back. Move the point with the Levels screen's markers",
		["0F, 0F, 0F"], {"ptShot": "Point"}, [
		"D_SetInputMode(1, 2F, 1);",
		"ptShot = MakePoint(0F, 0F, 0F);",
		"D_PlayerLookAtPoint(ptShot, 1F);",
		"Wait(1F);",
		"BODY",
		"D_SetInputMode(0, 2F, 1);"]],
	["No Player Control", "Takes the player's control away while the lines run (a scene plays out in their own view), then gives it back",
		[], {}, [
		"D_SetInputMode(1, 2F, 1);",
		"BODY",
		"D_SetInputMode(0, 2F, 1);"]],
	["-"],
	["Zoom In, Then Back", "Narrows the view from 55 to 30 over 2 seconds while the lines run, then puts it back. Type other numbers over them",
		["30F, 2F"], {}, [
		"D_SetFovOverride(1, 55F, 30F, 2F);",
		"BODY",
		"D_SetFovOverride(0, 30F, 55F, 0F);"]],
	["Slow Look Then Zoom", "Turns the view to a point over 2 seconds, then zooms in on it over 3, holds, and puts everything back",
		["0F, 0F, 0F"], {"ptShot": "Point"}, [
		"D_SetInputMode(1, 2F, 1);",
		"ptShot = MakePoint(0F, 0F, 0F);",
		"D_PlayerLookAtPoint(ptShot, 2F);",
		"Wait(2F);",
		"D_SetFovOverride(1, 55F, 25F, 3F);",
		"Wait(3F);",
		"BODY",
		"D_SetFovOverride(0, 25F, 55F, 0F);",
		"D_SetInputMode(0, 2F, 1);"]],
]


## Common events (Edit > Insert Common Event): one line, or a few, added after the caret's line, written as the game's
## own scripts call these functions. The numbers and names in fields are selected to type over. Items are the names in
## the game's Inventory settings (Logic > Settings > Inventory), weapons the names its scripts give them.
const EVENT_IDS := 2000   # menu ids of the common events start here
const EVENTS := [
	["Lower Sanity", "Takes sanity away, as the game's frightening sights do (the game uses 1 to 50; 100 is full)",
		["10F"], {}, ["D_SmReduceSanity(10F);"]],
	["Restore Full Sanity", "Sets sanity back to full", [], {}, ["D_SmSetSanity(100F);"]],
	["Turn Sanity Loss Off or On", "0 stops sanity loss, 1 turns it back on", ["0"], {}, ["D_EnableSanityLoss(0);"]],
	["-"],
	["Hurt the Player", "Damages the player: the body part (any, head, torso, arms, legs), the kind (impact, ballistic, heat) and how much",
		["\"any\", \"impact\", 15F"], {}, ["D_PlayerApplyDamage(\"any\", \"impact\", 15F);"]],
	["Heal the Player", "Sets the player's health, 0 to 100 (100 is full). Injuries such as broken bones stay: they need items",
		["100F"], {}, ["D_PlayerHealthSet(100F);"]],
	["Kill the Player", "Ends the game with the death screen: impact, ballistic, heat or choking", ["impact"], {},
		["D_PlayerKill(\"impact\");"]],
	["Turn Player Damage Off or On", "0 makes the player take no damage, 1 turns it back on", ["0"], {}, ["D_EnablePlayerDamage(0);"]],
	["Change How Much Damage Hurts", "Scales the health the player loses: 0.5 is half, 1 is the game's normal", ["0.5F"], {},
		["D_SetPlayerHealthLossMultiplier(0.5F);"]],
	["Turn Falling Damage Off or On", "0 lets the player fall without harm, 1 turns it back on", ["0"], {}, ["D_EnableFallingDamage(0);"]],
	["-"],
	["Give an Item", "Puts an item in the inventory, such as BANDAGES, SPLINT or a key", ["ITEM", "1"], {},
		["D_AddToInventory(\"ITEM\", 1);"]],
	["Take an Item Away", "Removes every one of an item from the inventory", ["ITEM"], {}, ["D_RemoveAllOfItem(\"ITEM\");"]],
	["Give a Weapon", "Gives a weapon with ammunition: coltsemi, coltrevolver, shotgundouble, springfieldrifle, tommygun, crowbar",
		["coltsemi", "10"], {}, ["D_AddPlayerWeaponItem(\"coltsemi\", 10, 1);"]],
	["Take a Weapon Away", "Removes a weapon from the player", ["coltsemi"], {}, ["D_RemovePlayerWeaponEx(\"coltsemi\");"]],
	["-"],
	["Lock or Unlock a Door", "1 locks the door, 0 unlocks it", ["DOOR"], {}, ["D_SetDoorLocked(\"DOOR\", 1);"]],
	["Open or Close a Door", "1 opens the door, 0 closes it", ["DOOR"], {}, ["D_SetDoorOpen(\"DOOR\", 1);"]],
	["Shake the Camera", "Plays one of the game's camera shakes, such as SHELL_HITS or HEAT_DAMAGE_SHAKE_MINOR", ["SHELL_HITS"], {},
		["D_PlayCameraShake(\"SHELL_HITS\");"]],
	["Clear Blood from the Screen", "Removes the blood the player's wounds put on the screen", [], {}, ["D_RemoveAllBloodFromScreen();"]],
	["-"],
	["Wait", "Pauses this script for some seconds", ["1F"], {}, ["Wait(1F);"]],
	["Set a Global Number", "Sets a global number other scripts can read (D_GetGlobalInt)", ["FLAG", "1"], {},
		["D_SetGlobalInt(\"FLAG\", 1);"]],
	["Autosave", "Saves the game, as the game does at the start of some areas", [], {}, ["D_AutoSave();"]],
	["Go to Another Level", "Loads a level, such as 01_HOUSE (see Levels for the names)", ["01_HOUSE"], {},
		["D_LoadLevel(\"01_HOUSE\");"]],
]


static func titles() -> Array:
	return SNIPPETS.map(func(s: Array) -> String: return s[0])


## Puts snippet i around the selected lines (or the caret's line) as one step to undo, declares its variables,
## and selects its fields to type over.
static func insert(ed: CodeEdit, i: int) -> void:
	insert_from(ed, SNIPPETS, i)


static func insert_from(ed: CodeEdit, list: Array, i: int) -> void:
	var s: Array = list[i]
	if s.size() < 5:
		return
	var fields: Array = s[2]
	var vars: Dictionary = s[3]
	var lines: Array = s[4]
	if not lines.has("BODY"):
		_insert_after(ed, lines, vars, fields)
		return
	# the lines to wrap: whole lines of the selection, or the caret's line
	var a := ed.get_caret_line()
	var b := a
	if ed.has_selection():
		a = ed.get_selection_from_line()
		b = ed.get_selection_to_line()
		if b > a and ed.get_selection_to_column() == 0:
			b -= 1   # a selection ending at the start of a line doesn't take that line
	var body := PackedStringArray()
	for l in range(a, b + 1):
		body.append(ed.get_line(l))
	var base := _indent_of(body)
	var empty := "".join(body).strip_edges() == ""
	var out := PackedStringArray()
	for l: String in lines:
		if l == "BODY":
			if empty:
				out.append(base + (INDENT if lines.find("{") >= 0 and lines.find("{") < lines.find("BODY") and not _after_loop(lines) else "") + "// your lines here")
			else:
				var deeper := lines.find("{") >= 0 and lines.find("{") < lines.find("BODY") and not _after_loop(lines)
				for bl in body:
					out.append((INDENT + bl if deeper and bl.strip_edges() != "" else bl))
		else:
			out.append(base + l)
	var decls := _missing_decls(ed.text, vars)
	ed.begin_complex_operation()
	ed.deselect()
	ed.remove_secondary_carets()
	var last := ed.get_line(b)
	ed.remove_text(a, 0, b, last.length())
	ed.insert_text("\n".join(out), a, 0)
	var shift := 0
	if not decls.is_empty():
		var at := _decl_line(ed)
		ed.insert_text("\n".join(decls) + "\n", at, 0)
		shift = decls.size()
	ed.end_complex_operation()
	_select_fields(ed, a + shift, a + shift + out.size() - 1, fields)


## Adds lines after the caret's line (the end of a selection), with that line's indent, or on the caret's line
## itself when it is blank. One step to undo.
static func _insert_after(ed: CodeEdit, lines: Array, vars: Dictionary, fields: Array) -> void:
	var at := ed.get_selection_to_line() if ed.has_selection() else ed.get_caret_line()
	var here := ed.get_line(at)
	var blank := here.strip_edges() == ""
	var base := _indent_of(PackedStringArray([here]))
	if here.strip_edges() == "{":
		base += INDENT   # right after an opening brace: inside the block
	var out := PackedStringArray()
	for l: String in lines:
		out.append(base + l)
	var decls := _missing_decls(ed.text, vars)
	ed.begin_complex_operation()
	ed.deselect()
	ed.remove_secondary_carets()
	var first := at
	if blank:
		ed.remove_text(at, 0, at, here.length())
		ed.insert_text("\n".join(out), at, 0)
	else:
		ed.insert_text("\n" + "\n".join(out), at, here.length())
		first = at + 1
	var shift := 0
	if not decls.is_empty():
		var d := _decl_line(ed)
		ed.insert_text("\n".join(decls) + "\n", d, 0)
		if d <= first:
			shift = decls.size()
	ed.end_complex_operation()
	_select_fields(ed, first + shift, first + shift + out.size() - 1, fields)


## The indent the wrapped lines share (the first non-blank one's).
static func _indent_of(body: PackedStringArray) -> String:
	for l in body:
		if l.strip_edges() != "":
			return l.substr(0, l.length() - l.strip_edges(true, false).length())
	return ""


## The body comes after a wait loop, not inside it.
static func _after_loop(lines: Array) -> bool:
	return lines.find("BODY") > lines.rfind("}")


## Declarations the script doesn't have yet.
static func _missing_decls(text: String, vars: Dictionary) -> PackedStringArray:
	var r := PackedStringArray()
	var names := vars.keys()
	names.sort()
	for v: String in names:
		var rx := RegEx.create_from_string("(?m)^\\s*%s\\s+%s\\s*;" % [vars[v], v])
		if rx.search(text) == null:
			r.append("%s %s;" % [vars[v], v])
	return r


## Where declarations go: after the script's first declarations (and the Print line the game's scripts start with).
static func _decl_line(ed: CodeEdit) -> int:
	var rx := RegEx.create_from_string("^\\s*(int|Float|String|Character|Point|Quaternion)\\s+\\w+\\s*;")
	var at := 0
	for l in ed.get_line_count():
		var t := ed.get_line(l).strip_edges()
		if rx.search(t):
			at = l + 1
		elif t == "" or t.begins_with("//") or (l == 0 and t.begins_with("Print(")):
			if l == 0:
				at = 1
			continue
		else:
			break
	return at


## Selects every field word in the lines, with one caret each, to type over at once.
static func _select_fields(ed: CodeEdit, from: int, to: int, fields: Array) -> void:
	var first := true
	for l in range(from, mini(to, ed.get_line_count() - 1) + 1):
		var t := ed.get_line(l)
		for f: String in fields:
			var at := t.find(f)
			while at >= 0:
				if first:
					ed.select(l, at, l, at + f.length())
					ed.set_caret_line(l, false)
					ed.set_caret_column(at + f.length(), false)
					first = false
				else:
					var c := ed.add_caret(l, at + f.length())
					if c >= 0:
						ed.select(l, at, l, at + f.length(), c)
				at = t.find(f, at + f.length())
	if first:
		ed.set_caret_line(from)
	ed.center_viewport_to_caret()
