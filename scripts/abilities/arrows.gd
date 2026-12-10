extends "res://scripts/abilities/ability_base.gd"
## Arrows - piercing shots at the nearest enemy. Evolved: full-circle arrow storm.

func fire() -> void:
	var count := int(stat("count"))
	var dmg: float = damage()
	var pierce := int(stat("pierce"))
	var speed: float = stat("speed")
	if data.id == "arrows_ev":
		for i in range(count):
			var a: float = TAU * i / count + randf() * 0.15
			_spawn_arrow(Vector2(cos(a), sin(a)), dmg, pierce, speed)
	else:
		var target := nearest_enemy(650.0)
		if target == null:
			_timer = 0.25
			return
		var base: float = (target.position - player.position).angle()
		for i in range(count):
			var spread: float = 0.14 * (i - (count - 1) * 0.5)
			var a: float = base + spread
			_spawn_arrow(Vector2(cos(a), sin(a)), dmg, pierce, speed)
	EventBus.sfx_requested.emit("shoot")

func _spawn_arrow(dir: Vector2, dmg: float, pierce: int, speed: float) -> void:
	Projectile.spawn(proj_layer(), player.position + dir * 14.0, "vfx_arrow", {
		"dir": dir, "speed": speed, "damage": dmg, "pierce": pierce, "lifetime": 1.6,
		"face_dir": true, "scale": 2.2, "hit_radius": 5.0,
	})
