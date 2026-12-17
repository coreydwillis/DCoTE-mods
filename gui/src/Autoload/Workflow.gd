## The modding workflow: extract, build, install, restore, run the game, sound replacement.
## Menus, the run bar and the Mod dock all call these, so each action behaves the same everywhere.
extends Node

const LevelMade := preload("res://src/UI/MainScreens/LevelViewer/LevelMade.gd")

## Emitted when the game is started or stopped from the app.
## A line of the game's text was saved: its id, its text now, and whether it differs from the game's.
signal game_text_changed(id: int, text: String, changed: bool)
signal game_running_changed(running: bool)

var game_running := false
var level_run_active := false
var _level_game_pid := 0
## Runs once when the level test started by play_from_here ends, or fails to start: cleanup(installed: bool).
var _after_level_run := Callable()
const WAIT_SCRIPTS := "The game's scripts are still being copied into the project: try again when that is done."
var _game_poll: Timer


func _ready() -> void:
	_game_poll = Timer.new()
	_game_poll.wait_time = 3.0
	_game_poll.timeout.connect(_poll_game)
	add_child(_game_poll)


func _need_game() -> bool:
	if not Global.has_project:
		Global.log_error("Open or create a project first: Project > New Project or Open Project.")
		return false
	if Global.is_game_valid():
		return true
	Global.log_error("Set the game folder first: Project > Project Settings.")
	return false


func detect_game() -> void:
	if not Global.run(PackedStringArray(["game"]), _on_detected) and Global.world_explorer:
		_on_detected(1, "")


func _on_detected(code: int, out: String) -> void:
	if Global.world_explorer:
		Global.explorer_detecting = false
		Global.settings_changed.emit("game_detection")
	if code == 0:
		Global.set_setting("game", out.split("\n")[0].strip_edges())
		Global.log_message("Game found: " + Global.game_dir(), Global.LogKind.SUCCESS)
	else:
		Global.log_error("Game not found automatically. Set it in Project > Project Settings.")


# ---- scripts ------------------------------------------------------------------------------------

func extract() -> void:
	if game_running or level_run_active or Global.is_busy():
		return
	if Global.extracting:
		Global.log_message("The scripts are being extracted already.")
		return
	if not _need_game():
		return
	if Global.is_extracted():
		if _exploring():
			return
		Global.confirm.call("Replace this project's scripts with the originals and remove its built, installed and set-aside script bundles? Game Settings and other project assets are kept. Script edits, including Difficulty values, are discarded.", "Reset Scripts", _run_extract.bind(true))
	else:
		_run_extract(false)


## Project list > Extract Game Scripts: makes the shared extraction every project copies from (rebuild: makes it
## again, for when it seems wrong). Projects keep their own copies until they reset their scripts.
## then: called once it is made (the project list's Create or Edit that waited for it).
func make_shared(rebuild: bool, then := Callable()) -> void:
	if Global.extracting:
		Global.log_message("The scripts are being extracted already.")
		return
	if not Global.is_game_valid():
		Global.log_error("Set the game folder first: open a project, then Project > Project Settings.")
		return
	var args := PackedStringArray(["shared", "--cache", Global.shared_dir(),
		"--rebuild" if rebuild else "--make"]) + Global.game_args()
	Global.extracting = Global.run(args, func(code: int, _out: String) -> void:
		Global.extracting = false
		Global.making_shared = false
		Global.shared_status(true)
		Global.settings_changed.emit("shared")
		if code == 0:
			Global.log_message("The game's scripts are extracted. Every project copies them when it opens.", Global.LogKind.SUCCESS)
			if then.is_valid():
				then.call())
	Global.making_shared = Global.extracting
	Global.settings_changed.emit("shared")


func _run_extract(force: bool) -> void:
	if force and (game_running or level_run_active or Global.is_busy() or _exploring()):
		return
	# the game's scripts are decompiled once, into a read-only folder every project copies from
	var args := PackedStringArray(["extract"]) + Global.game_args() + Global.work_args() \
		+ PackedStringArray(["--cache", Global.shared_dir()])
	if force:
		args.append("--force")
	Global.extracting = Global.run(args, _after_extract.bind(force))   # false when it could not start
	if Global.world_explorer:
		Global.explorer_setup_failed = not Global.extracting
		Global.settings_changed.emit("work")


