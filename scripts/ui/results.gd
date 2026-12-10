extends Control
## Results screen: victory / defeat, run stats, retry & menu.

var world: Node2D
var victory: bool = false

func setup(w: Node2D, v: bool) -> void:
        world = w
        victory = v

func _ready() -> void:
        set_anchors_preset(Control.PRESET_FULL_RECT)
        process_mode = Node.PROCESS_MODE_ALWAYS
        var dim := ColorRect.new()
        dim.color = Color(0.05, 0.03, 0.12, 0.8)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(dim)
        var panel := PanelContainer.new()
        panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.GOLD if victory else UITheme.HP_COLOR, Color(0.18, 0.13, 0.3, 0.98), 3))
        panel.custom_minimum_size = Vector2(332, 400)
        add_child(panel)
        var vb := VBoxContainer.new()
        vb.add_theme_constant_override("separation", 8)
        panel.add_child(vb)
        var title := UITheme.title_label(DB.l("victory") if victory else DB.l("defeat"), 30, UITheme.GOLD if victory else UITheme.HP_COLOR)
        vb.add_child(title)
        var tw := title.create_tween()
        tw.set_loops()
        tw.tween_property(title, "modulate", Color(1.2, 1.1, 0.8) if victory else Color(1.3, 0.6, 0.6), 0.5)
        tw.tween_property(title, "modulate", Color.WHITE, 0.5)
        var m: int = int(GameManager.time_elapsed) / 60
        var s: int = int(GameManager.time_elapsed) % 60
        vb.add_child(_stat_row(DB.l("you_survived"), "%02d:%02d %s" % [m, s, DB.l("minutes")]))
        vb.add_child(_stat_row(DB.l("kills"), str(GameManager.kills)))
        vb.add_child(_stat_row(DB.l("coins_earned"), str(GameManager.coins_this_run)))
        vb.add_child(_stat_row(DB.l("max_level"), str(GameManager.level)))
        if GameManager.new_record:
                vb.add_child(UITheme.title_label(DB.l("new_best"), 13, UITheme.GOLD))
        var spacer := Control.new()
        spacer.custom_minimum_size = Vector2(0, 12)
        vb.add_child(spacer)
        var retry := Button.new()
        UITheme.button(retry, DB.l("retry"))
        retry.custom_minimum_size = Vector2(280, 42)
        retry.pressed.connect(func():
                if world != null:
                        world.retry_run())
        vb.add_child(retry)
        var menu := Button.new()
        UITheme.button(menu, DB.l("menu"))
        menu.custom_minimum_size = Vector2(280, 42)
        menu.pressed.connect(func():
                if world != null:
                        world.go_menu())
        vb.add_child(menu)
        EventBus.sfx_requested.emit("levelup" if victory else "boss")
        UITheme.center_panel(panel)
        get_viewport().size_changed.connect(func(): UITheme.center_panel(panel))

func _stat_row(label_text: String, value: String) -> Control:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 8)
        var l := Label.new()
        l.text = label_text
        UITheme.apply_text(l, 13, UITheme.TEXT_DIM)
        l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(l)
        var v := Label.new()
        v.text = value
        UITheme.apply_text(v, 14, UITheme.TEXT)
        row.add_child(v)
        return row
