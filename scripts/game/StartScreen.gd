extends Node2D
## Character select with a 20s window after the first ready player.
## Avatars stay unique across joined players.
## [ ] / [ ] cycle level time · - / = cycle rounds.

const PLAYER_SLOT_COUNT := 4
const SELECT_TIMER_SECONDS := 20.0

var _indices: Array[int] = [0, 1, 2, 3]
var _ready_flags: Array[bool] = [false, false, false, false]
var _joined: Array[bool] = [false, false, false, false]
var _timer_active: bool = false
var _timer_left: float = SELECT_TIMER_SECONDS
var _start_cooldown: float = 0.0

@onready var _title: Label = $UI/Title
@onready var _hint: Label = $UI/Hint
@onready var _slots_label: Label = $UI/SlotsLabel
@onready var _roster_label: Label = $UI/RosterLabel
@onready var _timer_label: Label = $UI/TimerLabel
@onready var _settings_label: Label = $UI/SettingsLabel


func _ready() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	assert(int(lib.call("get_count")) >= 1)
	_clamp_indices()
	_refresh_ui()
	print("StartScreen OK: library has %d fighters" % int(lib.call("get_count")))
	_smoke_test_idle_preview()
	if DisplayServer.get_name() == "headless":
		call_deferred("_auto_start_headless")


func _process(delta: float) -> void:
	_start_cooldown = maxf(_start_cooldown - delta, 0.0)
	if not _timer_active:
		return
	_timer_left = maxf(_timer_left - delta, 0.0)
	# Only refresh the timer text each tick — full UI refresh restarts idle previews.
	if _timer_active:
		_timer_label.text = "Start in %d…" % int(ceil(_timer_left))
	if _timer_left <= 0.0:
		_finish_select_window()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Match settings (always available on splash).
		if event.physical_keycode == KEY_BRACKETLEFT:
			get_node("/root/GameManager").call("cycle_duration", -1)
			_refresh_ui()
			return
		if event.physical_keycode == KEY_BRACKETRIGHT:
			get_node("/root/GameManager").call("cycle_duration", 1)
			_refresh_ui()
			return
		if event.physical_keycode == KEY_MINUS:
			get_node("/root/GameManager").call("cycle_rounds", -1)
			_refresh_ui()
			return
		if event.physical_keycode == KEY_EQUAL:
			get_node("/root/GameManager").call("cycle_rounds", 1)
			_refresh_ui()
			return
		# Enter skips the remaining timer once at least one fighter is ready.
		if event.physical_keycode == KEY_ENTER and _ready_count() > 0 and _timer_active:
			_finish_select_window()
	for p in range(1, PLAYER_SLOT_COUNT + 1):
		_handle_player_input(p)


func _handle_player_input(player_index: int) -> void:
	var i := player_index - 1
	var left := Input.is_action_just_pressed(_action(player_index, "left"))
	var right := Input.is_action_just_pressed(_action(player_index, "right"))
	var jump := Input.is_action_just_pressed(_action(player_index, "jump"))
	var shoot := Input.is_action_just_pressed(_action(player_index, "shoot"))
	if not (left or right or jump or shoot):
		return

	if not _joined[i]:
		_joined[i] = true
		_assign_unique_index(i)
		_refresh_ui()
		if left:
			_cycle(i, -1)
		elif right:
			_cycle(i, 1)
		elif jump:
			_set_ready(i, true)
		return

	if left:
		_cycle(i, -1)
	elif right:
		_cycle(i, 1)
	elif jump:
		_set_ready(i, not _ready_flags[i])
	elif shoot and _ready_count() > 0 and _timer_active:
		_finish_select_window()


func _set_ready(slot: int, is_ready: bool) -> void:
	_ready_flags[slot] = is_ready
	if is_ready and not _timer_active:
		_timer_active = true
		_timer_left = SELECT_TIMER_SECONDS
		print("StartScreen: select timer started (%ss)" % int(SELECT_TIMER_SECONDS))
	_refresh_ui()
	# Only skip the timer when every seat is ready — not when the joined subset is.
	if _ready_count() >= PLAYER_SLOT_COUNT:
		_finish_select_window()


func _cycle(slot: int, delta_index: int) -> void:
	if _ready_flags[slot]:
		return
	var lib: Node = get_node("/root/CharacterLibrary")
	var count: int = int(lib.call("get_count"))
	if count <= 0:
		return
	var taken := _taken_indices(slot)
	for _step in range(count):
		_indices[slot] = posmod(_indices[slot] + delta_index, count)
		if not taken.has(_indices[slot]):
			break
	_refresh_ui()


