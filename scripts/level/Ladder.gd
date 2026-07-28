extends Area2D
## Climbable ladder volume. Players call enter_ladder / exit_ladder.


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # players
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("ladders")


func _on_body_entered(body: Node) -> void:
	if body != null and body.has_method("enter_ladder"):
		body.call("enter_ladder", self)


func _on_body_exited(body: Node) -> void:
	if body != null and body.has_method("exit_ladder"):
		body.call("exit_ladder", self)
