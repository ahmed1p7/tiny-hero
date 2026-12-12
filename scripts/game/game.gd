extends Node2D
## Game orchestrator: builds floors/rooms, spawns players, camera, HUD, net sync.

const RoomScript := preload("res://scripts/game/room.gd")
const PlayerScript := preload("res://scripts/game/player.gd")
const HUDScene := preload("res://scripts/ui/hud.gd")

var floor_data: Dictionary = {}
var current_room: Node2D = null
var hud: CanvasLayer = null
var camera: Camera2D = null
var fx_layer: Node2D = null
var bullet_layer: Node2D = null
var enemy_layer: Node2D = null
var local_player: Player = null
var players_by_id: Dictionary = {}
var fade: ColorRect = null
var _snap_t := 0.0
var _wave_t := 0.0
var _survival_active := false
var room_gems := 0

func _ready() -> void:
	_build_layers()
	_build_camera()
	hud = HUDScene.new()
	add_child(hud)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(640, 360)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f_layer := CanvasLayer.new()
	f_layer.layer = 90
	f_layer.add_child(fade)
	add_child(f_layer)
	# players
	if Net.is_offline():
		_spawn_player("p1", true, GameManager.char_id)
	else:
		for p in Net.players:
			var is_me: bool = p["id"] == Net.my_id
			var cid: String = str(p.get("char", GameManager.char_id if is_me else "knight"))
			_spawn_player(str(p["id"]), is_me, cid)
		EventBus.message_received.connect(_on_net_message)
	EventBus.room_cleared.connect(_on_room_cleared)
	_enter_floor()
	EventBus.sfx_requested.emit("door_open")
	if GameManager.mode == GameManager.Mode.SURVIVAL:
		_survival_active = true
		EventBus.music_requested.emit("world_tech")
	else:
		EventBus.music_requested.emit(str(GameManager.world()["music"]))

func _build_layers() -> void:
	fx_layer = Node2D.new()
	fx_layer.name = "FX"
	add_child(fx_layer)
	FX.world_layer = fx_layer
	enemy_layer = Node2D.new()
	enemy_layer.name = "Enemies"
	add_child(enemy_layer)
	bullet_layer = Node2D.new()
	bullet_layer.name = "Bullets"
	add_child(bullet_layer)
	GameManager.register_layers(bullet_layer, enemy_layer)

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.zoom = Vector2(1.25, 1.25)
	add_child(camera)
	camera.make_current()

# ---------------------------------------------------------------- floors & rooms
func _enter_floor() -> void:
	for n in [current_room, enemy_layer, bullet_layer]:
		if n != null and n.get_child_count() > 0 and n != enemy_layer and n != bullet_layer:
			pass
	for c in enemy_layer.get_children():
		c.queue_free()
	for c in bullet_layer.get_children():
		c.queue_free()
	if current_room != null:
		current_room.queue_free()
	floor_data = FloorGen.generate(GameManager.world(), GameManager.floor_idx, GameManager.run_seed)
	EventBus.floor_entered.emit(GameManager.world_idx, GameManager.floor_idx, GameManager.is_boss_floor())
	_enter_room(str(floor_data["start"]), "")
	EventBus.music_requested.emit(str(GameManager.world()["music"]))
	if GameManager.is_boss_floor():
		EventBus.toast_requested.emit(DB.l("boss") + ": " + str(DB.boss_by_id(str(GameManager.world()["boss"]))["name"][DB.lang_idx()]))
	elif GameManager.mode == GameManager.Mode.DAILY:
		EventBus.toast_requested.emit(DB.l("daily_hint"))

