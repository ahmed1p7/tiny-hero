extends Node
## End-to-end smoke: menu -> campaign run -> combat -> door transition -> survival + co-op host/join.

func _ready() -> void:
	await get_tree().process_frame
	print("[SMOKE] boot menu")
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	menu.queue_free()
	# start campaign through the real path
	GameManager.start_run("knight", GameManager.Mode.CAMPAIGN)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	print("[SMOKE] game scene: ", game.name)
	var room := get_tree().get_first_node_in_group("current_room")
	print("[SMOKE] room kind: ", room.room_data["kind"], " doors: ", room.room_data["doors"].keys())
	print("[SMOKE] start room is start kind: ", room.room_data["kind"] == "start")
	var player := get_tree().get_first_node_in_group("player")
	print("[SMOKE] player alive: ", player != null and not player.dead, " hp: ", player.hp)
	# combat simulation: fire for 2 seconds
	# spawn an enemy, then fire with auto-aim
	var e = room.spawn_enemy_at(DB.enemies[0], player.global_position + Vector2(60, 0), 1.0)
	print("[SMOKE] enemy in group: ", e.is_in_group("enemies"), " hp: ", e.hp)
	Input.action_press("fire")
	for i in range(180):
		await get_tree().process_frame
		if is_instance_valid(e) and e.dead:
			break
	Input.action_release("fire")
	print("[SMOKE] enemy killed by auto-aim: ", (not is_instance_valid(e)) or e.dead, " enemy hp now: ", e.hp if is_instance_valid(e) else 0)
	print("[SMOKE] bullets in flight: ", game.bullet_layer.get_child_count())
	print("[SMOKE] gold: ", GameManager.gold)
	# door transition
	var doors: Array = room.room_data["doors"].keys()
	if doors.size() > 0:
		var target = room.room_data["doors"][doors[0]]
		game._use_door(doors[0])
		await get_tree().process_frame
		await get_tree().process_frame
		var room2 := get_tree().get_first_node_in_group("current_room")
		print("[SMOKE] door transition: ", str(room2.room_data["id"]) == str(target), " kind: ", room2.room_data["kind"])
	# survival mode boots
	game.queue_free()
	await get_tree().process_frame
	GameManager.start_run("ranger", GameManager.Mode.SURVIVAL)
	var game2: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game2)
	await get_tree().process_frame
	await get_tree().process_frame
	print("[SMOKE] survival room: ", get_tree().get_first_node_in_group("current_room") != null)
	game2.queue_free()
	await get_tree().process_frame
	# co-op over the real relay: Godot hosts, a Node bot joins and messages us
	var got_msg := [false]
	Net.message_received.connect(func(_from, msg):
		if str(msg.get("k", "")) == "hello_from_node":
			got_msg[0] = true)
	Net.host_game("relay")
	for i in range(120):
		await get_tree().process_frame
		if Net.room_code != "":
			break
	print("[SMOKE] relay room code: ", Net.room_code)
	if Net.room_code != "":
		OS.create_process("node", ["server/join_test.js", Net.room_code])
		var two := [false]
		Net.player_list_changed.connect(func(ps):
			if ps.size() >= 2:
				two[0] = true)
		for i in range(240):
			await get_tree().process_frame
			if got_msg[0] and two[0]:
				break
		print("[SMOKE] co-op: 2 players connected: ", two[0], " got bot message: ", got_msg[0])
	else:
		print("[SMOKE] co-op: relay unreachable (skipped)")
	Net.reset()
	# clean shutdown: stop the music, then give the headless audio thread ~2.5 s
	# to consume the last SFX and release its playback (interrupting a playing
	# WAV leaks its AudioStreamPlayback in Godot 4.3)
	AudioManager.stop_all()
	for _i in range(150):
		await get_tree().process_frame
	print("[SMOKE] DONE")
	get_tree().quit(0)
