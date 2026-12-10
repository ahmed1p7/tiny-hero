class_name Pickup
extends Node2D
## Pooled pickup: XP gem, coin, or treasure chest.

var ptype: String = "gem"
var value: int = 1
var active: bool = false

var _sprite: Sprite2D
var _ring: Sprite2D
var _phase: float = 0.0
var _t: float = 0.0
var _fly_speed: float = 130.0

func _ready() -> void:
        _sprite = Sprite2D.new()
        _sprite.scale = Vector2(1.5, 1.5)
        add_child(_sprite)
        _ring = Sprite2D.new()
        _ring.texture = SpriteDB.texture("vfx_glow_ring")
        _ring.visible = false
        _ring.scale = Vector2(1.2, 1.2)
        add_child(_ring)
        set_process(false)

static func spawn(parent: Node, ptype: String, pos: Vector2, value: int) -> Pickup:
        var key := "pickup_" + ptype
        var p: Pickup = Pools.acquire(key, parent, func(): return Pickup.new())
        var tex_name := ptype
        if ptype == "gem":
                tex_name = "gem" if value <= 1 else ("gem_mid" if value <= 3 else "gem_big")
        p.setup(ptype, pos, value, tex_name)
        return p

func setup(pt: String, pos: Vector2, val: int, tex_name: String) -> void:
        ptype = pt
        value = val
        position = pos
        active = true
        _phase = randf() * TAU
        _t = 0.0
        _fly_speed = 130.0
        _sprite.texture = SpriteDB.texture(tex_name)
        _sprite.modulate = Color.WHITE
        _sprite.scale = Vector2(1.5, 1.5)
        _sprite.rotation = 0.0
        _ring.visible = ptype == "chest"
        _ring.modulate = Color("#f7d154")
        _ring.scale = Vector2(1.4, 1.4)
        Pools.activate(self)
        set_process(true)

func _process(delta: float) -> void:
        if not active:
                return
        _t += delta
        _sprite.position.y = -4 + sin(_t * 3.0 + _phase) * 2.0
        if ptype == "chest":
                _ring.scale = Vector2(1.4, 1.4) * (1.0 + absf(sin(_t * 2.5)) * 0.25)
                _sprite.rotation = sin(_t * 2.0) * 0.08
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        var dist: float = player.position.distance_to(position)
        if ptype != "chest":
                if dist < player.magnet_radius():
                        _fly_speed = minf(_fly_speed + 900.0 * delta, 480.0)
                        var dir: Vector2 = (player.position - position) / maxf(dist, 0.001)
                        position += dir * _fly_speed * delta
                if dist < 14.0:
                        collect()
        else:
                if dist < 20.0:
                        collect()

func collect() -> void:
        if not active:
                return
        active = false
        match ptype:
                "gem":
                        GameManager.add_xp(value)
                        EventBus.sfx_requested.emit("pickup")
                        FX.I.hit_burst(position, Color("#7ec4e8"))
                "coin":
                        GameManager.add_run_coin(1)
                        EventBus.sfx_requested.emit("coin")
                        FX.I.hit_burst(position, Color("#f7d154"))
                "chest":
                        EventBus.sfx_requested.emit("chest")
                        EventBus.chest_picked.emit()
                        FX.I.flash_light(position, Color("#f7d154"), 1.5)
        Pools.release("pickup_" + ptype, self)
