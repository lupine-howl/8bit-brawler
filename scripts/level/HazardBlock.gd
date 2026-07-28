extends Area2D
## Red hazard: periodic damage ticks while a player overlaps.
## Pulses bright/dark red so the danger zone reads clearly.

@export var damage: float = 1.0
@export var tick_interval: float = 0.45
@export var pulse_hz: float = 2.6

const Palette := preload("res://scripts/level/ArenaPalette.gd")

var _bodies_inside: Dictionary = {} # instance_id -> Node
var _tick_left: float = 0.0
var _visuals: Array[ColorRect] = []
var _pulse_t: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # players
	for child in get_children():
		if child is ColorRect:
			_visuals.append(child)


func _process(delta: float) -> void:
	_pulse_t += delta
	var wave := 0.5 + 0.5 * sin(_pulse_t * TAU * pulse_hz)
	# Dark warning red ↔ hot danger orange-red.
	var color: Color = Palette.HAZARD_RED.lerp(Color("ff6a3a"), wave)
	var glow := 0.75 + 0.25 * wave
	for visual in _visuals:
		visual.color = color
		visual.modulate = Color(glow, glow, glow, 1.0)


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
