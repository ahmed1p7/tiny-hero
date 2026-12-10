class_name Ability
extends Node2D
## Base for all active abilities. Subclasses implement fire() and/or _passive_update().

var data: AbilityData
var level: int = 1
var _timer: float = 0.4
var player: Node2D

func _ready() -> void:
	player = get_parent().get_parent() as Node2D
	_timer = 0.2 + randf() * 0.35

func _physics_process(delta: float) -> void:
	if data == null or player == null or not GameManager.run_active:
		return
	if data.cooldown <= 0.001:
		_passive_update(delta)
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = data.cooldown * float(GameManager.stats.get("cooldown_mult", 1.0))
		fire()

func set_level(n: int) -> void:
	level = n
	_on_level_changed()

func _on_level_changed() -> void:
	pass

func fire() -> void:
	pass

func _passive_update(_delta: float) -> void:
	pass

# ---------- helpers ----------

func stat(key: String) -> float:
	return data.stat(key, level)

func damage(key: String = "damage") -> float:
	return stat(key) * float(GameManager.stats.get("damage_mult", 1.0))

func area() -> float:
	return float(GameManager.stats.get("area_mult", 1.0))

func roll_crit() -> bool:
	return randf() < float(GameManager.stats.get("crit_chance", 0.05))

func enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")

func nearest_enemy(max_dist: float = 800.0, from_pos: Variant = null) -> Node2D:
	var origin: Vector2 = from_pos if from_pos is Vector2 else player.position
	var best: Node2D = null
	var best_d: float = max_dist
	for e in enemies():
		if not (e is Node2D) or not e.active:
			continue
		var d: float = e.position.distance_to(origin)
		if d < best_d:
			best_d = d
			best = e
	return best

func random_enemies_near(pos: Vector2, radius: float, count: int) -> Array:
	var pool: Array = []
	for e in enemies():
		if (e is Node2D) and e.active and e.position.distance_to(pos) < radius:
			pool.append(e)
	pool.shuffle()
	return pool.slice(0, count)

func hit(e: Node2D, dmg: float, kb: Vector2 = Vector2.ZERO) -> void:
	if e == null or not is_instance_valid(e):
		return
	var crit: bool = roll_crit()
	e.take_hit(dmg * (2.0 if crit else 1.0), kb, crit)

func proj_layer() -> Node2D:
	return Enemy.PROJ_LAYER

func sprite(tex: String, pos: Vector2, scl: Vector2 = Vector2(3, 3), tint: Color = Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SpriteDB.texture(tex)
	s.position = pos
	s.scale = scl
	s.modulate = tint
	s.z_index = 20
	proj_layer().add_child(s)
	return s

func fade_out(s: Sprite2D, dur: float = 0.2) -> void:
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, dur)
	tw.tween_callback(s.queue_free)
