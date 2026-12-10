extends Control
## Floating virtual joystick: touch anywhere, stick appears where you pressed.

const RADIUS: float = 44.0
const KNOB: float = 34.0

var _active: bool = false
var _touch_index: int = -1
var _base: Sprite2D
var _knob: Sprite2D
var _root: Node2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_root = Node2D.new()
	add_child(_root)
	_base = Sprite2D.new()
	_base.texture = SpriteDB.texture("joy_base")
	_base.modulate = Color(1, 1, 1, 0.55)
	_root.add_child(_base)
	_knob = Sprite2D.new()
	_knob.texture = SpriteDB.texture("joy_knob")
	_knob.modulate = Color(1, 1, 1, 0.85)
	_root.add_child(_knob)
	_root.visible = false
	GameManager.move_vector = Vector2.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var touch: bool = event.pressed
		var pos: Vector2 = event.position
		if touch and not _active:
			_active = true
			_touch_index = event.get_index() if event is InputEventScreenTouch else -1
			_show(pos)
			get_viewport().set_input_as_handled()
		elif not touch and _active and (not event is InputEventScreenTouch or event.get_index() == _touch_index):
			_hide()
	elif event is InputEventScreenDrag and _active and event.get_index() == _touch_index:
		_update(event.position)
	elif event is InputEventMouseMotion and _active:
		_update(event.position)

func _show(pos: Vector2) -> void:
	_root.visible = true
	_root.position = pos
	_base.position = Vector2.ZERO
	_knob.position = Vector2.ZERO
	GameManager.move_vector = Vector2.ZERO

func _update(pos: Vector2) -> void:
	var v: Vector2 = pos - _root.position
	var l: float = v.length()
	if l > RADIUS:
		v = v / l * RADIUS
	_knob.position = v
	var stick: Vector2 = v / RADIUS
	if stick.length() < 0.14:
		stick = Vector2.ZERO
	GameManager.move_vector = stick

func _hide() -> void:
	_active = false
	_touch_index = -1
	_root.visible = false
	GameManager.move_vector = Vector2.ZERO
