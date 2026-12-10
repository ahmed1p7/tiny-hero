@tool
extends EditorScript
## One-shot headless utility: configures Android SDK / JDK paths in Editor Settings.
## Usage (Godot 4.2):
##   godot --headless --editor --path . --script res://tools/set_editor_paths.gd -- --java /path/jdk --sdk /path/android-sdk

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var java := ""
	var sdk := ""
	for i in range(args.size() - 1):
		if String(args[i]) == "--java":
			java = String(args[i + 1])
		elif String(args[i]) == "--sdk":
			sdk = String(args[i + 1])
	if java.is_empty() or sdk.is_empty():
		push_error("Usage: --java <jdk path> --sdk <android sdk path>")
		return
	var es: Object = EditorInterface.get_editor_settings()
	es.set_setting("export/android/java_sdk_path", java)
	es.set_setting("export/android/android_sdk_path", sdk)
	es.save()
	print("SET_EDITOR_PATHS java=", java, " sdk=", sdk)
