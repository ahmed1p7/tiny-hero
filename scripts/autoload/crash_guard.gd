extends Node
## CrashGuard - notices that the previous session ended abnormally (the app was
## killed or crashed) and keeps the log of that session around so it can be
## copied into a bug report.
##
## The marker file is written on every start and removed when the app exits
## normally, so its presence on the next start means the last session died.
##
## It also traces the screen size: when the window changes size the engine
## recreates the render target, and that is what some Android drivers crash on.

const MARKER := "user://session_running"
const LOG_PATH := "user://logs/godot.log"

# The log of the session that died, empty when everything was fine.
static var last_log: String = ""

func _ready() -> void:
		var died := FileAccess.file_exists(MARKER)
		var f := FileAccess.open(MARKER, FileAccess.WRITE)
		if f != null:
				f.store_string(str(Time.get_unix_time_from_system()))
				f.close()
		print("[T] crashguard: started, previous session died=", died,
				" viewport=", get_viewport().get_visible_rect().size,
				" window=", DisplayServer.window_get_size())
		get_viewport().size_changed.connect(_on_size_changed)
		if died:
				last_log = _read_log()
				if last_log != "":
						# Put it on the clipboard: the app may die again before
						# the player can read the screen.
						if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
								DisplayServer.clipboard_set(last_log)
						print("[T] crashguard: previous log copied to the clipboard")

func _on_size_changed() -> void:
		print("[T] screen size changed: viewport=", get_viewport().get_visible_rect().size,
				" window=", DisplayServer.window_get_size())

func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
				var dir := DirAccess.open("user://")
				if dir != null:
						dir.remove("session_running")

func _read_log() -> String:
		# The session that is running now writes user://logs/godot.log, and
		# every older session is kept next to it with a timestamp in the name.
		var dir := DirAccess.open("user://logs")
		if dir == null:
				return _read_file(LOG_PATH)
		var names := dir.get_files()
		names.sort()
		names.reverse()
		for n in names:
				if not n.ends_with(".log"):
						continue
				var text := _read_file("user://logs/" + n)
				if text.strip_edges() != "":
						return text
		return _read_file(LOG_PATH)

func _read_file(path: String) -> String:
		if not FileAccess.file_exists(path):
				return ""
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
				return ""
		var text := f.get_as_text()
		f.close()
		return text
