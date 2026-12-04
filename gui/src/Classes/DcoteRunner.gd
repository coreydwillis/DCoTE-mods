## Runs dcotemod.exe on a background thread and streams its output, one task at a time.
class_name DcoteRunner
extends Node

signal line(text: String, is_error: bool)
signal busy_changed(busy: bool)

var exe_path := ""
var busy := false
var _thread: Thread


## Starts dcotemod with these arguments. on_done(exit_code: int, output: String) runs on the main thread.
func run(args: PackedStringArray, on_done: Callable = Callable(), quiet := false) -> bool:
	if busy:
		line.emit("Another task is still running; wait for it to finish.", true)
		return false
	if not FileAccess.file_exists(exe_path):
		line.emit("dcotemod.exe not found at '%s'. Set its location in the Game section." % exe_path, true)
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
		out.append(l)
		if not quiet or is_error:
			call_deferred("_emit_line", l, is_error or l.begins_with("ERROR"))
		if err != OK:
			break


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


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
