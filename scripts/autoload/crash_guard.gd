extends Node
## CrashGuard autoload - detects a crashed previous session and enables safe mode.

var safe_mode: bool = false

const CRASH_FLAG := "user://session_alive.flag"

func _ready() -> void:
	safe_mode = FileAccess.file_exists(CRASH_FLAG)
	if safe_mode:
		print("[T] crashguard: previous session did not close cleanly")
	# Mark alive; deleted on clean shutdown below.
	var f := FileAccess.open(CRASH_FLAG, FileAccess.WRITE)
	if f != null:
		f.store_string("alive")
		f.close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if FileAccess.file_exists(CRASH_FLAG):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CRASH_FLAG))
