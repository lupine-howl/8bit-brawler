extends AnimatableBody2D
## Horizontal or vertical ping-pong platform that carries riders.

@export var move_speed: float = 36.0

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _progress: float = 0.0
var _forward: bool = true


func setup(from_pos: Vector2, to_pos: Vector2, speed: float = 36.0) -> void:
	_from = from_pos
	_to = to_pos
	move_speed = speed
	global_position = _from
	_progress = 0.0
	_forward = true


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	if _from == Vector2.ZERO and _to == Vector2.ZERO:
		_from = global_position
		_to = global_position + Vector2(48, 0)


func _physics_process(delta: float) -> void:
	var distance := _from.distance_to(_to)
	if distance < 0.001:
		return
	var step := (move_speed * delta) / distance
	if _forward:
		_progress = minf(_progress + step, 1.0)
		if _progress >= 1.0:
			_forward = false
	else:
		_progress = maxf(_progress - step, 0.0)
		if _progress <= 0.0:
			_forward = true
	global_position = _from.lerp(_to, _progress)
