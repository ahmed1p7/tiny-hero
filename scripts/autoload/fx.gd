extends Node
## FX autoload - game feel: hit-stop, screen shake, damage numbers, pixel shatter.
## World effects are added under a "FXLayer" CanvasLayer-owned Node2D set by the scene.

var world_layer: Node2D = null   # set by game scene
var _shake: float = 0.0
var _hitstop_left: float = 0.0
var _dmg_font: Font = null

func _ready() -> void:
	EventBus.shake_requested.connect(func(a): _shake = maxf(_shake, a))
	EventBus.hitstop_requested.connect(func(d): _hitstop_left = maxf(_hitstop_left, d))
	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic-Regular.ttf"):
		_dmg_font = load("res://assets/fonts/NotoSansArabic-Regular.ttf")

func _process(delta: float) -> void:
	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		Engine.time_scale = 0.05
		if _hitstop_left <= 0.0:
			Engine.time_scale = 1.0
	_shake = maxf(0.0, _shake - 14.0 * delta)

func camera_shake_amount() -> float:
	return _shake

# ---------------------------------------------------------------- damage numbers
func damage_number(world_pos: Vector2, amount: float, crit: bool = false, col: Color = Color.WHITE) -> void:
	if world_layer == null:
		return
	var lbl := Label.new()
	lbl.text = str(int(round(amount)))
	lbl.z_index = 90
	lbl.add_theme_font_size_override("font_size", 10 if not crit else 13)
	lbl.add_theme_color_override("font_color", col)
	if crit:
		lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		lbl.text += "!"
	if _dmg_font != null:
		lbl.add_theme_font_override("font", _dmg_font)
	lbl.position = world_pos + Vector2(-8, -18)
	world_layer.add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 16.0, 0.45)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)

func toast(text: String) -> void:
	EventBus.toast_requested.emit(text)

# ---------------------------------------------------------------- pixel shatter
func shatter(world_pos: Vector2, col: Color, count: int = 8, spread: float = 30.0) -> void:
	if world_layer == null:
		return
	for i in range(count):
		var r := ColorRect.new()
		r.color = col
		r.size = Vector2(3, 3)
		r.position = world_pos
		r.z_index = 60
		world_layer.add_child(r)
		var ang := randf_range(0.0, TAU)
		var dst := world_pos + Vector2(cos(ang), sin(ang)) * randf_range(10.0, spread)
		var tw := r.create_tween()
		tw.set_parallel(true)
		tw.tween_property(r, "position", dst, randf_range(0.3, 0.55))
		tw.tween_property(r, "modulate:a", 0.0, 0.55)
		tw.chain().tween_callback(r.queue_free)

func burst(world_pos: Vector2, col: Color, radius: float = 14.0) -> void:
	if world_layer == null:
		return
	var ring := Sprite2D.new()
	ring.texture = SpriteDB.fx_row2(2)   # warn ring
	ring.position = world_pos
	ring.modulate = col
	ring.scale = Vector2(0.3, 0.3)
	ring.z_index = 70
	world_layer.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(radius / 14.0, radius / 14.0), 0.22)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ring.queue_free)

func explosion(world_pos: Vector2) -> void:
	if world_layer == null:
		return
	var s := Sprite2D.new()
	s.texture = SpriteDB.fx_row2(0)
	s.position = world_pos
	s.z_index = 70
	world_layer.add_child(s)
	var tw := s.create_tween()
	for i in range(5):
		tw.tween_callback(func(): s.texture = SpriteDB.fx_row2(mini(i, 4)))
		tw.tween_interval(0.05)
	tw.tween_callback(s.queue_free)
	EventBus.shake_requested.emit(2.5)

# ---------------------------------------------------------------- hit flash
func flash(node: CanvasItem, col: Color = Color(3, 3, 3)) -> void:
	var orig := node.modulate
	node.modulate = col
	var tw := node.create_tween()
	tw.tween_property(node, "modulate", orig, 0.12)

func squash(node: Node2D, base: Vector2, sx: float, sy: float, time: float) -> void:
	node.scale = base * Vector2(sx, sy)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", base, time)
