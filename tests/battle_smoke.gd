extends Node
## Battle-scene smoke test: menu -> campaign run through the real path, then the
## battle scene runs for a while and the process shuts down cleanly (audio is
## stopped early so the exit log has no leaked-instance warnings).

const RUN_FRAMES := 900

func _ready() -> void:
	# the menu boots first, exactly like launching the game
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	menu.queue_free()
	await get_tree().process_frame
	# campaign run through the real API
	GameManager.start_run("knight", GameManager.Mode.CAMPAIGN)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var room = get_tree().get_first_node_in_group("current_room")
	if room == null:
		print("[SMOKE] FAIL: no room spawned")
		_clean_quit(1)
		return
	print("[SMOKE] battle scene up: room kind=", room.room_data["kind"],
			" player=", get_tree().get_first_node_in_group("player") != null)
	for i in range(RUN_FRAMES):
		await get_tree().process_frame
	print("[SMOKE] ran ", RUN_FRAMES, " frames - clean quit")
	_clean_quit(0)

func _clean_quit(code: int) -> void:
	# Freeze gameplay first so no new sfx can start during the shutdown wait,
	# then stop all audio before quitting: a stream that is still playing keeps
	# the audio server's playback objects alive, which Godot then reports as
	# leaked instances / resources in use at exit (engine issue #76745).
	get_tree().paused = true
	AudioManager.stop_music()
	AudioManager.stop_all_sfx()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(code)
