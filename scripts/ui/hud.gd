extends Control
## HUD - xp bar, hp, timer, coins, kills, boss bar, ability icons, ultimate & pause buttons, banners.
##
## The HUD lives in a CanvasLayer, where a Control resolves its anchors against
## an empty parent rect. So instead of anchors the elements are placed
## explicitly from the real viewport size and re-placed whenever the screen
## changes - that keeps them glued to the screen edges on every phone.

var player: Node2D = null

var _pause_btn: Button
var _coin_icon: TextureRect
var _xp_bar: ProgressBar
var _lv_label: Label
var _hp_bar: ProgressBar
var _hp_label: Label
var _timer_label: Label
var _coins_label: Label
var _kills_label: Label
var _boss_panel: Control
var _boss_bar: ProgressBar
var _boss_label: Label
var _ability_box: HBoxContainer
var _ult_button: Button
var _ult_fill: ColorRect
var _ult_ready: Label
var _banner: Label
var _low_hp: ColorRect

func _ready() -> void:
        print("[T] hud: ready")
        set_anchors_preset(Control.PRESET_FULL_RECT)
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        _build()
        _connect()
        _layout()
        # get_viewport() and get_window() return the same object for the root
        # window, so this signal must only be connected once.
        get_viewport().size_changed.connect(_layout)
        EventBus.xp_changed.emit(GameManager.level, GameManager.xp, GameManager.xp_next)
        EventBus.hp_changed.emit(100.0, 100.0)
        EventBus.coins_changed.emit(SaveManager.get_coins())
        EventBus.kills_changed.emit(0)

func setup(p: Node2D) -> void:
        player = p
        if player != null:
                EventBus.hp_changed.emit(player.hp, player.max_hp())

func _connect() -> void:
        EventBus.xp_changed.connect(_on_xp)
        EventBus.hp_changed.connect(_on_hp)
        EventBus.coins_changed.connect(_on_coins)
        EventBus.kills_changed.connect(_on_kills)
        EventBus.time_changed.connect(_on_time)
        EventBus.boss_spawned.connect(_on_boss_spawn)
        EventBus.boss_hp_changed.connect(_on_boss_hp)
        EventBus.boss_died.connect(_on_boss_dead)
        EventBus.evolution_occurred.connect(_on_evolution)
        EventBus.notify_player.connect(show_banner)
        EventBus.ability_granted.connect(_refresh_icons)

## Places every element relative to the real screen edges.
func _layout() -> void:
        var vp := get_viewport().get_visible_rect().size
        print("[T] hud: layout vp=", vp)
        var insets := UITheme.safe_insets(vp)
        var top := insets.x
        var bot := insets.y
        var w := vp.x
        var h := vp.y

        # The root keeps its full rect anchors; only the children are
        # placed by hand.
        _xp_bar.position = Vector2(6, 6 + top)
        _xp_bar.size = Vector2(maxf(120.0, w - 50.0), 12)
        _lv_label.position = Vector2(w - 40, 3 + top)
        _lv_label.size = Vector2(34, 16)
        _timer_label.position = Vector2(44, 22 + top)
        _timer_label.size = Vector2(92, 24)
        _kills_label.position = Vector2(140, 26 + top)
        _kills_label.size = Vector2(60, 18)
        _pause_btn.position = Vector2(6, 22 + top)
        _pause_btn.size = Vector2(30, 26)
        _coin_icon.position = Vector2(w - 122, 24 + top)
        _coin_icon.size = Vector2(18, 18)
        _coins_label.position = Vector2(w - 100, 24 + top)
        _coins_label.size = Vector2(72, 18)
        _hp_bar.position = Vector2(6, 60 + top)
        _hp_bar.size = Vector2(180, 14)
        _hp_label.position = Vector2(6, 62 + top)
        _hp_label.size = Vector2(180, 12)
        _boss_panel.position = Vector2(60, 84 + top)
        _boss_panel.size = Vector2(maxf(120.0, w - 120.0), 30)
        _banner.position = Vector2(10, 170 + top)
        _banner.size = Vector2(maxf(120.0, w - 20.0), 30)
        _ability_box.position = Vector2(6, h - 40.0 - bot)
        _ability_box.size = Vector2(220, 24)
        _ult_button.position = Vector2(w - 72.0, h - 74.0 - bot)
        _ult_button.size = Vector2(64, 64)
        _low_hp.position = Vector2.ZERO
        _low_hp.size = vp

