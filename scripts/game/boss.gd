extends Node2D
## Boss: 3 bosses, attack patterns with telegraphs, phases at 50% hp (varkolyn 25/50).

signal boss_died

var data: Dictionary = {}
var hp: float = 100.0
var max_hp: float = 100.0
var phase: int = 1
var dead: bool = false
var radius: float = 18.0
var _sprite: AnimatedSprite2D
var _room: Node2D = null
var _atk_t := 2.0
var _move_dir := Vector2.ZERO
var _laser_angle := 0.0
var _laser_active := false
var _world := 0

const BULLET := preload("res://scripts/game/bullet.gd")

func setup(boss: Dictionary, p_world: int, difficulty: float, p_room: Node2D) -> void:
	data = boss
	_world = p_world
	_room = p_room
	hp = boss["hp"] * difficulty * maxf(1.0, Net.player_count() * 0.75)
	max_hp = hp
	z_index = 12
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteDB.frames(str(boss["sheet"]))
	_sprite.play("idle")
	_sprite.position = Vector2(0, -float(boss["cell"]) / 2.0)
	_sprite.scale = Vector2(2.4, 2.4)
	add_child(_sprite)
	_laser_angle = randf_range(0, TAU)

func _ready() -> void:
	if not data.is_empty():
		add_to_group("enemies")
		add_to_group("boss")

func _physics_process(delta: float) -> void:
	if dead or data.is_empty():
		return
	_atk_t -= delta
	var target := _nearest_player()
	if target == null:
		return
	var to_p := target.global_position - global_position
	# slow strafe/chase
	if float(data["speed"]) > 0.0:
		var sp := float(data["speed"])
		if _move_dir == Vector2.ZERO or global_position.distance_to(_room.walkable_rect.get_center()) < 40.0:
			_move_dir = Vector2.from_angle(randf_range(0, TAU))
		position += _move_dir * sp * delta
		if position.x < _room.walkable_rect.position.x + 30 or position.x > _room.walkable_rect.end.x - 30:
			_move_dir.x = -_move_dir.x
		if position.y < _room.walkable_rect.position.y + 30 or position.y > _room.walkable_rect.end.y - 30:
			_move_dir.y = -_move_dir.y
	if _atk_t <= 0.0:
		_run_attack(to_p)
	if _laser_active:
		_tick_laser(delta)

func _run_attack(to_p: Vector2) -> void:
	var attacks: Array = data["attacks"] if phase == 1 else data["phase2"]
	var atk: String = attacks[randi() % attacks.size()]
	match atk:
		"spiral":
			telegraph_ring(30.0)
			_spiral(12, 0.0)
			_atk_t = 2.6
		"spiral_fast":
			_spiral(16, 0.15)
			_atk_t = 2.2
		"aimed_burst":
			var d := to_p.normalized()
			for i in range(3):
				get_tree().create_timer(0.25 * i).timeout.connect(func(): _aimed(d))
			_atk_t = 2.4
		"fan":
			_fan(to_p.normalized(), 7, 0.18)
			_atk_t = 2.4
		"fan_wide":
			_fan(to_p.normalized(), 11, 0.14)
			_atk_t = 2.0
		"dash":
			telegraph_ring(26.0)
			_dash(to_p.normalized())
			_atk_t = 2.8
		"summon":
			_summon_minions()
			_atk_t = 3.4
		"summon_fast":
			_summon_minions()
			_atk_t = 2.6
		"homing_poison":
			_homing(4)
			_atk_t = 2.6
		"lasers":
			_start_lasers(2)
			_atk_t = 4.5
		"lasers3":
			_start_lasers(3)
			_atk_t = 4.0
		"shockwave":
			_shockwave()
			_atk_t = 3.0


func telegraph_ring(r: float) -> void:
	FX.burst(global_position, Color(1, 0.3, 0.3), r)

func _aimed(d: Vector2) -> void:
	if dead:
		return
	_shoot(d, 200.0, 0)

func _shoot(dir: Vector2, speed: float, fx: int) -> void:
	var b := BULLET.spawn()
	b.setup_enemy(dir, 10.0 + _world * 3.0, speed, fx)
	b.global_position = global_position + Vector2(0, -10)
	GameManager.bullet_layer().add_child(b)

func _spiral(n: int, spread: float) -> void:
	for i in range(n):
		var d := Vector2.from_angle(TAU * i / n + spread)
		_shoot(d, 150.0, 0)

func _fan(dir: Vector2, n: int, step: float) -> void:
	for i in range(n):
		var off := (i - (n - 1) / 2.0) * step
		_shoot(dir.rotated(off), 180.0, 7)

func _ring_bullets(n: int) -> void:
	for i in range(n):
		_shoot(Vector2.from_angle(TAU * i / n), 130.0, 12)

