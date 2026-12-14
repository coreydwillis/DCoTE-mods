## The game's log, as the DCoTE Launcher writes it (Engine\scripts\CoCHD.log, with [Debug] Log=1 in CoCHD.ini):
## the patch's own setup lines, "mods: " and "open: " for the files the game reads, "debug: " for the text the
## game prints (each script starts by printing its own file name, "<name>.hfs"), and, when the game crashes,
## "CRASH: " lines with where it crashed and the last 48 debug lines before it.
## The log is written again on every start, so the Studio keeps a copy of each run (user://game-logs).
extends RefCounted

enum Kind { PATCH, MODS, SCRIPT, CRASH }
const KIND_NAMES := ["Patch", "Mods", "Script", "Crash"]
const KEEP := 30   # copies of runs kept
const SAVED_DIR := "user://game-logs"
const RUNS_CFG := "user://game-logs/runs.cfg"   # which project each kept run was started from
const SCRIPT_RE := "([A-Za-z0-9_\\-]+)\\.hfs"

const CODES := {
	"C0000005": "access violation: the game used memory it should not (often an object, character or file that is not there)",
	"C0000094": "division by zero",
	"C00000FD": "stack overflow (often a script that calls itself without end)",
	"C0000409": "stack buffer overrun",
	"C000001D": "illegal instruction",
	"C0000374": "heap corruption",
	"C000008E": "floating point division by zero",
	"C0000090": "invalid floating point operation",
	"80000003": "breakpoint",
	"E06D7363": "a C++ exception the game did not catch",
}


static func log_path() -> String:
	if Global.uses_recomp():
		return Global.recomp_data_dir().path_join("game.log")
	return Global.game_dir().path_join("Engine/scripts/CoCHD.log")


static func ini_path() -> String:
	return Global.game_dir().path_join("Engine/scripts/CoCHD.ini")


## "on", "off", or "" when the DCoTE Launcher is not installed.
static func logging() -> String:
	if Global.uses_recomp():
		return "on"   # DCoTE Recomp always writes its log
	var ini := ini_path()
	if Global.game_dir() == "" or not FileAccess.file_exists(ini):
		return ""
	var section := ""
	for l in FileAccess.get_file_as_string(ini).split("\n"):
		var t := l.strip_edges()
		if t.begins_with("["):
			section = t.to_lower()
		elif section == "[debug]" and t.to_lower().begins_with("log") and t.contains("="):
			return "on" if t.get_slice("=", 1).strip_edges().begins_with("1") else "off"
	return "off"


