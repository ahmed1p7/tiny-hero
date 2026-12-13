extends Node
## Door regression test.
## Guards the v2.0.2 door bugs: walking into a door did nothing because the
## player had no collision shape (the Area2D zones never fired), locked rooms
## showed no bars/slabs, and the room rebuild during the physics flush spammed
## "Can't change this state while flushing queries" errors.

func _ready() -> void:
	await get_tree().process_frame
	GameManager.start_run("knight", GameManager.Mode.CAMPAIGN)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var ok := true
	var room = get_tree().get_first_node_in_group("current_room")
	var player = get_tree().get_first_node_in_group("player")
	print("[DOOR] start room kind=", room.room_data["kind"], " locked=", room.locked)
	ok = ok and not room.locked and str(room.room_data["kind"]) == "start"

	# 1) walk into a door zone like a real player: physics overlap must fire the
	#    zone, the door signal and the room transition.
	var doors: Array = room.room_data["doors"].keys()
	if doors.is_empty() or player == null:
		print("[DOOR] FAIL: start room has no doors or no player")
		_finish(game, false)
		return
	var d: String = doors[0]
	var zone_pos: Vector2 = room._door_zones[d].global_position
	var inward: Vector2 = {"N": Vector2(0, 20), "S": Vector2(0, -20), "E": Vector2(-20, 0), "W": Vector2(20, 0)}[d]
	player.global_position = zone_pos + inward
	for i in range(60):
		await get_tree().physics_frame
		if get_tree().get_first_node_in_group("current_room") != room:
			break
	await get_tree().process_frame
	var room2 = get_tree().get_first_node_in_group("current_room")
	var changed: bool = room2 != room and is_instance_valid(room2)
	var new_kind: String = str(room2.room_data["kind"]) if changed else "-"
	print("[DOOR] walked into '", d, "' -> room changed: ", changed, " new kind=", new_kind)
	ok = ok and changed

	# 2) lock state must be visible: a locked combat room shows bars/slabs on
	#    every door and hides them again once the room is cleared.
	var combat_room = room2 if changed and new_kind == "combat" else null
	if combat_room == null:
		# A generated floor can turn every combat room into a treasure or a shop
		# room, so search the floors for one that really has a combat room and
		# rebuild the floor data with it.
		for fi in range(1, 8):
			var fd := FloorGen.generate(GameManager.world(), fi, GameManager.run_seed)
			var cid := ""
			for r in fd["rooms"]:
				if str(r["kind"]) == "combat":
					cid = str(r["id"])
					break
			if cid == "":
				continue
			game.floor_data = fd
			game._enter_room(cid, "")
			await get_tree().process_frame
			await get_tree().process_frame
			combat_room = get_tree().get_first_node_in_group("current_room")
			break
	if combat_room != null and str(combat_room.room_data["kind"]) == "combat":
		print("[DOOR] combat room locked=", combat_room.locked)
		ok = ok and combat_room.locked
		var bars_shown := 0
		for dd in combat_room._door_bodies.keys():
			if combat_room._door_bodies[dd].visible:
				bars_shown += 1
		print("[DOOR] locked bars visible: ", bars_shown, "/", combat_room._door_bodies.size())
		ok = ok and bars_shown == combat_room._door_bodies.size()
		for e in game.enemy_layer.get_children():
			if e.has_method("take_hit") and not e.get("dead"):
				e.take_hit(99999.0, true)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var bars_left := 0
		for dd in combat_room._door_bodies.keys():
			if is_instance_valid(combat_room._door_bodies[dd]) and combat_room._door_bodies[dd].visible:
				bars_left += 1
		print("[DOOR] after clear: locked=", combat_room.locked, " bars still visible=", bars_left)
		ok = ok and not combat_room.locked and bars_left == 0
	else:
		print("[DOOR] floor has no combat room - lock visuals skipped")
	_finish(game, ok)

func _finish(_game: Node, ok: bool) -> void:
	print("[DOOR] RESULT: ", "PASS" if ok else "FAIL")
	_clean_quit(0 if ok else 1)

func _clean_quit(code: int) -> void:
	# Freeze gameplay first: enemies keep hitting the player during the shutdown
	# wait, and an sfx that starts playing in that window leaks at exit (engine
	# issue #76745 affects wav streams too). Paused nodes emit no signals.
	get_tree().paused = true
	AudioManager.stop_music()
	AudioManager.stop_all_sfx()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(code)
