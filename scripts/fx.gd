class_name FX
extends Node
## FX - pooled damage numbers, hit/death particle bursts, light flashes, squash & stretch.
## Instantiated once by World. Access statically via FX.I.

static var I: FX

var _numbers: Array = []
var _number_idx: int = 0
var _bursts: Array = []
var _burst_idx: int = 0
var _lights: Array = []
var _light_idx: int = 0

func _ready() -> void:
	I = self
	_build()

func _build() -> void:
	for i in range(30):
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color("#2b2340"))
		l.add_theme_constant_override("outline_size", 3)
		l.z_index = 50
		add_child(l)
		l.visible = false
		_numbers.append(l)
	for i in range(16):
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 1.0
		p.spread = 180.0
		p.gravity = Vector2(0, 160)
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 130.0
		p.scale_amount_min = 1.6
		p.scale_amount_max = 3.2
		p.lifetime = 0.45
		p.lifetime_randomness = 0.3
		p.z_index = 40
		add_child(p)
		_bursts.append(p)
	for i in range(4):
		var li := PointLight2D.new()
		li.texture = SpriteDB.texture("light_gradient")
		li.energy = 0.0
		li.texture_scale = 2.0
		li.z_index = 45
		add_child(li)
		_lights.append(li)

# ---------- damage numbers ----------

func damage_number(pos: Vector2, amount: int, crit: bool) -> void:
	var l: Label = _numbers[_number_idx]
	_number_idx = (_number_idx + 1) % _numbers.size()
	l.text = str(amount)
	l.position = pos + Vector2(randf_range(-8, 8), -14)
	l.scale = Vector2.ONE
	if crit:
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color("#f7d154"))
	else:
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", Color.WHITE)
	l.visible = true
	l.modulate = Color(1, 1, 1, 1)
	var tw := l.create_tween()
	tw.set_parallel(true)
	if crit:
		tw.tween_property(l, "scale", Vector2(1.6, 1.6), 0.12)
	tw.tween_property(l, "position:y", l.position.y - 26.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.15)
	tw.chain().tween_callback(func(): l.visible = false)

# ---------- particle bursts ----------

func hit_burst(pos: Vector2, color: Color) -> void:
	_burst_at(pos, color, 8, 70.0)

func death_burst(pos: Vector2, color: Color) -> void:
	_burst_at(pos, color, 16, 120.0)
	flash_light(pos, color * Color(1, 0.8, 0.6), 0.8)

func _burst_at(pos: Vector2, color: Color, amount: int, vel: float) -> void:
	var p: CPUParticles2D = _bursts[_burst_idx]
	_burst_idx = (_burst_idx + 1) % _bursts.size()
	p.amount = amount
	p.initial_velocity_max = vel
	p.position = pos
	p.self_modulate = color
	p.texture = SpriteDB.texture("vfx_spark")
	if p.texture == null:
		return
	p.restart()
	p.emitting = true

# ---------- light flash ----------

func flash_light(pos: Vector2, color: Color, energy: float) -> void:
	var li: PointLight2D = _lights[_light_idx]
	_light_idx = (_light_idx + 1) % _lights.size()
	li.position = pos
	li.color = color
	li.energy = energy
	li.texture_scale = 2.0
	var tw := li.create_tween()
	tw.tween_property(li, "energy", 0.0, 0.3)

# ---------- squash & stretch ----------

static func squash(node: Node2D, base: Vector2, sx: float, sy: float, dur: float = 0.18) -> void:
	node.scale = base * Vector2(sx, sy)
	var tw := node.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", base, dur)

static func pop_in(node: Node2D, base: Vector2) -> void:
	node.scale = Vector2(0.01, 0.01)
	var tw := node.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", base, 0.22)

# ---------- camera / time feel ----------

func shake(strength: float) -> void:
	EventBus.shake_requested.emit(strength)

func hit_stop(duration: float = 0.05) -> void:
	EventBus.hit_stop_requested.emit(duration)
