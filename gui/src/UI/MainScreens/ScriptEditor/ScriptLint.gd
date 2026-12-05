## Checks a script against the language's rules and the game's own use of each function, as the editor shows it:
## each problem is {line, from, to (columns), error (bool), text}. The game's compiler takes many mistakes without a
## word (a missing semicolon, a wrong number of arguments, a string put in an int) and builds a script that goes
## wrong in the game, or stops on others with no line number (an unknown name): this finds them as you type.
## sigs is dcotemod functions --signatures: how the game's scripts call each function.
extends RefCounted

const TYPES := {"int": "i", "Float": "f", "String": "s", "Character": "c", "Point": "p", "Quaternion": "q"}
const KIND_NAMES := {"i": "an int", "f": "a Float", "s": "a String", "c": "a Character", "p": "a Point", "q": "a Quaternion"}
const KEYWORDS := ["if", "else", "while"]
## functions the compiler knows itself, not in the function table
const BUILT_IN := ["Print"]
## C# that the script language does not have (the compiler takes only a small part of C#).
const NOT_IN_LANGUAGE := {
	"for": "There is no for loop: use while with a counter",
	"switch": "There is no switch: use if and else if",
	"case": "There is no switch: use if and else if",
	"return": "There is no return: Exit() ends the script",
	"do": "There is no do loop: use while",
	"break": "There is no break: end the loop with its condition",
	"continue": "There is no continue",
	"void": "There are no functions of your own",
	"var": "Declare variables with their type: int, Float, String, Character, Point or Quaternion",
	"float": "The type is Float, with a capital F",
	"string": "The type is String, with a capital S",
	"bool": "There is no bool: use an int, 0 or 1",
	"true": "There is no true: use 1",
	"false": "There is no false: use 0",
	"null": "There is no null",
	"new": "There is no new: points come from MakePoint(x, y, z)",
}
## the uses a function needs in the game's scripts before its argument counts and kinds are trusted
const TRUST := 3

static var _rx_decl := RegEx.create_from_string("^\\s*(int|Float|String|Character|Point|Quaternion)\\s+([A-Za-z_]\\w*)\\s*;")
static var _rx_ident := RegEx.create_from_string("[A-Za-z_]\\w*")
static var _rx_decimal := RegEx.create_from_string("(?<![\\w.])\\d+\\.\\d+(?![\\dF\\w])")
static var _rx_ops := RegEx.create_from_string("\\+\\+|--|\\+=|-=|\\*=|/=|\\?|\\[|\\]|%")
static var _rx_cond := RegEx.create_from_string("^\\s*(?:else\\s+)?(?:if|while)\\s*\\((.*)\\)\\s*\\{?\\s*$")
static var _rx_assign := RegEx.create_from_string("^\\s*([A-Za-z_]\\w*)\\s*=(?!=)\\s*(.+?)\\s*;\\s*$")
static var _rx_call_head := RegEx.create_from_string("([A-Za-z_]\\w*)\\s*\\(")


