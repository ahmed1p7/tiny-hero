extends CharacterBody2D
class_name Player
## Chaos Stone hero: joystick move, auto-aim fire, roll (i-frames), skill, hp/armor/energy.

signal died(pid: String)

const TILE := 32

var pid: String = "p1"                      # net player id
var is_local: bool = true
var hp: float = 100.0
var armor_block: float = 0.0
var energy: float = 100.0
var energy_max: float = 100.0
var dead: bool = false
var downed: bool = false                    # co-op: awaiting revive
var facing: int = 1
var iframe: float = 0.0
var roll_time: float = 0.0
var skill_cd_left: float = 0.0
var contact_cd: float = 0.0
var walk_rect: Rect2 = Rect2(-150, -150, 300, 300)   # walkable area (room sets it)
var weapon: Dictionary = {}                  # scaled weapon dict; empty = fists
var _fire_cd: float = 0.0
var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _bob_time: float = 0.0
var _base_scale: Vector2 = Vector2(2.0, 2.0)
var _down_revive_progress: float = 0.0
var _auto_revive_t: float = 0.0
var remote_target: Vector2 = Vector2.ZERO    # for net players


func _ready() -> void:
	add_to_group("player")
	# Physics presence: door / chest / shop / fountain zones are Area2D bodies,
	# so the player needs a collision shape for their body_entered signals
	# to fire at all. Without it no door ever opens (all combat stays manual
	# distance checks and is unaffected).
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	col.shape = circle
	add_child(col)
	var char_data: Dictionary = GameManager.hero_data()
	# net players use their own char id
	var cd := char_data
	if not is_local and NetManager_char() != "":
		cd = DB.char_by_id(NetManager_char())
	hp = ContentCharacters.max_hp(cd, SaveManager.char_level(cd["id"]))
	armor_block = ContentCharacters.armor(cd, SaveManager.char_level(cd["id"]))
	energy_max = 100.0 + 10.0 * (SaveManager.char_level(cd["id"]) - 1)
	energy = energy_max
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteDB.frames(cd["sheet"])
	_sprite.animation = "idle"
	_sprite.play()
	_sprite.position = Vector2(0, -14)
	add_child(_sprite)
	_shadow = Sprite2D.new()
	_shadow.texture = SpriteDB.fx_row2(2)
	_shadow.modulate = Color(0, 0, 0, 0.4)
	_shadow.scale = Vector2(0.9, 0.35)
	_shadow.position = Vector2(0, -1)
	add_child(_shadow)
	_sprite.scale = _base_scale
	var comp := WeaponCore.new()
	comp.name = "WeaponComp"
	add_child(comp)
	comp.setup(self)
	z_index = 10

## Net override hook (set by game.gd for remote players).
var _net_char: String = ""
func NetManager_char() -> String:
	return _net_char

func give_weapon(w: Dictionary) -> void:
	weapon = w
	EventBus.weapon_changed.emit(w)

func _physics_process(delta: float) -> void:
	if dead:
		return
	if downed:
		_down_revive_progress += delta
		if _down_revive_progress > 25.0 and Net.is_host():
			_die_final()
		return
	# control source: local input or net input
	var mv := Vector2.ZERO
	var fire_now := false
	var roll_now := false
	var skill_now := false
	if is_local:
		mv = GameManager.move_vector
		if mv == Vector2.ZERO:
			mv = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		fire_now = Input.is_action_pressed("fire")
		roll_now = Input.is_action_just_pressed("roll")
		skill_now = Input.is_action_just_pressed("skill")
	else:
		mv = _remote_mv
		fire_now = _remote_fire
		roll_now = _remote_roll
		skill_now = _remote_skill
	if not GameManager.run_active:
		mv = Vector2.ZERO
	# roll state
	if roll_time > 0.0:
		roll_time -= delta
		velocity = _roll_dir * (speed_stat() * 2.3)
		move_and_slide()
		position = position.clamp(walk_rect.position, walk_rect.end)
		_roll_spin(delta)
		if roll_time <= 0.0:
			_sprite.rotation = 0
			_sprite.scale = _base_scale
			FX.squash(_sprite, _base_scale, 0.8, 1.2, 0.12)
		return
	iframes_tick(delta)
	# movement
	velocity = mv * speed_stat()
	var moving: bool = mv.length() > 0.1
	if moving:
		move_and_slide()
		position = position.clamp(walk_rect.position, walk_rect.end)
		if absf(mv.x) > 0.05:
			facing = 1 if mv.x > 0 else -1
			_sprite.flip_h = facing < 0
	# energy regen
	energy = minf(energy_max, energy + float(GameManager.hero_data()["energy_regen"]) * delta)
	EventBus.energy_changed.emit(energy, energy_max)
	# skill
	if skill_cd_left > 0.0:
		skill_cd_left -= delta
		EventBus.skill_cd_changed.emit(1.0 - skill_cd_left / maxf(0.01, GameManager.skill_cd()))
	if skill_now and skill_cd_left <= 0.0 and not dead:
		use_skill()
	# fire
	_fire_cd -= delta
	if fire_now and _fire_cd <= 0.0:
		WeaponComp_fire()
	# anim
	_anim(moving, delta)
	EventBus.hp_changed.emit(hp, maxf(1, hp + armor_left()), armor_left())

