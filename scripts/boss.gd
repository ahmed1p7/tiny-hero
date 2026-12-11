extends CharacterBody2D
## Boss - big HP, telegraphed attack patterns, HP bar, dissolve death.

const PATTERNS := ["dash_charge", "radial_burst", "summon_minions", "shockwave", "ice_volley", "spiral_shots"]

var data: EnemyData
var hp: float = 100.0
var active: bool = false
var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _warn: Sprite2D
var _light: PointLight2D
var _mat: ShaderMaterial
var _ground_warn: Sprite2D = null
var _anchor_y: float = -40.0
var _state: String = "chase"
var _state_time: float = 0.0
var _pattern_idx: int = 0
var _pattern_time: float = 0.0
var _t_sub: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _shock_r: float = 60.0
var _shock_hit: bool = false
var _spiral_angle: float = 0.0
var _spawn_max: float = 1.0
var _base_scale := Vector2(3, 3)

func _ready() -> void:
        _sprite = AnimatedSprite2D.new()
        _sprite.position = Vector2(0, -14)
        add_child(_sprite)
        _mat = ShaderMaterial.new()
        _mat.shader = load("res://shaders/hit_flash.gdshader")
        _sprite.material = _mat
        _shadow = Sprite2D.new()
        _shadow.texture = SpriteDB.texture("vfx_shadow")
        _shadow.position = Vector2(0, 10)
        _shadow.scale = Vector2(3.2, 1.6)
        add_child(_shadow)
        _warn = Sprite2D.new()
        _warn.texture = SpriteDB.texture("vfx_glow_ring")
        _warn.scale = Vector2(2.0, 2.0)
        _warn.modulate = Color(1.0, 0.3, 0.3, 0.0)
        _warn.position = Vector2(0, -40)
        add_child(_warn)
        _light = PointLight2D.new()
        _light.texture = SpriteDB.texture("light_gradient")
        _light.texture_scale = 3.0
        _light.energy = 0.9
        _light.color = Color("#e884b4")
        _light.position = Vector2(0, -40)
        add_child(_light)
        var shape := CollisionShape2D.new()
        var circle := CircleShape2D.new()
        circle.radius = 14.0
        shape.shape = circle
        add_child(shape)
        set_physics_process(false)

func setup(d: EnemyData, pos: Vector2, hp_mult: float) -> void:
        data = d
        hp = d.hp * hp_mult
        _spawn_max = hp
        position = pos
        _sprite.sprite_frames = SpriteDB.frames(d.sheet)
        # boss art is already 96/128px - the scale is a direct multiplier
        _base_scale = Vector2.ONE * d.scale
        _sprite.scale = _base_scale
        _sprite.play("idle")
        var cell: float = float(DB.sheet_layout[d.sheet]["cell"])
        _anchor_y = -cell * 0.45 * d.scale
        _sprite.position = Vector2(0, _anchor_y)
        _warn.position = Vector2(0, _anchor_y * 0.75)
        _light.position = Vector2(0, _anchor_y * 0.75)
        _light.texture_scale = 3.0 * d.scale
        _shadow.scale = Vector2(2.4, 1.2) * d.scale
        _warn.scale = Vector2(1.2, 1.2) * d.scale
        active = true
        add_to_group("enemies")
        add_to_group("boss")
        Pools.activate(self)
        FX.pop_in(_sprite, _base_scale)
        EventBus.boss_spawned.emit(d.id)
        EventBus.boss_hp_changed.emit(hp, _spawn_max)
        EventBus.shake_requested.emit(5.0)
        EventBus.sfx_requested.emit("boss")
        EventBus.notify_player.emit(DB.l("boss_incoming") if d.id != "ancient_dragon" else DB.l("final_boss"))

func boss_name() -> String:
        return data.name_for(SaveManager.get_setting("language", "ar"))

