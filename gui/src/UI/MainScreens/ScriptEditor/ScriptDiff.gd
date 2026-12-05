## What changed in a script since the game's own copy, shown as editors do it: a coloured bar beside the line numbers
## (green: added lines, blue: changed lines, a red wedge: lines taken out here), a faint tint on the lines and in the
## minimap, and a click on a bar to see the game's lines there and put them back.
extends RefCounted

const ADDED := 1
const CHANGED := 2

const ADDED_COLOR := Color("3fb950")
const CHANGED_COLOR := Color("388bfd")
const REMOVED_COLOR := Color("f85149")
const TINT := 0.09

var editor: CodeEdit
var base := PackedStringArray()     # the game's lines
var has_base := false
var hunks: Array = []               # [old_start, old_count, new_start, new_count], 0-based, in order
var _kind := PackedByteArray()      # per line of the editor: 0, ADDED or CHANGED
var _removed := {}                  # line -> true: lines were taken out just above it (or below the last line)
var _gutter := -1
var _tinted: Array[int] = []
var on_click: Callable              # (hunk index) when a bar is clicked


func _init(ed: CodeEdit) -> void:
	editor = ed
	# beside the line numbers, as most editors put it
	var at := ed.get_gutter_count()
	for g in ed.get_gutter_count():
		if ed.get_gutter_name(g) == "line_numbers":
			at = g + 1
	ed.add_gutter(at)
	_gutter = at
	ed.set_gutter_name(at, "changes")
	ed.set_gutter_type(at, TextEdit.GUTTER_TYPE_CUSTOM)
	ed.set_gutter_width(at, int(6 * Global.ui_scale()))
	ed.set_gutter_clickable(at, true)
	ed.set_gutter_custom_draw(at, _draw_line)
	ed.gutter_clicked.connect(func(line: int, gutter: int) -> void:
		if gutter == _gutter:
			var h := hunk_at(line)
			if h >= 0 and on_click.is_valid():
				on_click.call(h))


func set_base(text: String) -> void:
	base = text.replace("\r\n", "\n").split("\n")
	has_base = true
	update()


func clear_base() -> void:
	has_base = false
	base = PackedStringArray()
	update()


## Compares the editor's text with the game's again and redraws.
func update() -> void:
	hunks = diff(base, editor.text.split("\n")) if has_base and Global.get_setting("script_show_changes", "true") != "false" else []
	var n := editor.get_line_count()
	_kind = PackedByteArray()
	_kind.resize(n)
	_removed.clear()
	for h: Array in hunks:
		if h[3] == 0:
			_removed[mini(h[2], n - 1) if h[2] < n else n - 1] = true
		for k in range(h[2], mini(h[2] + h[3], n)):
			_kind[k] = ADDED if h[1] == 0 else CHANGED
	for l in _tinted:
		if l < n:
			editor.set_line_background_color(l, Color(0, 0, 0, 0))
	_tinted.clear()
	for k in n:
		if _kind[k] != 0:
			var c := ADDED_COLOR if _kind[k] == ADDED else CHANGED_COLOR
			editor.set_line_background_color(k, Color(c, TINT))
			_tinted.append(k)
	editor.queue_redraw()


func _draw_line(line: int, _gutter_i: int, r: Rect2) -> void:
	if line < _kind.size() and _kind[line] != 0:
		editor.draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, r.size.y)), ADDED_COLOR if _kind[line] == ADDED else CHANGED_COLOR)
	if _removed.has(line):
		# a wedge on the line's top edge (on the bottom for lines taken out after the last line)
		var bottom := line == editor.get_line_count() - 1 and _removed_after_end()
		var y := r.end.y if bottom else r.position.y
		var w := r.size.x + 3
		editor.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, y - 4), Vector2(r.position.x + w, y), Vector2(r.position.x, y + 4)]), REMOVED_COLOR)


func _removed_after_end() -> bool:
	for h: Array in hunks:
		if h[3] == 0 and h[2] >= editor.get_line_count():
			return true
	return false


## The change a line belongs to (a removal belongs to the line below it), or -1.
func hunk_at(line: int) -> int:
	for i in hunks.size():
		var h: Array = hunks[i]
		if (h[3] > 0 and line >= h[2] and line < h[2] + h[3]) or (h[3] == 0 and line == mini(h[2], editor.get_line_count() - 1)):
			return i
	return -1


## The game's lines of a change.
func old_lines(i: int) -> PackedStringArray:
	var h: Array = hunks[i]
	return base.slice(h[0], h[0] + h[1])