func _after_extract(code: int, _out: String, force := false) -> void:
	Global.extracting = false
	if Global.world_explorer:
		Global.explorer_setup_failed = code != 0 or not Global.is_extracted()
	Global.shared_status(true)
	Global.settings_changed.emit("work")
	Global.refresh_script_status()
	if code == 0 and force:
		invalidate_reset_outputs(true)
	if code == 0:
		Global.log_message("The game’s browser cache is ready." if Global.world_explorer else
			"The game's scripts are in the project. Open one from the FileSystem dock.", Global.LogKind.SUCCESS)


func invalidate_reset_outputs(scripts: bool, levels := PackedStringArray()) -> void:
	var args := PackedStringArray(["state", "invalidate"]) + Global.game_args() + Global.work_args()
	if scripts:
		args.append("--scripts")
	if not levels.is_empty():
		args.append_array(["--levels", ",".join(levels)])
	_run_when_free(args, func(code: int, out: String) -> void:
		if code == 0:
			get_tree().call_group("home_screen", "refresh")
		else:
			Global.log_failure(out)
			Global.alert("Some applied files could not be refreshed. See Output before running the game.", "Reset Incomplete"))


## Saves open scripts and rebuilds the changed ones. then_call(ok: bool) runs afterwards.
## Moves in Levels are written a moment after the last one: write them now, then go on (true: wait for then).
func _moves_first(then: Callable) -> bool:
	var pe := get_tree().get_first_node_in_group("prop_editor")
	return pe != null and pe.has_method("flush_moves") and pe.flush_moves(then)


## Explore mode: nothing is built, installed or run (true: refused, with a word in Output).
func _exploring() -> bool:
	if Global.explore:
		Global.log_error("Explore mode changes nothing in the game: turn off Explore (the title bar) to build or run.")
	return Global.explore


func build(then_call := Callable()) -> void:
	if _exploring():
		return
	if _moves_first(build.bind(then_call)):
		return
	if not Global.has_project:
		Global.log_error("Open or create a project first: Project > New Project or Open Project.")
		return
	if not Global.is_extracted():
		Global.log_error(WAIT_SCRIPTS)
		return
	if not await save_scripts_for_build():
		return
	Global.run(PackedStringArray(["build"]) + Global.work_args(), _after_build.bind(then_call))


## Remove the old watchers from the source before compiling or exporting it.
func save_scripts_for_build() -> bool:
	if not Global.save_all_scripts.call():
		return false
	if not _has_legacy_body_watchers():
		return true
	var errors := LevelMade.apply_bodies(Global.work_dir(), -1)
	if not errors.is_empty():
		Global.log_error("Could not remove old body watchers: " + "; ".join(errors))
		return false
	await get_tree().process_frame
	return Global.save_all_scripts.call()


func _has_legacy_body_watchers() -> bool:
	var work := Global.work_dir()
	return LevelMade.game_levels(work).any(func(level: String) -> bool:
		return not LevelMade.bodies_of(LevelMade.groups(work, level)).is_empty())


func _after_build(code: int, _out: String, then_call: Callable) -> void:
	Global.refresh_script_status()
	if code == 0:
		Global.log_message("Build finished.", Global.LogKind.SUCCESS)
	if then_call.is_valid():
		then_call.call(code == 0)


func install() -> void:
	if _exploring():
		return
	if not _need_game():
		return
	Global.confirm.call("Build, then put the changed script bundles in the game's mods folder?\nThe game's own files are not changed; Restore Originals puts the game back as it shipped.", "Install", _build_then_install.bind(Callable()))


func _build_then_install(then_call: Callable) -> void:
	build(_install_after_build.bind(then_call))


func _install_after_build(ok: bool, then_call: Callable, on_fail := Callable()) -> void:
	if not ok:
		Global.log_error("Build failed; nothing was installed.")
		if on_fail.is_valid():
			on_fail.call()
		return
	if changes_set_aside():   # Restore Originals set this project's other changes aside: they come back with it
		_run_when_free(PackedStringArray(["state", "load", _game_state_dir()]) + Global.game_args(), func(_code: int, _out: String) -> void:
			_set_aside(false)
			_run_when_free(PackedStringArray(["install"]) + Global.work_args() + Global.game_args(), _after_install.bind(then_call, on_fail)))
		return
	_run_when_free(PackedStringArray(["install"]) + Global.work_args() + Global.game_args(), _after_install.bind(then_call, on_fail))


