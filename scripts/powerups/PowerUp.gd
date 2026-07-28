extends Area2D
## Pickup that grants a timed buff: speed, jump, or bullets.

const TYPE_SPEED := &"speed"
const TYPE_JUMP := &"jump"
const TYPE_BULLETS := &"bullets"

const TYPE_COLORS := {
	TYPE_SPEED: Color("4ac8e8"),
	TYPE_JUMP: Color("e8c84a"),
	TYPE_BULLETS: Color("e88a4a"),
}

@export var buff_type: StringName = TYPE_SPEED
@export var duration_seconds: float = 30.0

var _claimed: bool = false


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_apply_visual()


func setup(p_type: StringName, p_duration: float) -> void:
	buff_type = p_type
	duration_seconds = p_duration
	_apply_visual()


func _apply_visual() -> void:
	var visual := get_node_or_null("Visual") as ColorRect
	if visual:
		visual.color = TYPE_COLORS.get(buff_type, Color.WHITE)
	var label := get_node_or_null("Label") as Label
	if label:
		match buff_type:
			TYPE_SPEED:
				label.text = "S"
			TYPE_JUMP:
				label.text = "J"
			TYPE_BULLETS:
				label.text = "B"
			_:
				label.text = "?"


func _on_body_entered(body: Node) -> void:
	if _claimed or body == null:
		return
	if not body.has_method("apply_buff"):
		return
	_claimed = true
	body.call("apply_buff", buff_type, duration_seconds)
	queue_free()
