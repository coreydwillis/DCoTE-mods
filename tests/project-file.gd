extends SceneTree
# A project file from someone else can't run code. Needs no window and none of the game's files:
#   godot --headless --path gui -s ../tests/project-file.gd

const Reader := preload("res://src/Autoload/ProjectFile.gd")

var failed := 0


func _init() -> void:
	var dir := OS.get_temp_dir().path_join("dcote-project-file-test-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var mark := dir.path_join("it-ran")
	var script := "extends Resource\nfunc _init():\n\tFileAccess.open(\"%s\", FileAccess.WRITE)\n" % mark
	var planted := dir.path_join("planted.tres")
	_write(planted, "[gd_resource type=\"Resource\" format=3]\n[sub_resource type=\"GDScript\" id=\"1\"]\nscript/source = \"%s\"\n[resource]\nscript = SubResource(\"1\")\n" % script.c_escape())
	var file := dir.path_join("project.dcotemod")
	var bad := {
		"a resource": "[project]\nname=\"x\"\nlogo=Resource(\"%s\")\n" % planted,
		"a resource in a list": "[project]\nname=\"x\"\nlogo=[\"a\", Resource(\"%s\")]\n" % planted,
		"an object": "[project]\nname=\"x\"\nlogo=Object(Resource,\"resource_name\":\"x\")\n",
		"a comment with a quote": "[project]\n; \"\nlogo=Resource(\"%s\")\n" % planted,
		"a section with a quote": "[pro\"ject]\nlogo=Resource(\"%s\")\n" % planted,
		"a comment inside": "[project]\nlogo=Resource ; \"\n(\"%s\")\n" % planted,
	}
	for what: String in bad:
		_write(file, bad[what])
		_check(not Reader.read(file, ConfigFile.new()) and not FileAccess.file_exists(mark), what + " is refused")
	# the same file does run code when ConfigFile reads it: without this, the checks above would prove nothing
	_write(file, bad["a resource"])
	ConfigFile.new().load(file)
	_check(FileAccess.file_exists(mark), "the planted file would run")

	var cfg := ConfigFile.new()
	cfg.set_value("project", "name", "Resource(\"x\"); \"Object\" \\ [test]")
	cfg.set_value("project", "description", "Two lines;\n[Resource] of \"text\"\n")
	cfg.set_value("game", "set_aside", true)
	cfg.set_value("names", "01_house/12", "Object (a chair)")
	cfg.set_value("game", "list", ["a", 1, 2.5, {"b": Vector2(1, 2)}])
	cfg.save(file)
	var back := ConfigFile.new()
	var same := Reader.read(file, back)
	for s in cfg.get_sections():
		for k in cfg.get_section_keys(s):
			same = same and back.get_value(s, k, null) == cfg.get_value(s, k)
	_check(same, "a project with these words in its texts is read")
	_check(not Reader.read(dir.path_join("none"), ConfigFile.new()), "a missing file is an error")

	for f in [mark, planted, file, dir]:
		DirAccess.remove_absolute(f)
	print("project file: %s" % ("all passed" if failed == 0 else "%d FAILED" % failed))
	quit(mini(failed, 1))


func _write(file: String, text: String) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _check(ok: bool, what: String) -> void:
	failed += 0 if ok else 1
	print(("PASS  " if ok else "FAIL  ") + what)
