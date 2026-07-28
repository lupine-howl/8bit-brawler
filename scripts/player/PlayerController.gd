class_name PlayerController
extends CharacterBody2D
## Exported square fighter. Reads p{n}_* actions from InputMapSetup.

signal buffs_changed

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
@export var climb_speed: float = 70.0

@export_group("Combat")
@export var melee_damage: float = 1.0
@export var melee_range: float = 14.0
@export var melee_cooldown: float = 0.35
@export var shoot_cooldown: float = 0.4
@export var bullet_speed: float = 160.0
@export var bullet_damage: float = 1.0
@export var bullet_lifetime: float = 1.2
@export var knockback_force: float = 140.0

@export_group("Buffs")
@export var speed_buff_mult: float = 1.5
@export var jump_buff_mult: float = 1.35
@export var bullet_buff_mult: float = 1.5
@export var buff_duration_seconds: float = 30.0
@export var antigrav_fly_speed: float = 80.0
@export var antigrav_lift_impulse: float = -70.0
@export var autofire_cooldown: float = 0.1

@export_group("Visual")
@export var player_color: Color = Color(0.91, 0.38, 0.29, 1.0)

# Typed loosely so fresh clones work before Godot builds class_name cache.
const ProjectileScene := preload("res://scenes/Projectile.tscn")

@onready var ability_set: Node = $AbilitySet
@onready var visual: Node2D = $PlayerVisual
@onready var health: Node = $Health
@onready var melee_hitbox: Area2D = $MeleeHitbox

var facing: int = 1
var respawn_position: Vector2 = Vector2.ZERO
var projectile_container: Node = null
## Used to pick stock-loss respawns near the fight (same screen) instead of a far corner.
var level_generator: Node = null
var character_data: Resource = null
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _air_jumps_left: int = 0
var _melee_cd_left: float = 0.0
var _shoot_cd_left: float = 0.0
var _hurt_invuln_left: float = 0.0
var _controls_enabled: bool = true
var _ladder_overlaps: int = 0
var _climbing: bool = false
var _dying: bool = false
var _death_tween: Tween = null

# Buff timers (seconds remaining).
var _speed_buff_left: float = 0.0
var _jump_buff_left: float = 0.0
var _bullet_buff_left: float = 0.0
var _invuln_buff_left: float = 0.0
var _antigrav_buff_left: float = 0.0
var _autofire_buff_left: float = 0.0


func _ready() -> void:
	add_to_group("players")
	visual.set_color(player_color)
	motion_mode = MOTION_MODE_GROUNDED
	respawn_position = global_position
	if not health.knocked_out.is_connected(_on_knocked_out):
		health.knocked_out.connect(_on_knocked_out)
	if not health.eliminated.is_connected(_on_eliminated):
		health.eliminated.connect(_on_eliminated)
	# Keep Health export in sync with legacy max_health expectations via Health node.


func _physics_process(delta: float) -> void:
	var buffs_before := active_buff_codes()
	_tick_timers(delta)
	_refresh_buff_presentation(buffs_before)
	if _dying or not _controls_enabled or bool(health.get("is_eliminated")):
		velocity = Vector2.ZERO
		return
	if _antigrav_buff_left > 0.0:
		_climbing = false
		_handle_antigrav_move(delta)
		_handle_combat()
		move_and_slide()
		_update_visual_state()
		return
	_update_climbing_state()
	if _climbing:
		_handle_ladder_move(delta)
		_handle_jump() # allows jump-off
		_handle_combat()
		move_and_slide()
		if _climbing:
			_coyote_left = coyote_time
		_update_visual_state()
		return
	_apply_gravity(delta)
	_handle_horizontal(delta)
	_handle_jump()
	_handle_combat()
	move_and_slide()
	_update_coyote(delta)
	_update_visual_state()


