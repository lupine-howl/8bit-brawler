extends Area2D
## Short-lived melee strike in the owner's facing direction.

@export var active_time: float = 0.12

var _owner_player: Node = null
var _damage: float = 1.0
var _active_left: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # players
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


func _physics_process(delta: float) -> void:
	_active_left -= delta
	if _active_left <= 0.0:
		monitoring = false
		set_physics_process(false)


func _on_body_entered(body: Node) -> void:
	if not monitoring:
		return
	if body == _owner_player:
		return
	var id := body.get_instance_id()
	if _hit_ids.has(id):
		return
	if not body.has_method("take_damage"):
		return
	_hit_ids[id] = true
	body.take_damage(_damage, _owner_player.global_position if _owner_player else global_position)
