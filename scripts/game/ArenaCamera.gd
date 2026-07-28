extends Camera2D
## Centers on the average active-player position, clamped to the arena.
## Also keeps fighters from leaving the visible zone on the left/right.
## Uses exponential smoothing + optional pixel snap to avoid jerky scroll.
## Optional dynamic zoom pulls out a little when fighters spread apart.

@export var player_half_width: float = 6.0
@export var follow_speed: float = 14.0 ## Higher = snappier; exponential chase
@export var snap_to_pixel: bool = true ## Helps integer-scale viewports

@export_group("Dynamic Zoom")
## When on, zoom out a little if living players get far apart, then ease back in.
@export var dynamic_zoom_enabled: bool = false
@export var zoom_close: float = 1.0 ## Zoom when the pack is tight (1 = default)
@export var zoom_far: float = 0.82 ## Zoom when the pack is spread (lower = more pulled out)
@export var zoom_close_distance: float = 90.0 ## Max player span at/below this → zoom_close
@export var zoom_far_distance: float = 220.0 ## Max player span at/above this → zoom_far
@export var zoom_speed: float = 3.5 ## How fast zoom eases toward the target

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
	zoom = Vector2(zoom_close, zoom_close)
	_snap_to_targets()


func _physics_process(delta: float) -> void:
	_follow_players(delta)
	_update_dynamic_zoom(delta)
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


func _update_dynamic_zoom(delta: float) -> void:
	if not dynamic_zoom_enabled:
		var base := Vector2(zoom_close, zoom_close)
		if not zoom.is_equal_approx(base):
			zoom = base
		return
	var span := _player_span()
	var z_close := maxf(zoom_close, 0.05)
	var z_far := clampf(zoom_far, 0.05, z_close)
	var t := 0.0
	if zoom_far_distance > zoom_close_distance:
		t = clampf(
			(span - zoom_close_distance) / (zoom_far_distance - zoom_close_distance),
			0.0,
			1.0,
		)
	elif span >= zoom_far_distance:
		t = 1.0
	var desired := lerpf(z_close, z_far, t)
	var blend := 1.0 - exp(-zoom_speed * delta)
	var next := lerpf(zoom.x, desired, blend)
	zoom = Vector2(next, next)


func _player_span() -> float:
	var positions := _active_player_positions()
	if positions.size() < 2:
		return 0.0
	var min_p := positions[0]
	var max_p := positions[0]
	for p in positions:
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	var size := max_p - min_p
	return maxf(size.x, size.y)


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
	var positions := _active_player_positions()
	if positions.is_empty():
		return Vector2.INF
	var sum := Vector2.ZERO
	for p in positions:
		sum += p
	return sum / float(positions.size())


func _active_player_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _players_root == null:
		return out
	var gm: Node = get_node_or_null("/root/GameManager")
	for player in _players_root.get_children():
		if player == null or not player.visible:
			continue
		if player.get("_dying") == true:
			continue
		var idx: int = int(player.get("player_index"))
		if gm != null and not bool(gm.call("is_player_active", idx)):
			continue
		out.append(player.global_position)
	return out


func _view_half() -> Vector2:
	var size := get_viewport_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		size = Vector2(320, 180)
	return (size * 0.5) / zoom
