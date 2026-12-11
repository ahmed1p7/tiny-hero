extends Control
## Main menu: title screen, hero select, map select, links to shop & settings.
##
## Every element is placed by hand from the real viewport size (see _relayout).
## Anchors are not used on purpose: the engine rewrites the offsets of an
## anchored control when the window is resized after the first layout, which
## left the bottom panel in the middle of the screen on some devices.

var _char_id: String = "knight"
var _map_id: String = "forest"
var _panel: String = "main"
var _container: VBoxContainer
var _coins_label: Label
var _update_btn: Button = null
var _lang_btn: Button = null
var _title: Label = null
var _tag: Label = null
var _bg: ColorRect = null
var _crash_panel: PanelContainer = null
var _hero: AnimatedSprite2D = null
var _decor_nodes: Array = []
var _decor_base_y: Array = []
var _compact: bool = false
var _compact_pending: bool = false

# The title block (language button, coins, title, tagline) ends here. The
# bottom panel is placed below it and never overlaps it.
const TOP_BLOCK := 172.0
const SIDE_MARGIN := 30.0
const BOTTOM_MARGIN := 20.0

func _ready() -> void:
		print("[T] menu: ready")
		AudioManager.play_music("music_menu")
		EventBus.language_changed.connect(_rebuild)
		EventBus.notify_player.connect(_show_msg)
		UpdateChecker.update_available.connect(_on_update_available)
		UpdateChecker.check_finished.connect(_on_update_checked)
		_char_id = SaveManager.get_setting("selected_character", "knight")
		_map_id = SaveManager.get_setting("selected_map", "forest")
		_rebuild()
		UpdateChecker.check()
		get_viewport().size_changed.connect(_relayout)

func _rebuild() -> void:
		_msg_label = null
		for c in get_children():
				c.queue_free()
		await get_tree().process_frame
		_build_all()
		await get_tree().process_frame
		_relayout()

func _build_all() -> void:
		print("[T] menu: build_all")
		var insets := UITheme.safe_insets(get_viewport_rect().size)
		var top_pad := insets.x
		var bot_pad := insets.y
		# background
		_bg = ColorRect.new()
		_bg.color = Color("#2b2340")
		_bg.position = Vector2.ZERO
		_bg.size = get_viewport_rect().size
		add_child(_bg)
		_build_decor()
		# coins
		_coins_label = Label.new()
		UITheme.apply_text(_coins_label, 13, UITheme.GOLD)
		_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(_coins_label)
		_refresh_coins()
		# update button (only shown when a newer build exists)
		_update_btn = Button.new()
		UITheme.button(_update_btn, "")
		_update_btn.visible = false
		_update_btn.pressed.connect(_on_update_pressed)
		add_child(_update_btn)
		# language toggle
		_lang_btn = Button.new()
		UITheme.button(_lang_btn, "ع / EN")
		_lang_btn.pressed.connect(_toggle_lang)
		add_child(_lang_btn)
		# title + tagline
		_title = UITheme.title_label(DB.l("game_title"), 34, UITheme.GOLD)
		_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_title)
		_tag = UITheme.title_label(DB.l("tagline"), 12, UITheme.TEXT_DIM)
		add_child(_tag)
		_build_crash_banner()
		var tw := _title.create_tween()
		tw.set_loops()
		tw.tween_property(_title, "modulate", Color(1.1, 1.05, 0.9), 0.8)
		tw.tween_property(_title, "modulate", Color.WHITE, 0.8)
		_hero = AnimatedSprite2D.new()
		_hero.sprite_frames = SpriteDB.frames("knight")
		_hero.scale = Vector2(5, 5)
		_hero.position = Vector2(180, 300)
		_hero.play("idle")
		add_child(_hero)
		# content container
		_container = VBoxContainer.new()
		_container.alignment = BoxContainer.ALIGNMENT_CENTER
		_container.add_theme_constant_override("separation", 10)
		add_child(_container)
		_fill_panel()
		_relayout()

func _refresh_coins() -> void:
		if _coins_label != null:
				_coins_label.text = "%s: %d" % [DB.l("coins"), SaveManager.get_coins()]

var _msg_label: Label = null

func _show_msg(message: String) -> void:
		if _msg_label == null:
				_msg_label = Label.new()
				_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				add_child(_msg_label)
		UITheme.apply_text(_msg_label, 12, UITheme.GOLD)
		_msg_label.text = message
		_msg_label.modulate.a = 1.0
		var tw := _msg_label.create_tween()
		tw.tween_property(_msg_label, "modulate:a", 0.0, 1.2).set_delay(1.0)
		_relayout()