## Runs dcotemod once the current task is done. A step of a chain uses this: the step before it may have set off
## another task (a script status check after a build), and the runner takes one task at a time.
func _run_when_free(args: PackedStringArray, on_done := Callable()) -> void:
	while Global.is_busy():
		await Global.busy_changed
	Global.run(args, on_done)


func _after_install(code: int, _out: String, then_call: Callable, on_fail := Callable()) -> void:
	Global.settings_changed.emit("game")
	if code == 0:
		Global.log_message("Installed. Start a New Game to see script changes (a saved game keeps its old scripts).", Global.LogKind.SUCCESS)
	if then_call.is_valid() and code == 0:
		then_call.call()
	elif code != 0 and on_fail.is_valid():
		on_fail.call()


## Home > Restore Originals: the game as it shipped, with this project's changes in it set aside (kept in the
## project's game-state folder): installed scripts, replaced sounds and textures, edited text, moved props and
## collision. Put My Changes Back (or Install, or opening the project again) brings them back.
func restore() -> void:
	if not _need_game():
		return
	var ch := Global.installed_changes()
	var n: int = (ch["scripts"] as Array).size() + (ch["sounds"] as Array).size() + (ch["textures"] as Array).size() + (ch["text"] as Array).size()
	Global.confirm.call("Put the game back as it shipped?\n\nThis project's changes in the game (installed scripts, replaced sounds and textures, edited text, moved props, collision) are set aside in the project folder, not lost: Put My Changes Back or Install brings them back.%s" % (
		"" if n > 0 or Global.has_script_backup() else "\n\n(The game has few or none of this project's changes now.)"), "Restore", _do_restore)


func _do_restore() -> void:
	if not Global.has_project:
		Global.run(PackedStringArray(["restore"]) + Global.game_args(), _after_restore)
		return
	Global.run(PackedStringArray(["state", "save", _game_state_dir()]) + Global.game_args(), func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Could not set this project's changes aside, so the game was not reset. See the Output panel.")
			return
		_set_aside(true)
		_run_when_free(PackedStringArray(["state", "reset"]) + Global.game_args(), _after_restore))


func _after_restore(code: int, _out: String) -> void:
	Global.settings_changed.emit("game")
	Global.sounds_changed.emit()
	Global.textures_changed.emit("Resources/Xbox/common.pc.xbd")   # every cached picture and level again
	if code == 0:
		var left := Global.unknown_mods_files()
		Global.log_message("The game is as it shipped%s." % (
			"; this project's changes are set aside (Home > Put My Changes Back)" if changes_set_aside() else ""), Global.LogKind.SUCCESS)
		if not left.is_empty():
			Global.log_message("%d file(s) in the game's mods folder belong to no project or mod pack, so they were left: %s. Home shows them." % [left.size(), ", ".join(left.slice(0, 5))])


## Home > Put My Changes Back: what Restore Originals set aside, back in the game.
func put_back_changes() -> void:
	if not _need_game() or not Global.has_project:
		return
	Global.run(PackedStringArray(["state", "load", _game_state_dir()]) + Global.game_args(), func(code: int, _out: String) -> void:
		if code == 0:
			_set_aside(false)
			Global.log_message("This project's changes are back in the game.", Global.LogKind.SUCCESS)
		Global.settings_changed.emit("game")
		Global.sounds_changed.emit()
		Global.textures_changed.emit("Resources/Xbox/common.pc.xbd"))


