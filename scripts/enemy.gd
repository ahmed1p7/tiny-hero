class_name Enemy
extends CharacterBody2D
## Enemy - data driven behaviors: chase, hop, sine, ranged, charger, ghost, summoner.

static var PROJ_LAYER: Node2D = null
static var DESPAWN_DIST: float = 900.0

var data: EnemyData
var elite: bool = false
var hp: float = 10.0
var active: bool = false
var slow_mult: float = 1.0
var slow_timer: float = 0.0
var poison_dps: float = 0.0
var poison_timer: float = 0.0
var poison_tick: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var base_scale := Vector2(3, 3)

var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _ring: Sprite2D
var _phase: float = 0.0
var _t_attack: float = 2.0
var _t_special: float = 3.0
var _state: int = 0
var _state_time: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _hop_moving: bool = true
var _hop_time: float = 0.0

func _ready() -> void:
        _sprite = AnimatedSprite2D.new()
        _sprite.position = Vector2(0, -18)
        add_child(_sprite)
        _shadow = Sprite2D.new()
        _shadow.texture = SpriteDB.texture("vfx_shadow")
        _shadow.position = Vector2(0, 6)
        _shadow.scale = Vector2(0.9, 0.55)
        add_child(_shadow)
        _ring = Sprite2D.new()
        _ring.texture = SpriteDB.texture("vfx_glow_ring")
        _ring.position = Vector2(0, -6)
        _ring.scale = Vector2(1.5, 1.5)
        _ring.visible = false
        add_child(_ring)
        var shape := CollisionShape2D.new()
        var circle := CircleShape2D.new()
        circle.radius = 6.0
        shape.shape = circle
        add_child(shape)
        set_physics_process(false)

func setup(d: EnemyData, is_elite: bool, pos: Vector2, hp_mult: float, speed_mult: float) -> void:
        data = d
        elite = is_elite
        hp = d.hp * hp_mult * (2.0 if is_elite else 1.0)
        position = pos
        base_scale = Vector2(1.7, 1.7) * d.scale * (1.3 if is_elite else 1.0)
        _sprite.sprite_frames = SpriteDB.frames(d.sheet)
        _sprite.scale = base_scale
        match d.behavior:
                "sine":
                        _sprite.position = Vector2(0, -26 * d.scale)   # flying
                "hop":
                        _sprite.position = Vector2(0, -13 * d.scale)   # grounded blob
                _:
                        _sprite.position = Vector2(0, -18 * d.scale)
        _shadow.scale = Vector2(0.9, 0.55) * d.scale * (1.3 if is_elite else 1.0)
        _ring.visible = is_elite
        _ring.scale = Vector2(1.2, 1.2) * d.scale
        _sprite.modulate = Color.WHITE
        _sprite.play("walk")
        slow_mult = 1.0
        slow_timer = 0.0
        poison_dps = 0.0
        poison_timer = 0.0
        knockback_vel = Vector2.ZERO
        _state = 0
        _state_time = 0.0
        _phase = randf() * TAU
        _t_attack = 1.5 + randf() * 2.0
        _t_special = 2.5 + randf() * 2.5
        _hop_moving = true
        _hop_time = 0.0
        _speed_mult = speed_mult
        active = true
        add_to_group("enemies")
        Pools.activate(self)
        FX.pop_in(_sprite, base_scale)

var _speed_mult: float = 1.0

func speed() -> float:
        var s: float = data.speed * _speed_mult
        if slow_timer > 0.0:
                s *= slow_mult
        return s