## Sets [Debug] Log in CoCHD.ini, keeping the rest of the file (its comments, its line endings) as it is.
static func set_logging(on: bool) -> bool:
	var ini := ini_path()
	if not FileAccess.file_exists(ini):
		return false
	var text := FileAccess.get_file_as_string(ini)
	var nl := "\r\n" if text.contains("\r\n") else "\n"
	var lines := text.split(nl)
	var section := ""
	var debug_at := -1
	var done := false
	for i in lines.size():
		var t := lines[i].strip_edges()
		if t.begins_with("["):
			if section == "[debug]" and not done:
				lines.insert(i, "Log=%d" % int(on))
				done = true
				break
			section = t.to_lower()
			if section == "[debug]":
				debug_at = i
		elif section == "[debug]" and t.to_lower().begins_with("log") and t.contains("=") and t.get_slice("=", 0).strip_edges().to_lower() == "log":
			lines[i] = "Log=%d" % int(on)
			done = true
			break
	if not done:
		if debug_at >= 0:
			lines.append("Log=%d" % int(on))
		else:
			if lines.size() > 0 and lines[lines.size() - 1] != "":
				lines.append("")
			lines.append("[Debug]")
			lines.append("Log=%d" % int(on))
	var f := FileAccess.open(ini, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(nl.join(lines))
	return true


## The bytes of a log as text (the patch writes the game's own code page).
static func decode(bytes: PackedByteArray) -> String:
	return TextCodec.decode_1252(bytes).replace("\r", "")


## One line of the log: [kind, text]. In a crash report, the debug lines after "last debug lines" are CRASH too.
static func kind_of(line: String, in_crash: bool) -> int:
	if line.begins_with("CRASH:") or line.begins_with("[rt] fatal") or line.begins_with("[rt] signal"):
		return Kind.CRASH
	if in_crash and line.begins_with("  "):
		return Kind.CRASH
	if line.begins_with("debug:") or line.begins_with("[debug] "):   # the second as DCoTE Recomp writes it
		return Kind.SCRIPT
	if line.begins_with("mods:") or line.begins_with("open:") or line.begins_with("picture:"):
		return Kind.MODS
	return Kind.PATCH


## Reads a whole log: {lines: [[kind, text], ...], crash: {...} or {}}.
static func parse(text: String) -> Dictionary:
	var out := []
	var in_crash := false
	for l in text.split("\n"):
		if l == "":
			continue
		var k := kind_of(l, in_crash)
		if l.begins_with("CRASH:"):
			in_crash = true
		elif k != Kind.CRASH:
			in_crash = false
		out.append([k, l])
	return {"lines": out, "crash": crash_of(out)}


## What a crash report says: {code, what, at, module, offset, access, scripts: [names, oldest first], last_script,
## trace: [lines], mods: [files the game read from mods, the last one read last]}; {} when the log has no crash.
static func crash_of(lines: Array) -> Dictionary:
	var c := {}
	var re := RegEx.create_from_string(SCRIPT_RE)
	var head := RegEx.create_from_string("^CRASH: exception ([0-9A-Fa-f]+) at ([0-9A-Fa-fx]+) \\((.*)\\+([0-9A-Fa-f]+)\\)")
	var last_script := ""
	var mods := []
	var trace := []
	for e: Array in lines:
		var t: String = e[1]
		if e[0] == Kind.SCRIPT:
			if c.is_empty():
				var m := re.search(t)
				if m:
					last_script = m.get_string(1).to_lower()
		elif t.begins_with("mods: ") and c.is_empty():
			var f := mod_file(t)
			if f != "":
				mods.erase(f)
				mods.append(f)
		elif t.begins_with("CRASH:"):
			var m := head.search(t)
			if m and not c.has("code"):
				c["code"] = m.get_string(1).to_upper()
				c["at"] = m.get_string(2)
				c["module"] = m.get_string(3)
				c["offset"] = m.get_string(4).to_upper()
			elif t.contains(" address ") and (t.contains("reading") or t.contains("writing")):
				c["access"] = t.substr(7).strip_edges()
			elif c.is_empty():
				c["code"] = "?"
		elif e[0] == Kind.CRASH and t.begins_with("[rt] "):   # DCoTE Recomp's reason
			c["code"] = "?"
			c["what"] = t.substr(5).strip_edges()
		elif e[0] == Kind.CRASH and t.begins_with("  "):
			trace.append(t.strip_edges())
	if c.is_empty():
		return {}
	var names := []
	for t: String in trace:
		for m in re.search_all(t):
			var n := m.get_string(1).to_lower()
			names.erase(n)
			names.append(n)
	if names.is_empty() and last_script != "":
		names.append(last_script)
	if not c.has("what"):
		c["what"] = CODES.get(c.get("code", ""), "")
	c["scripts"] = names
	c["last_script"] = names.back() if not names.is_empty() else last_script
	c["trace"] = trace
	c["mods"] = mods
	return c


## The file in the mods folder a "mods: <full path>" line names ("Resources/Xbox/04_JAIL_BREAK.xbd"), or "".
static func mod_file(line: String) -> String:
	var t := line.substr(6).strip_edges().replace("\\", "/")
	var i := t.to_lower().rfind("/mods/")
	if i < 0 or not t.contains(":/"):
		return ""
	return t.substr(i + 6)


## A plain reading of where it crashed.
static func where(c: Dictionary) -> String:
	var mod := String(c.get("module", "")).to_lower()
	if mod == "":
		return ""
	if mod.begins_with("cocmainwin32"):
		return "in the game's own code"
	if mod.begins_with("cochd"):
		return "in the DCoTE Launcher (CoCHD.asi): please report it with this log"
	if mod.begins_with("d3d") or mod.begins_with("nv") or mod.begins_with("ati") or mod.begins_with("amd") or mod.begins_with("ig"):
		return "in the graphics driver or DirectX (%s)" % c["module"]
	if mod.begins_with("fmod"):
		return "in the sound library (%s): often a sound file it could not play" % c["module"]
	return "in " + String(c["module"])


## True when the address read or written is near zero: something the game looked up was not there.
static func null_access(c: Dictionary) -> bool:
	var a := String(c.get("access", ""))
	var hx := a.get_slice("address ", 1).strip_edges()
	return hx != "" and hx.hex_to_int() < 0x10000


# ---- copies of runs ------------------------------------------------------------------------------

## Keeps a copy of the log as it is now, named by when the game last wrote it ("_crash" when it crashed).
## project: the project folder the run was started from (Run in the Studio), "" for a run started outside it.
## Returns the copy's path, or "" when there is no log or the copy is already kept.
static func keep_copy(project := "") -> String:
	var src := log_path()
	if Global.game_dir() == "" or not FileAccess.file_exists(src):
		return ""
	var bytes := FileAccess.get_file_as_bytes(src)
	if bytes.is_empty():
		return ""
	var t := FileAccess.get_modified_time(src)
	var stamp := Time.get_datetime_string_from_unix_time(t + _utc_offset()).replace("T", "_").replace(":", "-")
	DirAccess.make_dir_recursive_absolute(SAVED_DIR)
	for f in DirAccess.get_files_at(SAVED_DIR):
		if f.begins_with(stamp):
			return ""
	var crashed := not crash_of(parse(decode(bytes))["lines"]).is_empty()
	var path := SAVED_DIR.path_join(stamp + ("_crash" if crashed else "") + ".log")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	if project != "":
		var cfg := ConfigFile.new()
		cfg.load(RUNS_CFG)
		cfg.set_value("project", path.get_file(), project)
		cfg.save(RUNS_CFG)
	var all := saved()
	for i in range(KEEP, all.size()):
		DirAccess.remove_absolute(all[i])
	return path


## The kept copies, newest first.
static func saved() -> Array:
	if not DirAccess.dir_exists_absolute(SAVED_DIR):
		return []
	var out := []
	for f in DirAccess.get_files_at(SAVED_DIR):
		if f.ends_with(".log"):
			out.append(SAVED_DIR.path_join(f))
	out.sort()
	out.reverse()
	return out


## Whose the game's current log is: [true, project folder] when a kept copy is of it, [false, ""] when none is yet.
static func live_owner() -> Array:
	var src := log_path()
	if Global.game_dir() == "" or not FileAccess.file_exists(src):
		return [false, ""]
	var stamp := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(src) + _utc_offset()).replace("T", "_").replace(":", "-")
	for p: String in saved():
		if p.get_file().begins_with(stamp):
			return [true, project_of(p)]
	return [false, ""]