## True for a dcotemod command that changes the game's files (a sound, a texture, a text line, a prop, collision,
## an install). When Restore Originals set this project's changes aside, they go back first (put_back_then), so a
## change made now is never overwritten later by the older one kept aside (a sound recorded again, say).
static func writes_game(args: PackedStringArray) -> bool:
	if args.is_empty():
		return false
	var a := args[0]
	var b := args[1] if args.size() > 1 else ""
	match a:
		"install":
			return true
		"sound", "texture":
			return b in ["replace", "restore"]
		"text":
			return b in ["set", "reset"]
		"model":
			return b == "move"
		"table":
			return b in ["set", "reset"]
		"xml":
			return b == "apply"
		"shader":
			return b in ["def", "replace", "reset", "restore"]
		"level":
			if b == "uses":
				return args.has("--add") or args.has("--set") or args.has("--drop")
			if b != "collision":
				return false
			for x in args:
				if x.begins_with("--shape-add") or x.begins_with("--shape-set") or x.begins_with("--shape-remove") or x.begins_with("--import") or x == "--reset":
					return true
	return false


## Puts the set-aside changes back, then runs the command (Global.run calls this for writes_game commands).
func put_back_then(args: PackedStringArray, on_done: Callable, quiet: bool) -> bool:
	return Global.runner.run(PackedStringArray(["state", "load", _game_state_dir()]) + Global.game_args(), func(code: int, _out: String) -> void:
		if code != 0:
			Global.log_error("Could not put this project's set-aside changes back first, so nothing was changed. See the Output panel.")
			if on_done.is_valid():
				on_done.call(code, "Could not put the set-aside changes back first.")
			return
		_set_aside(false)
		Global.log_message("This project's set-aside changes are back in the game (a change made after Restore Originals keeps them).")
		Global.settings_changed.emit("game")
		Global.runner.run(args, on_done, quiet), true)


func changes_set_aside() -> bool:
	return Global.has_project and bool(Global.project.get_value("game", "set_aside", false))


func _set_aside(on: bool) -> void:
	if not Global.has_project:
		return
	Global.project.set_value("game", "set_aside", on)
	Global.save_project()


func _game_state_dir() -> String:
	return Global.native_path(Global.work_dir().path_join(Global.GAME_STATE))


