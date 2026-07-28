class_name AbilitySet
extends Node
## Gates gameplay abilities from SpriteFrames.
## An ability unlocks only when its animation exists with 2+ frames.
## Square placeholders (no SpriteFrames) keep a full default moveset.

signal abilities_changed

## When true, every gated ability is always allowed (debug / demos).
@export var force_all_abilities: bool = false
## Minimum SpriteFrames frame count required to unlock an ability.
@export var min_frames_to_unlock: int = 2

const GATED_ABILITIES: Array[StringName] = [
	&"run",
	&"jump",
	&"double_jump",
	&"shoot",
	&"melee",
	&"climb",
]

## Animation / ability names this character currently has.
var _available: Dictionary = {}


func _ready() -> void:
	if force_all_abilities:
		grant_all_gated()


func can(ability: StringName) -> bool:
	if force_all_abilities:
		return true
	return bool(_available.get(ability, false))


func has_animation(ability: StringName) -> bool:
	return bool(_available.get(ability, false))


func granted_abilities() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for ability in GATED_ABILITIES:
		if can(ability):
			out.append(String(ability))
	return out


func grant_all_gated() -> void:
	_available.clear()
	for ability in GATED_ABILITIES:
		_available[ability] = true
	abilities_changed.emit()


## Color-square fighters with no SpriteFrames stay fully playable.
func use_square_defaults() -> void:
	grant_all_gated()


## Unlock each gated ability only when its anim has enough frames.
func apply_from_sprite_frames(frames: SpriteFrames) -> void:
	if force_all_abilities:
		grant_all_gated()
		return
	_available.clear()
	if frames == null:
		use_square_defaults()
		return
	for ability in GATED_ABILITIES:
		if not frames.has_animation(ability):
			continue
		if frames.get_frame_count(ability) >= min_frames_to_unlock:
			_available[ability] = true
	abilities_changed.emit()


func set_available_animations(names: PackedStringArray) -> void:
	_available.clear()
	for name in names:
		_available[StringName(name)] = true
	abilities_changed.emit()


func grant(ability: StringName) -> void:
	_available[ability] = true
	abilities_changed.emit()