func _build() -> void:
        # XP bar + level
        _xp_bar = UITheme.bar(Vector2(310, 12), UITheme.XP_COLOR, UITheme.XP_BG)
        add_child(_xp_bar)
        _lv_label = Label.new()
        _lv_label.text = "LV 1"
        UITheme.apply_text(_lv_label, 11, UITheme.GOLD)
        add_child(_lv_label)
        # row 2: pause, timer, coins, kills
        _pause_btn = Button.new()
        UITheme.button(_pause_btn, "II")
        _pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
        _pause_btn.pressed.connect(_on_pause)
        add_child(_pause_btn)
        _timer_label = Label.new()
        _timer_label.text = "00:00"
        UITheme.apply_text(_timer_label, 17, UITheme.TEXT)
        _timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        add_child(_timer_label)
        _kills_label = Label.new()
        UITheme.apply_text(_kills_label, 12, UITheme.TEXT_DIM)
        add_child(_kills_label)
        _coin_icon = TextureRect.new()
        _coin_icon.texture = SpriteDB.texture("coin")
        _coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        add_child(_coin_icon)
        _coins_label = Label.new()
        UITheme.apply_text(_coins_label, 12, UITheme.GOLD)
        add_child(_coins_label)
        # HP bar
        _hp_bar = UITheme.bar(Vector2(180, 14), UITheme.HP_COLOR, UITheme.HP_BG)
        add_child(_hp_bar)
        _hp_label = Label.new()
        UITheme.apply_text(_hp_label, 10, UITheme.TEXT)
        _hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        add_child(_hp_label)
        # boss bar
        _boss_panel = Control.new()
        add_child(_boss_panel)
        _boss_label = Label.new()
        UITheme.apply_text(_boss_label, 11, Color("#e884b4"))
        _boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _boss_label.position = Vector2(0, 0)
        _boss_label.size = Vector2(240, 14)
        _boss_panel.add_child(_boss_label)
        _boss_bar = UITheme.bar(Vector2(240, 10), Color("#e884b4"), Color("#4a2a4a"))
        _boss_bar.position = Vector2(0, 16)
        _boss_bar.size = Vector2(240, 10)
        _boss_panel.add_child(_boss_bar)
        _boss_panel.visible = false
        # ability icons
        _ability_box = HBoxContainer.new()
        _ability_box.add_theme_constant_override("separation", 4)
        add_child(_ability_box)
        _refresh_icons()
        # ultimate button
        _ult_button = Button.new()
        UITheme.button(_ult_button, "")
        _ult_button.pressed.connect(_on_ultimate)
        add_child(_ult_button)
        var ult_icon := TextureRect.new()
        ult_icon.texture = SpriteDB.texture("icon_" + GameManager.character.ultimate_id)
        ult_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ult_icon.position = Vector2(4, 4)
        ult_icon.size = Vector2(56, 56)
        ult_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _ult_button.add_child(ult_icon)
        _ult_fill = ColorRect.new()
        _ult_fill.color = Color(0.1, 0.05, 0.2, 0.75)
        _ult_fill.position = Vector2.ZERO
        _ult_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _ult_button.add_child(_ult_fill)
        _ult_ready = Label.new()
        _ult_ready.text = DB.l("ultimate_ready")
        UITheme.apply_text(_ult_ready, 9, UITheme.GOLD)
        _ult_ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _ult_ready.position = Vector2(0, 48)
        _ult_ready.size = Vector2(64, 14)
        _ult_ready.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _ult_button.add_child(_ult_ready)
        # banner
        _banner = Label.new()
        UITheme.apply_text(_banner, 22, UITheme.GOLD)
        _banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _banner.modulate.a = 0.0
        add_child(_banner)
        # low hp overlay
        _low_hp = ColorRect.new()
        _low_hp.color = Color(0.7, 0.05, 0.05, 0.0)
        _low_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(_low_hp)

