extends Node2D
## Temporary 4-player static arena (slice-04).
## slice-05 replaces the floor/platforms with the procedural generator.


func _ready() -> void:
	var players := $Players.get_children()
	assert(players.size() == 4)
	for i in range(players.size()):
		var player: CharacterBody2D = players[i]
		assert(int(player.get("player_index")) == i + 1)
		assert(player.get("ability_set").can(&"jump"))
	print("Battle OK: 4 players ready on static test arena")
