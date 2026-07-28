extends Area2D
## Pickup that grants a timed buff.

const TYPE_SPEED := &"speed"
const TYPE_JUMP := &"jump"
const TYPE_BULLETS := &"bullets"
const TYPE_INVINCIBLE := &"invincible"
const TYPE_ANTIGRAV := &"antigrav"
const TYPE_AUTOFIRE := &"autofire"

const TYPE_COLORS := {
	TYPE_SPEED: Color("4ac8e8"),
	TYPE_JUMP: Color("e8c84a"),
	TYPE_BULLETS: Color("e88a4a"),
	TYPE_INVINCIBLE: Color("f0e6a0"),
	TYPE_ANTIGRAV: Color("a8e6cf"),
	TYPE_AUTOFIRE: Color("ff6b4a"),
}

const DEFAULT_DURATIONS := {
	TYPE_SPEED: 30.0,
	TYPE_JUMP: 30.0,
	TYPE_BULLETS: 30.0,
	TYPE_INVINCIBLE: 30.0,
	TYPE_ANTIGRAV: 10.0,
	TYPE_AUTOFIRE: 5.0,
}

const ALL_TYPES: Array[StringName] = [
	TYPE_SPEED,
	TYPE_JUMP,
	TYPE_BULLETS,
	TYPE_INVINCIBLE,
	TYPE_ANTIGRAV,
	TYPE_AUTOFIRE,
]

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


static func duration_for(p_type: StringName) -> float:
	return float(DEFAULT_DURATIONS.get(p_type, 30.0))


func setup(p_type: StringName, p_duration: float = -1.0) -> void:
	buff_type = p_type
	if p_duration < 0.0:
		duration_seconds = duration_for(p_type)
	else:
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
			TYPE_INVINCIBLE:
				label.text = "I"
			TYPE_ANTIGRAV:
				label.text = "G"
			TYPE_AUTOFIRE:
				label.text = "F"
			_:
				label.text = "?"


func _on_body_entered(body: Node) -> void:
	if _claimed or body == null:
		return
	if not body.has_method("apply_buff"):
		return
	_claimed = true
	body.call("apply_buff", buff_type, duration_seconds)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("pickup")
	queue_free()