func _tick_timers(delta: float) -> void:
	_melee_cd_left = maxf(_melee_cd_left - delta, 0.0)
	_shoot_cd_left = maxf(_shoot_cd_left - delta, 0.0)
	_speed_buff_left = maxf(_speed_buff_left - delta, 0.0)
	_jump_buff_left = maxf(_jump_buff_left - delta, 0.0)
	_bullet_buff_left = maxf(_bullet_buff_left - delta, 0.0)
	_invuln_buff_left = maxf(_invuln_buff_left - delta, 0.0)
	_antigrav_buff_left = maxf(_antigrav_buff_left - delta, 0.0)
	_autofire_buff_left = maxf(_autofire_buff_left - delta, 0.0)
	_hurt_invuln_left = maxf(_hurt_invuln_left - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
	velocity.y = minf(velocity.y + gravity * gravity_scale * delta, max_fall_speed)


func _handle_horizontal(delta: float) -> void:
	var axis := Input.get_axis(_action("left"), _action("right"))
	if axis != 0.0:
		facing = 1 if axis > 0.0 else -1
	if not ability_set.can(&"run"):
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		return
	var target_speed := axis * move_speed * _speed_multiplier()
	if axis != 0.0:
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _handle_jump() -> void:
	if Input.is_action_just_pressed(_action("jump")):
		_jump_buffer_left = jump_buffer

	var wants_jump := _jump_buffer_left > 0.0
	if not wants_jump:
		return

	var grounded := is_on_floor() or _coyote_left > 0.0 or _climbing
	if grounded and ability_set.can(&"jump"):
		_perform_jump(false)
	elif (not is_on_floor()) and (not _climbing) and _air_jumps_left > 0 and ability_set.can(&"double_jump"):
		_perform_jump(true)


func _perform_jump(is_double: bool) -> void:
	velocity.y = jump_velocity * _jump_multiplier()
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	_climbing = false
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("jump")
	if is_double:
		_air_jumps_left = maxi(_air_jumps_left - 1, 0)
		if visual.has_method("play_oneshot"):
			visual.call("play_oneshot", &"double_jump")
		else:
			visual.play(&"double_jump")
	else:
		_air_jumps_left = 1 if ability_set.can(&"double_jump") else 0


func enter_ladder(_ladder: Node) -> void:
	_ladder_overlaps += 1


func exit_ladder(_ladder: Node) -> void:
	_ladder_overlaps = maxi(_ladder_overlaps - 1, 0)
	if _ladder_overlaps == 0:
		_climbing = false


func _update_climbing_state() -> void:
	if _ladder_overlaps <= 0 or not ability_set.can(&"climb"):
		_climbing = false
		return
	var climb_axis := Input.get_axis(_action("up"), _action("down"))
	if absf(climb_axis) > 0.2:
		_climbing = true


func _handle_ladder_move(delta: float) -> void:
	var climb_axis := Input.get_axis(_action("up"), _action("down"))
	var move_axis := Input.get_axis(_action("left"), _action("right"))
	if move_axis != 0.0:
		facing = 1 if move_axis > 0.0 else -1
	if ability_set.can(&"run"):
		velocity.x = move_axis * move_speed * 0.45 * _speed_multiplier()
	else:
		velocity.x = 0.0
	velocity.y = climb_axis * climb_speed
	# Tiny settle so standing still on a ladder doesn't jitter.
	if absf(climb_axis) < 0.1 and absf(velocity.x) < 0.1:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)


func _handle_antigrav_move(delta: float) -> void:
	## No gravity; Up/Down fly, Left/Right still need run unlock.
	_handle_horizontal(delta)
	var fly_axis := Input.get_axis(_action("up"), _action("down"))
	if absf(fly_axis) > 0.1:
		velocity.y = fly_axis * antigrav_fly_speed
	else:
		velocity.y = move_toward(velocity.y, 0.0, antigrav_fly_speed * 4.0 * delta)


func _handle_combat() -> void:
	if Input.is_action_just_pressed(_action("melee")) and _melee_cd_left <= 0.0:
		if ability_set.can(&"melee"):
			_melee_cd_left = melee_cooldown
			if visual.has_method("play_oneshot"):
				visual.call("play_oneshot", &"melee")
			else:
				visual.play(&"melee")
			melee_hitbox.call("configure", self, melee_damage, melee_range, facing)
			melee_hitbox.call("strike")

	# Autofire sprays while the buff is active; otherwise one shot per press.
	var wants_shoot := _autofire_buff_left > 0.0 or Input.is_action_just_pressed(_action("shoot"))
	if wants_shoot and _shoot_cd_left <= 0.0:
		if ability_set.can(&"shoot"):
			var cd := shoot_cooldown / _bullet_multiplier()
			if _autofire_buff_left > 0.0:
				cd = minf(cd, autofire_cooldown)
			_shoot_cd_left = cd
			if visual.has_method("play_oneshot"):
				visual.call("play_oneshot", &"shoot")
			else:
				visual.play(&"shoot")
			_spawn_projectile()


