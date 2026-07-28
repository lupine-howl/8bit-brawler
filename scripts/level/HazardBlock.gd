extends Area2D
## Red hazard: periodic damage ticks while a player overlaps.
## Damage model decision: ticks (not instant KO). Health wiring in slice-06.

@export var damage: float = 1.0
@export var tick_interval: float = 0.45

var _bodies_inside: Dictionary = {} # instance_id -> Node
var _tick_left: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # players


func _physics_process(delta: float) -> void:
	if _bodies_inside.is_empty():
		_tick_left = 0.0
		return
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left = tick_interval
	for body in _bodies_inside.values():
		if body != null and body.has_method("take_damage"):
			body.take_damage(damage, global_position)


func _on_body_entered(body: Node) -> void:
	_bodies_inside[body.get_instance_id()] = body


func _on_body_exited(body: Node) -> void:
	_bodies_inside.erase(body.get_instance_id())
