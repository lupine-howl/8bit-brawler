extends Node2D
## Temporary one-player floor scene for slice-03 verification.
## slice-04 replaces day-to-day playtesting with Battle.tscn.


func _ready() -> void:
	var player: CharacterBody2D = $Player
	assert(player != null)
	assert(player.get("ability_set").can(&"jump"))
	assert(player.get("ability_set").can(&"melee"))
	assert(player.get("ability_set").can(&"shoot"))
	print(
		"PlayerSandbox OK: P%d square ready (speed=%s jump=%s)"
		% [player.get("player_index"), player.get("move_speed"), player.get("jump_velocity")]
	)