func _dash(dir: Vector2) -> void:
	var start := global_position
	var dst := start + dir * 150.0
	var tw := create_tween()
	tw.tween_property(self, "global_position", dst, 0.3).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		EventBus.shake_requested.emit(4.0)
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and not p.get("dead") and global_position.distance_to(p.global_position) < 70.0:
				p.take_hit(14.0 + _world * 4.0, global_position)
		_ring_bullets(10))

func _summon_minions() -> void:
	if _room == null or not Net.is_host():
		return
	var pool: Array = DB.enemies.filter(func(e): return int(e["world"]) == _world)
	for i in range(2):
		if _room.alive_enemies() >= _room.max_enemies():
			break
		var content: Dictionary = pool[randi() % pool.size()]
		var off := Vector2(randf_range(-60, 60), randf_range(-60, 60))
		_room.spawn_enemy_at(content, global_position + off, _room.difficulty)

func _homing(n: int) -> void:
	for i in range(n):
		var b := BULLET.spawn()
		b.setup_enemy(Vector2.from_angle(randf_range(0, TAU)), 9.0 + _world * 3.0, 140.0, 9, "homing")
		b.global_position = global_position + Vector2(0, -10)
		GameManager.bullet_layer().add_child(b)

func _start_lasers(n: int) -> void:
	_laser_active = true
	for i in range(n):
		var beam := Line2D.new()
		beam.name = "laser%d" % i
		beam.width = 5.0
		beam.default_color = Color(1, 0.25, 0.35, 0.85)
		beam.z_index = 60
		beam.add_point(Vector2.ZERO)
		beam.add_point(Vector2(300, 0))
		add_child(beam)
	get_tree().create_timer(3.2).timeout.connect(_stop_lasers)

func _tick_laser(delta: float) -> void:
	_laser_angle += delta * 1.4
	for beam in get_children():
		if beam.name.begins_with("laser"):
			var idx := int(beam.name.substr(5).to_int())
			var ang := _laser_angle + TAU * idx / maxf(1, beam.get_parent().get_children().filter(func(c): return c.name.begins_with("laser")).size())
			beam.rotation = ang
			# damage check
			var dir := Vector2.from_angle(ang)
			for p in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p) and not p.get("dead"):
					var rel: Vector2 = p.global_position - global_position
					var proj: float = rel.dot(dir)
					if proj > 0 and proj < 300.0 and absf(rel.cross(dir)) < 10.0:
						p.take_hit(6.0, global_position)

func _stop_lasers() -> void:
	_laser_active = false
	for beam in get_children():
		if beam.name.begins_with("laser"):
			beam.queue_free()

func _shockwave() -> void:
	EventBus.shake_requested.emit(4.0)
	var p0 := get_tree().get_first_node_in_group("player")
	for r in range(3):
		get_tree().create_timer(0.4 * r).timeout.connect(func():
			FX.burst(global_position, Color(1, 0.7, 0.3), 50.0 + 30.0 * r)
			if p0 != null and is_instance_valid(p0):
				var d: float = p0.global_position.distance_to(global_position)
				if absf(d - (50.0 + 30.0 * r)) < 24.0:
					p0.take_hit(10.0, global_position))

func take_hit(amount: float, crit: bool = false, ctx: Dictionary = {}) -> void:
	if dead:
		return
	hp -= amount
	FX.damage_number(global_position + Vector2(randf_range(-8, 8), -20), amount, crit, Color(1, 0.9, 0.5))
	FX.flash(_sprite)
	EventBus.hitstop_requested.emit(0.02 if crit else 0.0)
	_check_phase()
	if hp <= 0.0:
		die()

func _check_phase() -> void:
	if dead:
		return
	var ratio := hp / max_hp
	if phase == 1 and ratio <= 0.5:
		phase = 2
		EventBus.sfx_requested.emit("boss_phase")
		EventBus.shake_requested.emit(5.0)
		FX.burst(global_position, Color(1, 0.4, 0.3), 40)
	elif data.get("id", "") == "varkolyn_leader" and phase == 2 and ratio <= 0.25:
		phase = 3
		EventBus.sfx_requested.emit("boss_phase")
		_ring_bullets(24)

func die() -> void:
	dead = true
	EventBus.sfx_requested.emit("boss_roar")
	EventBus.shake_requested.emit(6.0)
	FX.shatter(global_position, Color(1, 0.6, 0.3), 24, 60)
	FX.explosion(global_position)
	for i in range(6):
		var pk: Node2D = load("res://scripts/game/pickup.gd").new()
		pk.kind = "gold" if i < 4 else "gem"
		pk.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		if GameManager.enemy_layer() != null:
			GameManager.enemy_layer().add_child(pk)
	if _room != null:
		_room.on_boss_died()
	boss_died.emit()
	queue_free()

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
