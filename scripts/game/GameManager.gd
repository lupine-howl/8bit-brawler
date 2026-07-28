extends Node
## Flow + match config between StartScreen and Battle.

const START_SCENE := "res://scenes/StartScreen.tscn"
const BATTLE_SCENE := "res://scenes/Battle.tscn"

## Selected CharacterData resources for P1–P4 (null = not playing).
var selected_characters: Array = [null, null, null, null]
## Who locked in during select (false = sit out this match).
var active_players: Array = [false, false, false, false]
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


func set_active(player_index: int, is_active: bool) -> void:
	if player_index < 1 or player_index > 4:
		return
	active_players[player_index - 1] = is_active
	if not is_active:
		selected_characters[player_index - 1] = null


func is_player_active(player_index: int) -> bool:
	if player_index < 1 or player_index > 4:
		return false
	return bool(active_players[player_index - 1])


func active_player_count() -> int:
	var n := 0
	for flag in active_players:
		if flag:
			n += 1
	return n


func ensure_default_selections() -> void:
	## Only fill empty slots for players already marked active (headless / tests).
	var lib: Node = get_node_or_null("/root/CharacterLibrary")
	if lib == null:
		return
	var count: int = int(lib.call("get_count"))
	if count <= 0:
		return
	var used_ids: Dictionary = {}
	for i in range(4):
		if active_players[i] and selected_characters[i] != null:
			used_ids[str(selected_characters[i].get("id"))] = true
	for i in range(4):
		if active_players[i] and selected_characters[i] == null:
			for j in range(count):
				var data: Resource = lib.call("get_at", j)
				var cid := str(data.get("id"))
				if used_ids.has(cid):
					continue
				selected_characters[i] = data
				used_ids[cid] = true
				break
			if selected_characters[i] == null:
				selected_characters[i] = lib.call("get_at", i)


func pick_unique_random_character() -> Resource:
	## Random CharacterData not already held by an active player.
	var lib: Node = get_node_or_null("/root/CharacterLibrary")
	if lib == null:
		return null
	var used_ids: Dictionary = {}
	for i in range(4):
		if active_players[i] and selected_characters[i] != null:
			used_ids[str(selected_characters[i].get("id"))] = true
	var free: Array = []
	for data in lib.call("get_all"):
		var cid := str(data.get("id"))
		if not used_ids.has(cid):
			free.append(data)
	if free.is_empty():
		return lib.call("get_at", 0)
	return free[randi() % free.size()]


func start_battle(seed_value: int = -1) -> void:
	ensure_default_selections()
	arena_seed = seed_value
	get_tree().change_scene_to_file(BATTLE_SCENE)


func return_to_start() -> void:
	selected_characters = [null, null, null, null]
	active_players = [false, false, false, false]
	get_tree().change_scene_to_file(START_SCENE)
