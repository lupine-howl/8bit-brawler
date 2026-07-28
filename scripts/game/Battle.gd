extends Node2D
## 4-player battle on a procedurally generated one-screen arena.

@export var arena_seed: int = -1 ## -1 = random each run
@export var regenerate_with_key: bool = true ## Press F1 to rebuild arena

@onready var _level_generator: Node2D = $LevelGenerator
@onready var _players_root: Node2D = $Players
@onready var _seed_label: Label = $HUD/SeedLabel


func _ready() -> void:
	_build_arena_and_place_players()


func _unhandled_input(event: InputEvent) -> void:
	if regenerate_with_key and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			arena_seed = -1
			_build_arena_and_place_players()


func _build_arena_and_place_players() -> void:
	_level_generator.set("arena_seed", arena_seed)
	_level_generator.call("generate")
	var spawns: Array = _level_generator.get("spawn_points")
	var players := _players_root.get_children()
	assert(players.size() == 4)
	assert(spawns.size() >= 4)
	for i in range(players.size()):
		var player: CharacterBody2D = players[i]
		player.global_position = spawns[i]
		player.velocity = Vector2.ZERO
		assert(int(player.get("player_index")) == i + 1)
	var used_seed: int = int(_level_generator.get("last_seed_used"))
	_seed_label.text = "seed %d  (F1 new)" % used_seed
	print("Battle OK: 4 players on procedural arena seed=%d" % used_seed)
