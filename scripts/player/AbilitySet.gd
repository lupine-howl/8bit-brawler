class_name AbilitySet
extends Node
## Gates player actions by available animations (post-V1).
## V1: force_all_abilities stays true so placeholders have every move.

signal abilities_changed

@export var force_all_abilities: bool = true

## Animation / ability names this character currently has.
var _available: Dictionary = {}


func _ready() -> void:
	if force_all_abilities:
		_seed_all_v1_abilities()


func _seed_all_v1_abilities() -> void:
	for ability in ["idle", "run", "jump", "fall", "shoot", "melee", "hurt", "win"]:
		_available[StringName(ability)] = true


func can(ability: StringName) -> bool:
	if force_all_abilities:
		return true
	return _available.get(ability, false)


func has_animation(ability: StringName) -> bool:
	return _available.get(ability, false)


func set_available_animations(names: PackedStringArray) -> void:
	_available.clear()
	for name in names:
		_available[StringName(name)] = true
	abilities_changed.emit()


func grant(ability: StringName) -> void:
	_available[ability] = true
	abilities_changed.emit()
