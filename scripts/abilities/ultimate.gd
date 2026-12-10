extends Node2D
## Ultimate - per-character super skill on a 20s cooldown.
## ult_whirl (knight), ult_meteor (mage), ult_rain (hunter).

func fire(ult_id: String) -> void:
        match ult_id:
                "ult_whirl":
                        _whirlwind()
                "ult_meteor":
                        _meteor_storm()
                "ult_rain":
                        _arrow_rain()

func player_pos() -> Vector2:
        var p := get_tree().get_first_node_in_group("player") as Node2D
        return p.position if p != null and is_instance_valid(p) else Vector2.ZERO

func _whirlwind() -> void:
        EventBus.sfx_requested.emit("explosion")
        EventBus.shake_requested.emit(4.0)
        var dmg_mult: float = float(GameManager.stats.get("damage_mult", 1.0))
        for i in range(3):
                var delay: float = i * 0.28
                _spin_cut(delay, 60.0 + i * 30.0, 55.0 * dmg_mult)

func _spin_cut(delay: float, radius: float, dmg: float) -> void:
        await get_tree().create_timer(delay).timeout
        var pos := player_pos()
        var ring := Sprite2D.new()
        ring.texture = SpriteDB.texture("vfx_icering")
        ring.position = pos
        ring.modulate = Color("#f7e26b")
        ring.z_index = 20
        ring.scale = Vector2(0.3, 0.3)
        if Enemy.PROJ_LAYER != null:
                Enemy.PROJ_LAYER.add_child(ring)
        var tw := ring.create_tween()
        tw.set_parallel(true)
        tw.tween_property(ring, "scale", Vector2(radius / 24.0, radius / 24.0), 0.3)
        tw.tween_property(ring, "modulate:a", 0.0, 0.35)
        tw.chain().tween_callback(ring.queue_free)
        for e in get_tree().get_nodes_in_group("enemies"):
                if e is Node2D and e.active and e.position.distance_to(pos) < radius:
                        e.take_hit(dmg, Vector2.ZERO, false)
        EventBus.sfx_requested.emit("shoot")

func _meteor_storm() -> void:
        EventBus.sfx_requested.emit("boss")
        var dmg_mult: float = float(GameManager.stats.get("damage_mult", 1.0))
        for i in range(8):
                await get_tree().create_timer(0.16).timeout
                var pos := player_pos()
                var target := pos + Vector2(randf_range(-140, 140), randf_range(-120, 120))
                if Enemy.PROJ_LAYER == null:
                        return
                Projectile.spawn(Enemy.PROJ_LAYER, target + Vector2(0, -170), "vfx_meteor", {
                        "dir": Vector2(0, 1), "speed": 120.0, "damage": 34.0 * dmg_mult, "gravity": 560.0,
                        "explode_radius": 46.0, "lifetime": 2.4, "scale": 2.4, "hit_radius": 8.0,
                })
        EventBus.shake_requested.emit(3.0)

func _arrow_rain() -> void:
        EventBus.sfx_requested.emit("boss")
        var dmg_mult: float = float(GameManager.stats.get("damage_mult", 1.0))
        for i in range(26):
                await get_tree().create_timer(0.045).timeout
                if Enemy.PROJ_LAYER == null:
                        return
                var pos := player_pos()
                var target := pos + Vector2(randf_range(-150, 150), randf_range(-120, 150))
                Projectile.spawn(Enemy.PROJ_LAYER, target + Vector2(0, -160), "vfx_arrow", {
                        "dir": Vector2(0, 1), "speed": 430.0, "damage": 16.0 * dmg_mult, "pierce": 3,
                        "lifetime": 1.1, "face_dir": true, "scale": 2.2, "hit_radius": 5.0,
                })
        EventBus.shake_requested.emit(2.0)
