## Build helper: writes the Godot Engine license and its third-party notices to a file.
## The exported DCoTE Mod Studio contains the Godot engine, so this text ships beside it.
## usage: godot --headless --path gui --script res://tools/write_godot_license.gd -- <output file>
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("output file argument missing")
		quit(1)
		return
	var out := PackedStringArray()
	out.append("DCoTE Mod Studio is built with the Godot Engine (https://godotengine.org).")
	out.append("")
	out.append(Engine.get_license_text())
	out.append("")
	out.append("Third-party components of the Godot Engine:")
	for info in Engine.get_copyright_info():
		out.append("")
		out.append("- " + str(info["name"]))
		for part in info["parts"]:
			out.append("  Files: " + ", ".join(part["files"]))
			for c in part["copyright"]:
				out.append("  Copyright " + str(c))
			out.append("  License: " + str(part["license"]))
	var licenses := Engine.get_license_info()
	for name in licenses:
		out.append("")
		out.append("License " + str(name) + ":")
		out.append(str(licenses[name]))
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	quit(0)