static func check(text: String, funcs: Dictionary, sigs: Dictionary) -> Array:
	var out: Array = []
	var lines := text.split("\n")
	# declarations
	var vars := {"Me": "c", "Player": "c"}
	for i in lines.size():
		var d := _rx_decl.search(lines[i])
		if d:
			var n := d.get_string(2)
			if vars.has(n) and n != "Me" and n != "Player":
				out.append(_p(i, d.get_start(2), d.get_end(2), true, "%s is declared twice" % n))
			vars[n] = TYPES[d.get_string(1)]
	var braces: Array = []        # [line, column] of each open {
	var open_stmt := -1            # first line of a statement still inside parentheses
	var depth := 0
	for i in lines.size():
		var raw := lines[i]
		var code := _mask(raw)     # strings blanked, comment cut: columns as in the line
		if code.ends_with("\u0001"):
			code = code.trim_suffix("\u0001")
			var q := raw.rfind("\"")
			out.append(_p(i, q, raw.length(), true, "This string is not closed: add a \" before the end of the line"))
		var s := code.strip_edges()
		if s == "":
			continue
		# braces, across the whole script
		for c in code.length():
			if code[c] == "{":
				braces.append([i, c])
			elif code[c] == "}":
				if braces.is_empty():
					out.append(_p(i, c, c + 1, true, "This } closes nothing"))
				else:
					braces.pop_back()
		# words the language does not have
		for m in _rx_ident.search_all(code):
			var w := m.get_string()
			if NOT_IN_LANGUAGE.has(w) and not _is_member(code, m.get_start()):
				out.append(_p(i, m.get_start(), m.get_end(), true, NOT_IN_LANGUAGE[w]))
		for m in _rx_ops.search_all(code):
			out.append(_p(i, m.get_start(), m.get_end(), true, "The language has no %s operator%s" % [m.get_string(),
				": write x = x + 1" if m.get_string() in ["++", "+=", "--", "-="] else ""]))
		for m in _rx_decimal.search_all(code):
			out.append(_p(i, m.get_start(), m.get_end(), true, "A Float needs an F: %sF" % m.get_string()))
		# names: functions that exist, variables that are declared
		for m in _rx_ident.search_all(code):
			var w := m.get_string()
			var at := m.get_start()
			if at > 0 and (code[at - 1].is_valid_int() or code[at - 1] == "."):
				continue
			var after := code.substr(m.get_end()).strip_edges(true, false)
			if after.begins_with("("):
				if w in KEYWORDS or w in BUILT_IN or funcs.is_empty() or funcs.has(w) or NOT_IN_LANGUAGE.has(w):
					continue
				out.append(_p(i, at, m.get_end(), true, "There is no function %s in the game's function table (the compiler stops: \"Missing function\")" % w))
			elif not (w in KEYWORDS or TYPES.has(w) or vars.has(w) or NOT_IN_LANGUAGE.has(w)):
				out.append(_p(i, at, m.get_end(), true, "%s is not declared: add  int %s;  (or its type) at the top" % [w, w]))
		# parentheses and the end of the statement
		for c in code.length():
			if code[c] == "(":
				if depth == 0:
					open_stmt = i
				depth += 1
			elif code[c] == ")":
				depth -= 1
				if depth < 0:
					out.append(_p(i, c, c + 1, true, "This ) closes nothing"))
					depth = 0
		if depth > 0:
			continue   # the statement goes on, on the next line
		var first := open_stmt if open_stmt >= 0 else i
		open_stmt = -1
		var whole := s if first == i else _join(lines, first, i)
		var head := whole.strip_edges()
		var w0 := head.get_slice(" ", 0).get_slice("(", 0)
		var control := w0 in KEYWORDS or NOT_IN_LANGUAGE.has(w0)   # (for and switch have their own error)
		if not control and not head.ends_with(";") and not head.ends_with("{") and not head.ends_with("}") and _rx_decl.search(lines[i]) == null:
			var end := code.rstrip(" \t").length()
			out.append(_p(i, maxi(end - 1, 0), end, true, "Missing ; at the end of the statement"))
		if _rx_decl.search(lines[i]) == null and TYPES.has(head.get_slice(" ", 0)) and not head.ends_with(";"):
			var end2 := code.rstrip(" \t").length()
			out.append(_p(i, maxi(end2 - 1, 0), end2, true, "Missing ; at the end of the declaration"))
		# an assignment in a condition
		var cm := _rx_cond.search(code)
		if cm:
			var cond := cm.get_string(1)
			for k in cond.length():
				if cond[k] == "=" and (k == 0 or not cond[k - 1] in ["=", "!", "<", ">"]) and (k + 1 >= cond.length() or cond[k + 1] != "="):
					var col := cm.get_start(1) + k
					out.append(_p(i, col, col + 1, true, "= sets a value: compare with =="))
		# what an assignment puts in its variable
		var am := _rx_assign.search(code)
		if am and vars.has(am.get_string(1)):
			var want: String = vars[am.get_string(1)]
			var got := kind_of(raw.substr(am.get_start(2), am.get_end(2) - am.get_start(2)), vars, sigs)
			if got != "" and not _fits(got, want):
				out.append(_p(i, am.get_start(2), am.get_end(2), true, "%s is %s, but this is %s" % [am.get_string(1), KIND_NAMES[want], KIND_NAMES[got]]))
		# calls: the number and kinds of their arguments, as the game's scripts pass them
		for c: Array in calls(raw, code):
			var sig: Dictionary = sigs.get(c[0], {})
			if sig.is_empty() or int(sig.get("uses", 0)) < TRUST:
				continue
			var counts: Array = (sig.get("counts", []) as Array).map(func(x) -> int: return int(x))
			var args: Array = c[1]
			if not counts.is_empty() and not counts.has(args.size()):
				out.append(_p(i, c[2], c[3], true, "%s takes %s argument%s in the game's scripts, not %d" % [c[0],
					" or ".join(counts.map(func(x: int) -> String: return str(x))), "" if counts.size() == 1 and counts[0] == 1 else "s", args.size()]))
				continue
			var kinds: Array = sig.get("kinds", [])
			for k in mini(args.size(), kinds.size()):
				var seen: String = kinds[k]
				var got := kind_of(args[k][0], vars, sigs)
				if seen == "" or got == "" or seen.contains(got) or (got == "i" and seen.contains("f")):
					continue
				out.append(_p(i, args[k][1], args[k][2], false, "Argument %d of %s is %s in the game's scripts, not %s" % [k + 1, c[0],
					" or ".join(Array(seen.split("", false)).map(func(x: String) -> String: return KIND_NAMES.get(x, x))), KIND_NAMES[got]]))
	if depth > 0 and open_stmt >= 0:
		out.append(_p(open_stmt, 0, lines[open_stmt].length(), true, "A ( on this line is never closed"))
	for b: Array in braces:
		out.append(_p(b[0], b[1], b[1] + 1, true, "This { is never closed"))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["line"] < b["line"] or (a["line"] == b["line"] and a["from"] < b["from"]))
	return out


