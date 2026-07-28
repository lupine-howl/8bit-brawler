extends Node2D
## Character select + ready-up for four local players.

const PLAYER_SLOT_COUNT := 4

var _indices: Array[int] = [0, 1, 2, 3]
var _ready_flags: Array[bool] = [false, false, false, false]
var _joined: Array[bool] = [true, true, true, true] # local brawl: all slots active
var _start_cooldown: float = 0.0

@onready var _title: Label = $UI/Title
@onready var _hint: Label = $UI/Hint
@onready var _slots_label: Label = $UI/SlotsLabel
@onready var _roster_label: Label = $UI/RosterLabel


func _ready() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	assert(int(lib.call("get_count")) >= 4)
	_clamp_indices()
	_sync_game_manager_selections()
	_refresh_ui()
	print("StartScreen OK: library has %d fighters" % int(lib.call("get_count")))
	# Headless / CI: auto-start battle so smoke tests still run.
	if DisplayServer.get_name() == "headless":
		call_deferred("_auto_start_headless")


func _process(delta: float) -> void:
	_start_cooldown = maxf(_start_cooldown - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ENTER and _all_ready():
			_request_start()
	for p in range(1, PLAYER_SLOT_COUNT + 1):
		_handle_player_input(p)


func _handle_player_input(player_index: int) -> void:
	var i := player_index - 1
	if not _joined[i]:
		return
	if Input.is_action_just_pressed(_action(player_index, "left")):
		_cycle(i, -1)
	elif Input.is_action_just_pressed(_action(player_index, "right")):
		_cycle(i, 1)
	elif Input.is_action_just_pressed(_action(player_index, "jump")):
		_ready_flags[i] = not _ready_flags[i]
		_refresh_ui()
		if _all_ready():
			_request_start()
	elif Input.is_action_just_pressed(_action(player_index, "shoot")) and _all_ready():
		_request_start()


func _cycle(slot: int, delta_index: int) -> void:
	if _ready_flags[slot]:
		return
	var lib: Node = get_node("/root/CharacterLibrary")
	var count: int = int(lib.call("get_count"))
	if count <= 0:
		return
	_indices[slot] = posmod(_indices[slot] + delta_index, count)
	_sync_game_manager_selections()
	_refresh_ui()


func _clamp_indices() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var count: int = maxi(int(lib.call("get_count")), 1)
	for i in range(PLAYER_SLOT_COUNT):
		_indices[i] = posmod(_indices[i], count)


func _sync_game_manager_selections() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var gm: Node = get_node("/root/GameManager")
	for i in range(PLAYER_SLOT_COUNT):
		var data: Resource = lib.call("get_at", _indices[i])
		gm.call("set_selection", i + 1, data)


func _refresh_ui() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var roster_parts: PackedStringArray = PackedStringArray()
	for data in lib.call("get_all"):
		roster_parts.append(str(data.get("display_name")))
	_roster_label.text = "Roster: " + ", ".join(roster_parts)

	var lines: PackedStringArray = PackedStringArray()
	for i in range(PLAYER_SLOT_COUNT):
		var data: Resource = lib.call("get_at", _indices[i])
		var fighter_name: String = "?"
		if data != null:
			fighter_name = str(data.get("display_name"))
		var ready_txt: String = "READY" if _ready_flags[i] else "pick"
		lines.append("P%d %-12s [%s]" % [i + 1, fighter_name, ready_txt])
	_slots_label.text = "\n".join(lines)
	_hint.text = "Left/Right change  Jump ready  Enter/Shoot start when all ready"
	_title.text = "8bit-brawler"
	_refresh_swatches()


func _refresh_swatches() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var names := ["P1", "P2", "P3", "P4"]
	for i in range(PLAYER_SLOT_COUNT):
		var swatch := get_node_or_null("UI/Swatches/%s" % names[i]) as ColorRect
		if swatch == null:
			continue
		var data: Resource = lib.call("get_at", _indices[i])
		if data != null:
			swatch.color = data.get("primary_color")
		swatch.modulate = Color(1, 1, 1, 1) if _ready_flags[i] else Color(1, 1, 1, 0.45)


func _all_ready() -> bool:
	for flag in _ready_flags:
		if not flag:
			return false
	return true


func _request_start() -> void:
	if _start_cooldown > 0.0:
		return
	if not _all_ready():
		return
	_start_cooldown = 0.5
	_sync_game_manager_selections()
	get_node("/root/GameManager").call("start_battle", -1)


func _auto_start_headless() -> void:
	for i in range(PLAYER_SLOT_COUNT):
		_ready_flags[i] = true
	_sync_game_manager_selections()
	get_node("/root/GameManager").call("start_battle", 42)
	print("StartScreen: headless auto-start battle seed=42")


func _action(player_index: int, suffix: String) -> StringName:
	return StringName("p%d_%s" % [player_index, suffix])
