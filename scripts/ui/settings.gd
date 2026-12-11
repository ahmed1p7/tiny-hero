class_name SettingsScreen
extends Control
## Settings: music/sfx volume, language, update check, save wipe.

var _music_slider: HSlider
var _sfx_slider: HSlider
var _update_status: Label = null
var _update_dl: Button = null

func _ready() -> void:
        set_anchors_preset(Control.PRESET_FULL_RECT)
        var dim := ColorRect.new()
        dim.color = Color(0.05, 0.03, 0.12, 0.85)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(dim)
        var panel := PanelContainer.new()
        panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.BORDER, Color(0.18, 0.13, 0.3, 0.98), 3))
        panel.custom_minimum_size = Vector2(320, 300)
        add_child(panel)
        var vb := VBoxContainer.new()
        vb.add_theme_constant_override("separation", 12)
        panel.add_child(vb)
        vb.add_child(UITheme.title_label(DB.l("settings_title"), 20, UITheme.GOLD))
        vb.add_child(_slider_row(DB.l("music"), SaveManager.get_setting("music", 0.7), _on_music))
        vb.add_child(_slider_row(DB.l("sfx"), SaveManager.get_setting("sfx", 0.9), _on_sfx))
        var quality_btn := Button.new()
        UITheme.button(quality_btn, "%s: %s" % [DB.l("quality"), _quality_label()])
        quality_btn.custom_minimum_size = Vector2(280, 36)
        quality_btn.pressed.connect(func():
                SaveManager.set_setting("quality", "low" if _is_low_quality() else "high")
                EventBus.notify_player.emit(DB.l("quality") + ": " + _quality_label())
                quality_btn.text = "%s: %s" % [DB.l("quality"), _quality_label()]
                EventBus.sfx_requested.emit("ui"))
        vb.add_child(quality_btn)
        var lang_btn := Button.new()
        UITheme.button(lang_btn, "%s: %s" % [DB.l("language"), "العربية" if DB.is_ar() else "English"])
        lang_btn.custom_minimum_size = Vector2(280, 36)
        lang_btn.pressed.connect(func():
                SaveManager.set_setting("language", "en" if DB.is_ar() else "ar")
                EventBus.language_changed.emit()
                queue_free())
        vb.add_child(lang_btn)
        var ver_label := Label.new()
        ver_label.text = "%s: %s" % [DB.l("current_version"), UpdateChecker.current_version()]
        UITheme.apply_text(ver_label, 12, UITheme.TEXT_DIM)
        vb.add_child(ver_label)
        var check_btn := Button.new()
        UITheme.button(check_btn, DB.l("check_updates"))
        check_btn.custom_minimum_size = Vector2(280, 36)
        check_btn.pressed.connect(_on_check_updates)
        vb.add_child(check_btn)
        _update_dl = Button.new()
        UITheme.button(_update_dl, DB.l("update_available"))
        _update_dl.custom_minimum_size = Vector2(280, 36)
        _update_dl.visible = false
        _update_dl.pressed.connect(_on_download_update)
        vb.add_child(_update_dl)
        _update_status = Label.new()
        _update_status.text = ""
        UITheme.apply_text(_update_status, 11, UITheme.TEXT_DIM)
        vb.add_child(_update_status)
        var reset := Button.new()
        UITheme.button(reset, DB.l("reset_save"))
        reset.custom_minimum_size = Vector2(280, 36)
        reset.pressed.connect(_on_reset)
        vb.add_child(reset)
        var back := Button.new()
        UITheme.button(back, DB.l("back"))
        back.custom_minimum_size = Vector2(280, 36)
        back.pressed.connect(queue_free)
        vb.add_child(back)
        UITheme.center_panel(panel)
        get_viewport().size_changed.connect(func(): UITheme.center_panel(panel))

func _is_low_quality() -> bool:
        return String(SaveManager.get_setting("quality", "high")) == "low"

func _quality_label() -> String:
        return DB.l("quality_low") if _is_low_quality() else DB.l("quality_high")

func _slider_row(label_text: String, value: float, cb: Callable) -> Control:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 8)
        var l := Label.new()
        l.text = label_text
        UITheme.apply_text(l, 12, UITheme.TEXT)
        l.custom_minimum_size = Vector2(70, 16)
        row.add_child(l)
        var slider := HSlider.new()
        slider.min_value = 0.0
        slider.max_value = 1.0
        slider.step = 0.05
        slider.value = value
        slider.custom_minimum_size = Vector2(200, 20)
        slider.value_changed.connect(cb)
        row.add_child(slider)
        return row

func _on_check_updates() -> void:
        if _update_status != null:
                _update_status.text = DB.l("checking_updates")
        if not UpdateChecker.check_finished.is_connected(_on_update_checked):
                UpdateChecker.check_finished.connect(_on_update_checked)
        if not UpdateChecker.update_available.is_connected(_on_update_available):
                UpdateChecker.update_available.connect(_on_update_available)
        UpdateChecker.check(true)

func _on_update_checked(current: String, latest: String, has_update: bool) -> void:
        if _update_status == null:
                return
        if has_update:
                _update_status.text = "%s %s" % [DB.l("update_available"), latest]
        elif latest == "":
                _update_status.text = DB.l("update_failed")
        else:
                _update_status.text = "%s (%s)" % [DB.l("up_to_date"), current]

func _on_update_available(latest: String, _url: String) -> void:
        if _update_status != null:
                _update_status.text = "%s %s" % [DB.l("update_available"), latest]
        if _update_dl != null:
                _update_dl.visible = true

func _on_download_update() -> void:
        UpdateChecker.open_download()

func _on_music(v: float) -> void:
        AudioManager.set_music_volume(v)

func _on_sfx(v: float) -> void:
        AudioManager.set_sfx_volume(v)
        EventBus.sfx_requested.emit("ui")

func _on_reset() -> void:
        var confirm := _confirm_box()
        add_child(confirm)

func _confirm_box() -> Control:
        var box := PanelContainer.new()
        box.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.GOLD, Color(0.15, 0.1, 0.25, 0.99), 3))
        box.position = Vector2(40, 240)
        box.custom_minimum_size = Vector2(280, 130)
        var vb := VBoxContainer.new()
        vb.add_theme_constant_override("separation", 10)
        box.add_child(vb)
        vb.add_child(UITheme.title_label(DB.l("reset_confirm"), 13, UITheme.TEXT))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        vb.add_child(row)
        var yes := Button.new()
        UITheme.button(yes, DB.l("yes"))
        yes.custom_minimum_size = Vector2(120, 34)
        yes.pressed.connect(func():
                SaveManager.wipe()
                box.queue_free()
                queue_free())
        row.add_child(yes)
        var no := Button.new()
        UITheme.button(no, DB.l("no"))
        no.custom_minimum_size = Vector2(120, 34)
        no.pressed.connect(func(): box.queue_free())
        row.add_child(no)
        return box