func _taken_indices(except_slot: int) -> Dictionary:
	var taken := {}
	for i in range(PLAYER_SLOT_COUNT):
		if i == except_slot:
			continue
		if _joined[i] or _ready_flags[i]:
			taken[_indices[i]] = true
	return taken


func _assign_unique_index(slot: int) -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var count: int = int(lib.call("get_count"))
	var taken := _taken_indices(slot)
	if not taken.has(_indices[slot]):
		return
	for i in range(count):
		if not taken.has(i):
			_indices[slot] = i
			return


func _clamp_indices() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var count: int = maxi(int(lib.call("get_count")), 1)
	for i in range(PLAYER_SLOT_COUNT):
		_indices[i] = posmod(_indices[i], count)


func _sync_game_manager() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var gm: Node = get_node("/root/GameManager")
	for i in range(PLAYER_SLOT_COUNT):
		if _ready_flags[i]:
			var data: Resource = lib.call("get_at", _indices[i])
			gm.call("set_selection", i + 1, data)
			gm.call("set_active", i + 1, true)
		else:
			gm.call("set_active", i + 1, false)


func _refresh_ui() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var gm: Node = get_node("/root/GameManager")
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
		var state := "—"
		if not _joined[i]:
			state = "press to join"
		elif _ready_flags[i]:
			state = "READY"
		else:
			state = "picking"
		lines.append("P%d %-12s [%s]" % [i + 1, fighter_name, state])
	_slots_label.text = "\n".join(lines)

	if _timer_active:
		_timer_label.text = "Start in %d…" % int(ceil(_timer_left))
	elif _ready_count() > 0:
		_timer_label.text = "Waiting…"
	else:
		_timer_label.text = "First ready starts 20s timer"

	var duration: int = int(gm.get("round_duration_seconds"))
	var rounds: int = int(gm.get("total_rounds"))
	_settings_label.text = "Level %ds · %d rounds   [] time  -/= rounds" % [duration, rounds]

	_hint.text = "Join · Left/Right pick · Jump ready · unique fighters"
	_title.text = "8bit-brawler"
	_refresh_previews()


func _refresh_previews() -> void:
	var lib: Node = get_node("/root/CharacterLibrary")
	var names := ["P1", "P2", "P3", "P4"]
	for i in range(PLAYER_SLOT_COUNT):
		var preview := get_node_or_null("UI/Swatches/%s" % names[i])
		if preview == null or not preview.has_method("set_character"):
			continue
		var data: Resource = lib.call("get_at", _indices[i])
		preview.call("set_character", data)
		preview.call("set_slot_state", _ready_flags[i], _joined[i])


func _ready_count() -> int:
	var n := 0
	for flag in _ready_flags:
		if flag:
			n += 1
	return n


func _finish_select_window() -> void:
	if _start_cooldown > 0.0:
		return
	if _ready_count() <= 0:
		return
	_start_cooldown = 0.5
	_timer_active = false
	_sync_game_manager()
	print("StartScreen: starting with %d players" % _ready_count())
	get_node("/root/GameManager").call("start_battle", -1)


func _auto_start_headless() -> void:
	var gm: Node = get_node("/root/GameManager")
	if bool(gm.get("headless_match_done")):
		print("StartScreen: headless match already completed — idle")
		return
	gm.set("headless_match_done", true)
	gm.set("round_duration_seconds", 2)
	gm.set("total_rounds", 2)
	_joined[0] = true
	_joined[1] = true
	_indices[0] = 0
	_indices[1] = 1
	_ready_flags[0] = true
	_ready_flags[1] = true
	_sync_game_manager()
	gm.call("start_battle", 42)
	print("StartScreen: headless auto-start battle seed=42 (P1+P2)")


func _action(player_index: int, suffix: String) -> StringName:
	return StringName("p%d_%s" % [player_index, suffix])


func _smoke_test_idle_preview() -> void:
	## Verify select preview can play idle from template frames.
	## Battle y_offset must not move the portrait out of the slot.
	var data_script: Script = load("res://scripts/characters/CharacterData.gd") as Script
	var data: Resource = data_script.new() as Resource
	data.set("id", "_preview_smoke")
	data.set("folder_path", "res://characters/_template")
	data.set("primary_color", Color(0.7, 0.7, 0.8))
	data.set("y_offset", -24.0)
	var preview := get_node_or_null("UI/Swatches/P1")
	assert(preview != null)
	preview.call("set_character", data)
	var sprite: AnimatedSprite2D = preview.get_node("Sprite") as AnimatedSprite2D
	assert(sprite != null and sprite.visible)
	assert(sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"idle"))
	assert(sprite.is_playing())
	assert(is_equal_approx(sprite.position.y, 0.0))
	_refresh_previews()
	print("StartScreen idle preview smoke OK")