func _update_coyote(delta: float) -> void:
	if is_on_floor():
		_coyote_left = coyote_time
		_air_jumps_left = 1 if ability_set.can(&"double_jump") else 0
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)
	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)


func _update_visual_state() -> void:
	if visual.has_method("set_facing"):
		visual.call("set_facing", facing)
	# One-shot attack/hurt anims are owned by PlayerVisual until they finish.
	if visual.has_method("is_oneshot_playing") and bool(visual.call("is_oneshot_playing")):
		return
	if _climbing:
		var climbing_move := absf(velocity.y) > 8.0 or absf(velocity.x) > 8.0
		visual.play(&"climb" if climbing_move else &"idle")
		return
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


## Called by power-ups. Re-pickup refreshes duration for that buff type.
func apply_buff(buff_type: StringName, duration: float = -1.0) -> void:
	var seconds := buff_duration_seconds if duration < 0.0 else duration
	match buff_type:
		&"speed":
			_speed_buff_left = seconds
		&"jump":
			_jump_buff_left = seconds
		&"bullets":
			_bullet_buff_left = seconds
		&"invincible":
			_invuln_buff_left = seconds
		&"antigrav":
			_antigrav_buff_left = seconds
			_climbing = false
			velocity.y = minf(velocity.y, antigrav_lift_impulse)
		&"autofire":
			_autofire_buff_left = seconds
		_:
			return
	_update_buff_visual()
	buffs_changed.emit()


func active_buff_codes() -> String:
	var codes := ""
	if _speed_buff_left > 0.0:
		codes += "S"
	if _jump_buff_left > 0.0:
		codes += "J"
	if _bullet_buff_left > 0.0:
		codes += "B"
	if _invuln_buff_left > 0.0:
		codes += "I"
	if _antigrav_buff_left > 0.0:
		codes += "G"
	if _autofire_buff_left > 0.0:
		codes += "F"
	return codes


func _refresh_buff_presentation(buffs_before: String) -> void:
	var now := active_buff_codes()
	if now != buffs_before:
		_update_buff_visual()
		buffs_changed.emit()


func _update_buff_visual() -> void:
	if visual.has_method("apply_buff_visuals"):
		visual.call("apply_buff_visuals", {
			"speed": _speed_buff_left > 0.0,
			"jump": _jump_buff_left > 0.0,
			"bullets": _bullet_buff_left > 0.0,
			"invincible": _invuln_buff_left > 0.0,
			"antigrav": _antigrav_buff_left > 0.0,
			"autofire": _autofire_buff_left > 0.0,
		})
	else:
		visual.call(
			"set_buff_tint",
			_speed_buff_left > 0.0,
			_jump_buff_left > 0.0,
			_bullet_buff_left > 0.0,
		)


## Central damage entry (hazards, melee, bullets). Optional attacker for scoring.
func take_damage(amount: float, from_global: Vector2 = Vector2.ZERO, from_player: Node = null) -> void:
	if amount <= 0.0 or _hurt_invuln_left > 0.0 or _invuln_buff_left > 0.0 or _dying:
		return
	if bool(health.get("is_eliminated")):
		return
	var stocks_before: int = int(health.get("stocks"))
	var eliminated_before: bool = bool(health.get("is_eliminated"))
	if not bool(health.call("apply_damage", amount)):
		return
	_hurt_invuln_left = 0.45
	_score_damage(from_player, stocks_before, eliminated_before)
	if visual.has_method("play_oneshot"):
		visual.call("play_oneshot", &"hurt")
	else:
		visual.play(&"hurt")
	# Respawn / eliminate handlers already ran if a stock was lost.
	if _dying or bool(health.get("is_eliminated")) or int(health.get("stocks")) < stocks_before:
		return
	var push_dir := 1
	if from_global != Vector2.ZERO:
		push_dir = 1 if global_position.x >= from_global.x else -1
	velocity.x = knockback_force * push_dir
	velocity.y = minf(velocity.y, jump_velocity * 0.35)


func _score_damage(from_player: Node, stocks_before: int, eliminated_before: bool) -> void:
	if from_player == null or not is_instance_valid(from_player):
		return
	if from_player == self:
		return
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm == null:
		return
	var attacker_index: int = int(from_player.get("player_index"))
	gm.call("register_hit", attacker_index)
	var stock_lost := int(health.get("stocks")) < stocks_before
	var just_eliminated := bool(health.get("is_eliminated")) and not eliminated_before
	if stock_lost or just_eliminated:
		gm.call("register_kill", attacker_index)


