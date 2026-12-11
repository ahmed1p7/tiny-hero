class_name Player
extends CharacterBody2D
## Player - movement, auto attack via ability nodes, HP, ultimate, squash & stretch.

const ABILITY_SCRIPTS := {
        "sword": "res://scripts/abilities/sword.gd", "sword_ev": "res://scripts/abilities/sword.gd",
        "fireball": "res://scripts/abilities/fireball.gd", "fireball_ev": "res://scripts/abilities/fireball.gd",
        "arrows": "res://scripts/abilities/arrows.gd", "arrows_ev": "res://scripts/abilities/arrows.gd",
        "lightning": "res://scripts/abilities/lightning.gd", "lightning_ev": "res://scripts/abilities/lightning.gd",
        "orbit": "res://scripts/abilities/orbit.gd", "orbit_ev": "res://scripts/abilities/orbit.gd",
        "axe": "res://scripts/abilities/axe.gd", "axe_ev": "res://scripts/abilities/axe.gd",
        "ice": "res://scripts/abilities/ice.gd", "ice_ev": "res://scripts/abilities/ice.gd",
        "poison": "res://scripts/abilities/poison.gd", "poison_ev": "res://scripts/abilities/poison.gd",
}

var hp: float = 100.0
var iframe: float = 0.0
var facing: int = 1
var ult_timer: float = 0.0
var dead: bool = false
## 0 = day, 1 = deep night; the world drives it, the hero light brightens.
var night_light: float = 0.0

static var BOUNDS := Rect2(80, 80, MapGen.WORLD_SIZE - 160, MapGen.WORLD_SIZE - 160)

var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _light: PointLight2D
var _abilities: Node2D
var _ultimate: Node2D
var _attack_anim_time: float = 0.0
var _hurt_anim_time: float = 0.0
var _bob_time: float = 0.0
var _base_scale := Vector2(2, 2)

func _ready() -> void:
        print("[T] player: ready")
        add_to_group("player")
        var sheet: String = GameManager.character.sheet if GameManager.character != null else "knight"
        _sprite = AnimatedSprite2D.new()
        _sprite.sprite_frames = SpriteDB.frames(sheet)
        _sprite.scale = _base_scale
        _sprite.position = Vector2(0, -22)
        add_child(_sprite)
        _sprite.play("idle")
        _shadow = Sprite2D.new()
        _shadow.texture = SpriteDB.texture("vfx_shadow")
        _shadow.position = Vector2(0, 6)
        _shadow.scale = Vector2(1.4, 0.8)
        add_child(_shadow)
        var shape := CollisionShape2D.new()
        var circle := CircleShape2D.new()
        circle.radius = 6.0
        shape.shape = circle
        add_child(shape)
        _light = PointLight2D.new()
        _light.texture = SpriteDB.texture("light_gradient")
        _light.texture_scale = 1.4
        _light.energy = 0.75
        _light.color = Color("#ffdf9e")
        _light.position = Vector2(0, -8)
        add_child(_light)
        _abilities = Node2D.new()
        _abilities.name = "Abilities"
        add_child(_abilities)
        var ult_script: GDScript = load("res://scripts/abilities/ultimate.gd")
        _ultimate = ult_script.new()
        _ultimate.name = "Ultimate"
        add_child(_ultimate)
        hp = float(GameManager.stats.get("max_hp", 100.0)) if GameManager.run_active else 100.0
        ult_timer = 0.0
        dead = false
        EventBus.ability_granted.connect(_on_ability_granted)
        EventBus.evolution_occurred.connect(_on_evolution)
        EventBus.stats_changed.connect(_on_stats_changed)
        _sync_abilities()
        EventBus.hp_changed.emit(hp, max_hp())

func max_hp() -> float:
        return float(GameManager.stats.get("max_hp", 100.0))

func speed() -> float:
        return float(GameManager.stats.get("speed", 90.0))

func magnet_radius() -> float:
        return float(GameManager.stats.get("magnet", 42.0))