## Puts the game's lines back for one change (one undo step).
func revert(i: int) -> void:
	var h: Array = hunks[i]
	var old := old_lines(i)
	var n := editor.get_line_count()
	editor.begin_complex_operation()
	if h[3] > 0:
		var last: int = h[2] + h[3] - 1
		if old.is_empty():
			# take the added lines out, with their line break
			if last < n - 1:
				editor.remove_text(h[2], 0, last + 1, 0)
			elif h[2] > 0:
				editor.remove_text(h[2] - 1, editor.get_line(h[2] - 1).length(), last, editor.get_line(last).length())
			else:
				editor.remove_text(0, 0, last, editor.get_line(last).length())
		else:
			editor.remove_text(h[2], 0, last, editor.get_line(last).length())
			editor.insert_text("\n".join(old), h[2], 0)
	elif h[2] < n:
		editor.insert_text("\n".join(old) + "\n", h[2], 0)
	else:
		editor.insert_text("\n" + "\n".join(old), n - 1, editor.get_line(n - 1).length())
	editor.end_complex_operation()
	editor.set_caret_line(mini(h[2], editor.get_line_count() - 1))
	update()


func summary() -> String:
	var added := 0
	var changed := 0
	var removed := 0
	for h: Array in hunks:
		if h[1] == 0:
			added += h[3]
		elif h[3] == 0:
			removed += h[1]
		else:
			changed += h[3]
			removed += maxi(0, h[1] - h[3])
			added += maxi(0, h[3] - h[1])
	if added + changed + removed == 0:
		return "no changes from the game's script"
	var p := PackedStringArray()
	if changed:
		p.append("%d changed" % changed)
	if added:
		p.append("%d added" % added)
	if removed:
		p.append("%d removed" % removed)
	return ", ".join(p) + " line%s" % ("" if added + changed + removed == 1 else "s")


# ---- the comparison ---------------------------------------------------------------------------------

## The changes from a to b, line by line (Myers' shortest edit script), as [old_start, old_count, new_start,
## new_count]. Same lines at the start and end are skipped first, so an edit in a long script costs little.
static func diff(a: PackedStringArray, b: PackedStringArray) -> Array:
	var pre := 0
	while pre < a.size() and pre < b.size() and a[pre] == b[pre]:
		pre += 1
	var suf := 0
	while suf < a.size() - pre and suf < b.size() - pre and a[a.size() - 1 - suf] == b[b.size() - 1 - suf]:
		suf += 1
	var n := a.size() - pre - suf
	var m := b.size() - pre - suf
	if n == 0 and m == 0:
		return []
	if n == 0 or m == 0:
		return [[pre, n, pre, m]]
	# lines as numbers, so comparing is cheap
	var ids := {}
	var x := PackedInt32Array()
	var y := PackedInt32Array()
	for i in n:
		x.append(ids.get_or_add(a[pre + i], ids.size()))
	for j in m:
		y.append(ids.get_or_add(b[pre + j], ids.size()))
	var limit := mini(n + m, 4000)   # past this many edits, the rest counts as one change
	var off := limit + 1
	var v := PackedInt32Array()
	v.resize(2 * limit + 3)
	var trace: Array[PackedInt32Array] = []
	var found := -1
	for d in limit + 1:
		trace.append(v.duplicate())
		for k in range(-d, d + 1, 2):
			var px: int
			if k == -d or (k != d and v[off + k - 1] < v[off + k + 1]):
				px = v[off + k + 1]
			else:
				px = v[off + k - 1] + 1
			var py := px - k
			while px < n and py < m and x[px] == y[py]:
				px += 1
				py += 1
			v[off + k] = px
			if px >= n and py >= m:
				found = d
				break
		if found >= 0:
			break
	if found < 0:
		return [[pre, n, pre, m]]
	# walk back: which lines are the same
	var same: Array = []   # [i, j] pairs, from the end
	var cx := n
	var cy := m
	for d in range(found, 0, -1):
		var pv: PackedInt32Array = trace[d]
		var k := cx - cy
		var pk: int
		if k == -d or (k != d and pv[off + k - 1] < pv[off + k + 1]):
			pk = k + 1
		else:
			pk = k - 1
		var sx: int = pv[off + pk]
		var sy := sx - pk
		while cx > sx + (1 if pk == k - 1 else 0) and cy > sy + (1 if pk == k + 1 else 0):
			cx -= 1
			cy -= 1
			same.append([cx, cy])
		cx = sx
		cy = sy
	while cx > 0 and cy > 0:
		cx -= 1
		cy -= 1
		same.append([cx, cy])
	same.reverse()
	# the gaps between same lines are the changes
	var r: Array = []
	var ai := 0
	var bj := 0
	same.append([n, m])
	for s: Array in same:
		if s[0] > ai or s[1] > bj:
			r.append([pre + ai, s[0] - ai, pre + bj, s[1] - bj])
		ai = s[0] + 1
		bj = s[1] + 1
	return r
