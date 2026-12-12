extends Node2D
## Enemy with 4 AI archetypes + elite variant + status effects.
## Spawned by room.gd (host/offline authority).

signal enemy_died(enemy)

var data: Dictionary = {}     # enemy content dict (+elite flag)
var hp: float = 20.0
var max_hp: float = 20.0
var dmg: float = 5.0
var speed: float = 60.0
var dead: bool = false
var elite: bool = false
var radius: float = 8.0
var world_idx: int = 0
var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _target: Node2D = null
var _fire_t := 0.0
var _summon_t := 0.0
var _contact_t := 0.0
var _status := {}              # name -> time_left
var _burn_tick := 0.0
var _room: Node2D = null
var _slow := 1.0
var _net_id := 0
var base_scale := Vector2(2.0, 2.0)

const BULLET := preload("res://scripts/game/bullet.gd")

func setup(content: Dictionary, p_world: int, difficulty: float, p_room: Node2D, net_id: int = 0) -> void:
	data = content
	world_idx = p_world
	_room = p_room
	_net_id = net_id
	hp = float(content["hp"]) * difficulty
	max_hp = hp
	dmg = float(content["dmg"]) * difficulty
	speed = float(content["speed"])
	elite = bool(content.get("elite", false))
	z_index = 8
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteDB.frames(str(content["sheet"]))
	_sprite.play("walk")
	_sprite.position = Vector2(0, -10)
	_sprite.scale = base_scale
	add_child(_sprite)
	_shadow = Sprite2D.new()
	_shadow.texture = SpriteDB.fx_row2(2)
	_shadow.modulate = Color(0, 0, 0, 0.35)
	_shadow.scale = Vector2(0.8, 0.3)
	add_child(_shadow)
	if elite:
		_sprite.modulate = Color(1.6, 0.75, 0.75)
		_sprite.scale = base_scale * 1.18
		radius = 10.0

func _ready() -> void:
	if not data.is_empty():
		add_to_group("enemies")

func _physics_process(delta: float) -> void:
	if dead or data.is_empty():
		return
	_tick_status(delta)
	if _status.has("freeze"):
		return
	_target = _nearest_player()
	if _target == null:
		_sprite.play("idle" if _sprite.sprite_frames.has_animation("idle") else "walk")
		return
	var to_p: Vector2 = _target.global_position - global_position
	var dist := to_p.length()
	var move := Vector2.ZERO
	match str(data["ai"]):
		"chase":
			move = to_p.normalized()
		"shoot":
			if dist > 160.0:
				move = to_p.normalized()
			elif dist < 110.0:
				move = -to_p.normalized()
			_fire_t -= delta
			if _fire_t <= 0.0:
				_fire_t = randf_range(1.6, 2.4)
				_shoot(to_p.normalized())
		"bomber":
			move = to_p.normalized() * (1.6 if dist < 90.0 else 1.0)
			if dist < 24.0:
				_explode_self()
				return
		"summon":
			if dist > 190.0:
				move = to_p.normalized()
			elif dist < 140.0:
				move = -to_p.normalized() * 0.7
			_summon_t -= delta
			if _summon_t <= 0.0:
				_summon_t = 6.0
				_summon()
			_fire_t -= delta
			if _fire_t <= 0.0:
				_fire_t = 2.8
				_shoot(to_p.normalized())
	# contact damage (chase/bomber touch)
	_contact_t -= delta
	if dist < radius + 10.0 and _contact_t <= 0.0 and str(data["ai"]) in ["chase"]:
		_contact_t = 0.8
		_target.take_hit(dmg, global_position)
	# move
	var vel := move * speed * _slow * (1.35 if elite else 1.0)
	position += vel * delta
	if _room != null:
		position = position.clamp(_room.walkable_rect.position + Vector2(10, 10), _room.walkable_rect.end - Vector2(10, 10))
	# sprite
	if move.x != 0:
		_sprite.flip_h = move.x < 0
	if _sprite.animation != "walk":
		_sprite.play("walk")

