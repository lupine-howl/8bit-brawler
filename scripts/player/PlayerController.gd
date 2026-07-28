class_name PlayerController
extends CharacterBody2D
## Exported square fighter. Reads p{n}_* actions from InputMapSetup.
## Combat actions are stubbed to AbilitySet gates; full combat lands in later slices.

@export_range(1, 4) var player_index: int = 1:
	set(value):
		player_index = clampi(value, 1, 4)

@export_group("Movement")
@export var move_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 800.0
@export var jump_velocity: float = -210.0
@export var coyote_time: float = 0.08
@export var jump_buffer: float = 0.1
@export var gravity_scale: float = 1.0
@export var max_fall_speed: float = 320.0

@export_group("Combat")
@export var melee_damage: float = 1.0
@export var melee_range: float = 14.0
@export var melee_cooldown: float = 0.35
@export var shoot_cooldown: float = 0.4
@export var bullet_speed: float = 160.0
@export var bullet_damage: float = 1.0
@export var bullet_lifetime: float = 1.2
@export var max_health: float = 3.0
@export var knockback_force: float = 140.0

@export_group("Buffs")
@export var speed_buff_mult: float = 1.5
@export var jump_buff_mult: float = 1.35
@export var bullet_buff_mult: float = 1.5
@export var buff_duration_seconds: float = 30.0

@export_group("Visual")
@export var player_color: Color = Color(0.91, 0.38, 0.29, 1.0)

# Typed loosely so fresh clones work before Godot builds class_name cache.
@onready var ability_set: Node = $AbilitySet
@onready var visual: Node2D = $PlayerVisual

var facing: int = 1
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _melee_cd_left: float = 0.0
var _shoot_cd_left: float = 0.0
var _hurt_invuln_left: float = 0.0

# Buff timers (seconds remaining). Wired for power-ups in later slices.
var _speed_buff_left: float = 0.0
var _jump_buff_left: float = 0.0
var _bullet_buff_left: float = 0.0


func _ready() -> void:
	visual.set_color(player_color)
	motion_mode = MOTION_MODE_GROUNDED


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_apply_gravity(delta)
	_handle_horizontal(delta)
	_handle_jump()
	_handle_combat_stubs()
	move_and_slide()
	_update_coyote(delta)
	_update_visual_state()


func _tick_timers(delta: float) -> void:
	_melee_cd_left = maxf(_melee_cd_left - delta, 0.0)
	_shoot_cd_left = maxf(_shoot_cd_left - delta, 0.0)
	_speed_buff_left = maxf(_speed_buff_left - delta, 0.0)
	_jump_buff_left = maxf(_jump_buff_left - delta, 0.0)
	_bullet_buff_left = maxf(_bullet_buff_left - delta, 0.0)
	_hurt_invuln_left = maxf(_hurt_invuln_left - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
	velocity.y = minf(velocity.y + gravity * gravity_scale * delta, max_fall_speed)


func _handle_horizontal(delta: float) -> void:
	var axis := Input.get_axis(_action("left"), _action("right"))
	var target_speed := axis * move_speed * _speed_multiplier()
	if axis != 0.0:
		facing = 1 if axis > 0.0 else -1
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _handle_jump() -> void:
	if Input.is_action_just_pressed(_action("jump")):
		_jump_buffer_left = jump_buffer

	var wants_jump := _jump_buffer_left > 0.0
	var can_coyote := _coyote_left > 0.0
	if wants_jump and (is_on_floor() or can_coyote) and ability_set.can(&"jump"):
		velocity.y = jump_velocity * _jump_multiplier()
		_jump_buffer_left = 0.0
		_coyote_left = 0.0


func _handle_combat_stubs() -> void:
	# Full hitboxes/projectiles arrive in combat slices; gates are exercised now.
	if Input.is_action_just_pressed(_action("melee")) and _melee_cd_left <= 0.0:
		if ability_set.can(&"melee"):
			_melee_cd_left = melee_cooldown
			visual.play(&"melee")

	if Input.is_action_just_pressed(_action("shoot")) and _shoot_cd_left <= 0.0:
		if ability_set.can(&"shoot"):
			_shoot_cd_left = shoot_cooldown / _bullet_multiplier()
			visual.play(&"shoot")


func _update_coyote(delta: float) -> void:
	if is_on_floor():
		_coyote_left = coyote_time
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)
	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)


func _update_visual_state() -> void:
	if not is_on_floor():
		visual.play(&"jump" if velocity.y < 0.0 else &"fall")
	elif absf(velocity.x) > 8.0:
		visual.play(&"run")
	else:
		visual.play(&"idle")


func _action(suffix: String) -> StringName:
	return StringName("p%d_%s" % [player_index, suffix])


func _speed_multiplier() -> float:
	return speed_buff_mult if _speed_buff_left > 0.0 else 1.0


func _jump_multiplier() -> float:
	return jump_buff_mult if _jump_buff_left > 0.0 else 1.0


func _bullet_multiplier() -> float:
	return bullet_buff_mult if _bullet_buff_left > 0.0 else 1.0


## Called by power-ups later.
func apply_buff(buff_type: StringName, duration: float = -1.0) -> void:
	var seconds := buff_duration_seconds if duration < 0.0 else duration
	match buff_type:
		&"speed":
			_speed_buff_left = seconds
		&"jump":
			_jump_buff_left = seconds
		&"bullets":
			_bullet_buff_left = seconds


## Hazard / combat entry point. HP deduction arrives in slice-06; knockback works now.
func take_damage(amount: float, from_global: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0.0 or _hurt_invuln_left > 0.0:
		return
	_hurt_invuln_left = 0.45
	visual.play(&"hurt")
	var push_dir := 1
	if from_global != Vector2.ZERO:
		push_dir = 1 if global_position.x >= from_global.x else -1
	velocity.x = knockback_force * push_dir
	velocity.y = minf(velocity.y, jump_velocity * 0.35)


## Pink springboards call this with a negative impulse.
func apply_spring(impulse_y: float) -> void:
	velocity.y = impulse_y
	_coyote_left = 0.0
	_jump_buffer_left = 0.0
	visual.play(&"jump")
