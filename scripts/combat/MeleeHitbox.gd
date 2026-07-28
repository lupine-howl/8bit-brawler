extends Area2D
## Short-range melee strike. Uses a physics shape query (not a lingering Area2D
## overlap) so range stays honest, and probes tiles for mining.

@export var active_time: float = 0.12
@export var max_range_px: float = 16.0

var _owner_player: Node = null
var _damage: float = 1.0
var _range_px: float = 14.0
var _facing: int = 1
var _hit_ids: Dictionary = {}
var _mined_this_strike: bool = false


func _ready() -> void:
	# Visual/logical helper only — hits are resolved via space query on strike.
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)


func configure(owner_player: Node, damage: float, range_px: float, facing: int) -> void:
	_owner_player = owner_player
	_damage = damage
	_range_px = minf(range_px, max_range_px)
	_facing = 1 if facing >= 0 else -1
	# Keep the child shape matched for debugging / future VFX.
	var shape_node := $CollisionShape2D
	if shape_node and shape_node.shape is RectangleShape2D:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(_range_px, 12.0)
		shape_node.shape = rect
	position = Vector2(_facing * (_range_px * 0.5 + 4.0), 0.0)


func strike() -> void:
	_hit_ids.clear()
	_mined_this_strike = false
	_resolve_hits()


func _resolve_hits() -> void:
	if _owner_player == null or not is_instance_valid(_owner_player):
		return
	var world: World2D = _owner_player.get_world_2d()
	if world == null:
		return
	var space := world.direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = Vector2(_range_px, 12.0)
	var center: Vector2 = (
		_owner_player.global_position
		+ Vector2(float(_facing) * (_range_px * 0.5 + 5.0), 0.0)
	)
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = 1 | 2 # world + players
	params.exclude = [_owner_player.get_rid()]
	params.collide_with_areas = false
	params.collide_with_bodies = true
	var hits := space.intersect_shape(params, 24)
	for hit in hits:
		_try_hit(hit.get("collider"))
	# Tile probe so mining works even if a static body query is flaky.
	_mine_ahead()


func _try_hit(body: Node) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body == _owner_player:
		return
	var id := body.get_instance_id()
	if _hit_ids.has(id):
		return
	if body.is_in_group("mineable"):
		_hit_ids[id] = true
		_mine_block(body)
		return
	if body.has_method("take_damage"):
		# Only damage other players (layer-2 fighters), not random nodes.
		if body is CollisionObject2D and ((body as CollisionObject2D).collision_layer & 2) == 0:
			return
		_hit_ids[id] = true
		body.take_damage(
			_damage,
			_owner_player.global_position if _owner_player else global_position,
			_owner_player,
		)


func _mine_ahead() -> void:
	if _mined_this_strike:
		return
	var level := _find_level_generator()
	if level == null or not level.has_method("mine_at_world"):
		return
	var origin: Vector2 = _owner_player.global_position
	# Probe slightly forward at feet / mid / head so standing against a wall works.
	var tips := [
		origin + Vector2(float(_facing) * 10.0, 0.0),
		origin + Vector2(float(_facing) * 14.0, 4.0),
		origin + Vector2(float(_facing) * 14.0, -4.0),
		origin + Vector2(float(_facing) * 8.0, 6.0),
	]
	for tip in tips:
		if bool(level.call("mine_at_world", tip)):
			_mined_this_strike = true
			return


func _mine_block(body: Node) -> void:
	if _mined_this_strike:
		return
	var level := _find_level_generator()
	if level != null and level.has_method("apply_melee_mine"):
		if bool(level.call("apply_melee_mine", body)):
			_mined_this_strike = true


func _find_level_generator() -> Node:
	if _owner_player == null:
		return null
	var tree := _owner_player.get_tree()
	if tree == null:
		return null
	var scene := tree.current_scene
	if scene == null:
		return null
	var level := scene.get_node_or_null("LevelGenerator")
	if level != null:
		return level
	return scene.find_child("LevelGenerator", true, false)