func apply_spring(impulse_y: float) -> void:
	velocity.y = impulse_y
	_coyote_left = 0.0
	_jump_buffer_left = 0.0
	_air_jumps_left = 1 if ability_set.can(&"double_jump") else 0
	visual.play(&"jump")


func _spawn_projectile() -> void:
	var bullet := ProjectileScene.instantiate()
	var parent := projectile_container
	if parent == null:
		parent = get_tree().current_scene
	var mult := _bullet_multiplier()
	bullet.call(
		"setup",
		self,
		facing,
		bullet_speed * maxf(mult * 0.85, 1.0),
		bullet_damage * mult,
		bullet_lifetime,
		player_color,
	)
	parent.add_child(bullet)
	bullet.global_position = global_position + Vector2(facing * 10.0, 0.0)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("shoot")


func apply_character_data(data: Resource) -> void:
	character_data = data
	if data == null:
		return
	player_color = data.get("primary_color")
	if visual:
		if visual.has_method("apply_character_data"):
			visual.call("apply_character_data", data)
		else:
			visual.set_color(player_color)
		_update_buff_visual()
	_sync_abilities_from_character(data)


func _sync_abilities_from_character(data: Resource) -> void:
	if ability_set == null:
		return
	var frames: SpriteFrames = CharacterData.load_sprite_frames(data)
	if frames == null:
		ability_set.call("use_square_defaults")
	else:
		ability_set.call("apply_from_sprite_frames", frames)
	_air_jumps_left = 1 if ability_set.can(&"double_jump") else 0


func reset_for_match() -> void:
	_cancel_death_tween()
	_dying = false
	_controls_enabled = true
	visible = true
	rotation = 0.0
	modulate = Color(1, 1, 1, 1)
	velocity = Vector2.ZERO
	_hurt_invuln_left = 0.0
	_ladder_overlaps = 0
	_climbing = false
	_air_jumps_left = 1 if ability_set.can(&"double_jump") else 0
	_speed_buff_left = 0.0
	_jump_buff_left = 0.0
	_bullet_buff_left = 0.0
	_invuln_buff_left = 0.0
	_antigrav_buff_left = 0.0
	_autofire_buff_left = 0.0
	_update_buff_visual()
	buffs_changed.emit()
	health.call("reset_match")


func _on_knocked_out(_stocks_remaining: int) -> void:
	var death_pos := global_position
	_play_death_animation(func() -> void:
		var spawn := _pick_respawn_near(death_pos)
		respawn_position = spawn
		global_position = spawn
		velocity = Vector2.ZERO
		rotation = 0.0
		modulate = Color(1, 1, 1, 1)
		_dying = false
		_controls_enabled = true
		visible = true
		_hurt_invuln_left = 1.0
	)


func _pick_respawn_near(anchor: Vector2) -> Vector2:
	if level_generator != null and level_generator.has_method("pick_respawn_near"):
		return level_generator.call("pick_respawn_near", anchor) as Vector2
	return respawn_position


func _on_eliminated() -> void:
	_play_death_animation(func() -> void:
		_dying = false
		_controls_enabled = false
		velocity = Vector2.ZERO
		visible = false
		rotation = 0.0
		modulate = Color(1, 1, 1, 1)
		print("Player P%d eliminated" % player_index)
	)


func _play_death_animation(on_done: Callable) -> void:
	## Tip ±90° then fade out (stock loss respawns afterward).
	if _dying:
		return
	_dying = true
	_controls_enabled = false
	velocity = Vector2.ZERO
	_cancel_death_tween()
	var tip: float = (1.0 if randf() < 0.5 else -1.0) * (PI * 0.5)
	# Prefer tipping in the facing direction ("forward") half the time.
	if randf() < 0.5:
		tip = float(facing) * (PI * 0.5)
	_death_tween = create_tween()
	_death_tween.set_parallel(true)
	_death_tween.tween_property(self, "rotation", tip, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_death_tween.tween_property(self, "modulate:a", 0.0, 0.38).set_delay(0.08)
	_death_tween.set_parallel(false)
	_death_tween.tween_callback(on_done)


func _cancel_death_tween() -> void:
	if _death_tween != null and is_instance_valid(_death_tween):
		_death_tween.kill()
	_death_tween = null
