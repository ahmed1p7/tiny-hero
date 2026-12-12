extends Node
## Bootstrap: brief splash then straight into the main menu.

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
