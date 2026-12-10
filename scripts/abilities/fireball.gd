extends "res://scripts/abilities/ability_base.gd"
## Fireball - homing projectile that explodes. Evolved: meteors rain from the sky.

func fire() -> void:
	if data.id == "fireball_ev":
		var blast: float = stat("blast") * area()
		var count := int(stat("count"))
		for i in range(count):
			var t: Node2D = nearest_enemy(500.0)
			var tp: Vector2 = t.position if t != null else player.position + Vector2(randf_range(-100, 100), randf_range(-100, 100))
			var offset := Vector2(randf_range(-34, 34), -170.0)
			Projectile.spawn(proj_layer(), tp + offset, "vfx_meteor", {
				"dir": Vector2(0, 1), "speed": 90.0, "damage": damage(), "gravity": 520.0,
				"explode_radius": blast, "pierce": 0, "lifetime": 2.8, "scale": 2.2, "hit_radius": 7.0,
			})
		EventBus.sfx_requested.emit("shoot")
		return
	var target := nearest_enemy(500.0)
	if target == null:
		_timer = 0.3
		return
	var dir: Vector2 = (target.position - player.position).normalized()
	Projectile.spawn(proj_layer(), player.position + dir * 12.0, "vfx_fireball", {
		"dir": dir, "speed": stat("speed"), "damage": damage(), "homing": 3.5, "target": target,
		"explode_radius": stat("blast") * area(), "pierce": 0, "lifetime": 3.0,
		"face_dir": true, "scale": 2.2, "hit_radius": 7.0, "tint": Color("#f28d35"),
	})
	EventBus.sfx_requested.emit("shoot")
