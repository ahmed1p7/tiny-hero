extends CanvasLayer
## HUD: bars, gold/gems, minimap, virtual joystick + action buttons, toasts, boss bar.
## Landscape 640x360 layout. All decorative overlays use MOUSE_FILTER_IGNORE
## so touches reach the action buttons underneath them.

const VW := 640
const VH := 360

var hp_bar: ColorRect = null
var hp_back: ColorRect = null
var armor_bar: ColorRect = null
var energy_bar: ColorRect = null
var gold_lbl: Label = null
var gem_lbl: Label = null
var toast_lbl: Label = null
var boss_bar: ColorRect = null
var boss_back: ColorRect = null
var boss_lbl: Label = null
var weapon_icon: TextureRect = null
var weapon_rarity: TextureRect = null
var minimap_root: Control = null
var skill_btn: Control = null
var skill_cd_overlay: ColorRect = null
var joy_base: Control = null
var joy_knob: Control = null
var _joy_touch: int = -1
var _joy_center := Vector2.ZERO
var _font: Font = null

func _ready() -> void:
	add_to_group("hud")
	layer = 50
	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic-Regular.ttf"):
		_font = load("res://assets/fonts/NotoSansArabic-Regular.ttf")
	_build()
	EventBus.hp_changed.connect(_on_hp)
	EventBus.energy_changed.connect(_on_energy)
	EventBus.gold_changed.connect(_on_gold)
	EventBus.toast_requested.connect(_toast)
	EventBus.minimap_dirty.connect(_build_minimap)
	EventBus.skill_cd_changed.connect(_on_skill_cd)
	EventBus.weapon_changed.connect(func(_w): _update_weapon())

# ---------------------------------------------------------------- build
func _lbl(text: String, size: int, pos: Vector2, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if _font != null:
		l.add_theme_font_override("font", _font)
	add_child(l)
	return l

func _bar(x: float, y: float, w: float, h: float, col: Color) -> ColorRect:
	var back := ColorRect.new()
	back.position = Vector2(x, y)
	back.size = Vector2(w, h)
	back.color = Color(0.12, 0.09, 0.16, 0.9)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var fill := ColorRect.new()
	fill.position = Vector2(x + 1, y + 1)
	fill.size = Vector2(w - 2, h - 2)
	fill.color = col
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	return fill

func _build() -> void:
	# bars (top-left)
	hp_bar = _bar(6, 6, 92, 8, Color(0.9, 0.25, 0.3))
	armor_bar = _bar(6, 17, 60, 6, Color(0.35, 0.6, 0.95))
	energy_bar = _bar(6, 26, 76, 6, Color(0.4, 0.85, 0.5))
	# gold & gems (top-right)
	gold_lbl = _lbl("0", 11, Vector2(566, 6), Color(1, 0.85, 0.4))
	var coin := TextureRect.new()
	coin.texture = SpriteDB.icon_tex("coin")
	coin.position = Vector2(548, 5)
	coin.scale = Vector2(0.8, 0.8)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coin)
	gem_lbl = _lbl("0", 11, Vector2(618, 6), Color(0.5, 0.95, 1))
	var gem := TextureRect.new()
	gem.texture = SpriteDB.icon_tex("gem")
	gem.position = Vector2(600, 5)
	gem.scale = Vector2(0.8, 0.8)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gem)
	# weapon slot (top-left, under bars)
	weapon_rarity = TextureRect.new()
	weapon_rarity.texture = SpriteDB.ui_tex(0, 4, 28, 28)
	weapon_rarity.position = Vector2(8, 34)
	weapon_rarity.scale = Vector2(0.9, 0.9)
	weapon_rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(weapon_rarity)
	weapon_icon = TextureRect.new()
	weapon_icon.position = Vector2(11, 37)
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(weapon_icon)
	# boss bar (top-center)
	boss_back = _bar(200, 40, 240, 8, Color(0, 0, 0, 0))
	boss_bar = ColorRect.new()
	boss_bar.color = Color(0.95, 0.3, 0.3)
	boss_bar.position = Vector2(201, 41)
	boss_bar.size = Vector2(238, 6)
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_bar)
	boss_lbl = _lbl("", 10, Vector2(200, 52), Color(1, 0.6, 0.6))
	boss_back.visible = false
	boss_bar.visible = false
	boss_lbl.visible = false
	# toast (center)
	toast_lbl = _lbl("", 12, Vector2(170, 74))
	toast_lbl.size = Vector2(300, 30)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.modulate.a = 0.0
	# minimap (top-right, under gold)
	minimap_root = Control.new()
	minimap_root.position = Vector2(560, 54)
	minimap_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(minimap_root)
	# joystick (bottom-left)
	joy_base = Control.new()
	joy_base.position = Vector2(80, 278)
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jb := TextureRect.new()
	jb.texture = SpriteDB.ui_tex(0, 2, 96, 96, 0, 0)
	jb.position = Vector2(-48, -48)
	jb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.add_child(jb)
	joy_knob = Control.new()
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.add_child(joy_knob)
	var kb := TextureRect.new()
	kb.texture = SpriteDB.ui_tex(4, 2, 40, 40)
	kb.position = Vector2(-20, -20)
	kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.add_child(kb)
	add_child(joy_base)
	# action buttons (bottom-right)
	_make_button("attack", Vector2(556, 250), 62, Color(1, 1, 1, 0.25), SpriteDB.weapon_tex(0))
	_make_button("skill", Vector2(494, 292), 48, Color(0.5, 0.8, 1, 0.3), SpriteDB.ui_tex(6, 4, 24, 24))
	_make_button("roll", Vector2(490, 232), 44, Color(1, 0.8, 0.4, 0.3), SpriteDB.fx_row1(4))
	skill_cd_overlay = ColorRect.new()
	skill_cd_overlay.color = Color(0, 0, 0, 0.6)
	skill_cd_overlay.size = Vector2(48, 48)
	skill_cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_cd_overlay.visible = false
	if skill_btn != null:
		skill_btn.add_child(skill_cd_overlay)
	_build_minimap()

