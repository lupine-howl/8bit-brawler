extends Node2D
## Spawns Speed / Jump / Bullets pickups on a random interval.

const PowerUpScene := preload("res://scenes/PowerUp.tscn")
const PowerUpScript := preload("res://scripts/powerups/PowerUp.gd")

@export var min_spawn_interval: float = 6.0
@export var max_spawn_interval: float = 12.0
@export var buff_duration_seconds: float = 30.0
@export var max_alive: int = 2
@export var auto_start: bool = true

var level_generator: Node = null

var _rng := RandomNumberGenerator.new()
var _time_left: float = 0.0
var _running: bool = false


func _ready() -> void:
	_rng.randomize()
	_schedule_next()
	_running = auto_start


func start_spawning() -> void:
	_running = true
	if _time_left <= 0.0:
		_schedule_next()


func stop_spawning() -> void:
	_running = false


func clear_pickups() -> void:
	for child in get_children():
		child.queue_free()


func _physics_process(delta: float) -> void:
	if not _running:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	_try_spawn()
	_schedule_next()


func _schedule_next() -> void:
	var lo := minf(min_spawn_interval, max_spawn_interval)
	var hi := maxf(min_spawn_interval, max_spawn_interval)
	_time_left = _rng.randf_range(lo, hi)


func _try_spawn() -> void:
	if _alive_count() >= max_alive:
		return
	var pos := _pick_position()
	if pos == Vector2.INF:
		return
	var pickup := PowerUpScene.instantiate()
	var types := [
		PowerUpScript.TYPE_SPEED,
		PowerUpScript.TYPE_JUMP,
		PowerUpScript.TYPE_BULLETS,
	]
	var chosen: StringName = types[_rng.randi_range(0, types.size() - 1)]
	pickup.call("setup", chosen, buff_duration_seconds)
	add_child(pickup)
	pickup.global_position = pos


func _alive_count() -> int:
	var n := 0
	for child in get_children():
		if is_instance_valid(child):
			n += 1
	return n


func _pick_position() -> Vector2:
	if level_generator != null and level_generator.has_method("get_powerup_positions"):
		var points: Array = level_generator.call("get_powerup_positions")
		if points.size() > 0:
			return points[_rng.randi_range(0, points.size() - 1)]
	# Fallback: mid-air-ish slots across the screen.
	return Vector2(_rng.randf_range(24, 296), _rng.randf_range(40, 130))
