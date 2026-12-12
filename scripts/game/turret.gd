extends Node2D
## Engineer turret - auto-shoots nearest enemy for 10s.

var _target: Node2D = null
var _life := 10.0
var _fire := 0.0
var _owner: Player = null
var _sprite: Sprite2D

const BULLET := preload("res://scripts/game/bullet.gd")

func setup(p: Player) -> void:
	_owner = p

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = SpriteDB.weapon_tex(0)
	_sprite.modulate = Color(1.2, 1.2, 1.4)
	add_child(_sprite)
	z_index = 9

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		FX.shatter(global_position, Color(0.8, 0.8, 0.9), 8, 20)
		queue_free()
		return
	_sprite.rotation += 1.0 * delta
	_fire -= delta
	if _fire <= 0.0:
		_fire = 0.5
		var best: Node2D = null
		var bd := 220.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and not e.get("dead"):
				var d: float = global_position.distance_to(e.global_position)
				if d < bd:
					bd = d
					best = e
		if best != null:
			var b := BULLET.spawn()
			b.setup_player(_owner, (best.global_position - global_position).normalized(),
				{"dmg": 6.0, "speed": 340.0, "pierce": 0, "special": "", "fx": 0, "rof": 1, "cost": 0, "spread": 0, "count": 1, "sfx": "", "rarity": 1, "cat": "gun"})
			b.global_position = global_position
			GameManager.bullet_layer().add_child(b)