## The project folder a kept copy's run was started from, "" when it was started outside the Studio.
static func project_of(path: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(RUNS_CFG) != OK:
		return ""
	return str(cfg.get_value("project", path.get_file(), ""))


## "Dec 5, 14:02 (crash)" for a kept copy.
static func label_of(path: String) -> String:
	var n := path.get_file().get_basename()
	var crashed := n.ends_with("_crash")
	var d := n.trim_suffix("_crash")
	var parts := d.split("_")
	if parts.size() < 2:
		return n
	var date := parts[0].split("-")
	var time := parts[1].split("-")
	if date.size() < 3 or time.size() < 2:
		return n
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%s %d, %s:%s%s" % [MONTHS[clampi(int(date[1]) - 1, 0, 11)], int(date[2]), time[0], time[1], "  (crash)" if crashed else ""]


static func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


# ---- the project's scripts by name ---------------------------------------------------------------

static var _index := {}
static var _index_of := ""


## The project's scripts with this file name (lower case, without .hfs), relative to the project folder.
static func scripts_named(name: String) -> Array:
	var work := Global.work_dir()
	if work == "" or not DirAccess.dir_exists_absolute(work.path_join("src")):
		return []   # no scripts yet (still being copied): nothing is kept, so they are read once they are there
	if _index_of != work:
		_index = {}
		_index_of = work
		var stack := ["src"]
		while not stack.is_empty():
			var rel: String = stack.pop_back()
			var full := work.path_join(rel)
			for d in DirAccess.get_directories_at(full):
				stack.append(rel.path_join(d))
			for f in DirAccess.get_files_at(full):
				if f.get_extension().to_lower() == "hfs":
					var k := f.get_basename().to_lower()
					if not _index.has(k):
						_index[k] = []
					_index[k].append(rel.path_join(f))
	return _index.get(name.to_lower(), [])


## The script a "<name>.hfs" line most likely means: one this project changed, else the level scripts' copy
## (src/scripts), else the first; "" when the project has none by that name.
static func script_for(name: String) -> String:
	var rels := scripts_named(name)
	for r: String in rels:
		if Global.modified.has(r):
			return r
	for r: String in rels:
		if r.begins_with("src/scripts/"):
			return r
	return rels[0] if not rels.is_empty() else ""


static func forget_scripts() -> void:
	_index_of = ""
