extends Node
## Registers prefixed input actions for four local players.
## Primary: P1/P2 keyboard, P3/P4 gamepads (devices 0 and 1).
## Also binds unique keyboard fallbacks for P3/P4 so a class can
## test without controllers (see docs/INPUT.md).
##
## Action names: p{n}_left, p{n}_right, p{n}_up, p{n}_down,
##               p{n}_jump, p{n}_melee, p{n}_shoot

const PLAYER_COUNT := 4
const ACTIONS := [
	"left", "right", "up", "down", "jump", "melee", "shoot",
]

const AXIS_DEADZONE := 0.5


func _ready() -> void:
	_setup_all_players()
	print("InputMapSetup: registered actions for P1–P4")


func _setup_all_players() -> void:
	for player_index in range(1, PLAYER_COUNT + 1):
		_ensure_actions(player_index)
		match player_index:
			1:
				_bind_p1_keyboard()
			2:
				_bind_p2_keyboard()
			3:
				_bind_gamepad(3, 0)
				_bind_p3_keyboard_fallback()
			4:
				_bind_gamepad(4, 1)
				_bind_p4_keyboard_fallback()


func _ensure_actions(player_index: int) -> void:
	for action_suffix in ACTIONS:
		var action := _action(player_index, action_suffix)
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, AXIS_DEADZONE)


func _action(player_index: int, suffix: String) -> StringName:
	return StringName("p%d_%s" % [player_index, suffix])


func _bind_p1_keyboard() -> void:
	# WASD move, Space jump, J melee, K shoot
	_add_key(1, "left", KEY_A)
	_add_key(1, "right", KEY_D)
	_add_key(1, "up", KEY_W)
	_add_key(1, "down", KEY_S)
	_add_key(1, "jump", KEY_SPACE)
	_add_key(1, "melee", KEY_J)
	_add_key(1, "shoot", KEY_K)


func _bind_p2_keyboard() -> void:
	# Arrow keys move, Enter jump, Comma melee, Period shoot
	_add_key(2, "left", KEY_LEFT)
	_add_key(2, "right", KEY_RIGHT)
	_add_key(2, "up", KEY_UP)
	_add_key(2, "down", KEY_DOWN)
	_add_key(2, "jump", KEY_ENTER)
	_add_key(2, "melee", KEY_COMMA)
	_add_key(2, "shoot", KEY_PERIOD)


func _bind_gamepad(player_index: int, device: int) -> void:
	# D-pad + left stick; A jump, X melee, B shoot (Xbox-style indices)
	_add_joy_button(player_index, "left", device, JOY_BUTTON_DPAD_LEFT)
	_add_joy_button(player_index, "right", device, JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button(player_index, "up", device, JOY_BUTTON_DPAD_UP)
	_add_joy_button(player_index, "down", device, JOY_BUTTON_DPAD_DOWN)
	_add_joy_axis(player_index, "left", device, JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis(player_index, "right", device, JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis(player_index, "up", device, JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis(player_index, "down", device, JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button(player_index, "jump", device, JOY_BUTTON_A)
	_add_joy_button(player_index, "melee", device, JOY_BUTTON_X)
	_add_joy_button(player_index, "shoot", device, JOY_BUTTON_B)


func _bind_p3_keyboard_fallback() -> void:
	# Unique keys (no overlap with P1/P2): TFGH + R/C/V
	_add_key(3, "left", KEY_F)
	_add_key(3, "right", KEY_H)
	_add_key(3, "up", KEY_T)
	_add_key(3, "down", KEY_G)
	_add_key(3, "jump", KEY_R)
	_add_key(3, "melee", KEY_C)
	_add_key(3, "shoot", KEY_V)


func _bind_p4_keyboard_fallback() -> void:
	# Unique keys: I/P/;/' cluster + [/]//-/=
	_add_key(4, "left", KEY_U)
	_add_key(4, "right", KEY_O)
	_add_key(4, "up", KEY_I)
	_add_key(4, "down", KEY_SEMICOLON)
	_add_key(4, "jump", KEY_P)
	_add_key(4, "melee", KEY_BRACKETLEFT)
	_add_key(4, "shoot", KEY_BRACKETRIGHT)


func _add_key(player_index: int, suffix: String, physical_keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	InputMap.action_add_event(_action(player_index, suffix), event)


func _add_joy_button(
	player_index: int,
	suffix: String,
	device: int,
	button_index: JoyButton,
) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button_index
	InputMap.action_add_event(_action(player_index, suffix), event)


func _add_joy_axis(
	player_index: int,
	suffix: String,
	device: int,
	axis: JoyAxis,
	axis_value: float,
) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = axis_value
	InputMap.action_add_event(_action(player_index, suffix), event)


## Useful for tests / Boot smoke checks.
static func expected_action_names() -> PackedStringArray:
	var names := PackedStringArray()
	for player_index in range(1, PLAYER_COUNT + 1):
		for suffix in ACTIONS:
			names.append("p%d_%s" % [player_index, suffix])
	return names
