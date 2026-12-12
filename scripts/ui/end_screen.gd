extends Control
## End screen: victory/defeat, gems earned, retry/menu. Landscape 640x360.
## Button overlays use MOUSE_FILTER_IGNORE so they never steal the touch.

var victory := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.09, 0.92)
	bg.size = Vector2(640, 360)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var font: Font = null
	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic-Regular.ttf"):
		font = load("res://assets/fonts/NotoSansArabic-Regular.ttf")
	var title := Label.new()
	title.text = DB.l("victory") if victory else DB.l("defeat")
	title.position = Vector2(0, 48)
	title.size = Vector2(640, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.35) if victory else Color(0.8, 0.4, 0.45))
	if font != null:
		title.add_theme_font_override("font", font)
	add_child(title)
	var stats := Label.new()
	var gems_text := "%d" % SaveManager.gems()
	stats.text = "%s: %d\n%s: %d" % [DB.l("gems_earned"), GameManager.run_gems, DB.l("gold"), GameManager.gold]
	stats.position = Vector2(0, 132)
	stats.size = Vector2(640, 60)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_font_size_override("font_size", 13)
	stats.add_theme_color_override("font_color", Color(0.5, 0.95, 1))
	if font != null:
		stats.add_theme_font_override("font", font)
	add_child(stats)
	# gem icon
	var gem := TextureRect.new()
	gem.texture = SpriteDB.icon_tex("gem")
	gem.position = Vector2(304, 86)
	gem.scale = Vector2(1.5, 1.5)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gem)
	_btn(DB.l("retry"), 190, 200, 260, func():
		GameManager.start_run(GameManager.char_id, GameManager.mode)
		get_tree().change_scene_to_file("res://scenes/game.tscn"), true)
	_btn(DB.l("menu"), 190, 256, 260, func():
		Net.reset()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))

func _btn(text: String, x: float, y: float, w: float, cb: Callable, big: bool = false) -> void:
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, y)
	b.size = Vector2(w, 44 if big else 38)
	b.add_theme_font_size_override("font_size", 14 if big else 12)
	b.style_flat = true
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.13, 0.22, 0.9)
	bg.size = b.size
	bg.z_index = -1
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	b.pressed.connect(func():
		EventBus.sfx_requested.emit("ui_click")
		cb.call())
	add_child(b)