func _enter_room(room_id: String, from_dir: String) -> void:
	var rdata: Dictionary = {}
	for r in floor_data["rooms"]:
		if r["id"] == room_id:
			rdata = r
			break
	if rdata.is_empty():
		return
	# clear old room
	if current_room != null:
		current_room.queue_free()
	for c in enemy_layer.get_children():
		c.queue_free()
	for c in bullet_layer.get_children():
		c.queue_free()
	current_room = RoomScript.new()
	current_room.build(rdata, GameManager.world(), GameManager.world_idx, GameManager.difficulty())
	add_child(current_room)
	current_room.door_used.connect(_use_door)
	current_room.interact_used.connect(_do_interact)
	current_room.cleared.connect(_on_room_cleared)
	# mark visited
	for r in floor_data["rooms"]:
		if r["id"] == room_id:
			r["visited"] = true
	# place players at entry (or center for first spawn)
	var entry: Vector2 = current_room.entry_position(_opp(from_dir)) if from_dir != "" else Vector2.ZERO
	for pid in players_by_id.keys():
		var p: Player = players_by_id[pid]
		p.global_position = entry + Vector2(randf_range(-20, 20), randf_range(-20, 20)) * (0 if pid == Net.my_id else 1)
		p.walk_rect = current_room.walkable_rect
	# populate combat/boss (host only decides; offline always)
	if Net.is_host():
		current_room.populate(GameManager.is_boss_floor())
		if not Net.is_offline():
			Net.send_game({"t": "ev", "k": "room", "id": room_id, "from": from_dir})
	# survival mode: immediate waves forever
	EventBus.minimap_dirty.emit()
	room_gems = 0

func _opp(d: String) -> String:
	return {"N": "S", "S": "N", "E": "W", "W": "E"}.get(d, "")

func _on_room_cleared() -> void:
	if current_room != null and str(current_room.room_data.get("kind", "")) == "boss":
		boss_victory()
		return
	if GameManager.mode == GameManager.Mode.SURVIVAL:
		GameManager.survival_wave += 1
		EventBus.toast_requested.emit(DB.l("wave") + " %d" % GameManager.survival_wave)

# ---------------------------------------------------------------- player spawn
func _spawn_player(pid: String, local: bool, char_id: String) -> void:
	var p := PlayerScript.new()
	p.pid = pid
	p.is_local = local
	if not local:
		p._net_char = char_id
		p.is_local = false
	players_by_id[pid] = p
	add_child(p)
	if local:
		local_player = p
	# starting weapon: knife-ish pistol scaled rarity 0
	var w := ContentWeapons.scaled(DB.weapon_by_id("pistol"), 0)
	p.give_weapon(w)

# ---------------------------------------------------------------- process: camera, survival, net
func _process(delta: float) -> void:
	if local_player != null:
		camera.position = local_player.global_position
	var shake := FX.camera_shake_amount()
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.1 else Vector2.ZERO
	# survival waves
	if _survival_active and GameManager.run_active and Net.is_host() and current_room != null:
		_wave_t -= delta
		if current_room.alive_enemies() == 0 and _wave_t <= 0.0:
			_wave_t = 2.0
			GameManager.survival_wave += 1
			EventBus.toast_requested.emit(DB.l("wave") + " %d" % GameManager.survival_wave)
			current_room.difficulty = 1.0 + GameManager.survival_wave * 0.12
			current_room._spawn_wave()
	# co-op snapshots
	if not Net.is_offline() and GameManager.run_active:
		_snap_t -= delta
		if _snap_t <= 0.0:
			_snap_t = 0.066
			_send_snapshot()
			if not Net.is_host():
				_send_local_input()
	# victory check
	_check_end()

func _send_local_input() -> void:
	var mv := GameManager.move_vector
	if mv == Vector2.ZERO:
		mv = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	Net.send_to_host({"t": "in", "mv": [mv.x, mv.y],
		"f": Input.is_action_pressed("fire"), "r": Input.is_action_just_pressed("roll"),
		"s": Input.is_action_just_pressed("skill")})

