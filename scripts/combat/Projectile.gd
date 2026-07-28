extends Area2D
## Simple horizontal bullet. Damages opposing players, then despawns.

var speed: float = 160.0
var damage: float = 1.0
var lifetime: float = 1.2
var direction: int = 1
var owner_player: Node = null

var _velocity: Vector2 = Vector2.ZERO

## 3×3 arena is 960×528; keep a small margin beyond the world.
const WORLD_MIN := Vector2(-32.0, -32.0)
const WORLD_MAX := Vector2(992.0, 560.0)


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 8 # distinct from players(2) and chasers(4)
	collision_mask = 2 # players only
	body_entered.connect(_on_body_entered)
	_velocity = Vector2(direction * speed, 0.0)


func setup(
	p_owner: Node,
	p_direction: int,
	p_speed: float,
	p_damage: float,
	p_lifetime: float,
	p_color: Color,
) -> void:
	owner_player = p_owner
	direction = 1 if p_direction >= 0 else -1
	speed = p_speed
	damage = p_damage
	lifetime = p_lifetime
	_velocity = Vector2(direction * speed, 0.0)
	var visual := get_node_or_null("Visual") as ColorRect
	if visual:
		visual.color = p_color


func _physics_process(delta: float) -> void:
	global_position += _velocity * delta
	lifetime -= delta
	if (
		lifetime <= 0.0
		or global_position.x < WORLD_MIN.x
		or global_position.x > WORLD_MAX.x
		or global_position.y < WORLD_MIN.y
		or global_position.y > WORLD_MAX.y
	):
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body == owner_player:
		return
	if body != null and body.has_method("take_damage"):
		body.take_damage(damage, global_position, owner_player)
		queue_free()
