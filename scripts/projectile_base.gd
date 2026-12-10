class_name Projectile
extends Area2D
## Poolable projectile: arrows, fireballs, meteors, axes, bones, boss shots.

var vel: Vector2 = Vector2.ZERO
var damage: float = 10.0
var pierce: int = 0
var lifetime: float = 2.0
var hostile: bool = false
var homing: float = 0.0
var target: Node2D = null
var fall_gravity: float = 0.0
var spin: float = 0.0
var explode_radius: float = 0.0
var knockback: float = 90.0
var face_dir: bool = false
var key: String = "proj"

var _sprite: Sprite2D
var _shape: CollisionShape2D
var _hit: Dictionary = {}
var _despawned: bool = false

func _ready() -> void:
        collision_layer = 8
        collision_mask = 2
        _shape = CollisionShape2D.new()
        var circle := CircleShape2D.new()
        circle.radius = 6.0
        _shape.shape = circle
        add_child(_shape)
        _sprite = Sprite2D.new()
        add_child(_sprite)
        _sprite.z_index = 10
        body_entered.connect(_on_body_entered)
        set_process(false)

static func spawn(parent: Node, pos: Vector2, tex: String, opts: Dictionary) -> Projectile:
        var p: Projectile = Pools.acquire("proj_" + tex, parent, func(): return Projectile.new())
        p._reset(parent, pos, tex, opts)
        return p

func _reset(_parent: Node, pos: Vector2, tex: String, opts: Dictionary) -> void:
        key = "proj_" + tex
        _despawned = false
        _hit.clear()
        position = pos
        vel = Vector2.ZERO
        if opts.has("dir") and opts.has("speed"):
                vel = Vector2(opts["dir"]) * float(opts["speed"])
        damage = float(opts.get("damage", 10.0))
        pierce = int(opts.get("pierce", 0))
        lifetime = float(opts.get("lifetime", 2.0))
        hostile = bool(opts.get("hostile", false))
        homing = float(opts.get("homing", 0.0))
        target = opts.get("target", null)
        fall_gravity = float(opts.get("gravity", 0.0))
        spin = float(opts.get("spin", 0.0))
        explode_radius = float(opts.get("explode_radius", 0.0))
        knockback = float(opts.get("knockback", 90.0))
        face_dir = bool(opts.get("face_dir", false))
        var scl: float = float(opts.get("scale", 1.0))
        _sprite.texture = SpriteDB.texture(tex)
        _sprite.scale = Vector2.ONE * scl
        _sprite.rotation = 0.0
        _sprite.flip_h = false
        _sprite.modulate = Color(opts.get("tint", Color.WHITE))
        _sprite.visible = true
        collision_mask = 1 if hostile else 2
        set_collision_circle(float(opts.get("hit_radius", 6.0)) * scl)
        if face_dir and vel != Vector2.ZERO:
                rotation = vel.angle()
        Pools.activate(self)
        set_process(true)
        set_physics_process(false)

func set_collision_circle(r: float) -> void:
        if _shape == null:
                return
        var circle: CircleShape2D = _shape.shape
        circle.radius = maxf(3.0, r)

func _process(delta: float) -> void:
        if _despawned:
                return
        lifetime -= delta
        if lifetime <= 0.0:
                despawn(true)
                return
        if homing > 0.0 and is_instance_valid(target):
                var to_t: Vector2 = target.position - position
                if to_t.length() > 1.0:
                        var want: Vector2 = to_t.normalized() * vel.length()
                        vel = vel.lerp(want, clampf(homing * delta, 0.0, 1.0))
        if fall_gravity > 0.0:
                vel.y += fall_gravity * delta
        position += vel * delta
        if spin != 0.0:
                _sprite.rotation_degrees += spin * delta
        elif face_dir:
                rotation = vel.angle()
        if position.length() > 6000.0:
                despawn(false)

func _on_body_entered(body: Node2D) -> void:
        if _despawned or body == null:
                return
        if hostile:
                if body.is_in_group("player"):
                        body.take_hit(damage)
                        despawn(explode_radius > 0.0)
                return
        if not body.is_in_group("enemies"):
                return
        if _hit.has(body):
                return
        _hit[body] = true
        var crit: bool = randf() < float(GameManager.stats.get("crit_chance", 0.05))
        var dealt: float = damage * (2.0 if crit else 1.0)
        var kb: Vector2 = vel.normalized() * knockback if vel.length() > 1.0 else Vector2.ZERO
        body.take_hit(dealt, kb, crit)
        pierce -= 1
        if explode_radius > 0.0:
                _explode(body)
                despawn(false)
                return
        if pierce < 0:
                despawn(false)

func _explode(skip_body: Node2D) -> void:
        var enemies := get_tree().get_nodes_in_group("enemies")
        for e in enemies:
                if e == skip_body or not e is Node2D:
                        continue
                if (e as Node2D).position.distance_to(position) <= explode_radius:
                        e.take_hit(damage * 0.75, Vector2.ZERO, false)
        FX.I.hit_burst(position, Color("#f28d35"))
        FX.I.flash_light(position, Color("#f7d154"), 1.4)
        EventBus.sfx_requested.emit("explosion")
        EventBus.shake_requested.emit(2.5)

func despawn(explode: bool) -> void:
        if _despawned:
                return
        _despawned = true
        if explode and explode_radius > 0.0:
                _explode(null)
        Pools.release(key, self)
