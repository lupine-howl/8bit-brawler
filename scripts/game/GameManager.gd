extends Node
## Flow + match config between StartScreen and Battle.

const START_SCENE := "res://scenes/StartScreen.tscn"
const BATTLE_SCENE := "res://scenes/Battle.tscn"

## Selected CharacterData resources for P1–P4 (may be null before select).
var selected_characters: Array = [null, null, null, null]
var arena_seed: int = -1


func _ready() -> void:
	print("GameManager ready")


func set_selection(player_index: int, data: Resource) -> void:
	if player_index < 1 or player_index > 4:
		return
	selected_characters[player_index - 1] = data


func get_selection(player_index: int) -> Resource:
	if player_index < 1 or player_index > 4:
		return null
	return selected_characters[player_index - 1]


func ensure_default_selections() -> void:
	var lib: Node = get_node_or_null("/root/CharacterLibrary")
	if lib == null:
		return
	var count: int = int(lib.call("get_count"))
	if count <= 0:
		return
	for i in range(4):
		if selected_characters[i] == null:
			selected_characters[i] = lib.call("get_at", i)


func start_battle(seed_value: int = -1) -> void:
	ensure_default_selections()
	arena_seed = seed_value
	get_tree().change_scene_to_file(BATTLE_SCENE)


func return_to_start() -> void:
	get_tree().change_scene_to_file(START_SCENE)