func _physics_process(delta: float) -> void:
        if not active:
                return
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        var to_p: Vector2 = player.position - position
        var dist: float = to_p.length()
        var dir: Vector2 = to_p / dist if dist > 0.001 else Vector2.ZERO
        _state_time -= delta
        match _state:
                "chase":
                        velocity = dir * data.speed
                        _sprite.play("idle")
                        if _state_time <= 0.0:
                                _pick_pattern()
                "telegraph":
                        velocity = Vector2.ZERO
                        _warn.modulate.a = 0.5 + absf(sin(_state_time * 20.0)) * 0.4
                        if _ground_warn != null:
                                _ground_warn.modulate.a = 0.4 + absf(sin(_state_time * 20.0)) * 0.25
                        _mat.set_shader_parameter("flash_amount", absf(sin(_state_time * 20.0)) * 0.6)
                        if _state_time <= 0.0:
                                _start_pattern(dir)
                "pattern":
                        _pattern_time -= delta
                        _run_pattern(delta, player, dir, dist)
                        if _pattern_time <= 0.0:
                                _end_pattern()
                "recover":
                        velocity = dir * data.speed * 0.5
                        if _state_time <= 0.0:
                                _state = "chase"
                                _state_time = 1.4
        if velocity != Vector2.ZERO:
                move_and_slide()
                _sprite.flip_h = velocity.x < 0.0
        _light.energy = 0.9 + absf(sin(Time.get_ticks_msec() * 0.004)) * 0.35
        # contact damage
        if dist < 26.0 * data.scale:
                player.take_hit(data.damage)

func _pick_pattern() -> void:
        _state = "telegraph"
        _state_time = 0.8
        _pattern_idx = (_pattern_idx + 1) % data.boss_patterns.size()
        _sprite.play("attack")
        _show_ground_warn(data.boss_patterns[_pattern_idx])

## Ground danger decal during telegraph so the attack is readable and dodgeable.
func _show_ground_warn(p: String) -> void:
        _clear_ground_warn()
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        match p:
                "dash_charge":
                        var dir: Vector2 = (player.position - position).normalized()
                        var length: float = minf(420.0, position.distance_to(player.position) + 120.0)
                        var w := Sprite2D.new()
                        w.texture = SpriteDB.texture("vfx_warn_ring")
                        w.modulate = Color(1.0, 0.3, 0.3, 0.5)
                        w.position = position + dir * (length * 0.5) + Vector2(0, 8)
                        w.rotation = dir.angle()
                        w.scale = Vector2(length / 64.0, 54.0 / 16.0)
                        w.z_index = -2
                        get_parent().add_child(w)
                        _ground_warn = w
                _:
                        var z := Sprite2D.new()
                        z.texture = SpriteDB.texture("vfx_warn_zone")
                        z.modulate = Color(1.0, 0.3, 0.3, 0.5)
                        var center: Vector2 = position
                        if p == "ice_volley" or p == "spiral_shots":
                                center = center.move_toward(player.position, 90.0)
                        z.position = center + Vector2(0, 8)
                        z.scale = Vector2.ONE * (3.4 if p != "shockwave" else 4.6)
                        z.z_index = -2
                        get_parent().add_child(z)
                        _ground_warn = z

func _clear_ground_warn() -> void:
        if _ground_warn != null and is_instance_valid(_ground_warn):
                var w := _ground_warn
                var tw := w.create_tween()
                tw.tween_property(w, "modulate:a", 0.0, 0.2)
                tw.tween_callback(w.queue_free)
        _ground_warn = null

func _start_pattern(dir: Vector2) -> void:
        _state = "pattern"
        _pattern_time = 1.0
        _t_sub = 0.0
        _mat.set_shader_parameter("flash_amount", 0.0)
        _warn.modulate.a = 0.0
        _clear_ground_warn()
        var p: String = data.boss_patterns[_pattern_idx]
        match p:
                "dash_charge":
                        _dash_dir = dir
                        _pattern_time = 1.15
                "radial_burst":
                        _pattern_time = 1.2
                "summon_minions":
                        _pattern_time = 0.4
                "shockwave":
                        _pattern_time = 1.0
                        _shock_r = 40.0
                        _shock_hit = false
                "ice_volley":
                        _pattern_time = 1.9
                "spiral_shots":
                        _pattern_time = 2.4
                        _spiral_angle = randf() * TAU

