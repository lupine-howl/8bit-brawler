extends Camera2D
## Centers on the average active-player position, clamped to the arena.
## Also keeps fighters from leaving the visible zone on the left/right.
## Uses exponential smoothing + optional pixel snap to avoid jerky scroll.

@export var player_half_width: float = 6.0
@export var follow_speed: float = 14.0 ## Higher = snappier; exponential chase
@export var snap_to_pixel: bool = true ## Helps integer-scale viewports

var world_rect: Rect2 = Rect2(0, 0, 960, 528)
var _players_root: Node2D
var _has_target: bool = false


func configure(world: Rect2, players_root: Node2D) -> void:
	world_rect = world
	_players_root = players_root
	enabled = true
	make_current()
	limit_left = int(world_rect.position.x)
	limit_top = int(world_rect.position.y)
	limit_right = int(world_rect.end.x)
	limit_bottom = int(world_rect.end.y)
	# Built-in smoothing fights manual follow; we lerp ourselves.
	limit_smoothed = false
	position_smoothing_enabled = false
	drag_horizontal_enabled = false
	drag_vertical_enabled = false
	_snap_to_targets()


func _physics_process(delta: float) -> void:
	_follow_players(delta)
	_clamp_players_horizontal()


func _follow_players(delta: float) -> void:
	var target := _clamped_average()
	if target == Vector2.INF:
		_has_target = false
		return
	if not _has_target:
		global_position = target
		_has_target = true
	else:
		# Frame-rate independent exponential smoothing.
		var t := 1.0 - exp(-follow_speed * delta)
		global_position = global_position.lerp(target, t)
	if snap_to_pixel:
		global_position = global_position.round()


func _snap_to_targets() -> void:
	var target := _clamped_average()
	if target != Vector2.INF:
		global_position = target.round() if snap_to_pixel else target
		_has_target = true
	_clamp_players_horizontal()


func _clamped_average() -> Vector2:
	var target := _average_player_position()
	if target == Vector2.INF:
		return Vector2.INF
	var half := _view_half()
	var min_pos := world_rect.position + half
	var max_pos := world_rect.end - half
	if max_pos.x < min_pos.x:
		min_pos.x = world_rect.get_center().x
		max_pos.x = min_pos.x
	if max_pos.y < min_pos.y:
		min_pos.y = world_rect.get_center().y
		max_pos.y = min_pos.y
	return target.clamp(min_pos, max_pos)


func _clamp_players_horizontal() -> void:
	## Soft camera cage on X only — world borders handle the map edges.
	if _players_root == null:
		return
	var half := _view_half()
	var left := global_position.x - half.x + player_half_width
	var right := global_position.x + half.x - player_half_width
	for player in _players_root.get_children():
		if player == null or not player is Node2D:
			continue
		if not bool(player.get("visible")):
			continue
		if player.get("_controls_enabled") == false:
			continue
		if player.get("_dying") == true:
			continue
		var p: Node2D = player
		var x := clampf(p.global_position.x, left, right)
		if not is_equal_approx(x, p.global_position.x):
			p.global_position.x = x
			if player is CharacterBody2D:
				var body := player as CharacterBody2D
				if (body.velocity.x < 0.0 and x <= left + 0.01) or (body.velocity.x > 0.0 and x >= right - 0.01):
					body.velocity.x = 0.0


func _average_player_position() -> Vector2:
	if _players_root == null:
		return Vector2.INF
	var gm: Node = get_node_or_null("/root/GameManager")
	var sum := Vector2.ZERO
	var n := 0
	for player in _players_root.get_children():
		if player == null or not player.visible:
			continue
		if player.get("_dying") == true:
			continue
		var idx: int = int(player.get("player_index"))
		if gm != null and not bool(gm.call("is_player_active", idx)):
			continue
		sum += player.global_position
		n += 1
	if n <= 0:
		return Vector2.INF
	return sum / float(n)


func _view_half() -> Vector2:
	var size := get_viewport_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		size = Vector2(320, 180)
	return (size * 0.5) / zoom
