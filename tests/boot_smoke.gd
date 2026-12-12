extends Node
## Boot smoke: the project must reach the main menu cleanly, then shut down.

func _ready() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var up: bool = is_instance_valid(menu)
	print("[BOOT] main menu up: ", up)
	get_tree().paused = true
	AudioManager.stop_music()
	AudioManager.stop_all_sfx()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(0 if up else 1)