func _process(_delta: float) -> void:
        if player != null and is_instance_valid(player):
                var pct: float = player.ultimate_progress()
                _ult_fill.visible = pct < 1.0
                _ult_fill.size = Vector2(64, 64 * (1.0 - pct))
                _ult_ready.visible = pct >= 1.0
                if _low_hp != null:
                        var hp_ratio: float = player.hp / maxf(1.0, player.max_hp())
                        if hp_ratio < 0.3:
                                _low_hp.color.a = (0.3 - hp_ratio) * 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.08
                        else:
                                _low_hp.color.a = 0.0

# ---------- events ----------

func _on_xp(level: int, cur: int, need: int) -> void:
        _xp_bar.max_value = need
        _xp_bar.value = cur
        _lv_label.text = "%s %d" % [DB.l("level"), level]

func _on_hp(cur: float, mx: float) -> void:
        _hp_bar.max_value = maxf(mx, 1.0)
        _hp_bar.value = cur
        _hp_label.text = "%d / %d" % [int(maxf(0.0, cur)), int(mx)]

func _on_coins(coins: int) -> void:
        _coins_label.text = str(coins)

func _on_kills(kills: int) -> void:
        _kills_label.text = "x %d" % kills

func _on_time(t: float) -> void:
        var m: int = int(t) / 60
        var s: int = int(t) % 60
        _timer_label.text = "%02d:%02d" % [m, s]

func _on_boss_spawn(boss_id: String) -> void:
        _boss_panel.visible = true
        if DB.enemies.has(boss_id):
                _boss_label.text = DB.enemies[boss_id].name_for(SaveManager.get_setting("language", "ar"))

func _on_boss_hp(cur: float, mx: float) -> void:
        _boss_bar.max_value = maxf(mx, 1.0)
        _boss_bar.value = cur

func _on_boss_dead(_boss_id: String) -> void:
        _boss_panel.visible = false

func _on_evolution(new_id: String) -> void:
        if DB.abilities.has(new_id):
                var a: AbilityData = DB.abilities[new_id]
                show_banner("%s %s %s" % [DB.l("evolution"), "-", a.name_for(SaveManager.get_setting("language", "ar"))])
                EventBus.sfx_requested.emit("evolve")
        else:
                EventBus.sfx_requested.emit("evolve")

func show_banner(message: String) -> void:
        _banner.text = message
        _banner.modulate.a = 1.0
        var tw := _banner.create_tween()
        tw.tween_property(_banner, "modulate:a", 0.0, 1.4).set_delay(1.2)

func _refresh_icons(_id: String = "", _lv: int = 0) -> void:
        for c in _ability_box.get_children():
                c.queue_free()
        for id in GameManager.abilities.keys():
                var a: AbilityData = DB.abilities[id]
                var tr := TextureRect.new()
                tr.texture = SpriteDB.icon(id)
                tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                tr.custom_minimum_size = Vector2(22, 22)
                tr.modulate = UITheme.GOLD if a.is_evolved else DB.rarity_color(a.rarity)
                _ability_box.add_child(tr)

func _on_pause() -> void:
        var world := get_tree().current_scene
        if world != null and world.has_method("toggle_pause"):
                world.toggle_pause()

func _on_ultimate() -> void:
        if player != null and is_instance_valid(player):
                player.try_ultimate()