func _send_snapshot() -> void:
	if not Net.is_host():
		return
	var pl := {}
	for pid in players_by_id.keys():
		var p: Player = players_by_id[pid]
		pl[pid] = {"p": [snappedf(p.global_position.x, 0.1), snappedf(p.global_position.y, 0.1)],
			"h": snappedf(p.hp, 0.1), "d": p.dead, "dn": p.downed, "f": p.facing}
	var en := {}
	for e in enemy_layer.get_children():
		if e.has_method("take_hit") and "hp" in e and not e.get("dead"):
			en[str(e.get_instance_id())] = [snappedf(e.global_position.x, 0.1), snappedf(e.global_position.y, 0.1), snappedf(float(e.hp), 0.1)]
	Net.send_game({"t": "snap", "pl": pl, "en": en})

func _on_net_message(from_id: String, msg: Dictionary) -> void:
	match str(msg.get("t", "")):
		"in":
			var p: Player = players_by_id.get(from_id)
			if p != null and Net.is_host():
				var mv: Array = msg.get("mv", [0, 0])
				p.apply_remote_input(Vector2(mv[0], mv[1]), bool(msg.get("f", false)), bool(msg.get("r", false)), bool(msg.get("s", false)))
		"snap":
			if Net.is_host():
				return
			var pl = msg.get("pl", {})
			for pid in pl.keys():
				var pp: Player = players_by_id.get(pid)
				if pp != null and pid != Net.my_id:
					pp.global_position = Vector2(pl[pid]["p"][0], pl[pid]["p"][1])
					pp.hp = pl[pid]["h"]
					pp.dead = pl[pid]["d"]
					pp.downed = pl[pid]["dn"]
					pp._sprite.flip_h = pl[pid]["f"] < 0
			# enemy mirror: light sync (positions from host)
			var en = msg.get("en", {})
			for e in enemy_layer.get_children():
				var key := str(e.get_instance_id())
				if e.has_method("take_hit") and en.has(key) and not e.get("dead"):
					e.global_position = Vector2(en[key][0], en[key][1])
					e.hp = en[key][2]
		"ev":
			_handle_event(from_id, msg)

func _handle_event(from_id: String, msg: Dictionary) -> void:
	match str(msg.get("k", "")):
		"room":
			# host tells clients to enter a room (authoritative transitions)
			if not Net.is_host():
				_enter_room(str(msg.get("id", "")), str(msg.get("from", "")))
		"door":
			if Net.is_host():
				_use_door(str(msg.get("d", "")))
		"interact":
			if Net.is_host():
				_do_interact(str(msg.get("what", "")), str(msg.get("data", "")))
		"down":
			var p: Player = players_by_id.get(str(msg.get("pid", "")))
			if p != null:
				p.downed = true
				p._sprite.play("dead")
		"revive":
			var p2: Player = players_by_id.get(str(msg.get("pid", "")))
			if p2 != null:
				p2.revive()

# ---------------------------------------------------------------- doors & interactions
func _use_door(d: String) -> void:
	if current_room == null or current_room.locked:
		EventBus.sfx_requested.emit("door_locked")
		EventBus.toast_requested.emit(DB.l("door_locked"))
		return
	if not current_room.door_at(d):
		return
	var target_id: String = current_room.room_data["doors"][d]
	if not Net.is_offline():
		if Net.is_host():
			Net.send_game({"t": "ev", "k": "room", "id": target_id, "from": d})
	_enter_room(target_id, d)
	EventBus.sfx_requested.emit("door_open")
	# fade flash
	fade.color = Color(0, 0, 0, 0.6)
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.25)

