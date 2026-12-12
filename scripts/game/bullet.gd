extends Node2D
## Pooled bullet. Manual collision (fast, no Area2D signal spam).

const R := 5.0

var vel := Vector2.ZERO
var dmg := 5.0
var from_player := true
var owner_player: Player = null
var pierce := 0
var special := ""
var fx_index := 0
var life := 1.6
var _hit_ids: Array = []
var _sprite: Sprite2D
var _age := 0.0
var _origin := Vector2.ZERO
var _spin := 0.0

static func spawn() -> Node2D:
	return load("res://scripts/game/bullet.gd").new()

func setup_player(p: Player, dir: Vector2, w: Dictionary) -> void:
	from_player = true
	owner_player = p
	dmg = float(w["dmg"])
	vel = dir * float(w["speed"])
	pierce = int(w["pierce"])
	special = str(w["special"])
	fx_index = int(w["fx"])
	life = 2.0
	_build_visual()
	z_index = 30

func setup_enemy(dir: Vector2, dmg_v: float, speed: float, fx_idx: int, spec: String = "") -> void:
	from_player = false
	dmg = dmg_v
	vel = dir * speed
	special = spec
	fx_index = fx_idx
	life = 3.0
	_build_visual()
	z_index = 30

func _build_visual() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = SpriteDB.fx_tex(fx_index)
	var scale_f := 1.0
	if from_player and fx_index in [0, 5, 6]:
		_sprite.scale = Vector2(0.9, 0.9)
	elif special.contains("big") or fx_index == 4:
		scale_f = 1.4
	_sprite.scale = Vector2(scale_f, scale_f)
	add_child(_sprite)
	# glow trail for fast bullets
	if vel.length() > 300.0:
		var trail := Line2D.new()
		trail.points = PackedVector2Array([Vector2.ZERO, -vel.normalized() * 10.0])
		trail.width = 3.0
		trail.default_color = Color(1, 1, 1, 0.35)
		add_child(trail)
	_spin = 8.0 if fx_index in [7, 12, 15] else 0.0

func _physics_process(delta: float) -> void:
	_age += delta
	if special.contains("homing"):
		var t := _nearest_enemy(140.0)
		if t != null:
			var want := (t.global_position - global_position).normalized()
			vel = vel.lerp(want * vel.length(), 0.08)
	if special.contains("boomerang"):
		if global_position.distance_to(_origin) > 110.0 or _age > 0.7:
			vel = vel.lerp((owner_player.global_position + Vector2(0, -8) - global_position).normalized() * vel.length(), 0.2)
			if owner_player != null and global_position.distance_to(owner_player.global_position) < 14.0:
				_die()
				return
	global_position += vel * delta
	if _spin > 0.0:
		_sprite.rotation += _spin * delta
	if _age > life:
		_die()
		return
	# room bounds
	if _room() != null and not _room().walkable_rect.has_point(global_position):
		_die()
		return
	if from_player:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or e.get("dead") or _hit_ids.has(e.get_instance_id()):
				continue
			if global_position.distance_to(e.global_position + Vector2(0, -6)) < R + float(e.get("radius")):
				_hit_ids.append(e.get_instance_id())
				_apply_status(e)
				var crit := randf() < 0.15
				e.take_hit(dmg * (2.0 if crit else 1.0), crit, {"fx": fx_index})
				FX.damage_number(e.global_position, dmg * (2.0 if crit else 1.0), crit)
				if special.contains("explode") or special.contains("explode_big"):
					_explode()
				if pierce > 0:
					pierce -= 1
				else:
					_die()
				return
	else:
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and not p.get("dead") and not p.get("downed"):
				if global_position.distance_to(p.global_position + Vector2(0, -8)) < R + 8.0:
					p.take_hit(dmg, global_position)
					_die()
					return

func _apply_status(e: Node2D) -> void:
	if special.contains("freeze"):
		e.apply_status("freeze", 1.4)
		EventBus.sfx_requested.emit("freeze")
	elif special.contains("burn"):
		e.apply_status("burn", 2.0)
	elif special.contains("poison"):
		e.apply_status("poison", 3.0)
	elif special.contains("shock"):
		e.apply_status("shock", 0.5)
		# chain to 1 nearby enemy
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != e and is_instance_valid(other) and not other.get("dead") and other.global_position.distance_to(e.global_position) < 70.0:
				other.take_hit(dmg * 0.5, false)
				FX.damage_number(other.global_position, dmg * 0.5, false, Color(1, 1, 0.4))
				break

func _explode() -> void:
	var radius := 40.0 if special.contains("big") else 26.0
	FX.explosion(global_position)
	EventBus.sfx_requested.emit("explosion_small")
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.get("dead"):
			if global_position.distance_to(e.global_position) < radius:
				e.take_hit(dmg * 0.6, false)
	EventBus.shake_requested.emit(2.0)

func _nearest_enemy(radius: float) -> Node2D:
	var best: Node2D = null
	var bd := radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.get("dead"):
			var d: float = global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				best = e
	return best

func _room() -> Node2D:
	return get_tree().get_first_node_in_group("current_room")

func reflect_off(from: Vector2) -> void:
	if from_player:
		return
	from_player = true
	owner_player = null
	var t := _nearest_enemy(220.0)
	var dir := (t.global_position - global_position).normalized() if t != null else vel.normalized().bounce(Vector2(0, 1))
	vel = dir * maxf(vel.length(), 260.0)
	dmg *= 1.5
	pierce = 1
	_sprite.modulate = Color(1.2, 1.2, 0.8)
	_hit_ids.clear()

func _die() -> void:
	if is_instance_valid(self):
		queue_free()
