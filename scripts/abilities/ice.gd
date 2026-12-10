extends "res://scripts/abilities/ability_base.gd"
## Frost Ring - freezing pulse around the player. Evolved: great frost nova.

func fire() -> void:
	var radius: float = stat("radius") * area()
	var dmg: float = damage()
	var slow: float = stat("slow")
	var slow_time: float = stat("slow_time")
	for e in enemies():
		if not (e is Node2D) or not e.active:
			continue
		if e.position.distance_to(player.position) < radius + 8.0:
			hit(e, dmg)
			e.apply_slow(slow, slow_time)
	# visual: expanding ring
	var ring := sprite("vfx_icering", player.position, Vector2(0.4, 0.4) * area(), Color("#9fd4e0"))
	ring.scale = Vector2(0.4, 0.4) * area()
	var target_scale := Vector2(radius / 24.0, radius / 24.0)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", target_scale, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(ring.queue_free)
	FX.I.flash_light(player.position, Color("#cfeef7"), 0.9)
	EventBus.sfx_requested.emit("shoot")
