extends Node2D
## Ground pickup: gold coin / heart / gem / weapon (with rarity frame).

var kind := "gold"
var value := 1
var weapon := {}                 # for weapon pickups
var _magnet := false
var _life := 20.0
var _sprite: Sprite2D
var _bob := 0.0

func _ready() -> void:
	z_index = 6
	_sprite = Sprite2D.new()
	match kind:
		"gold":
			_sprite.texture = SpriteDB.icon_tex("coin")
			_sprite.scale = Vector2(1.2, 1.2)
		"heart":
			_sprite.texture = SpriteDB.icon_tex("heart")
		"gem":
			_sprite.texture = SpriteDB.icon_tex("gem")
			_sprite.scale = Vector2(1.3, 1.3)
		"weapon":
			_sprite.texture = SpriteDB.weapon_tex(int(weapon.get("fx", 0)))
			_sprite.modulate = ContentWeapons.RARITY_COLORS()[int(weapon.get("rarity", 0))]
	add_child(_sprite)
	if kind == "weapon":
		var frame := Sprite2D.new()
		frame.texture = SpriteDB.ui_tex(int(weapon.get("rarity", 0)), 4, 28, 28)
		frame.scale = Vector2(1.3, 1.3)
		frame.z_index = -1
		add_child(frame)
	# spawn pop
	var tw := _sprite.create_tween()
	_sprite.scale *= 0.2
	tw.tween_property(_sprite, "scale", _sprite.scale / 0.2, 0.25).set_trans(Tween.TRANS_BACK)

func _physics_process(delta: float) -> void:
	_bob += delta * 5.0
	_sprite.position.y = sin(_bob) * 2.0 - 4.0
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	# magnet to nearest live player
	var p := _nearest_player()
	if p == null:
		return
	var d: float = global_position.distance_to(p.global_position)
	var magnet_r := 70.0 if kind in ["gold", "gem"] else 34.0
	if d < magnet_r:
		global_position = global_position.move_toward(p.global_position + Vector2(0, -6), 240.0 * delta)
	if d < 12.0:
		_collect(p)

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

func _collect(p: Node2D) -> void:
	match kind:
		"gold":
			GameManager.add_gold(value)
			EventBus.sfx_requested.emit("pickup_coin")
		"gem":
			GameManager.add_run_gems(value)
			EventBus.sfx_requested.emit("pickup_gem")
		"heart":
			p.heal(value)
		"weapon":
			var current: Dictionary = p.weapon
			var offered: Dictionary = weapon
			if current.is_empty() or (current["id"] == offered["id"] and ContentWeapons.can_merge(current, offered)):
				var merged := ContentWeapons.scaled(DB.weapon_by_id(offered["id"]), mini(4, int(offered["rarity"]) + (1 if not current.is_empty() else 0)))
				p.give_weapon(merged)
				EventBus.sfx_requested.emit("levelup")
			else:
				# swap: drop current, take new
				var drop: Node2D = load("res://scripts/game/pickup.gd").new()
				drop.kind = "weapon"
				drop.weapon = current
				drop.global_position = global_position
				GameManager.enemy_layer().add_child(drop)
				p.give_weapon(offered)
				EventBus.sfx_requested.emit("pickup_weapon")
			FX.toast("%s %s" % [ContentWeapons.scaled(offered, 0)["name"][DB.lang_idx()], _rarity_name(offered)])
	queue_free()

func _rarity_name(w: Dictionary) -> String:
	return ["", "II", "III", "IV", "V"][int(w.get("rarity", 0))]
