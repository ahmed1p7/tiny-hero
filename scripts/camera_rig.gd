class_name CameraRig
extends Camera2D
## Smooth follow camera with decaying shake.

## Set by the world on build (defaults match the procedural map size).
static var WORLD_RECT := Rect2(0, 0, MapGen.WORLD_SIZE, MapGen.WORLD_SIZE)

var _shake: float = 0.0

func _ready() -> void:
        position_smoothing_enabled = true
        position_smoothing_speed = 8.0
        make_current()
        EventBus.shake_requested.connect(func(s: float): _shake = maxf(_shake, s))

## Keeps the view inside the baked ground. The visible area depends on the
## screen size, so on tall phones the camera has more to clamp.
func _clamp_to_world() -> void:
        var half: Vector2 = get_viewport_rect().size * 0.5 / zoom
        if half.x * 2.0 >= WORLD_RECT.size.x:
                position.x = WORLD_RECT.get_center().x
        else:
                position.x = clampf(position.x, WORLD_RECT.position.x + half.x, WORLD_RECT.end.x - half.x)
        if half.y * 2.0 >= WORLD_RECT.size.y:
                position.y = WORLD_RECT.get_center().y
        else:
                position.y = clampf(position.y, WORLD_RECT.position.y + half.y, WORLD_RECT.end.y - half.y)

func _process(delta: float) -> void:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player != null and is_instance_valid(player):
                position = player.position
        _clamp_to_world()
        if _shake > 0.1:
                offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
                _shake = move_toward(_shake, 0.0, 14.0 * delta)
        else:
                offset = Vector2.ZERO
                _shake = 0.0