# ---------------------------------------------------------------- input mirror (net)
var _remote_mv := Vector2.ZERO
var _remote_fire := false
var _remote_roll := false
var _remote_skill := false

func apply_remote_input(mv: Vector2, fire: bool, roll: bool, skill: bool) -> void:
	_remote_mv = mv
	_remote_fire = fire
	if roll and not _remote_roll:
		_remote_roll = true
	else:
		_remote_roll = false
	_remote_skill = skill if skill and not _skill_latch else false
	_skill_latch = skill

var _skill_latch := false

# ---------------------------------------------------------------- combat
func speed_stat() -> float:
	return float(GameManager.hero_data()["speed"])

func armor_left() -> float:
	return maxf(0.0, armor_block)

func iframes_tick(delta: float) -> void:
	if iframe > 0.0:
		iframe -= delta

func start_roll() -> void:
	if roll_time > 0.0 or dead or downed:
		return
	roll_time = 0.38
	iframe = 0.5
	_roll_dir = GameManager.move_vector
	if _roll_dir == Vector2.ZERO:
		_roll_dir = Vector2(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	if _roll_dir == Vector2.ZERO:
		_roll_dir = Vector2(facing, 0)
	_roll_dir = _roll_dir.normalized()
	iframe_tick_hud()
	EventBus.sfx_requested.emit("roll")
	_sprite.play("roll")

var _roll_dir := Vector2.RIGHT
func _roll_spin(delta: float) -> void:
	_sprite.rotation += 12.0 * delta * (1 if facing > 0 else -1)

func iframe_tick_hud() -> void:
	pass

func WeaponComp_fire() -> void:
	# delegates to the weapon component child (added in _ready)
	var comp := get_node_or_null("WeaponComp") as Node
	if comp != null:
		comp.try_fire()

func use_skill() -> void:
	skill_cd_left = GameManager.skill_cd()
	EventBus.sfx_requested.emit("skill_cast")
	var comp := get_node_or_null("WeaponComp") as Node
	if comp != null:
		comp.cast_skill()

func take_hit(dmg: float, from: Vector2 = Vector2.ZERO) -> void:
	if dead or downed or iframe > 0.0 or roll_time > 0.0:
		return
	var real := maxf(1.0, dmg - armor_left())
	armor_block = maxf(0.0, armor_block - dmg) if armor_block > 0 else armor_block
	hp -= real
	iframe = 0.45
	EventBus.sfx_requested.emit("player_hurt")
	EventBus.shake_requested.emit(3.0)
	FX.damage_number(position + Vector2(0, -10), real, false, Color(1, 0.5, 0.5))
	FX.flash(_sprite, Color(2.5, 0.6, 0.6))
	if hp <= 0.0:
		hp = 0.0
		if Net.player_count() > 1 and Net.is_host():
			downed = true
			_auto_revive_t = 0.0
			EventBus.sfx_requested.emit("player_die")
			EventBus.toast_requested.emit(DB.l("ally_down"))
			_sprite.play("dead")
			died.emit(pid)
		else:
			_die_final()

func revive() -> void:
	downed = false
	hp = maxf(20.0, GameManager.max_hp() * 0.4)
	armor_block = GameManager.hero_armor()
	iframe = 2.0
	_sprite.play("idle")
	EventBus.sfx_requested.emit("revive")
	FX.burst(position, Color(0.5, 1, 0.7), 20)

func _die_final() -> void:
	dead = true
	_sprite.play("dead")
	died.emit(pid)
	if Net.is_host():
		GameManager.run_active = false
		GameManager.end_run(false)

func heal(v: float) -> void:
	if dead:
		return
	hp = minf(GameManager.max_hp(), hp + v)
	EventBus.sfx_requested.emit("heal")
	FX.burst(position, Color(0.6, 1, 0.6), 12)

func add_energy(v: float) -> void:
	energy = minf(energy_max, energy + v)

# ---------------------------------------------------------------- anim
func _anim(moving: bool, delta: float) -> void:
	_bob_time += delta * (10.0 if moving else 4.0)
	if _hurt_latch > 0.0:
		_hurt_latch -= delta
		if _hurt_latch <= 0.0:
			_sprite.play("walk" if moving else "idle")
		return
	var want := "roll"
	if roll_time <= 0.0:
		want = "walk" if moving else "idle"
	if _sprite.animation != want:
		_sprite.play(want)

var _hurt_latch := 0.0
