## Generates the app icon files from assets/graphics/icon.svg. Run it after changing the icon:
##   godot --headless --path gui --script res://tools/make_assets.gd
## It writes assets/graphics/splash.png and assets/graphics/icon.ico.
## (The theme is the Godot editor's own: see tools/export_editor_theme.ps1.)
extends SceneTree



func _init() -> void:
	_make_icons()
	quit()


func _make_icons() -> void:
	var svg := FileAccess.get_file_as_string("res://assets/graphics/icon.svg")
	var splash := Image.new()
	splash.load_svg_from_string(svg, 2.0)
	print("splash: ", error_string(splash.save_png("res://assets/graphics/splash.png")))
	# An .ico holding PNG images, which Windows reads since Vista.
	var sizes := [16, 24, 32, 48, 64, 128, 256]
	var pngs: Array[PackedByteArray] = []
	for s in sizes:
		var img := Image.new()
		img.load_svg_from_string(svg, s / 256.0)
		pngs.append(img.save_png_to_buffer())
	var ico := PackedByteArray()
	ico.append_array(_u16([0, 1, sizes.size()]))
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		var s: int = sizes[i]
		ico.append_array(PackedByteArray([s % 256, s % 256, 0, 0]))
		ico.append_array(_u16([1, 32]))
		ico.append_array(_u32(pngs[i].size()))
		ico.append_array(_u32(offset))
		offset += pngs[i].size()
	for p in pngs:
		ico.append_array(p)
	var f := FileAccess.open("res://assets/graphics/icon.ico", FileAccess.WRITE)
	f.store_buffer(ico)
	f.close()
	print("icon.ico: ", ico.size(), " bytes")


static func _u16(values: Array) -> PackedByteArray:
	var b := PackedByteArray()
	for v in values:
		b.append(v & 0xff)
		b.append((v >> 8) & 0xff)
	return b


static func _u32(v: int) -> PackedByteArray:
	return PackedByteArray([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff])
