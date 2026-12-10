extends "res://scripts/abilities/ability_base.gd"
## Sword - auto slash arc at nearest enemy. Evolved: also launches a steel wave.

func fire() -> void:
	var target := nearest_enemy(620.0)
	if target == null:
		_timer = 0.25
		return
	player.play_attack_anim()
	var dir: Vector2 = (target.position - player.position).normalized()
	var radius: float = stat("radius") * area()
	var arc_cos: float = cos(deg_to_rad(70.0))
	# slash visual
	var slash := sprite("vfx_slash", player.position + dir * 12.0, Vector2(3, 3) * area(),
		Color("#f7e26b") if data.id == "sword_ev" else Color.WHITE)
	slash.rotation = dir.angle()
	if dir.x < 0.0:
		slash.flip_v = true
	fade_out(slash, 0.16)
	EventBus.sfx_requested.emit("shoot")
	# damage everything in the arc
	for e in enemies():
		if not (e is Node2D) or not e.active:
			continue
		var rel: Vector2 = e.position - player.position
		var d: float = rel.length()
		if d > radius + 8.0:
			continue
		if d > 10.0 and rel.normalized().dot(dir) < arc_cos:
			continue
		hit(e, damage(), dir * 120.0)
	# evolved: launch a wave projectile
	if data.id == "sword_ev":
		Projectile.spawn(proj_layer(), player.position + dir * 20.0, "vfx_wave", {
			"dir": dir, "speed": stat("wave_speed"), "damage": damage("wave_damage"),
			"pierce": 6, "lifetime": 1.1, "face_dir": true, "scale": 2.6, "hit_radius": 10.0,
		})
