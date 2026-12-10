extends Control
## Pause menu overlay: resume / restart / quit + quick volume sliders.

var world: Node2D

func setup(w: Node2D) -> void:
	world = w

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.12, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.BORDER, Color(0.18, 0.13, 0.3, 0.98), 3))
	panel.custom_minimum_size = Vector2(300, 300)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UITheme.title_label(DB.l("pause"), 26, UITheme.GOLD))
	var time_label := Label.new()
	var m: int = int(GameManager.time_elapsed) / 60
	var s: int = int(GameManager.time_elapsed) % 60
	time_label.text = "%s: %02d:%02d" % [DB.l("time"), m, s]
	UITheme.apply_text(time_label, 12, UITheme.TEXT_DIM)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(time_label)
	var resume := Button.new()
	UITheme.button(resume, DB.l("resume"))
	resume.custom_minimum_size = Vector2(260, 40)
	resume.pressed.connect(_resume)
	vb.add_child(resume)
	var restart := Button.new()
	UITheme.button(restart, DB.l("restart"))
	restart.custom_minimum_size = Vector2(260, 40)
	restart.pressed.connect(func():
		if world != null:
			world.retry_run())
	vb.add_child(restart)
	var menu := Button.new()
	UITheme.button(menu, DB.l("menu"))
	menu.custom_minimum_size = Vector2(260, 40)
	menu.pressed.connect(func():
		if world != null:
			world.go_menu())
	vb.add_child(menu)
	vb.add_child(_slider_row(DB.l("music"), SaveManager.get_setting("music", 0.7), func(v: float): AudioManager.set_music_volume(v)))
	vb.add_child(_slider_row(DB.l("sfx"), SaveManager.get_setting("sfx", 0.9), func(v: float): AudioManager.set_sfx_volume(v)))
	UITheme.center_panel(panel)
	get_viewport().size_changed.connect(func(): UITheme.center_panel(panel))

func _resume() -> void:
	if world != null:
		world.resume_from_pause()
	queue_free()

func _slider_row(label_text: String, value: float, cb: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = label_text
	UITheme.apply_text(l, 11, UITheme.TEXT)
	l.custom_minimum_size = Vector2(60, 14)
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(200, 18)
	slider.value_changed.connect(cb)
	row.add_child(slider)
	return row

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_resume()
		get_viewport().set_input_as_handled()
