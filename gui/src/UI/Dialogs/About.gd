## Help > About: version, credits and the engine's license notices (they must ship with the app).
extends AcceptDialog


func _ready() -> void:
	if Global.world_explorer:
		title = "About DCoTE World Explorer"
	%Version.text = "Version " + str(ProjectSettings.get_setting("application/config/version"))
	var v := Engine.get_version_info()
	%Engine.text = "Made with Godot Engine %s (godotengine.org)" % v["string"]
	%Credits.text = """[b]DCoTE Mod Studio[/b] is MIT licensed. It is part of the DCoTE-mods project.

[b]Script tools[/b]: the unbatcher, batcher, decompiler, compiler and function table that dcotemod.exe uses are by [b]sucklead[/b] (github.com/sucklead), used under the MIT License. Much of what the app knows about the game was first worked out by sucklead and published at dcotetools.sucklead.com.

[b]Godot Engine[/b] (godotengine.org) runs this app, MIT License. Copyright (c) 2014-present Godot Engine contributors; (c) 2007-2014 Juan Linietsky, Ariel Manzur.

[b]Icons[/b] are the Godot editor's own (MIT License, same copyright as above).

Call of Cthulhu: Dark Corners of the Earth is a trademark of its owners. This project is not affiliated with or endorsed by them. No game files are included."""
	if Global.world_explorer:
		%Credits.text = %Credits.text.replace("DCoTE Mod Studio", "DCoTE World Explorer").replace("dcotemod.exe", "dcoteexplore")
	var t := PackedStringArray([Engine.get_license_text(), ""])
	for info in Engine.get_copyright_info():
		t.append("- " + info["name"])
		for part in info["parts"]:
			t.append("    " + ", ".join(part["copyright"]) + "  (" + part["license"] + ")")
	var licenses := Engine.get_license_info()
	for name in licenses:
		t.append("")
		t.append(name)
		t.append(licenses[name])
	%"Third-party Licenses".text = "\n".join(t)
