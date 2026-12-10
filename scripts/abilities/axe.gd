extends "res://scripts/abilities/ability_base.gd"
## Axe - hurled skyward, crashes down. Evolved: two reaper axes orbit forever.

var _angle: float = 0.0
var _axe_sprites: Array = []
var _hit_cd: Dictionary = {}

func fire() -> void:
	# normal (non evolved) throwing axe
	var dir := Vector2(randf_range(-0.35, 0.35), -1.0).normalized()
	Projectile.spawn(proj_layer(), player.position + Vector2(0, -10), "vfx_axe", {
		"dir": dir, "speed": 250.0, "damage": damage(), "gravity": 640.0, "spin": 520.0,
		"pierce": 6, "lifetime": 2.3, "scale": 2.4, "hit_radius": 9.0,
	})
	EventBus.sfx_requested.emit("shoot")

func _on_level_changed() -> void:
	_build_axes()

func _ready() -> void:
	super._ready()
	if data != null and data.id == "axe_ev":
		_build_axes()

func _build_axes() -> void:
	if data == null or data.id != "axe_ev" or player == null:
		return
	for s in _axe_sprites:
		if is_instance_valid(s):
			s.queue_free()
	_axe_sprites.clear()
	var count := int(stat("orbs"))
	for i in range(count):
		var s := Sprite2D.new()
		s.texture = SpriteDB.texture("vfx_axe")
		s.modulate = Color("#9b59d0")
		s.scale = Vector2(3.0, 3.0)
		s.z_index = 12
		player.get_parent().add_child(s)
		_axe_sprites.append(s)

func _passive_update(delta: float) -> void:
	# evolved reaper axes orbiting
	if data == null or data.id != "axe_ev" or player == null:
		return
	_angle += stat("spin") * delta
	var radius: float = stat("radius") * area()
	var dmg: float = damage()
	for i in _axe_sprites.size():
		var s: Sprite2D = _axe_sprites[i]
		if not is_instance_valid(s):
			continue
		var a: float = _angle + TAU * i / maxf(1.0, float(_axe_sprites.size()))
		s.position = player.position + Vector2(cos(a), sin(a)) * radius + Vector2(0, -6)
		s.rotation += delta * 6.0
		for e in enemies():
			if not (e is Node2D) or not e.active:
				continue
			if float(_hit_cd.get(e, 0.0)) > 0.0:
				continue
			if e.position.distance_to(s.position) < 20.0:
				hit(e, dmg)
				_hit_cd[e] = 0.45
	for k in _hit_cd.keys():
		_hit_cd[k] = float(_hit_cd[k]) - delta
		if float(_hit_cd[k]) <= 0.0:
			_hit_cd.erase(k)
