extends Node
class_name WeaponCore
## Weapon component: auto-aim firing (guns/magic/misc), melee arcs + bullet reflect,
## and the 4 hero skills.

var owner_player: Player = null
var _aim_target: Node2D = null
var _reflect_cd: float = 0.0

const BULLET := preload("res://scripts/game/bullet.gd")
const TURRET := preload("res://scripts/game/turret.gd")

func setup(p: Player) -> void:
	owner_player = p

# ---------------------------------------------------------------- helpers
func enemies_in_range(radius: float) -> Array:
	var out: Array = []
	for e in owner_player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.get("dead") and e.global_position.distance_to(owner_player.global_position) <= radius:
			out.append(e)
	return out

func nearest_enemy(radius: float) -> Node2D:
	var best: Node2D = null
	var bd := radius
	for e in owner_player.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("dead"):
			continue
		var d: float = e.global_position.distance_to(owner_player.global_position)
		if d < bd:
			bd = d
			best = e
	return best

func aim_dir() -> Vector2:
	_aim_target = nearest_enemy(300.0)
	if _aim_target != null:
		return (_aim_target.global_position + Vector2(0, -8) - owner_player.global_position).normalized()
	return Vector2(owner_player.facing, 0)

func spawn_bullet(dir: Vector2, w: Dictionary, speed_scale: float = 1.0) -> void:
	var b := BULLET.spawn()
	b.setup_player(owner_player, dir, w)
	b.global_position = owner_player.global_position + Vector2(0, -10) + dir * 10.0
	GameManager.bullet_layer().add_child(b)

# ---------------------------------------------------------------- firing
func try_fire() -> void:
	var w: Dictionary = owner_player.weapon
	var rof: float = 2.0 if w.is_empty() else w["rof"]
	owner_player._fire_cd = 1.0 / rof
	if w.is_empty():
		# bare fists: tiny melee
		melee_swing({"dmg": 4.0, "special": "", "fx": 6}, 20.0, Color(1, 1, 1))
		owner_player._sprite.play("attack")
		owner_player._hurt_latch = 0.18
		return
	if w["cat"] == "melee":
		melee_swing(w, 26.0 + 2.0 * w["rarity"], Color(ContentWeapons.RARITY_COLORS()[w["rarity"]], 0.85))
		owner_player._sprite.play("attack")
		owner_player._hurt_latch = 0.16
		return
	# ranged weapons cost energy
	if owner_player.energy < float(w["cost"]):
		return
	owner_player.energy -= float(w["cost"])
	EventBus.energy_changed.emit(owner_player.energy, owner_player.energy_max)
	var dir := aim_dir()
	var count := int(w["count"])
	var base_ang := dir.angle()
	for i in range(count):
		var off := 0.0
		if count > 1:
			off = lerpf(-w["spread"], w["spread"], float(i) / maxf(1, count - 1))
		var d := Vector2.from_angle(base_ang + randf_range(-w["spread"], w["spread"]) * 0.5 + (off if count > 2 else 0.0))
		spawn_bullet(d, w)
	EventBus.sfx_requested.emit(str(w["sfx"]))
	owner_player._sprite.play("attack")
	owner_player._hurt_latch = 0.12
	# muzzle flash
	if FX.world_layer != null:
		var m := Sprite2D.new()
		m.texture = SpriteDB.fx_row1(1)
		m.position = owner_player.global_position + Vector2(0, -10) + dir * 14.0
		m.rotation = dir.angle()
		m.z_index = 50
		FX.world_layer.add_child(m)
		var tw := m.create_tween()
		tw.tween_property(m, "modulate:a", 0.0, 0.1)
		tw.tween_callback(m.queue_free)

# ---------------------------------------------------------------- melee
func melee_swing(w: Dictionary, reach: float, tint: Color) -> void:
	EventBus.sfx_requested.emit(str(w.get("sfx", "slash")))
	# visual arc
	if FX.world_layer != null:
		var arc := Line2D.new()
		var pts := PackedVector2Array()
		for a in range(-60, 61, 12):
			var ang := owner_player.facing * deg_to_rad(a) + (Vector2(owner_player.facing, 0)).angle()
			pts.append(Vector2.from_angle(ang) * reach * 0.9)
		arc.points = pts
		arc.width = 6.0
		arc.default_color = Color(tint.r, tint.g, tint.b, 0.8)
		arc.position = owner_player.global_position + Vector2(0, -10)
		arc.z_index = 55
		FX.world_layer.add_child(arc)
		var tw := arc.create_tween()
		tw.tween_property(arc, "modulate:a", 0.0, 0.14)
		tw.tween_callback(arc.queue_free)
	# damage enemies in arc
	var fwd := Vector2(owner_player.facing, 0)
	for e in enemies_in_range(reach + 10.0):
		var to_e: Vector2 = e.global_position - owner_player.global_position
		if to_e.normalized().dot(fwd) > 0.2:
			var dmg: float = w["dmg"] * randf_range(0.9, 1.1)
			var crit := randf() < 0.15
			e.take_hit(dmg * (2.0 if crit else 1.0), crit, w)
	# reflect enemy bullets (GDD: melee blocks bullets!)
	if str(w.get("special", "")).contains("reflect"):
		_reflect_cd = 0.1
		for b in GameManager.bullet_layer().get_children():
			if b is Node2D and b.has_method("reflect_off") and b.global_position.distance_to(owner_player.global_position) < reach + 16.0:
				b.reflect_off(owner_player.global_position)

# ---------------------------------------------------------------- skills
func cast_skill() -> void:
	match GameManager.hero_data()["skill"]:
		"shield":
			knight_shield()
		"volley":
			ranger_volley()
		"fireball":
			wizard_fireball()
		"turret":
			engineer_turret()

func knight_shield() -> void:
	EventBus.sfx_requested.emit("skill_shield")
	owner_player.iframe = 3.0
	if FX.world_layer != null:
		var s := Sprite2D.new()
		s.texture = SpriteDB.fx_row2(6)     # shield bubble
		s.position = owner_player.global_position
		s.z_index = 40
		FX.world_layer.add_child(s)
		var tw := s.create_tween()
		tw.tween_property(s, "modulate:a", 0.0, 3.0)
		tw.tween_callback(s.queue_free)

func ranger_volley() -> void:
	EventBus.sfx_requested.emit("skill_arrow")
	var base := aim_dir().angle()
	var w := {"dmg": 14.0, "speed": 420.0, "pierce": 9, "special": "", "fx": 6, "rof": 1, "cost": 0, "spread": 0, "count": 1, "sfx": "skill_arrow", "rarity": 2, "cat": "magic"}
	for i in range(5):
		var d := Vector2.from_angle(base + deg_to_rad(-24.0 + 12.0 * i))
		spawn_bullet(d, w)

func wizard_fireball() -> void:
	EventBus.sfx_requested.emit("skill_fireball")
	var w := {"dmg": 30.0, "speed": 240.0, "pierce": 0, "special": "explode_big", "fx": 3, "rof": 1, "cost": 0, "spread": 0, "count": 1, "sfx": "skill_fireball", "rarity": 3, "cat": "magic"}
	spawn_bullet(aim_dir(), w)

func engineer_turret() -> void:
	EventBus.sfx_requested.emit("skill_turret")
	var t := TURRET.new()
	t.setup(owner_player)
	t.global_position = owner_player.global_position
	GameManager.enemy_layer().add_child(t)
