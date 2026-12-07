## A mod's logo, as the Studio checks and shows it: the rules of dcotemod's PackLogo (src/shared/ModPacks.cs), which
## checks it again on export, and the launcher when it shows it. A PNG or JPEG, known by its first bytes; at most
## 512 KB; 64 x 64 to 512 x 512 pixels; square or near square. The project keeps its logo as logo.png or logo.jpg in
## its folder (project value "logo"). preload("res://src/Classes/PackLogo.gd"); everything here is static.
extends RefCounted

const MAX_BYTES := 512 * 1024
const MIN_SIDE := 64
const MAX_SIDE := 512
const MAX_ASPECT := 1.25
const NAMES := ["logo.png", "logo.jpg"]
const RULES := "A PNG or JPEG picture, square or near square, 64 x 64 to 512 x 512 pixels, at most 512 KB."


## Why the picture at path can't be a logo, or "" when it can. It is decoded only once its header says its size is
## allowed, and a picture whose decoded size differs from its header is refused.
static func check(path: String) -> String:
	var r := _read(path)
	return String(r["error"])


## The picture at path as a texture, or null when it fails a check (show the fallback icon then).
static func load_texture(path: String) -> Texture2D:
	var r := _read(path)
	return r["texture"] if r["error"] == "" else null


## The open or listed project's logo: a file in the project folder, by the name its project file gives, or "".
static func project_file(dir: String, rel: String) -> String:
	if not rel in NAMES:
		return ""   # only the names the Studio itself writes: nothing else in the folder can be named
	var path := dir.path_join(rel)
	if not FileAccess.file_exists(path) or _linked(dir, path):
		return ""
	return path


## The project's logo as a texture, or null.
static func project_texture(dir: String, rel: String) -> Texture2D:
	var f := project_file(dir, rel)
	return load_texture(f) if f != "" else null


## Copies a picture into the project folder as its logo after checking it. Returns the name it got (the project
## value "logo") or an error that starts with "!".
static func import(src: String, dir: String) -> String:
	var r := _read(src)
	if r["error"] != "":
		return "!" + String(r["error"])
	var name: String = "logo.png" if r["kind"] == "png" else "logo.jpg"
	var dest := dir.path_join(name)
	if src.simplify_path() != dest.simplify_path() and DirAccess.copy_absolute(src, dest) != OK:
		return "!could not copy the picture into the project folder"
	for other in NAMES:
		if other != name and FileAccess.file_exists(dir.path_join(other)):
			DirAccess.remove_absolute(dir.path_join(other))
	return name


## Removes the project's logo files.
static func remove(dir: String) -> void:
	for n in NAMES:
		if FileAccess.file_exists(dir.path_join(n)):
			DirAccess.remove_absolute(dir.path_join(n))


static func _linked(dir: String, path: String) -> bool:
	var d := DirAccess.open(dir)
	return d == null or d.is_link(path.get_file())


static func _read(path: String) -> Dictionary:
	var out := {"error": "", "kind": "", "texture": null}
	if not FileAccess.file_exists(path):
		out["error"] = "the picture is missing"
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		out["error"] = "could not read the picture"
		return out
	var n := f.get_length()
	if n > MAX_BYTES:
		out["error"] = "the picture is %d KB; at most %d KB" % [n / 1024, MAX_BYTES / 1024]
		return out
	var data := f.get_buffer(n)
	var size := Vector2i.ZERO
	if _is_png(data):
		out["kind"] = "png"
		size = _png_size(data)
	elif _is_jpeg(data):
		out["kind"] = "jpeg"
		size = _jpeg_size(data)
	else:
		out["error"] = "the picture is not a PNG or JPEG"
		return out
	if size == Vector2i.ZERO:
		out["error"] = "the picture's header can't be read"
	elif size.x < MIN_SIDE or size.y < MIN_SIDE:
		out["error"] = "the picture is %d x %d; at least %d x %d" % [size.x, size.y, MIN_SIDE, MIN_SIDE]
	elif size.x > MAX_SIDE or size.y > MAX_SIDE:
		out["error"] = "the picture is %d x %d; at most %d x %d" % [size.x, size.y, MAX_SIDE, MAX_SIDE]
	elif maxi(size.x, size.y) > MAX_ASPECT * mini(size.x, size.y):
		out["error"] = "the picture is %d x %d; it must be square or near square" % [size.x, size.y]
	if out["error"] != "":
		return out
	var img := Image.new()
	var err: Error = img.load_png_from_buffer(data) if out["kind"] == "png" else img.load_jpg_from_buffer(data)
	if err != OK or img.is_empty() or img.get_size() != size:
		out["error"] = "the picture can't be read (damaged?)"
		return out
	out["texture"] = ImageTexture.create_from_image(img)
	return out


static func _is_png(d: PackedByteArray) -> bool:
	return d.size() >= 24 and d.slice(0, 8) == PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])


static func _is_jpeg(d: PackedByteArray) -> bool:
	return d.size() >= 24 and d[0] == 0xFF and d[1] == 0xD8 and d[2] == 0xFF


static func _png_size(d: PackedByteArray) -> Vector2i:
	if d.slice(12, 16).get_string_from_ascii() != "IHDR":
		return Vector2i.ZERO
	var w := (d[16] << 24) | (d[17] << 16) | (d[18] << 8) | d[19]
	var h := (d[20] << 24) | (d[21] << 16) | (d[22] << 8) | d[23]
	return Vector2i(w, h) if w > 0 and h > 0 else Vector2i.ZERO


static func _jpeg_size(d: PackedByteArray) -> Vector2i:
	var i := 2
	while i + 4 <= d.size():
		if d[i] != 0xFF:
			return Vector2i.ZERO
		var m: int = d[i + 1]
		if m == 0xFF:
			i += 1
			continue
		if m == 0xD8 or m == 0x01 or (m >= 0xD0 and m <= 0xD7):
			i += 2
			continue
		if m == 0xD9 or m == 0xDA:
			return Vector2i.ZERO
		var length: int = (d[i + 2] << 8) | d[i + 3]
		if length < 2:
			return Vector2i.ZERO
		if m >= 0xC0 and m <= 0xCF and not m in [0xC4, 0xC8, 0xCC]:
			if i + 9 > d.size():
				return Vector2i.ZERO
			var h: int = (d[i + 5] << 8) | d[i + 6]
			var w: int = (d[i + 7] << 8) | d[i + 8]
			return Vector2i(w, h) if w > 0 and h > 0 else Vector2i.ZERO
		i += 2 + length
	return Vector2i.ZERO