func _physics_process(delta: float) -> void:
        if dead or not GameManager.run_active:
                return
        iframe = maxf(0.0, iframe - delta)
        ult_timer = maxf(0.0, ult_timer - delta)
        var regen: float = float(GameManager.stats.get("regen", 0.0))
        if regen > 0.0 and hp < max_hp():
                hp = minf(max_hp(), hp + regen * delta)
                EventBus.hp_changed.emit(hp, max_hp())
        var v: Vector2 = GameManager.move_vector
        if v == Vector2.ZERO:
                v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
        velocity = v * speed()
        var moving: bool = v != Vector2.ZERO
        if moving:
                move_and_slide()
                position = position.clamp(BOUNDS.position, BOUNDS.position + BOUNDS.size)
                if absf(v.x) > 0.05:
                        facing = 1 if v.x > 0.0 else -1
                _sprite.flip_h = facing < 0
        if _hurt_anim_time > 0.0:
                _hurt_anim_time -= delta
        elif _attack_anim_time > 0.0:
                _attack_anim_time -= delta
        else:
                _sprite.play("walk" if moving else "idle")
        _bob_time += delta * (10.0 if moving else 4.0)
        _sprite.scale = _base_scale * Vector2(1.0 + sin(_bob_time) * 0.02, 1.0 - sin(_bob_time) * 0.03)
        _light.energy = (0.75 + night_light * 1.1) + sin(_bob_time * 0.7) * 0.08

func take_hit(dmg: float) -> void:
        if dead or iframe > 0.0 or not GameManager.run_active:
                return
        hp -= dmg
        iframe = 0.6
        EventBus.hp_changed.emit(hp, max_hp())
        EventBus.sfx_requested.emit("hurt")
        EventBus.shake_requested.emit(3.0)
        FX.I.hit_burst(position + Vector2(0, -8), Color("#d94a4a"))
        _sprite.modulate = Color(2.2, 0.35, 0.35, 1)
        var tw := _sprite.create_tween()
        tw.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
        FX.squash(_sprite, _base_scale, 1.3, 0.75, 0.15)
        _sprite.play("hurt")
        _hurt_anim_time = 0.25
        if hp <= 0.0:
                _die()

func heal(v: float) -> void:
        if dead:
                return
        hp = minf(max_hp(), hp + v)
        EventBus.hp_changed.emit(hp, max_hp())

func _die() -> void:
        if dead:
                return
        dead = true
        _sprite.play("idle")
        _sprite.modulate = Color(0.4, 0.4, 0.4, 1)
        EventBus.sfx_requested.emit("die")
        EventBus.shake_requested.emit(6.0)
        FX.I.death_burst(position, Color("#f2c9a0"))
        GameManager.end_run(false)

func play_attack_anim() -> void:
        _sprite.play("attack")
        _attack_anim_time = 0.3

func try_ultimate() -> bool:
        if dead or ult_timer > 0.0 or not GameManager.run_active:
                return false
        _ultimate.fire(GameManager.character.ultimate_id)
        ult_timer = 20.0
        return true

func ultimate_ready() -> bool:
        return ult_timer <= 0.0

func ultimate_progress() -> float:
        return 1.0 - clampf(ult_timer / 20.0, 0.0, 1.0)

# ---------- ability nodes ----------

func _on_ability_granted(_id: String, _lv: int) -> void:
        _sync_abilities()

func _on_evolution(_new_id: String) -> void:
        _sync_abilities()

func _on_stats_changed() -> void:
        if not dead:
                EventBus.hp_changed.emit(hp, max_hp())

func _sync_abilities() -> void:
        var have: Dictionary = {}
        for c in _abilities.get_children():
                have[c.name] = c
        for id in GameManager.abilities.keys():
                var a: AbilityData = DB.abilities[id]
                if a.kind != "active" or not ABILITY_SCRIPTS.has(id):
                        continue
                if have.has(id):
                        (have[id] as Node).call("set_level", int(GameManager.abilities[id]))
                else:
                        var node: Node = load(ABILITY_SCRIPTS[id]).new()
                        node.name = id
                        node.set("data", a)
                        node.set("level", int(GameManager.abilities[id]))
                        _abilities.add_child(node)
        for id in have.keys():
                if not GameManager.abilities.has(id):
                        have[id].queue_free()