func _do_interact(what: String, data_str: String) -> void:
	match what:
		"chest":
			if current_room.get("_chest_open"):
				return
			EventBus.sfx_requested.emit("chest_open")
			var roll := randf()
			if roll < 0.55:
				var w := _random_loot_weapon()
				var pk: Node2D = load("res://scripts/game/pickup.gd").new()
				pk.kind = "weapon"
				pk.weapon = w
				pk.global_position = Vector2(0, -10)
				enemy_layer.add_child(pk)
			elif roll < 0.8:
				for i in range(3):
					var pk2: Node2D = load("res://scripts/game/pickup.gd").new()
					pk2.kind = "gem"
					pk2.value = 1
					pk2.global_position = Vector2(randf_range(-30, 30), randf_range(-20, 10))
					enemy_layer.add_child(pk2)
			else:
				var pk3: Node2D = load("res://scripts/game/pickup.gd").new()
				pk3.kind = "heart"
				pk3.value = 30
				pk3.global_position = Vector2(0, 0)
				enemy_layer.add_child(pk3)
			FX.burst(Vector2(0, -20), Color(1, 0.9, 0.4), 24)
		"fountain":
			for p in players_by_id.values():
				if p.hp < GameManager.max_hp():
					p.heal(GameManager.max_hp() * 0.35)
					break
		_:
			if what.begins_with("shop:"):
				var offer: Variant = JSON.parse_string(data_str.replace("shop:", ""))
				if offer is Dictionary and GameManager.spend_gold(int(offer["price"])):
					EventBus.sfx_requested.emit("shop_buy")
					var pk4: Node2D = load("res://scripts/game/pickup.gd").new()
					pk4.kind = "weapon"
					pk4.weapon = ContentWeapons.scaled(DB.weapon_by_id(str(offer["id"])), int(offer["rarity"]))
					pk4.global_position = Vector2(offer.get("pos_x", 0), 20)
					enemy_layer.add_child(pk4)
				else:
					EventBus.toast_requested.emit(DB.l("gold") + " !")

func _random_loot_weapon() -> Dictionary:
	var pool := ContentWeapons.build()
	var w: Dictionary = pool[randi() % pool.size()]
	var roll := randf()
	var rarity := 0
	if roll > 0.97: rarity = 4
	elif roll > 0.9: rarity = 3
	elif roll > 0.72: rarity = 2
	elif roll > 0.4: rarity = 1
	return ContentWeapons.scaled(w, rarity)

# ---------------------------------------------------------------- revive / end
func _check_end() -> void:
	if not GameManager.run_active:
		return
	# revive interactions (co-op): stand near a downed ally 3s
	if Net.player_count() > 1:
		for p in players_by_id.values():
			if p.downed and p.is_local:
				continue
		if local_player != null and not local_player.dead and not local_player.downed:
			for p in players_by_id.values():
				if p.downed and local_player.global_position.distance_to(p.global_position) < 40.0:
					p._down_revive_progress -= get_process_delta_time() * 1.0
					if p._down_revive_progress <= 0.0:
						p.revive()
						if Net.is_host():
							Net.send_game({"t": "ev", "k": "revive", "pid": p.pid})
	# all dead?
	var alive := 0
	for p in players_by_id.values():
		if not p.dead:
			alive += 1
	if alive == 0:
		GameManager.run_active = false
		GameManager.end_run(false)
		_show_end(false)

func _on_enemy_died_victory_check() -> void:
	pass

func boss_victory() -> void:
	## Called by room when the campaign boss dies.
	if GameManager.mode == GameManager.Mode.CAMPAIGN:
		if GameManager.world_idx == DB.worlds.size() - 1:
			GameManager.run_active = false
			GameManager.end_run(true)
			_show_end(true)
		else:
			GameManager.advance_floor()
			_enter_floor()
	elif GameManager.mode == GameManager.Mode.DAILY:
		GameManager.advance_floor()
		if GameManager.world_idx >= DB.worlds.size():
			GameManager.run_active = false
			GameManager.end_run(true)
			_show_end(true)
		else:
			_enter_floor()

func _show_end(victory: bool) -> void:
	EventBus.music_requested.emit("victory_jingle" if victory else "gameover_jingle")
	var ui: Node = load("res://scripts/ui/end_screen.gd").new()
	ui.victory = victory
	add_child(ui)