## Shows the log of the session that died last time, so the player can
## send it in a bug report instead of guessing.
func _build_crash_banner() -> void:
		if CrashGuard.last_log == "":
			return
		var log := CrashGuard.last_log
		var tail := log.substr(maxi(0, log.length() - 700))
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.HP_COLOR, UITheme.PANEL, 2))
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		panel.add_child(col)
		var head := UITheme.title_label(DB.l("last_crash"), 12, UITheme.HP_COLOR)
		col.add_child(head)
		var body := Label.new()
		body.text = tail
		UITheme.apply_text(body, 8, UITheme.TEXT, false)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(250, 46)
		col.add_child(body)
		var close := Button.new()
		UITheme.button(close, DB.l("close"))
		close.custom_minimum_size = Vector2(90, 28)
		close.pressed.connect(func(): panel.queue_free())
		col.add_child(close)
		add_child(panel)
		_crash_panel = panel

## Places every element on the real screen size. Called when the menu is built,
## after every panel change and whenever the screen size changes.
func _relayout() -> void:
		var vp := get_viewport_rect().size
		if vp.x < 1.0 or vp.y < 1.0:
				return
		var insets := UITheme.safe_insets(vp)
		var top_pad := insets.x
		var bot_pad := insets.y
		# background
		if _bg != null:
				_bg.position = Vector2.ZERO
				_bg.size = vp
		# top cluster
		if _lang_btn != null:
				_lang_btn.position = Vector2(6, 6 + top_pad)
				_lang_btn.size = Vector2(70, 30)
		if _coins_label != null:
				_coins_label.position = Vector2(vp.x - 120, 8 + top_pad)
				_coins_label.size = Vector2(110, 26)
		if _update_btn != null:
				_update_btn.position = Vector2(vp.x - 188, 32 + top_pad)
				_update_btn.size = Vector2(178, 32)
		if _title != null:
				_title.position = Vector2(10, 78 + top_pad)
				_title.size = Vector2(vp.x - 20, 56)
		if _tag != null:
				_tag.position = Vector2(10, 138 + top_pad)
				_tag.size = Vector2(vp.x - 20, 20)
		# bottom panel: it takes the height its content needs, so nothing can
		# spill past the bottom edge of the screen
		var panel_top := _layout_panel(vp, top_pad, bot_pad)
		print("[T] menu: relayout vp=", vp, " panel_top=", panel_top)
		if _compact_pending:
			_compact_pending = false
			_rebuild_panel()
			return
		# hero sprite and decorations live in the free space above the panel
		var free_top := TOP_BLOCK + top_pad
		var free_bottom := maxf(free_top + 90.0, panel_top - 8.0)
		if _hero != null:
				_hero.position = Vector2(vp.x * 0.5, free_top + (free_bottom - free_top) * 0.42)
		for i in range(_decor_nodes.size()):
				var d := _decor_nodes[i] as Node2D
				if d != null:
						d.position.y = free_bottom - 150.0 + float(_decor_base_y[i]) * 0.55
		if _msg_label != null:
				_msg_label.position = Vector2(10, free_top + 6.0)
				_msg_label.size = Vector2(vp.x - 20, 24)
		if _crash_panel != null:
				var cw := _crash_panel.size.x
				if cw < 1.0:
					cw = _crash_panel.get_combined_minimum_size().x
				_crash_panel.position = Vector2((vp.x - cw) * 0.5, free_top + 4.0)

## Places the bottom panel so that it sits above the bottom edge of the screen
## and is exactly as tall as its content. Returns the top edge of the panel.
func _layout_panel(vp: Vector2, top_pad: float, bot_pad: float) -> float:
		if _container == null:
				return vp.y
		var need := _container.get_combined_minimum_size().y
		var bottom := vp.y - (BOTTOM_MARGIN + bot_pad)
		var limit := TOP_BLOCK + top_pad
		# Not enough room for the content: shrink the cards once and try again.
		if need > bottom - limit:
				if not _compact:
						_compact = true
						_compact_pending = true
						return bottom
				need = bottom - limit
		var top := maxf(limit, bottom - need)
		_container.position = Vector2(SIDE_MARGIN, top)
		_container.size = Vector2(vp.x - SIDE_MARGIN * 2.0, need)
		if top + need > vp.y - BOTTOM_MARGIN:
			push_warning("[T] menu: the panel does not fit: top=", top, " need=", need, " vp=", vp)
		return top

func _on_update_available(latest: String, _url: String) -> void:
		if _update_btn == null:
				return
		_update_btn.text = "%s %s" % [DB.l("update_available"), latest]
		_update_btn.visible = true
		_relayout()

func _on_update_checked(current: String, latest: String, has_update: bool) -> void:
		if has_update:
				return
		if latest == "":
				_show_msg(DB.l("update_failed"))
		else:
				_show_msg("%s (%s)" % [DB.l("up_to_date"), current])