static func _p(line: int, from: int, to: int, error: bool, text: String) -> Dictionary:
	return {"line": line, "from": from, "to": maxi(to, from + 1), "error": error, "text": text}


static func _join(lines: PackedStringArray, a: int, b: int) -> String:
	var r := ""
	for k in range(a, b + 1):
		r += _mask(lines[k]).trim_suffix("\u0001") + " "
	return r


static func _is_member(code: String, at: int) -> bool:
	return at > 0 and code[at - 1] == "."


## The line with string contents blanked and a // comment cut off, so nothing in them is read as code; ends with
## \u0001 when a string is not closed.
static func _mask(l: String) -> String:
	var r := ""
	var in_str := false
	var i := 0
	while i < l.length():
		var ch := l[i]
		if in_str:
			if ch == "\\" and i + 1 < l.length():
				r += "  "
				i += 2
				continue
			if ch == "\"":
				in_str = false
				r += ch
			else:
				r += " "
		elif ch == "\"":
			in_str = true
			r += ch
		elif ch == "/" and i + 1 < l.length() and l[i + 1] == "/":
			break
		else:
			r += ch
		i += 1
	return r + ("\u0001" if in_str else "")


## The calls on a line: [name, [[argument text, from, to], ...], name start, name end].
static func calls(raw: String, code: String) -> Array:
	var r: Array = []
	for m in _rx_call_head.search_all(code):
		var name := m.get_string(1)
		if name in KEYWORDS:
			continue
		var open := m.get_end() - 1
		var depth := 0
		var start := open + 1
		var args: Array = []
		var closed := false
		for k in range(open, code.length()):
			var ch := code[k]
			if ch == "(":
				depth += 1
			elif ch == ")":
				depth -= 1
				if depth == 0:
					var last := raw.substr(start, k - start)
					if last.strip_edges() != "" or not args.is_empty():
						args.append([last.strip_edges(), start, k])
					closed = true
					break
			elif ch == "," and depth == 1:
				args.append([raw.substr(start, k - start).strip_edges(), start, k])
				start = k + 1
		if closed:
			r.append([name, args, m.get_start(1), m.get_end(1)])
	return r


static var _rx_float := RegEx.create_from_string("^-?\\d+(\\.\\d+)?F$")
static var _rx_int := RegEx.create_from_string("^-?\\d+$")
static var _rx_only_call := RegEx.create_from_string("^([A-Za-z_]\\w*)\\s*\\((.*)\\)$")


## The kind of value an expression is (i, f, s, c, p, q), when it can be told; else "".
static func kind_of(e: String, vars: Dictionary, sigs: Dictionary) -> String:
	e = e.strip_edges()
	if e.begins_with("\""):
		return "s"
	if _rx_float.search(e):
		return "f"
	if _rx_int.search(e):
		return "i"
	if e.is_valid_ascii_identifier():
		return vars.get(e, "")
	var m := _rx_only_call.search(e)
	if m and _balanced(m.get_string(2)):
		var ret: String = sigs.get(m.get_string(1), {}).get("returns", "")
		if ret.length() == 1 and int(sigs[m.get_string(1)].get("uses", 0)) >= TRUST:
			return ret
	return ""


static func _balanced(s: String) -> bool:
	var d := 0
	for ch in _mask(s):
		if ch == "(":
			d += 1
		elif ch == ")":
			d -= 1
			if d < 0:
				return false
	return d == 0


## Whether a value of kind got can go where want is asked: the same kind, or an int where a Float is.
static func _fits(got: String, want: String) -> bool:
	return got == want or (got == "i" and want == "f")