func _make_button(action: String, pos: Vector2, radius: float, tint: Color, icon_tex: Texture2D) -> void:
	var btn := Control.new()
	btn.position = pos
	btn.size = Vector2(radius, radius)
	btn.custom_minimum_size = Vector2(radius, radius)
	btn.add_to_group("touch_btn")
	btn.set_meta("action", action)
	var bg := ColorRect.new()
	bg.color = tint
	bg.size = Vector2(radius, radius)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bg)
	var ic := TextureRect.new()
	ic.texture = icon_tex
	ic.position = Vector2(radius / 2 - 12, radius / 2 - 12)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(ic)
	btn.gui_input.connect(func(ev): _btn_input(action, ev, btn))
	add_child(btn)
	match action:
		"skill":
			skill_btn = btn
		"attack":
			pass
		"roll":
			pass

var _attack_latch := false

func _btn_input(action: String, ev: InputEvent, btn: Control) -> void:
	if ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
		var pressed := ev.is_pressed()
		match action:
			"attack":
				if pressed != _attack_latch:
					_attack_latch = pressed
					Input.action_press("fire") if pressed else Input.action_release("fire")
			"roll":
				if pressed:
					Input.action_press("roll")
					await get_tree().process_frame
					Input.action_release("roll")
			"skill":
				if pressed:
					Input.action_press("skill")
					await get_tree().process_frame
					Input.action_release("skill")

# ---------------------------------------------------------------- joystick input
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		# bottom-left quadrant of the landscape screen is the joystick area
		if t.position.x < 320 and t.position.y > 180:
			if t.pressed and _joy_touch == -1:
				_joy_touch = t.index
				_joy_center = t.position
				joy_base.position = t.position
			elif not t.pressed and t.index == _joy_touch:
				_joy_touch = -1
				GameManager.move_vector = Vector2.ZERO
				joy_knob.position = Vector2.ZERO
		elif not t.pressed and t.index == _joy_touch:
			_joy_touch = -1
			GameManager.move_vector = Vector2.ZERO
			joy_knob.position = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_touch:
			var rel := d.position - _joy_center
			if rel.length() > 46.0:
				rel = rel.normalized() * 46.0
			joy_knob.position = rel
			GameManager.move_vector = rel / 46.0
	# keyboard fallback (desktop testing)
	if event is InputEventKey and event.pressed:
		GameManager.move_vector = Input.get_vector("move_left", "move_right", "move_up", "move_down")