func _run_pattern(delta: float, player: Node2D, dir: Vector2, dist: float) -> void:
        var p: String = data.boss_patterns[_pattern_idx]
        match p:
                "dash_charge":
                        velocity = _dash_dir * data.speed * 4.2
                        if randf() < 0.3:
                                FX.I.hit_burst(position + Vector2(randf_range(-20, 20), randf_range(-16, 8)), Color("#f28d35"))
                "radial_burst":
                        velocity = Vector2.ZERO
                        _t_sub -= delta
                        if _t_sub <= 0.0:
                                _t_sub = 0.45
                                for i in range(14):
                                        var a: float = TAU * i / 14.0 + randf() * 0.2
                                        _shoot(Vector2(cos(a), sin(a)), "vfx_spit", 150.0)
                                EventBus.shake_requested.emit(2.0)
                "summon_minions":
                        velocity = Vector2.ZERO
                        if _t_sub <= 0.0:
                                for i in range(4):
                                        if Spawner.I != null:
                                                Spawner.I.spawn_minion("slime", position + Vector2(randf_range(-70, 70), randf_range(-70, 70)))
                                _t_sub = 999.0
                "shockwave":
                        velocity = Vector2.ZERO
                        _shock_r += 300.0 * delta
                        var ring := SpriteDB.texture("vfx_shock")
                        if _shock_r < 340.0:
                                var tmp := get_node_or_null("ShockRing") as Sprite2D
                                if tmp == null:
                                        tmp = Sprite2D.new()
                                        tmp.name = "ShockRing"
                                        tmp.texture = ring
                                        tmp.position = Vector2(0, -14)
                                        add_child(tmp)
                                tmp.scale = Vector2(_shock_r / 24.0, _shock_r / 24.0)
                                tmp.modulate = Color("#f7d154")
                                if not _shock_hit and absf(dist - _shock_r) < 20.0:
                                        _shock_hit = true
                                        player.take_hit(data.damage * 0.8)
                        EventBus.shake_requested.emit(1.5)
                "ice_volley":
                        velocity = Vector2.ZERO
                        _t_sub -= delta
                        if _t_sub <= 0.0:
                                _t_sub = 0.55
                                for i in range(-2, 3):
                                        var a: float = dir.angle() + i * 0.22
                                        _shoot(Vector2(cos(a), sin(a)), "vfx_bolt", 190.0, Color("#9fd4e0"))
                "spiral_shots":
                        velocity = Vector2.ZERO
                        _t_sub -= delta
                        if _t_sub <= 0.0:
                                _t_sub = 0.09
                                _spiral_angle += 0.5
                                for k in range(2):
                                        var a: float = _spiral_angle + PI * k
                                        _shoot(Vector2(cos(a), sin(a)), "vfx_spit", 160.0)

func _end_pattern() -> void:
        var ring := get_node_or_null("ShockRing")
        if ring != null:
                ring.queue_free()
        _state = "recover"
        _state_time = 1.0

func _shoot(dir: Vector2, tex: String, spd: float, tint: Color = Color.WHITE) -> void:
        if Enemy.PROJ_LAYER == null:
                return
        Projectile.spawn(Enemy.PROJ_LAYER, position + dir * 20.0 + Vector2(0, -12), tex, {
                "dir": dir, "speed": spd, "damage": data.damage * 0.6, "hostile": true,
                "lifetime": 3.4, "hit_radius": 5.0, "tint": tint, "scale": 1.4,
        })

func take_hit(dmg: float, _knockback: Vector2 = Vector2.ZERO, crit: bool = false) -> void:
        if not active:
                return
        hp -= dmg
        FX.I.damage_number(position + Vector2(randf_range(-14, 14), -20), int(round(dmg)), crit)
        FX.I.hit_burst(position + Vector2(randf_range(-16, 16), randf_range(-16, 4)), data.color)
        EventBus.sfx_requested.emit("hit")
        EventBus.damage_dealt.emit(int(round(dmg)), crit)
        _mat.set_shader_parameter("flash_amount", 0.9)
        _mat.set_shader_parameter("flash_color", Color(2.0, 2.0, 2.0))
        var tw := create_tween()
        tw.tween_method(func(v): _mat.set_shader_parameter("flash_amount", v), 0.9, 0.0, 0.18)
        FX.squash(_sprite, _base_scale, 1.06, 0.92, 0.1)
        EventBus.boss_hp_changed.emit(maxf(hp, 0.0), _spawn_max)
        if hp <= 0.0:
                _die()

func _die() -> void:
        active = false
        EventBus.boss_died.emit(data.id)
        EventBus.boss_hp_changed.emit(0.0, _spawn_max)
        EventBus.sfx_requested.emit("explosion")
        EventBus.shake_requested.emit(7.0)
        EventBus.hit_stop_requested.emit(0.35)
        FX.I.death_burst(position, data.color)
        FX.I.flash_light(position, Color("#f7d154"), 2.2)
        _sprite.play("idle")
        # dissolve away
        _mat.shader = load("res://shaders/dissolve.gdshader")
        var tw := create_tween()
        tw.tween_method(func(v): _mat.set_shader_parameter("dissolve_amount", v), 0.0, 1.0, 1.2)
        tw.tween_callback(queue_free)
        velocity = Vector2.ZERO
