## Runs dcotemod.exe on a background thread and streams its output, one task at a time.
class_name DcoteRunner
extends Node

signal line(text: String, is_error: bool)
signal busy_changed(busy: bool)
## dcotemod reported progress: done of total items of a step (total 0: the step's length is not known).
signal progress(done: int, total: int, label: String)

const PROGRESS_PREFIX := "##progress "

var exe_path := ""
var busy := false
var _thread: Thread
var _pid := 0   # the running dcotemod, while busy


## Starts dcotemod with these arguments. on_done(exit_code: int, output: String) runs on the main thread.
func run(args: PackedStringArray, on_done: Callable = Callable(), quiet := false) -> bool:
	if busy:
		line.emit("Another task is still running; wait for it to finish.", true)
		return false
	if not FileAccess.file_exists(exe_path):
		line.emit("dcotemod not found at '%s'. Set its location in Project > Project Settings." % exe_path, true)
		return false
	busy = true
	busy_changed.emit(true)
	if not quiet:
		line.emit("> dcotemod " + _display(args), false)
	_thread = Thread.new()
	_thread.start(_work.bind(args, on_done, quiet))
	return true


func _display(args: PackedStringArray) -> String:
	var parts := PackedStringArray()
	for a in args:
		parts.append('"%s"' % a if a.contains(" ") else a)
	return " ".join(parts)


func _work(args: PackedStringArray, on_done: Callable, quiet: bool) -> void:
	var p := OS.execute_with_pipe(exe_path, args)
	if p.is_empty():
		call_deferred("_finish", -1, "could not start " + exe_path, on_done)
		return
	var stdio: FileAccess = p["stdio"]
	var stderr: FileAccess = p["stderr"]
	var pid: int = p["pid"]
	_pid = pid
	var out := PackedStringArray()
	_pump(stdio, out, false, quiet)
	_pump(stderr, out, true, false)
	while OS.is_process_running(pid):
		OS.delay_msec(10)
	var code := OS.get_process_exit_code(pid)
	call_deferred("_finish", code, "\n".join(out), on_done)


func _pump(pipe: FileAccess, out: PackedStringArray, is_error: bool, quiet: bool) -> void:
	while true:
		var l := pipe.get_line()
		var err := pipe.get_error()
		if err != OK and l.is_empty():
			break
		l = l.trim_suffix("\r")
		if l.begins_with(PROGRESS_PREFIX):
			# "##progress 1200 5382 Decompiling scripts": for the progress bar, not the Output panel
			var parts := l.substr(PROGRESS_PREFIX.length()).split(" ", true, 2)
			if parts.size() == 3:
				call_deferred("_emit_progress", parts[0].to_int(), parts[1].to_int(), parts[2])
			if err != OK:
				break
			continue
		out.append(l)
		if not quiet or is_error:
			call_deferred("_emit_line", l, is_error or l.begins_with("ERROR"))
		if err != OK:
			break


func _emit_progress(done: int, total: int, label: String) -> void:
	if busy:
		progress.emit(done, total, label)


func _emit_line(text: String, is_error: bool) -> void:
	line.emit(text, is_error)


func _finish(code: int, output: String, on_done: Callable) -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	busy = false
	busy_changed.emit(false)
	if on_done.is_valid():
		on_done.call(code, output)


## Stops the running task. Only for read-only tasks: a stopped install could leave a bundle half copied.
func kill() -> void:
	if busy and _pid > 0 and OS.is_process_running(_pid):
		OS.kill(_pid)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
