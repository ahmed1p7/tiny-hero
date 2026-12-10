extends "res://scripts/abilities/ability_base.gd"
## Orbit shield - orbs circle the player and bash enemies. Evolved: blazing aegis.

var _angle: float = 0.0
var _orb_sprites: Array = []
var _hit_cd: Dictionary = {}

func _on_level_changed() -> void:
        _build_orbs()

func _ready() -> void:
        super._ready()
        _build_orbs()

func _build_orbs() -> void:
        for s in _orb_sprites:
                if is_instance_valid(s):
                        s.queue_free()
        _orb_sprites.clear()
        if player == null or data == null:
                return
        var count := int(stat("orbs"))
        for i in range(count):
                var s := Sprite2D.new()
                s.texture = SpriteDB.texture("vfx_orb")
                if data.id == "orbit_ev":
                        s.modulate = Color("#f7d154")
                else:
                        s.modulate = Color("#3fb8a2")
                s.scale = Vector2(2.6, 2.6) * (1.4 if data.id == "orbit_ev" else 1.0)
                s.z_index = 12
                player.get_parent().add_child(s)
                _orb_sprites.append(s)

func _passive_update(delta: float) -> void:
        if player == null:
                return
        _angle += stat("spin") * delta
        var radius: float = stat("radius") * area()
        var dmg: float = damage()
        for i in _orb_sprites.size():
                var s: Sprite2D = _orb_sprites[i]
                if not is_instance_valid(s):
                        continue
                var a: float = _angle + TAU * i / maxf(1.0, float(_orb_sprites.size()))
                s.position = player.position + Vector2(cos(a), sin(a)) * radius + Vector2(0, -6)
                s.rotation += delta * 4.0
                # bash enemies near this orb
                for e in enemies():
                        if not (e is Node2D) or not e.active:
                                continue
                        var key: Object = e
                        if float(_hit_cd.get(key, 0.0)) > 0.0:
                                continue
                        if e.position.distance_to(s.position) < 16.0:
                                hit(e, dmg)
                                _hit_cd[key] = 0.4
        # tick cooldowns down
        for k in _hit_cd.keys():
                _hit_cd[k] = float(_hit_cd[k]) - delta
                if float(_hit_cd[k]) <= 0.0:
                        _hit_cd.erase(k)
