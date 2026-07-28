extends Node
## Flow + match config between StartScreen and Battle.

const START_SCENE := "res://scenes/StartScreen.tscn"
const BATTLE_SCENE := "res://scenes/Battle.tscn"

const POINTS_HIT := 1
const POINTS_KILL := 5
const POINTS_LAST_STANDING := 10

const DURATION_OPTIONS: Array[int] = [30, 45, 60, 90, 120]
const ROUND_OPTIONS: Array[int] = [1, 2, 3, 4, 5]

## Selected CharacterData resources for P1–P4 (null = not playing).
var selected_characters: Array = [null, null, null, null]
## Who locked in during select (false = sit out this match).
var active_players: Array = [false, false, false, false]
var arena_seed: int = -1

## Match settings (splash-configurable).
var round_duration_seconds: int = 60
var total_rounds: int = 3
var current_round: int = 0
## Cumulative scores for P1–P4.
var scores: Array[int] = [0, 0, 0, 0]
var match_active: bool = false
## Headless smoke only auto-starts one full match.
var headless_match_done: bool = false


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


func cycle_duration(delta_steps: int) -> void:
	var idx := DURATION_OPTIONS.find(round_duration_seconds)
	if idx < 0:
		idx = 2
	idx = posmod(idx + delta_steps, DURATION_OPTIONS.size())
	round_duration_seconds = DURATION_OPTIONS[idx]


func cycle_rounds(delta_steps: int) -> void:
	var idx := ROUND_OPTIONS.find(total_rounds)
	if idx < 0:
		idx = 2
	idx = posmod(idx + delta_steps, ROUND_OPTIONS.size())
	total_rounds = ROUND_OPTIONS[idx]


func get_score(player_index: int) -> int:
	if player_index < 1 or player_index > 4:
		return 0
	return scores[player_index - 1]


func add_score(player_index: int, amount: int) -> void:
	if player_index < 1 or player_index > 4 or amount == 0:
		return
	scores[player_index - 1] = maxi(scores[player_index - 1] + amount, 0)


func register_hit(attacker_index: int) -> void:
	add_score(attacker_index, POINTS_HIT)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("hit")


func register_kill(attacker_index: int) -> void:
	add_score(attacker_index, POINTS_KILL)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("kill")


func register_last_standing(player_index: int) -> void:
	add_score(player_index, POINTS_LAST_STANDING)


func reset_match_state() -> void:
	scores = [0, 0, 0, 0]
	current_round = 0
	match_active = false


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
	scores = [0, 0, 0, 0]
	current_round = 1
	match_active = true
	get_tree().change_scene_to_file(BATTLE_SCENE)


func advance_round() -> bool:
	## Returns true if another battle round should load.
	if current_round >= total_rounds:
		match_active = false
		return false
	current_round += 1
	arena_seed = -1
	return true


func return_to_start() -> void:
	selected_characters = [null, null, null, null]
	active_players = [false, false, false, false]
	reset_match_state()
	get_tree().change_scene_to_file(START_SCENE)


func ranked_players() -> Array:
	## [{index, score}, ...] highest score first.
	var rows: Array = []
	for i in range(4):
		if active_players[i]:
			rows.append({"index": i + 1, "score": scores[i]})
	rows.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))
	return rows