## Project > Reset Game to Original: the game as it shipped (dcotemod state reset). Mod packs the launcher put in
## the mods folder, and other mods there, are left alone.
func reset_game() -> void:
	if not _need_game():
		return
	Global.confirm.call("Undo every change this project made in the game: installed scripts, replaced sounds and textures, edited text, moved props and collision?

Your scripts, pictures and notes in the project folder are kept: Install and the screens put them back.", "Reset Game", _do_reset_game)


func _do_reset_game() -> void:
	Global.run(PackedStringArray(["state", "reset"]) + Global.game_args(), func(code: int, _out: String) -> void:
		Global.settings_changed.emit("game")
		Global.sounds_changed.emit()
		Global.textures_changed.emit("Resources/Xbox/common.pc.xbd")   # every cached picture and level again
		if code == 0:
			Global.log_message("The game is as it shipped. Reopen a level in Levels to see the props where the game has them.", Global.LogKind.SUCCESS))


func verify() -> void:
	if _need_game():
		Global.log_message("Verifying the tool chain: every bundle and script is unpacked, decompiled and rebuilt. This takes under a minute.")
		Global.run(PackedStringArray(["verify"]) + Global.game_args(), _after_verify)


func _after_verify(code: int, _out: String) -> void:
	if code == 0:
		Global.log_message("Tool chain OK.", Global.LogKind.SUCCESS)
	else:
		Global.log_error("Tool chain check failed: see the lines marked DIFFERS or ERROR above.")


# ---- running the game ---------------------------------------------------------------------------

## The game's program on macOS and Linux (DCoTE Recomp).
const RECOMP := "DCoTERecomp"


## Like Run Project (F5) in Godot: save, build and install changed scripts, then start the game.
func run_project(start_level := "") -> void:
	if _exploring() or not _need_game():
		return
	if game_running:
		Global.log_error("Close the running game before starting another run.")
		return
	if _moves_first(run_project.bind(start_level)):
		return
	if Global.is_busy():
		Global.log_error("Wait for the current task to finish.")
		return
	if not Global.save_all_scripts.call():
		return
	if not Global.is_extracted() or (Global.modified.is_empty() and not _has_legacy_body_watchers()):
		launch_game(start_level)
		return
	var launch := launch_game.bind(start_level)
	if Global.has_script_backup():
		_build_then_install(launch)
	else:
		Global.confirm.call("You have changed scripts. Build them, put them in the game's mods folder, then start the game?\nThe game's own files are not changed.", "Build, Install and Run", _build_then_install.bind(launch))


## Levels > Play from Here: like Run from This Level, with a short script that moves the player to a point a moment
## after the level starts. prepare() writes that script (false: it could not, nothing runs); cleanup(installed) takes
## it out again once the game has closed, or at once when the build, the install or the start fails. installed:
## the game's mods folder got the script, so it needs installing again without it.
func play_from_here(start_level: String, prepare: Callable, cleanup: Callable) -> void:
	if _exploring() or not _need_game():
		return
	if game_running or level_run_active:
		Global.log_error("Close the running game before starting another run.")
		return
	if _moves_first(play_from_here.bind(start_level, prepare, cleanup)):
		return
	if Global.is_busy():
		Global.log_error("Wait for the current task to finish.")
		return
	if not Global.is_extracted():
		Global.log_error(WAIT_SCRIPTS)
		return
	if not Global.save_all_scripts.call() or not prepare.call():
		return
	var launch := func() -> void:
		_after_level_run = cleanup
		launch_game(start_level)
	build(_install_after_build.bind(launch, cleanup.bind(false)))


## Installs the project's scripts again after a Play from Here start was taken out, so the game has them without it.
func reinstall_scripts() -> void:
	if not Global.has_project or not Global.is_game_valid():
		return
	while Global.is_busy():
		await Global.busy_changed
	_build_then_install(Callable())


func _level_run_ended(installed: bool) -> void:
	var after := _after_level_run
	_after_level_run = Callable()
	if after.is_valid():
		after.call(installed)


func launch_game(start_level := "") -> void:
	if _moves_first(launch_game.bind(start_level)):
		return
	var exe := Global.game_dir().path_join(Global.GAME_EXE)
	if not FileAccess.file_exists(exe):
		Global.log_error("Game program not found: " + exe)
		_level_run_ended(true)
		return
	# a saved game keeps where every prop was: moved, copied and removed props only show in a New Game
	if FileAccess.file_exists(Global.game_dir().path_join("mods/.dcotemod-moves.json")):
		Global.log_message("Moved, copied or removed props and room parts show in a New Game: a saved game keeps where things were.")
	# dcotemod starts it as the DCoTE Launcher does: from its Engine folder, and lets it take the foreground.
	# Started through "cmd /c start", it closed after a few seconds.
	while Global.is_busy():
		await Global.busy_changed
	if game_running or level_run_active:
		_level_run_ended(true)
		return
	var args := PackedStringArray(["run"]) + Global.game_args()
	if Global.has_project and not Global.explore and not changes_set_aside():
		args += Global.work_args()
	if start_level.is_empty():
		_level_run_ended(true)
		Global.run(args, _after_launch)
		return
	args += PackedStringArray(["--start-level", start_level])
	level_run_active = true
	Global.runner.line.connect(_level_run_line)
	if not Global.run(args, _finish_level_run):
		_finish_level_run(FAILED, "")


func _level_run_line(line: String, is_error: bool) -> void:
	if not is_error and line.begins_with("Game process ID: "):
		_level_game_pid = line.trim_prefix("Game process ID: ").to_int()
		_set_running(_level_game_pid > 0)


func _finish_level_run(_code: int, _out: String) -> void:
	Global.runner.line.disconnect(_level_run_line)
	level_run_active = false
	_level_game_pid = 0
	_set_running(false)
	_level_run_ended(true)


func _after_launch(code: int, _out: String) -> void:
	if code == 0:
		_set_running(true)


## Like Stop (F8) in Godot: closes the game.
func stop_project() -> void:
	if not game_running:
		return
	if level_run_active:
		# The CLI restores the previous settings after this exact process has exited.
		if Global.uses_recomp():
			OS.execute("pkill", ["-x", RECOMP])
		elif _level_game_pid > 0 and OS.kill(_level_game_pid) != OK:
			Global.log_error("Could not stop the game.")
		return
	if Global.uses_recomp():
		OS.execute("pkill", ["-x", RECOMP])
	else:
		OS.execute(Global.windows_program("taskkill.exe"), ["/IM", Global.GAME_EXE.get_file(), "/F"])
	Global.log_message("> Stopped " + (RECOMP if Global.uses_recomp() else Global.GAME_EXE.get_file()), Global.LogKind.COMMAND)
	_set_running(false)


func _poll_game() -> void:
	if level_run_active:
		return
	if Global.uses_recomp():
		if OS.execute("pgrep", ["-x", RECOMP]) != 0:
			_set_running(false)
		return
	var out := []
	OS.execute(Global.windows_program("tasklist.exe"), ["/FI", "IMAGENAME eq " + Global.GAME_EXE.get_file(), "/NH"], out)
	if out.is_empty() or not String(out[0]).containsn(Global.GAME_EXE.get_file()):
		_set_running(false)


func _set_running(running: bool) -> void:
	if running == game_running:
		return
	game_running = running
	if running:
		_game_poll.start()
	else:
		_game_poll.stop()
	game_running_changed.emit(running)


# ---- sounds -------------------------------------------------------------------------------------

func replace_sound(rel: String, file: String, prompt_for_subtitle := true) -> void:
	Global.stop_sound()
	var args := PackedStringArray(["sound", "replace", rel, file]) + Global.game_args()
	if Global.get_setting("sound_match_volume", "1") == "1":
		args.append("--match-volume")
	Global.run(args, func(code: int, out: String) -> void:
		_after_sound(code, out)
		if code == 0 and prompt_for_subtitle:
			offer_subtitle(rel))


func restore_sound(rel: String) -> void:
	Global.stop_sound()
	Global.run(PackedStringArray(["sound", "restore", rel]) + Global.game_args(), _after_sound)


func _after_sound(_code: int, _out: String) -> void:
	Global.sounds_changed.emit()


## Changes a voice line's subtitle (dcotemod text set): an edited copy of the text archives goes in the mods folder.
## With as_note, the subtitle also becomes your note (the description the Sounds list shows and filters by).
func set_subtitle(rel: String, text: String, as_note := false) -> void:
	var id := rel.get_file().get_basename()
	if not id.is_valid_int():
		return
	set_text(int(id), text, func() -> void:
		if as_note:
			Global.set_sound_note(rel, text.strip_edges()), false)


## Changes any line of the game's text (dcotemod text set), then emits game_text_changed and updates the voice
## line's subtitle in the sound index. Setting the game's own text again counts as a reset. When the line has a
## voice line, offers to record or replace it to match (offer_voice false: the words came from a new recording).
func set_text(id: int, text: String, on_done := Callable(), offer_voice := true) -> void:
	text = text.strip_edges()
	var args := PackedStringArray(["text", "set", str(id), text]) + Global.game_args()
	if Global.has_project:
		args += PackedStringArray(["--work", Global.work_dir()])
	var started := Global.run(args, func(code: int, out: String) -> void:
		if code != 0:
			_text_failed(id, out)
			return
		var changed := not out.contains("is the game's text again")
		_text_saved(id, text, changed)
		if on_done.is_valid():
			on_done.call()
		Global.log_message("Text line %d changed. It is in the mods folder; the game shows it once installed." % id, Global.LogKind.SUCCESS)
		if offer_voice and changed and voice_of(id) != "":
			offer_voice_line(voice_of(id), text))
	if not started:
		_text_failed(id, "Another task is still running.")


## Puts the game's own text back for a line (dcotemod text reset). original: that text, for the sound index.
func reset_text(id: int, original: String) -> void:
	var args := PackedStringArray(["text", "reset", str(id)]) + Global.game_args()
	if Global.has_project:
		args += PackedStringArray(["--work", Global.work_dir()])
	var started := Global.run(args, func(code: int, out: String) -> void:
		if code != 0:
			_text_failed(id, out)
			return
		_text_saved(id, original, false)
		Global.log_message("Text line %d is the game's text again." % id, Global.LogKind.SUCCESS))
	if not started:
		_text_failed(id, "Another task is still running.")


## A line could not be saved: say why where it is seen (the Text screen's buttons stay as they were).
func _text_failed(id: int, out: String) -> void:
	var lines := out.strip_edges().split("\n", false)
	var why := lines[lines.size() - 1] if not lines.is_empty() else "dcotemod stopped with an error."
	for l in lines:   # the tool's own message, not the last line of a stack trace
		if l.strip_edges().begins_with("ERROR:"):
			why = l.strip_edges().trim_prefix("ERROR:").strip_edges()
	if game_running:
		why += "\nThe game is running and may be holding the file: close it and save again."
	Global.alert("Text line %d was not saved.\n%s" % [id, why], "Text Not Saved")


func _text_saved(id: int, text: String, changed: bool) -> void:
	var rel := voice_of(id)
	if rel != "":
		Global.sound_info[rel]["text"] = text
		Global.sound_info_changed.emit()
	game_text_changed.emit(id, text, changed)


## The voice line recorded for a text id (Voice/<folder>/<id as 6 digits>.ogg, relative to Pc Sound), or "".
func voice_of(id: int) -> String:
	var name := "%06d.ogg" % id
	for rel: String in Global.sound_info:
		if rel.begins_with("Voice/") and rel.ends_with(name):
			return rel
	return ""


## After a voice line is replaced: offer to change its subtitle to the new words.
func offer_subtitle(rel: String) -> void:
	if not rel.begins_with("Voice/"):
		return
	var d := ConfirmationDialog.new()
	d.title = "Subtitle"
	d.ok_button_text = "Update Subtitle"
	d.cancel_button_text = "Keep Old Subtitle"
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = "Did the words change? Edit the subtitle the game shows for this line:"
	box.add_child(l)
	var e := TextEdit.new()
	e.text = String(Global.sound_info.get(rel, {}).get("text", ""))
	e.custom_minimum_size = Vector2(560, 110)
	e.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(e)
	var note := CheckBox.new()
	note.text = "Also use it as my description of this sound"
	note.button_pressed = true
	box.add_child(note)
	d.add_child(box)
	d.confirmed.connect(func() -> void: set_subtitle(rel, e.text, note.button_pressed))
	d.visibility_changed.connect(func() -> void:
		if not d.visible:
			d.queue_free())
	Global.get_tree().root.add_child(d)
	d.popup_centered()


## After a line's words change: its voice line still says the old ones. Offer to record a new take (the new words
## shown large) or replace it with a file, as a new voice line offers to change the subtitle.
func offer_voice_line(rel: String, text: String) -> void:
	var d := ConfirmationDialog.new()
	d.title = "Voice Line"
	d.dialog_text = "This line is spoken in the game (%s), and the recording still says the old words:\n\n\"%s\"\n\nRecord a new take that matches, or replace it with an audio file?" % [rel.get_file(), text.left(300)]
	d.dialog_autowrap = true
	d.min_size = Vector2i(560, 0)
	d.ok_button_text = "Record..."
	d.cancel_button_text = "Keep the Audio"
	d.add_button("Replace with a File...", false, "file")
	d.confirmed.connect(func() -> void: Global.get_tree().call_group("inspector", "open_recorder", rel, false))
	d.custom_action.connect(func(_a: StringName) -> void:
		d.hide()
		Global.get_tree().call_group("inspector", "pick_replacement", rel, false))
	d.visibility_changed.connect(func() -> void:
		if not d.visible:
			d.queue_free.call_deferred())
	Global.get_tree().root.add_child(d)
	d.popup_centered()


## Lists the scripts that play a sound in the Search Results panel.
func find_sound_uses(rel: String) -> void:
	if not Global.is_extracted():
		Global.log_error(WAIT_SCRIPTS)
		return
	Global.run(PackedStringArray(["sound", "find", rel]) + Global.work_args(), _on_sound_found.bind(rel), true)


func _on_sound_found(_code: int, out: String, rel: String) -> void:
	var results := []
	for l in out.split("\n"):
		# src\scripts\x\y.hfs:185: D_PlaySoundAmbient(...)
		var m := l.find(".hfs:")
		if m < 0:
			continue
		var path := l.substr(0, m + 4).replace("\\", "/")
		var rest := l.substr(m + 5)
		results.append([path, int(rest.get_slice(":", 0)), rest.substr(rest.find(":") + 1).strip_edges()])
	Global.search_results_ready.emit("Scripts that play %s" % rel.get_file(), results)
	if results.is_empty():
		Global.log_message("No script plays %s; the engine may play it itself." % rel)