func _nearest_player() -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and not p.get("dead") and not p.get("downed"):
			var d: float = global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = p
	return best

func _shoot(dir: Vector2) -> void:
	_sprite.play("attack")
	_sprite.play("walk")
	if GameManager.bullet_layer() == null:
		return
	var b := BULLET.spawn()
	b.setup_enemy(dir, dmg * 0.8, 170.0 + world_idx * 20.0, int(data["bullet_fx"]))
	b.global_position = global_position + Vector2(0, -8)
	GameManager.bullet_layer().add_child(b)

func _summon() -> void:
	if _room == null or not Net.is_host():
		return
	var alive: int = _room.alive_enemies()
	if alive >= _room.max_enemies:
		return
	var pool: Array = DB.enemies.filter(func(e): return int(e["world"]) == world_idx)
	if pool.is_empty():
		return
	var content: Dictionary = pool[randi() % pool.size()]
	_room.spawn_enemy_at(content, global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40)), difficulty_unused())

func difficulty_unused() -> float:
	return _room.difficulty if _room != null else 1.0

func _explode_self() -> void:
	dead = true
	FX.explosion(global_position)
	EventBus.sfx_requested.emit("explosion_big")
	EventBus.shake_requested.emit(3.0)
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and not p.get("dead") and global_position.distance_to(p.global_position) < 46.0:
			p.take_hit(dmg, global_position)
	die(true)

func take_hit(amount: float, crit: bool = false, ctx: Dictionary = {}) -> void:
	if dead:
		return
	hp -= amount
	EventBus.sfx_requested.emit("hit_crit" if crit else "hit_impact")
	FX.flash(_sprite, Color(3, 3, 3))
	FX.damage_number(global_position + Vector2(randf_range(-4, 4), -14), amount, crit)
	# knockback nudge
	var src: Node2D = get_tree().get_first_node_in_group("player")
	if src != null:
		var kb := (global_position - src.global_position).normalized() * 3.0
		position += kb
	if hp <= 0.0:
		die(false)

func apply_status(name_: String, dur: float) -> void:
	_status[name_] = dur
	match name_:
		"freeze":
			_slow = 0.15
			_sprite.modulate = Color(0.7, 0.9, 1.4)
		"poison":
			_sprite.modulate = Color(0.8, 1.2, 0.7) if not elite else Color(1.5, 1.0, 0.8)
		"burn":
			EventBus.sfx_requested.emit("burn")
		"shock":
			EventBus.sfx_requested.emit("shock")

func _tick_status(delta: float) -> void:
	for k in _status.keys().duplicate():
		_status[k] -= delta
		if _status[k] <= 0.0:
			_status.erase(k)
			_slow = 1.0
			_sprite.modulate = Color(1.6, 0.75, 0.75) if elite else Color(1, 1, 1)
	# burn/poison damage over time
	if _status.has("burn") or _status.has("poison"):
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			var dot := 2.0 * float(GameManager.difficulty())
			take_hit(dot, false)
			FX.damage_number(global_position, dot, false, Color(0.7, 1, 0.6) if _status.has("poison") else Color(1, 0.6, 0.3))

func die(silent: bool = false) -> void:
	if dead and not silent:
		return
	dead = true
	if not silent:
		EventBus.sfx_requested.emit("enemy_die")
		FX.shatter(global_position + Vector2(0, -8), _sprite.modulate, 10, 26)
	if elite:
		_spawn_pickup("gem")
	else:
		if randf() < 0.35:
			_spawn_pickup("gold")
		if randf() < 0.12:
			_spawn_pickup("heart")
	if _room != null:
		_room.on_enemy_died(self, _net_id)
	queue_free()

func _spawn_pickup(kind: String) -> void:
	var pk: Node2D = load("res://scripts/game/pickup.gd").new()
	pk.kind = kind
	pk.global_position = global_position
	if GameManager.enemy_layer() != null:
		GameManager.enemy_layer().add_child(pk)