func _on_update_pressed() -> void:
		UpdateChecker.open_download()

func _toggle_lang() -> void:
		var cur: String = SaveManager.get_setting("language", "ar")
		SaveManager.set_setting("language", "en" if cur == "ar" else "ar")
		EventBus.language_changed.emit()

func _fill_panel() -> void:
		print("[T] menu: fill_panel=", _panel)
		if _container == null:
				return
		# Detach the old buttons right away: a child that is only queued for
		# deletion still counts towards the minimum size of the container, and
		# that pushed the bottom row of buttons past the edge of the screen.
		for c in _container.get_children():
				_container.remove_child(c)
				c.queue_free()
		match _panel:
				"main":
						_add_menu_button(DB.l("play"), _on_play)
						_add_menu_button(DB.l("shop"), _on_shop)
						_add_menu_button(DB.l("settings"), _on_settings)
						_add_menu_button(DB.l("quit"), func(): get_tree().quit())
				"char":
						var hint := UITheme.title_label(DB.l("select_hero"), 16, UITheme.TEXT)
						_container.add_child(hint)
						var row := HBoxContainer.new()
						row.alignment = BoxContainer.ALIGNMENT_CENTER
						row.add_theme_constant_override("separation", 8)
						_container.add_child(row)
						for id in _card_order(["knight", "mage", "hunter"]):
								row.add_child(_char_card(DB.characters[id]))
						# Bottom row: BACK on the left, NEXT on the right. This NEXT button
						# was missing, so the map screen (and its START button) could
						# never be opened and the player was stuck on this screen.
						var bottom := HBoxContainer.new()
						bottom.add_theme_constant_override("separation", 8)
						_container.add_child(bottom)
						_add_menu_button(DB.l("back"), func(): _set_panel("main"), true, bottom)
						_add_menu_button(DB.l("next"), func(): _set_panel("map"), false, bottom, true)
				"map":
						var hint2 := UITheme.title_label(DB.l("select_map"), 16, UITheme.TEXT)
						_container.add_child(hint2)
						var row2 := HBoxContainer.new()
						row2.alignment = BoxContainer.ALIGNMENT_CENTER
						row2.add_theme_constant_override("separation", 8)
						_container.add_child(row2)
						for id in _card_order(["forest", "desert", "ice"]):
								row2.add_child(_map_card(DB.maps[id]))
						var bottom := HBoxContainer.new()
						bottom.add_theme_constant_override("separation", 8)
						_container.add_child(bottom)
						_add_menu_button(DB.l("back"), func(): _set_panel("char"), true, bottom)
						_add_menu_button(DB.l("start"), _on_start, false, bottom, true)

## The cards are laid out from left to right, so in Arabic the first hero has
## to be added last to end up on the right, where the eye starts reading.
func _card_order(ids: Array) -> Array:
		if DB.is_ar():
			var out := ids.duplicate()
			out.reverse()
			return out
		return ids

func _add_menu_button(text: String, cb: Callable, small: bool = false, parent: Node = null, primary: bool = false) -> void:
		var b := Button.new()
		UITheme.button(b, text)
		var row_h := 38 if not small else 34
		if primary:
			row_h = 44
		b.custom_minimum_size = Vector2(200 if not small else 130, row_h)
		if primary:
			# The button that starts the game has to be the one the eye lands on.
			b.add_theme_stylebox_override("normal", UITheme.panel_style(UITheme.GOLD, UITheme.PANEL, 2))
			b.add_theme_stylebox_override("hover", UITheme.panel_style(UITheme.GOLD, UITheme.PANEL_LIGHT, 2))
			b.add_theme_stylebox_override("pressed", UITheme.panel_style(UITheme.GOLD, UITheme.PANEL.darkened(0.15), 2))
			b.add_theme_color_override("font_color", UITheme.GOLD)
		if parent == null:
				_container.add_child(b)
		else:
				# Buttons that share a row split the available width, so they never
				# stick out of the screen on a narrow phone.
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size = Vector2(96, row_h)
				parent.add_child(b)
		b.pressed.connect(cb)

func _set_panel(p: String) -> void:
		_panel = p
		_compact = false
		_rebuild_panel()

## Refills the bottom panel and lays it out again. One frame is awaited so
## that the new buttons have their real minimum size before the panel is
## measured - otherwise the panel is sized from an empty container and the
## buttons end up below the edge of the screen.
func _rebuild_panel() -> void:
		_fill_panel()
		await get_tree().process_frame
		_relayout()

func _on_play() -> void:
		_set_panel("char")

func _on_shop() -> void:
		var shop := Shop.new()
		add_child(shop)

func _on_settings() -> void:
		var st := SettingsScreen.new()
		add_child(st)

