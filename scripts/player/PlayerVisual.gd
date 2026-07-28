class_name PlayerVisual
extends Node2D
## Presentation seam for a fighter.
## V1: colored square via Polygon2D. Later: AnimatedSprite2D + character folder.

@export var square_size: float = 12.0
@export var color: Color = Color(0.91, 0.38, 0.29, 1.0)

@onready var _polygon: Polygon2D = $Polygon2D


func _ready() -> void:
	apply_square()


func set_color(new_color: Color) -> void:
	color = new_color
	if _polygon:
		_polygon.color = color


func set_buff_tint(speed_on: bool, jump_on: bool, bullets_on: bool) -> void:
	if _polygon == null:
		return
	if not (speed_on or jump_on or bullets_on):
		_polygon.color = color
		return
	var tint := color
	if speed_on:
		tint = tint.lerp(Color("4ac8e8"), 0.55)
	if jump_on:
		tint = tint.lerp(Color("e8c84a"), 0.45)
	if bullets_on:
		tint = tint.lerp(Color("e88a4a"), 0.45)
	_polygon.color = tint


func apply_square() -> void:
	var half := square_size * 0.5
	_polygon.polygon = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	_polygon.color = color


## Hook for later animation playback (idle/run/jump/shoot/melee/…).
func play(animation_name: StringName) -> void:
	# V1 placeholders have no frames; keep API stable for students/agents.
	if animation_name == &"":
		return
