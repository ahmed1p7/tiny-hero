extends Control
## Main menu: title screen, hero select, map select, links to shop & settings.

var _char_id: String = "knight"
var _map_id: String = "forest"
var _panel: String = "main"
var _container: VBoxContainer
var _coins_label: Label

func _ready() -> void:
        AudioManager.play_music("music_menu")
        EventBus.language_changed.connect(_rebuild)
        EventBus.notify_player.connect(_show_msg)
        _char_id = SaveManager.get_setting("selected_character", "knight")
        _map_id = SaveManager.get_setting("selected_map", "forest")
        _rebuild()

func _rebuild() -> void:
        _msg_label = null
        for c in get_children():
                c.queue_free()
        await get_tree().process_frame
        _build_all()

func _build_all() -> void:
        # background
        var bg := ColorRect.new()
        bg.color = Color("#2b2340")
        bg.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(bg)
        _build_decor()
        # coins
        _coins_label = Label.new()
        UITheme.apply_text(_coins_label, 13, UITheme.GOLD)
        _coins_label.position = Vector2(240, 8)
        _coins_label.size = Vector2(110, 18)
        _coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        add_child(_coins_label)
        _refresh_coins()
        # language toggle
        var lang_btn := Button.new()
        UITheme.button(lang_btn, "ع / EN")
        lang_btn.position = Vector2(6, 6)
        lang_btn.size = Vector2(70, 30)
        lang_btn.pressed.connect(_toggle_lang)
        add_child(lang_btn)
        # title + hero
        var title := UITheme.title_label(DB.l("game_title"), 34, UITheme.GOLD)
        title.position = Vector2(10, 84)
        title.size = Vector2(340, 40)
        add_child(title)
        var tag := UITheme.title_label(DB.l("tagline"), 12, UITheme.TEXT_DIM)
        tag.position = Vector2(10, 126)
        tag.size = Vector2(340, 16)
        add_child(tag)
        var tw := title.create_tween()
        tw.set_loops()
        tw.tween_property(title, "modulate", Color(1.1, 1.05, 0.9), 0.8)
        tw.tween_property(title, "modulate", Color.WHITE, 0.8)
        var hero := AnimatedSprite2D.new()
        hero.sprite_frames = SpriteDB.frames("knight")
        hero.scale = Vector2(5, 5)
        hero.position = Vector2(180, 300)
        hero.play("idle")
        add_child(hero)
        # content container
        _container = VBoxContainer.new()
        _container.position = Vector2(30, 400)
        _container.size = Vector2(300, 210)
        _container.add_theme_constant_override("separation", 10)
        add_child(_container)
        _fill_panel()

func _refresh_coins() -> void:
        if _coins_label != null:
                _coins_label.text = "%s: %d" % [DB.l("coins"), SaveManager.get_coins()]

var _msg_label: Label = null

func _show_msg(message: String) -> void:
        if _msg_label == null:
                _msg_label = Label.new()
                _msg_label.position = Vector2(10, 210)
                _msg_label.size = Vector2(340, 20)
                _msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                add_child(_msg_label)
        UITheme.apply_text(_msg_label, 12, UITheme.GOLD)
        _msg_label.text = message
        _msg_label.modulate.a = 1.0
        var tw := _msg_label.create_tween()
        tw.tween_property(_msg_label, "modulate:a", 0.0, 1.2).set_delay(1.0)

func _toggle_lang() -> void:
        var cur: String = SaveManager.get_setting("language", "ar")
        SaveManager.set_setting("language", "en" if cur == "ar" else "ar")
        EventBus.language_changed.emit()

func _fill_panel() -> void:
        for c in _container.get_children():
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
                        row.add_theme_constant_override("separation", 8)
                        _container.add_child(row)
                        for id in ["knight", "mage", "hunter"]:
                                row.add_child(_char_card(DB.characters[id]))
                        _add_menu_button(DB.l("back"), func(): _set_panel("main"), true)
                "map":
                        var hint2 := UITheme.title_label(DB.l("select_map"), 16, UITheme.TEXT)
                        _container.add_child(hint2)
                        var row2 := HBoxContainer.new()
                        row2.add_theme_constant_override("separation", 8)
                        _container.add_child(row2)
                        for id in ["forest", "desert", "ice"]:
                                row2.add_child(_map_card(DB.maps[id]))
                        var bottom := HBoxContainer.new()
                        bottom.add_theme_constant_override("separation", 8)
                        _container.add_child(bottom)
                        _add_menu_button(DB.l("back"), func(): _set_panel("char"), true, bottom)
                        _add_menu_button(DB.l("start"), _on_start, false, bottom)

func _add_menu_button(text: String, cb: Callable, small: bool = false, parent: Node = null) -> void:
        var b := Button.new()
        UITheme.button(b, text)
        b.custom_minimum_size = Vector2(200 if not small else 130, 38 if not small else 34)
        if parent == null:
                _container.add_child(b)
        else:
                parent.add_child(b)
        b.pressed.connect(cb)

func _set_panel(p: String) -> void:
        _panel = p
        _fill_panel()

func _on_play() -> void:
        _set_panel("char")

func _on_shop() -> void:
        var shop := load("res://scripts/ui/shop.gd").new()
        add_child(shop)

func _on_settings() -> void:
        var st := load("res://scripts/ui/settings.gd").new()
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
        card.custom_minimum_size = Vector2(94, 150)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 3)
        card.add_child(col)
        var icon := TextureRect.new()
        icon.texture = SpriteDB.texture(cd.portrait)
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.custom_minimum_size = Vector2(70, 70)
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
                                _fill_panel())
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
                                _fill_panel()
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
        card.custom_minimum_size = Vector2(94, 150)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 3)
        card.add_child(col)
        var thumb := TextureRect.new()
        thumb.texture = SpriteDB.texture(md.thumb)
        thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        thumb.custom_minimum_size = Vector2(86, 64)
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
                                _fill_panel())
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
                                _fill_panel()
                        else:
                                EventBus.notify_player.emit(DB.l("not_enough")))
                col.add_child(buy)
        return card

# ---------- decorative marching enemies ----------

func _build_decor() -> void:
        var names := ["slime", "bat", "skeleton", "orc", "ghost"]
        var rng := RandomNumberGenerator.new()
        rng.seed = 42
        for i in range(5):
                var s := AnimatedSprite2D.new()
                s.sprite_frames = SpriteDB.frames(names[i])
                s.scale = Vector2(3, 3)
                s.position = Vector2(rng.randf_range(30.0, 330.0), rng.randf_range(430.0, 630.0))
                s.play("walk")
                s.modulate = Color(1, 1, 1, 0.55)
                add_child(s)
                var tw := s.create_tween()
                tw.set_loops()
                var dx: float = 24.0 + rng.randf() * 20.0
                tw.tween_property(s, "position:x", s.position.x + dx, 4.0)
                tw.tween_property(s, "position:x", s.position.x - dx, 4.0)
