extends Control
## Level-up / treasure card screen: 3 random cards, reroll, skip (+heal).

signal closed

var _free: bool = false
var _cards: Array = []
var _picking: bool = false
var _panel: PanelContainer
var _cards_box: VBoxContainer
var _title: Label
var _subtitle: Label
var _reroll_btn: Button
var _skip_btn: Button

func _ready() -> void:
        set_anchors_preset(Control.PRESET_FULL_RECT)
        var dim := ColorRect.new()
        dim.color = Color(0.05, 0.03, 0.12, 0.8)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(dim)
        _panel = PanelContainer.new()
        _panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.BORDER, Color(0.18, 0.13, 0.3, 0.97), 3))
        _panel.custom_minimum_size = Vector2(344, 470)
        add_child(_panel)
        var vb := VBoxContainer.new()
        vb.add_theme_constant_override("separation", 10)
        _panel.add_child(vb)
        var title := UITheme.title_label("", 24, UITheme.GOLD)
        title.name = "Title"
        vb.add_child(title)
        _title = title
        _subtitle = Label.new()
        UITheme.apply_text(_subtitle, 12, UITheme.TEXT_DIM)
        _subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        vb.add_child(_subtitle)
        _cards_box = VBoxContainer.new()
        _cards_box.add_theme_constant_override("separation", 10)
        vb.add_child(_cards_box)
        var spacer := Control.new()
        spacer.custom_minimum_size = Vector2(0, 4)
        vb.add_child(spacer)
        var btn_row := HBoxContainer.new()
        btn_row.add_theme_constant_override("separation", 8)
        vb.add_child(btn_row)
        _reroll_btn = Button.new()
        UITheme.button(_reroll_btn, "")
        _reroll_btn.custom_minimum_size = Vector2(150, 40)
        _reroll_btn.pressed.connect(_on_reroll)
        btn_row.add_child(_reroll_btn)
        _skip_btn = Button.new()
        UITheme.button(_skip_btn, "")
        _skip_btn.custom_minimum_size = Vector2(150, 40)
        _skip_btn.pressed.connect(_on_skip)
        btn_row.add_child(_skip_btn)
        UITheme.center_panel(_panel)
        get_viewport().size_changed.connect(func(): UITheme.center_panel(_panel))

## Distance the cards slide in from - follows the real screen width.
func _slide_offset() -> float:
        return maxf(360.0, get_viewport_rect().size.x)

func open(free: bool) -> void:
        _free = free
        # NOTE: never look nodes up by auto-generated paths such as
        # "PanelContainer/VBoxContainer/Title" - nodes built purely in code
        # get names like @PanelContainer@2 and the lookup returns null.
        # Keep member references created in _ready() instead (_title etc).
        _title.text = (DB.l("treasure") if free else DB.l("level_up"))
        _subtitle.text = DB.l("pick_free") if free else DB.l("pick_one")
        if free:
                _reroll_btn.visible = false
                _skip_btn.visible = false
        else:
                _skip_btn.visible = true
        _update_reroll()
        _build_cards()
        EventBus.sfx_requested.emit("levelup")

func _update_reroll() -> void:
        if _free:
                return
        _reroll_btn.disabled = GameManager.rerolls_left <= 0
        _reroll_btn.text = "%s (%d)" % [DB.l("reroll"), GameManager.rerolls_left]
        _skip_btn.text = DB.l("skip")

func _build_cards() -> void:
        _cards = GameManager.pick_cards(3)
        for c in _cards_box.get_children():
                c.queue_free()
        if _cards.is_empty():
                _show_all_maxed()
                return
        for i in _cards.size():
                var card := _make_card(_cards[i], i)
                _cards_box.add_child(card)
                # slide-in animation
                card.position += Vector2(_slide_offset(), 0)
                card.modulate.a = 0.4
                var tw := card.create_tween()
                tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
                tw.set_parallel(true)
                # NOTE: Tween has no set_delay() in Godot 4 - the delay is set
                # per-tweener, otherwise every card build dies with a script
                # error and only the first card appears.
                tw.tween_property(card, "position:x", card.position.x - _slide_offset(), 0.3).set_delay(0.08 * i)
                tw.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
                tw.tween_property(card, "scale", Vector2.ONE, 0.3).from(Vector2(0.92, 0.92)).set_delay(0.08 * i)

