extends Area2D
## Pink springboard: launches overlapping players upward.

@export var spring_strength: float = -280.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # players


func _on_body_entered(body: Node) -> void:
	if body != null and body.has_method("apply_spring"):
		body.apply_spring(spring_strength)
