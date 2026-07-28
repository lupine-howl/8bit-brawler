extends Node2D
## Placeholder main scene for early slices.
## Later slices replace this with StartScreen / Battle flow.


func _ready() -> void:
	_verify_input_actions()
	print("8bit-brawler boot OK (320x180 pixel viewport)")


func _verify_input_actions() -> void:
	var missing := PackedStringArray()
	for action in InputMapSetup.expected_action_names():
		if not InputMap.has_action(action):
			missing.append(action)
			continue
		if InputMap.action_get_events(action).is_empty():
			missing.append("%s (no events)" % action)
	if missing.is_empty():
		print("InputMap OK: %d player actions bound" % InputMapSetup.expected_action_names().size())
	else:
		push_error("InputMap missing/unbound: %s" % ", ".join(missing))