func _make_card(a: AbilityData, idx: int) -> Control:
        var rarity_color: Color = DB.rarity_color(a.rarity)
        var card := PanelContainer.new()
        card.add_theme_stylebox_override("panel", UITheme.panel_style(rarity_color, UITheme.PANEL, 2))
        card.custom_minimum_size = Vector2(328, 108)
        card.mouse_filter = Control.MOUSE_FILTER_STOP
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        card.add_child(row)
        var icon_box := Control.new()
        icon_box.custom_minimum_size = Vector2(52, 52)
        var icon := TextureRect.new()
        icon.texture = SpriteDB.icon(a.id)
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.custom_minimum_size = Vector2(48, 48)
        icon_box.add_child(icon)
        row.add_child(icon_box)
        var col := VBoxContainer.new()
        col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        col.add_theme_constant_override("separation", 2)
        row.add_child(col)
        var name_row := HBoxContainer.new()
        col.add_child(name_row)
        var name_l := Label.new()
        name_l.text = a.name_for(SaveManager.get_setting("language", "ar"))
        UITheme.apply_text(name_l, 15, rarity_color)
        name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        name_row.add_child(name_l)
        var kind_l := Label.new()
        kind_l.text = DB.l("passive") if a.kind == "passive" else DB.l("active")
        UITheme.apply_text(kind_l, 9, UITheme.TEXT_DIM, false)
        name_row.add_child(kind_l)
        var desc := Label.new()
        desc.text = a.desc_for(SaveManager.get_setting("language", "ar"))
        UITheme.apply_text(desc, 10, UITheme.TEXT)
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        desc.custom_minimum_size = Vector2(210, 30)
        col.add_child(desc)
        var pips := HBoxContainer.new()
        pips.add_theme_constant_override("separation", 4)
        col.add_child(pips)
        var cur: int = GameManager.ability_level(a.id)
        if cur == 0:
                var new_l := Label.new()
                new_l.text = DB.l("new_skill")
                UITheme.apply_text(new_l, 10, UITheme.GOLD, false)
                pips.add_child(new_l)
        else:
                for i in range(a.max_level):
                        var pip := ColorRect.new()
                        pip.custom_minimum_size = Vector2(14, 8)
                        pip.color = rarity_color if i < cur else Color("#3a2e4f")
                        pips.add_child(pip)
                var next_l := Label.new()
                next_l.text = "%d %s %d" % [cur, ">", cur + 1]
                UITheme.apply_text(next_l, 10, UITheme.TEXT_DIM, false)
                pips.add_child(next_l)
        # hover glow
        card.mouse_entered.connect(func():
                if not _picking:
                        EventBus.sfx_requested.emit("ui")
                        var tw := card.create_tween()
                        tw.tween_property(card, "modulate", Color(1.25, 1.25, 1.25, 1.0), 0.12))
        card.mouse_exited.connect(func():
                if not _picking:
                        card.modulate = Color.WHITE)
        card.gui_input.connect(func(ev: InputEvent):
                if ev is InputEventScreenTouch and ev.pressed or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
                        _pick(a, idx))
        return card

func _show_all_maxed() -> void:
        _subtitle.text = DB.l("empty_slots")
        var l := UITheme.title_label(DB.l("full"), 18, UITheme.TEXT_DIM)
        _cards_box.add_child(l)
        await get_tree().create_timer(0.9).timeout
        _finish()

func _pick(a: AbilityData, idx: int) -> void:
        if _picking:
                return
        _picking = true
        GameManager.grant_ability(a.id)
        EventBus.sfx_requested.emit("card")
        # highlight chosen card, fade others
        var chosen: Node = _cards_box.get_child(idx) if idx < _cards_box.get_child_count() else null
        if chosen != null:
                var tw := chosen.create_tween()
                tw.set_parallel(true)
                tw.tween_property(chosen, "scale", Vector2(1.08, 1.08), 0.18)
                tw.tween_property(chosen, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.18)
        for i in _cards_box.get_child_count():
                if i != idx:
                        var other := _cards_box.get_child(i)
                        var tw2 := other.create_tween()
                        tw2.tween_property(other, "modulate:a", 0.1, 0.2)
        await get_tree().create_timer(0.32).timeout
        _finish()

func _on_reroll() -> void:
        if _picking or GameManager.rerolls_left <= 0:
                return
        if GameManager.use_reroll():
                EventBus.sfx_requested.emit("ui")
                _update_reroll()
                _build_cards()

func _on_skip() -> void:
        if _picking:
                return
        EventBus.sfx_requested.emit("ui")
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player != null and is_instance_valid(player):
                player.heal(15.0)
        _finish()

func _finish() -> void:
        closed.emit()
        queue_free()
