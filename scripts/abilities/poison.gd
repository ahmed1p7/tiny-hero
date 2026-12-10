extends "res://scripts/abilities/ability_base.gd"
## Poison Trail - toxic pools left behind. Evolved: plague swamp that drags enemies in.

var _pools: Array = []
var _tick: float = 0.0

func fire() -> void:
        var size: float = stat("size") * area()
        var pos: Vector2 = player.position + Vector2(randf_range(-8, 8), randf_range(-8, 8)) + Vector2(0, 4)
        var s := Sprite2D.new()
        s.texture = SpriteDB.texture("vfx_pool")
        s.position = pos
        s.scale = Vector2(size / 20.0, size / 20.0)
        s.modulate = Color("#8ec548") if data.id == "poison" else Color("#a33333")
        s.z_index = 5
        proj_layer().add_child(s)
        var life: float = stat("life")
        _pools.append({"sprite": s, "life": life, "max_life": life, "size": size})
        EventBus.sfx_requested.emit("shoot")

func _physics_process(delta: float) -> void:
        super._physics_process(delta)
        _update_pools(delta)

func _update_pools(delta: float) -> void:
        var dps: float = damage()
        var pull: float = stat("pull")
        for i in range(_pools.size() - 1, -1, -1):
                var p: Dictionary = _pools[i]
                var ps: Sprite2D = p["sprite"]
                if not is_instance_valid(ps):
                        _pools.remove_at(i)
                        continue
                p["life"] = float(p["life"]) - delta
                var life: float = float(p["life"])
                if life <= 0.0:
                        ps.queue_free()
                        _pools.remove_at(i)
                        continue
                var k: float = clampf(life / float(p["max_life"]), 0.0, 1.0)
                ps.modulate.a = 0.35 + k * 0.3
                ps.scale = Vector2(p["size"] / 20.0, p["size"] / 20.0) * (0.92 + sin(life * 4.0) * 0.08)
        _tick -= delta
        if _tick <= 0.0:
                _tick = 0.3
                for p in _pools:
                        var pool_size: float = float(p["size"])
                        var ps2: Sprite2D = p["sprite"]
                        if not is_instance_valid(ps2):
                                continue
                        for e in enemies():
                                if not (e is Node2D) or not e.active:
                                        continue
                                var d: float = e.position.distance_to(ps2.position)
                                if d < pool_size:
                                        e.apply_poison(dps, 0.6)
                                        if pull > 0.0:
                                                var to_pool: Vector2 = (ps2.position - e.position) / maxf(d, 0.1)
                                                e.position += to_pool * pull * 0.3
