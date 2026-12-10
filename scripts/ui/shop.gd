class_name Shop
extends Control
## Meta shop: permanent upgrades bought with coins.

var _rows: VBoxContainer
var _coins_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.12, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.BORDER, Color(0.18, 0.13, 0.3, 0.98), 3))
	panel.custom_minimum_size = Vector2(344, 470)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var title := UITheme.title_label(DB.l("shop_title"), 20, UITheme.GOLD)
	vb.add_child(title)
	_coins_label = Label.new()
	UITheme.apply_text(_coins_label, 12, UITheme.GOLD)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_coins_label)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	vb.add_child(_rows)
	_fill()
	var back := Button.new()
	UITheme.button(back, DB.l("back"))
	back.custom_minimum_size = Vector2(200, 38)
	back.pressed.connect(queue_free)
	vb.add_child(back)
	_refresh_coins()
	UITheme.center_panel(panel)
	get_viewport().size_changed.connect(func(): UITheme.center_panel(panel))

func _refresh_coins() -> void:
	_coins_label.text = "%s: %d" % [DB.l("coins"), SaveManager.get_coins()]

func _fill() -> void:
	for c in _rows.get_children():
		c.queue_free()
	for item in DB.shop_items:
		_rows.add_child(_row(item))

func _row(item: Dictionary) -> Control:
	var lang: String = SaveManager.get_setting("language", "ar")
	var lv: int = SaveManager.shop_level(item["id"])
	var maxed: bool = lv >= item["max_level"]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.BORDER, UITheme.PANEL, 2))
	card.custom_minimum_size = Vector2(328, 62)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.texture = SpriteDB.texture(item["icon"])
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 40)
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	var name_l := Label.new()
	name_l.text = item["name_ar"] if lang == "ar" else item["name_en"]
	UITheme.apply_text(name_l, 13, UITheme.TEXT)
	col.add_child(name_l)
	var desc := Label.new()
	desc.text = item["desc_ar"] if lang == "ar" else item["desc_en"]
	UITheme.apply_text(desc, 10, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(180, 12)
	col.add_child(desc)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 3)
	col.add_child(pips)
	for i in range(item["max_level"]):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 6)
		pip.color = UITheme.GOLD if i < lv else Color("#3a2e4f")
		pips.add_child(pip)
	var buy := Button.new()
	if maxed:
		UITheme.button(buy, DB.l("full"))
		buy.disabled = true
	else:
		var cost: int = item["cost"][lv]
		UITheme.button(buy, "%d" % cost)
		buy.pressed.connect(func():
			var c: int = item["cost"][SaveManager.shop_level(item["id"])]
			if SaveManager.spend_coins(c):
				SaveManager.set_shop_level(item["id"], SaveManager.shop_level(item["id"]) + 1)
				EventBus.sfx_requested.emit("chest")
				_fill()
				_refresh_coins()
			else:
				EventBus.notify_player.emit(DB.l("not_enough")))
	buy.custom_minimum_size = Vector2(70, 40)
	row.add_child(buy)
	return card
