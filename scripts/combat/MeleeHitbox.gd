extends Area2D
## Short-lived melee strike in the owner's facing direction.
## Hits other fighters and mineable platform tiles (3 hits to break).

@export var active_time: float = 0.12

var _owner_player: Node = null
var _damage: float = 1.0
var _active_left: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 1 | 2 # world tiles + players
	body_entered.connect(_on_body_entered)
	set_physics_process(false)


func configure(owner_player: Node, damage: float, range_px: float, facing: int) -> void:
	_owner_player = owner_player
	_damage = damage
	var shape_node := $CollisionShape2D
	var base := shape_node.shape as RectangleShape2D
	if base:
		var rect := base.duplicate() as RectangleShape2D
		rect.size = Vector2(range_px, 12.0)
		shape_node.shape = rect
	position = Vector2(facing * (range_px * 0.5 + 4.0), 0.0)


func strike() -> void:
	_hit_ids.clear()
	_active_left = active_time
	monitoring = true
	set_physics_process(true)
	# Catch bodies already overlapping when the swing starts.
	call_deferred("_scan_overlaps")


func _physics_process(delta: float) -> void:
	_active_left -= delta
	if _active_left <= 0.0:
		monitoring = false
		set_physics_process(false)


func _scan_overlaps() -> void:
	if not monitoring:
		return
	for body in get_overlapping_bodies():
		_try_hit(body)


func _on_body_entered(body: Node) -> void:
	_try_hit(body)


func _try_hit(body: Node) -> void:
	if not monitoring or body == null:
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
	if not body.has_method("take_damage"):
		return
	_hit_ids[id] = true
	body.take_damage(_damage, _owner_player.global_position if _owner_player else global_position)


func _mine_block(body: Node) -> void:
	var level := _find_level_generator()
	if level != null and level.has_method("apply_melee_mine"):
		level.call("apply_melee_mine", body)
		return
	# Fallback if generator isn't found: local fade / free after 3.
	var hits: int = int(body.get_meta("mine_hits", 0)) + 1
	body.set_meta("mine_hits", hits)
	for child in body.get_children():
		if child is ColorRect:
			child.modulate.a = clampf(float(3 - hits) / 3.0, 0.2, 1.0)
			break
	if hits >= 3:
		body.queue_free()


func _find_level_generator() -> Node:
	if _owner_player == null:
		return null
	var scene := _owner_player.get_tree().current_scene
	if scene == null:
		return null
	var level := scene.get_node_or_null("LevelGenerator")
	if level != null:
		return level
	return scene.find_child("LevelGenerator", true, false)