func _on_start() -> void:
		SaveManager.set_setting("selected_character", _char_id)
		SaveManager.set_setting("selected_map", _map_id)
		GameManager.start_run(_char_id, _map_id)
		get_tree().change_scene_to_file("res://scenes/game.tscn")

# ---------- cards ----------

func _char_card(cd: CharacterData) -> Control:
		var unlocked: bool = SaveManager.is_character_unlocked(cd.id)
		var selected: bool = _char_id == cd.id
		var border: Color = UITheme.GOLD if selected else UITheme.BORDER
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.panel_style(border, UITheme.PANEL, 2))
		card.custom_minimum_size = Vector2(80, 112) if _compact else Vector2(94, 150)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)
		var icon := TextureRect.new()
		icon.texture = SpriteDB.texture(cd.portrait)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(48, 48) if _compact else Vector2(70, 70)
		col.add_child(icon)
		var name_l := Label.new()
		name_l.text = cd.name_for(SaveManager.get_setting("language", "ar"))
		UITheme.apply_text(name_l, 13, UITheme.TEXT)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		if unlocked:
				card.gui_input.connect(func(ev: InputEvent):
						if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
								_char_id = cd.id
								EventBus.sfx_requested.emit("ui")
								_rebuild_panel.call_deferred())
		else:
				var lock := Label.new()
				lock.text = "%s\n%d %s" % [DB.l("locked"), cd.price, DB.l("coins")]
				UITheme.apply_text(lock, 11, UITheme.TEXT_DIM)
				lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				col.add_child(lock)
				var buy := Button.new()
				UITheme.button(buy, DB.l("unlock"))
				buy.custom_minimum_size = Vector2(80, 30)
				buy.pressed.connect(func():
						if SaveManager.spend_coins(cd.price):
								SaveManager.unlock_character(cd.id)
								_char_id = cd.id
								EventBus.sfx_requested.emit("chest")
								_rebuild_panel.call_deferred()
						else:
								EventBus.notify_player.emit(DB.l("not_enough")))
				col.add_child(buy)
		return card

func _map_card(md: MapData) -> Control:
		var unlocked: bool = SaveManager.is_map_unlocked(md.id)
		var selected: bool = _map_id == md.id
		var border: Color = UITheme.GOLD if selected else UITheme.BORDER
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.panel_style(border, UITheme.PANEL, 2))
		card.custom_minimum_size = Vector2(80, 112) if _compact else Vector2(94, 150)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)
		var thumb := TextureRect.new()
		thumb.texture = SpriteDB.texture(md.thumb)
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.custom_minimum_size = Vector2(54, 40) if _compact else Vector2(78, 58)
		col.add_child(thumb)
		var name_l := Label.new()
		name_l.text = md.name_for(SaveManager.get_setting("language", "ar"))
		UITheme.apply_text(name_l, 12, UITheme.TEXT)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		if unlocked:
				card.gui_input.connect(func(ev: InputEvent):
						if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
								_map_id = md.id
								EventBus.sfx_requested.emit("ui")
								_rebuild_panel.call_deferred())
		else:
				var lock := Label.new()
				lock.text = "%s\n%d %s" % [DB.l("locked"), md.price, DB.l("coins")]
				UITheme.apply_text(lock, 11, UITheme.TEXT_DIM)
				lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				col.add_child(lock)
				var buy := Button.new()
				UITheme.button(buy, DB.l("unlock"))
				buy.custom_minimum_size = Vector2(80, 30)
				buy.pressed.connect(func():
						if SaveManager.spend_coins(md.price):
								SaveManager.unlock_map(md.id)
								_map_id = md.id
								EventBus.sfx_requested.emit("chest")
								_rebuild_panel.call_deferred()
						else:
								EventBus.notify_player.emit(DB.l("not_enough")))
				col.add_child(buy)
		return card

# ---------- decorative marching enemies ----------

func _build_decor() -> void:
		_decor_nodes.clear()
		_decor_base_y.clear()
		var names := ["slime", "bat", "skeleton", "orc", "ghost"]
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		for i in range(5):
				var s := AnimatedSprite2D.new()
				s.sprite_frames = SpriteDB.frames(names[i])
				s.scale = Vector2(3, 3)
				s.position = Vector2(rng.randf_range(30.0, 330.0), rng.randf_range(430.0, 630.0))
				_decor_nodes.append(s)
				_decor_base_y.append(s.position.y - 430.0)
				s.play("walk")
				s.modulate = Color(1, 1, 1, 0.55)
				add_child(s)
				var tw := s.create_tween()
				tw.set_loops()
				var dx: float = 24.0 + rng.randf() * 20.0
				tw.tween_property(s, "position:x", s.position.x + dx, 4.0)
				tw.tween_property(s, "position:x", s.position.x - dx, 4.0)
