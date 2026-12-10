extends "res://scripts/abilities/ability_base.gd"
## Lightning - strikes random enemies and chains to neighbors. Evolved: judgement storm.

func fire() -> void:
	var strikes := int(stat("strikes"))
	var chain := int(stat("chain"))
	var dmg: float = damage()
	var targets := random_enemies_near(player.position, 260.0, strikes)
	if targets.is_empty():
		# nothing near the player: strike anywhere on screen
		targets = random_enemies_near(player.position, 600.0, strikes)
	if targets.is_empty():
		_timer = 0.35
		return
	for t in targets:
		_strike_chain(t, dmg, chain)
	EventBus.sfx_requested.emit("lightning")
	EventBus.shake_requested.emit(1.8)
	FX.I.flash_light(player.position + Vector2(0, -60), Color("#cfeef7"), 1.1)

func _strike_chain(first: Node2D, dmg: float, chain: int) -> void:
	var current: Node2D = first
	var hit_set: Dictionary = {}
	var d: float = dmg
	for i in range(chain + 1):
		if current == null or not is_instance_valid(current):
			return
		_bolt_visual(current.position)
		hit(current, d)
		hit_set[current] = true
		d *= 0.8
		# jump to nearest untouched enemy
		var next: Node2D = null
		var best: float = 120.0
		for e in enemies():
			if not (e is Node2D) or not e.active or hit_set.has(e):
				continue
			var dist: float = e.position.distance_to(current.position)
			if dist < best:
				best = dist
				next = e
		current = next

func _bolt_visual(pos: Vector2) -> void:
	var bolt := sprite("vfx_bolt", pos + Vector2(randf_range(-4, 4), -26), Vector2(2.6, 3.0), Color("#cfeef7"))
	bolt.rotation = randf_range(-0.15, 0.15)
	fade_out(bolt, 0.18)