func _physics_process(delta: float) -> void:
        if not active:
                return
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null or not is_instance_valid(player):
                return
        var to_p: Vector2 = player.position - position
        var dist: float = to_p.length()
        if dist > DESPAWN_DIST:
                active = false
                recycle()
                return
        var dir: Vector2 = to_p / dist if dist > 0.001 else Vector2.ZERO
        var vel: Vector2 = Vector2.ZERO
        var spd: float = speed()
        match data.behavior:
                "hop":
                        _hop_time -= delta
                        if _hop_time <= 0.0:
                                _hop_moving = not _hop_moving
                                _hop_time = 0.45 if _hop_moving else 0.4
                                if _hop_moving:
                                        _sprite.play("walk")
                                        FX.squash(_sprite, base_scale, 0.8, 1.2, 0.1)
                                else:
                                        _sprite.play("idle")
                        if _hop_moving:
                                vel = dir * spd * 2.1
                "sine":
                        _phase += delta * 6.0
                        var perp := Vector2(-dir.y, dir.x)
                        vel = dir * spd + perp * sin(_phase) * spd * 0.55
                "ranged":
                        if dist > 105.0:
                                vel = dir * spd
                        elif dist < 70.0:
                                vel = -dir * spd * 0.6
                        _t_attack -= delta
                        if _t_attack <= 0.0 and dist < 260.0:
                                _t_attack = 2.6
                                _shoot(dir, "vfx_bone", 150.0, data.damage)
                                _sprite.play("attack")
                "charger":
                        match _state:
                                0:
                                        vel = dir * spd
                                        _t_special -= delta
                                        if _t_special <= 0.0 and dist < 320.0:
                                                _state = 1
                                                _state_time = 0.45
                                                _sprite.modulate = Color(2.5, 2.5, 2.5)
                                1:
                                        _state_time -= delta
                                        if _state_time <= 0.0:
                                                _state = 2
                                                _state_time = 0.7
                                                _dash_dir = dir
                                                EventBus.sfx_requested.emit("shoot")
                                2:
                                        _state_time -= delta
                                        vel = _dash_dir * spd * 3.2
                                        if _state_time <= 0.0:
                                                _state = 0
                                                _t_special = 3.5 + randf() * 1.5
                                                _sprite.modulate = Color.WHITE
                "ghost":
                        vel = dir * spd
                        _phase += delta * 3.0
                        _sprite.modulate = Color(1, 1, 1, 0.55 + absf(sin(_phase)) * 0.25)
                "summoner":
                        if dist < 110.0:
                                vel = -dir * spd
                        elif dist > 230.0:
                                vel = dir * spd
                        _t_special -= delta
                        if _t_special <= 0.0:
                                _t_special = 5.5
                                if Spawner.I != null and Spawner.I.active_count() < 240:
                                        Spawner.I.spawn_minion("slime", position + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
                                        _sprite.play("attack")
                        _t_attack -= delta
                        if _t_attack <= 0.0 and dist < 300.0:
                                _t_attack = 3.2
                                _shoot(dir, "vfx_spit", 130.0, data.damage)
                _:
                        vel = dir * spd
        # statuses
        if slow_timer > 0.0:
                slow_timer -= delta
                if slow_timer <= 0.0:
                        slow_mult = 1.0
        if poison_timer > 0.0:
                poison_timer -= delta
                poison_tick -= delta
                if poison_tick <= 0.0:
                        poison_tick = 0.5
                        _poison_tick()
        # knockback decay
        if knockback_vel.length() > 2.0:
                vel += knockback_vel
                knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 600.0 * delta)
        velocity = vel
        if velocity != Vector2.ZERO:
                move_and_slide()
                if absf(velocity.x) > 3.0:
                        _sprite.flip_h = velocity.x < 0.0
        # contact damage
        if dist < 14.0 * data.scale:
                player.take_hit(data.damage)
        # elite aura pulse
        if elite:
                var pulse: float = 0.5 + absf(sin(_phase)) * 0.3
                _ring.modulate = Color(1.0, 0.85, 0.4, pulse)
                _phase += delta * 4.0

func _poison_tick() -> void:
        hp -= poison_dps * 0.5
        FX.I.damage_number(position + Vector2(0, -18 * data.scale), int(maxf(1.0, poison_dps * 0.5)), false)
        if hp <= 0.0:
                die()

func _shoot(dir: Vector2, tex: String, spd: float, dmg: float) -> void:
        if PROJ_LAYER == null:
                return
        Projectile.spawn(PROJ_LAYER, position + dir * 12.0, tex, {
                "dir": dir, "speed": spd, "damage": dmg, "hostile": true,
                "lifetime": 3.0, "hit_radius": 4.0,
        })

func apply_slow(mult: float, time: float) -> void:
        if slow_timer > 0.0:
                slow_mult = minf(slow_mult, mult)
        else:
                slow_mult = mult
        slow_timer = maxf(slow_timer, time)

func apply_poison(dps: float, time: float) -> void:
        poison_dps = maxf(poison_dps, dps)
        poison_timer = maxf(poison_timer, time)

func take_hit(dmg: float, knockback: Vector2 = Vector2.ZERO, crit: bool = false) -> void:
        if not active:
                return
        hp -= dmg
        FX.I.damage_number(position + Vector2(0, -18 * data.scale), int(round(dmg)), crit)
        FX.I.hit_burst(position + Vector2(0, -12 * data.scale), data.color)
        EventBus.sfx_requested.emit("hit")
        EventBus.damage_dealt.emit(int(round(dmg)), crit)
        _sprite.modulate = Color(3.0, 3.0, 3.0)
        var tw := _sprite.create_tween()
        tw.tween_property(_sprite, "modulate", Color.WHITE, 0.15)
        FX.squash(_sprite, base_scale, 1.25, 0.8, 0.12)
        # game feel: a tiny hit-stop + pop on critical hits
        if crit:
                EventBus.hit_stop_requested.emit(0.035)
                EventBus.shake_requested.emit(1.5)
        if data.behavior != "ghost" and knockback.length() > 1.0:
                knockback_vel += knockback
        if hp <= 0.0:
                die()

func die() -> void:
        if not active:
                return
        active = false
        GameManager.add_kill()
        if Spawner.I != null:
                Spawner.I.notify_dead(self)
                Spawner.I.drop_gem(position, data.xp)
                if randf() < data.coin_chance + float(GameManager.stats.get("luck", 0.0)) * 0.4:
                        Spawner.I.drop_coin(position)
                if elite:
                        Spawner.I.drop_chest(position)
                        EventBus.notify_player.emit(DB.l("elite_killed"))
        EventBus.enemy_killed.emit(position, data.xp, elite)
        FX.I.death_burst(position, data.color)
        EventBus.sfx_requested.emit("die")
        recycle()

func recycle() -> void:
        active = false
        remove_from_group("enemies")
        Pools.release("enemy", self)