# ---------------------------------------------------------------- updates
func _on_hp(hp: float, max_hp: float, armor: float) -> void:
	hp_bar.size.x = 90.0 * clampf(hp / maxf(1, max_hp), 0, 1)
	armor_bar.size.x = 58.0 * clampf(armor / 6.0, 0, 1)
	# boss bar
	var boss := get_tree().get_first_node_in_group("boss") if is_inside_tree() else null
	if boss != null and is_instance_valid(boss):
		boss_back.visible = true
		boss_bar.visible = true
		boss_lbl.visible = true
		boss_bar.size.x = 238.0 * clampf(float(boss.hp) / float(boss.max_hp), 0, 1)
		boss_lbl.text = str(DB.boss_by_id(str(boss.data.get("id", ""))).get("name", ["", ""])[DB.lang_idx()])

func _on_energy(v: float, vmax: float) -> void:
	energy_bar.size.x = 74.0 * clampf(v / maxf(1, vmax), 0, 1)

func _on_gold(v: int) -> void:
	gold_lbl.text = str(v)
	gem_lbl.text = str(GameManager.run_gems + SaveManager.gems())

func _on_skill_cd(ratio: float) -> void:
	skill_cd_overlay.visible = ratio < 1.0
	skill_cd_overlay.size.y = 48.0 * (1.0 - ratio)

func _toast(text: String) -> void:
	toast_lbl.text = text
	toast_lbl.modulate.a = 1.0
	var tw := toast_lbl.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(toast_lbl, "modulate:a", 0.0, 0.5)

func _update_weapon() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null or p.weapon.is_empty():
		weapon_icon.texture = null
		return
	weapon_icon.texture = SpriteDB.weapon_tex(int(p.weapon["fx"]))
	weapon_icon.scale = Vector2(1.6, 1.6)
	weapon_rarity.texture = SpriteDB.ui_tex(int(p.weapon["rarity"]), 4, 28, 28)

# ---------------------------------------------------------------- minimap
func _build_minimap() -> void:
	for c in minimap_root.get_children():
		c.queue_free()
	var game := _game()
	if game == null or game.floor_data.is_empty() or game.current_room == null:
		return
	var rooms: Array = game.floor_data["rooms"]
	var cur: Dictionary = game.current_room.room_data
	# grid bounds
	var minx := 99
	var maxx := -99
	var miny := 99
	var maxy := -99
	for r in rooms:
		minx = mini(minx, r["gx"]); maxx = maxi(maxx, r["gx"])
		miny = mini(miny, r["gy"]); maxy = maxi(maxy, r["gy"])
	var w := maxx - minx + 1
	var h := maxy - miny + 1
	# anchored top-right (below the gold/gems row)
	minimap_root.position = Vector2(640 - w * 15 - 8, 54)
	for r in rooms:
		var sq := ColorRect.new()
		var col := Color(0.16, 0.13, 0.22, 0.85)         # unvisited
		if r.get("visited", false) or r["id"] == cur["id"]:
			col = Color(0.35, 0.3, 0.45)
		if r["kind"] == "boss":
			col = Color(0.55, 0.15, 0.2) if not r.get("visited", false) else Color(0.8, 0.25, 0.3)
		if r["kind"] == "shop":
			col = Color(0.2, 0.45, 0.25)
		if r["id"] == cur["id"]:
			col = Color(1.0, 0.8, 0.25)
		sq.color = col
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sq.position = Vector2((r["gx"] - minx) * 15, (r["gy"] - miny) * 15)
		sq.size = Vector2(12, 12)
		minimap_root.add_child(sq)

func _game() -> Node2D:
	return get_parent() as Node2D
