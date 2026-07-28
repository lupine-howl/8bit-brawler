class_name PlayerVisual
extends Node2D
## Presentation seam for a fighter.
## Prefers AnimatedSprite2D + SpriteFrames from the character folder;
## falls back to a colored square when no frames are available.

@export var square_size: float = 12.0
@export var color: Color = Color(0.91, 0.38, 0.29, 1.0)
@export var sprite_scale: float = 1.0

@onready var _polygon: Polygon2D = $Polygon2D
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var _using_sprites: bool = false
var _current_anim: StringName = &""
var _base_modulate: Color = Color(1, 1, 1, 1)
var _art_faces_right: bool = true
var _y_offset: float = 0.0
var _move_facing: int = 1
## One-shot attack/hurt anim that locomotion must not interrupt.
var _oneshot_anim: StringName = &""
var _oneshot_left: float = 0.0
var _buff_state: Dictionary = {}
var _invuln_ring: Polygon2D


func _ready() -> void:
	if _sprite:
		_sprite.visible = false
		_sprite.centered = true
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not _sprite.animation_finished.is_connected(_on_animation_finished):
			_sprite.animation_finished.connect(_on_animation_finished)
	_ensure_invuln_ring()
	apply_square()


func _process(delta: float) -> void:
	if _oneshot_left > 0.0:
		_oneshot_left = maxf(_oneshot_left - delta, 0.0)
		if _oneshot_left <= 0.0:
			_oneshot_anim = &""
	_update_invuln_indicator(delta)


func set_color(new_color: Color) -> void:
	color = new_color
	if _polygon:
		_polygon.color = color


func set_facing(facing: int) -> void:
	_move_facing = 1 if facing >= 0 else -1
	_apply_flip()


func apply_character_data(data: Resource) -> void:
	if data == null:
		_art_faces_right = true
		_y_offset = 0.0
		_clear_oneshot()
		_apply_visual_offset()
		_use_square_mode()
		return
	set_color(data.get("primary_color"))
	_art_faces_right = CharacterData.art_faces_right(data)
	_y_offset = CharacterData.sprite_y_offset(data)
	_clear_oneshot()
	_apply_visual_offset()
	var frames: SpriteFrames = CharacterData.load_sprite_frames(data)
	if frames != null and _sprite != null:
		_use_sprite_mode(frames)
	else:
		_use_square_mode()
	_apply_flip()


func set_buff_tint(speed_on: bool, jump_on: bool, bullets_on: bool) -> void:
	## Backward-compatible wrapper.
	apply_buff_visuals({
		"speed": speed_on,
		"jump": jump_on,
		"bullets": bullets_on,
	})


func apply_buff_visuals(state: Dictionary) -> void:
	_buff_state = state.duplicate()
	var speed_on := bool(state.get("speed", false))
	var jump_on := bool(state.get("jump", false))
	var bullets_on := bool(state.get("bullets", false))
	var invuln_on := bool(state.get("invincible", false))
	var antigrav_on := bool(state.get("antigrav", false))
	var autofire_on := bool(state.get("autofire", false))
	var any_tint := speed_on or jump_on or bullets_on or antigrav_on or autofire_on
	if not any_tint and not invuln_on:
		if _using_sprites and _sprite:
			_sprite.modulate = _base_modulate
		elif _polygon:
			_polygon.color = color
		_set_invuln_ring_visible(false)
		return
	if _using_sprites and _sprite:
		var tint := _base_modulate
		if speed_on:
			tint = tint.lerp(Color("4ac8e8"), 0.45)
		if jump_on:
			tint = tint.lerp(Color("e8c84a"), 0.35)
		if bullets_on or autofire_on:
			tint = tint.lerp(Color("e88a4a"), 0.35)
		if antigrav_on:
			tint = tint.lerp(Color("a8e6cf"), 0.4)
		_sprite.modulate = tint
	elif _polygon:
		var poly_tint := color
		if speed_on:
			poly_tint = poly_tint.lerp(Color("4ac8e8"), 0.55)
		if jump_on:
			poly_tint = poly_tint.lerp(Color("e8c84a"), 0.45)
		if bullets_on or autofire_on:
			poly_tint = poly_tint.lerp(Color("e88a4a"), 0.45)
		if antigrav_on:
			poly_tint = poly_tint.lerp(Color("a8e6cf"), 0.5)
		_polygon.color = poly_tint
	_set_invuln_ring_visible(invuln_on)


func apply_square() -> void:
	var half := square_size * 0.5
	_polygon.polygon = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	_polygon.color = color


func play(animation_name: StringName) -> void:
	_play_internal(animation_name, false)


func play_oneshot(animation_name: StringName) -> void:
	_play_internal(animation_name, true)


func is_oneshot_playing() -> bool:
	return _oneshot_anim != &"" and _oneshot_left > 0.0


func has_animation(animation_name: StringName) -> bool:
	if not _using_sprites or _sprite == null or _sprite.sprite_frames == null:
		return false
	return _sprite.sprite_frames.has_animation(animation_name)


func animation_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if not _using_sprites or _sprite == null or _sprite.sprite_frames == null:
		return out
	for anim in _sprite.sprite_frames.get_animation_names():
		out.append(String(anim))
	return out


func _play_internal(animation_name: StringName, oneshot: bool) -> void:
	if animation_name == &"":
		return
	if not _using_sprites or _sprite == null or _sprite.sprite_frames == null:
		return
	# Locomotion must not interrupt a one-shot attack/hurt.
	if not oneshot and is_oneshot_playing():
		return
	var frames: SpriteFrames = _sprite.sprite_frames
	var key := animation_name
	if not frames.has_animation(key):
		if oneshot:
			return
		if frames.has_animation(&"idle"):
			key = &"idle"
		else:
			return
	if _current_anim == key and _sprite.is_playing() and not oneshot:
		return
	_current_anim = key
	if oneshot:
		_oneshot_anim = key
		_oneshot_left = maxf(_animation_duration(frames, key), 0.08)
	else:
		_clear_oneshot()
	_sprite.play(key)


func _animation_duration(frames: SpriteFrames, anim: StringName) -> float:
	var count := frames.get_frame_count(anim)
	if count <= 0:
		return 0.12
	var speed := frames.get_animation_speed(anim)
	if speed <= 0.0:
		return 0.12
	var total := 0.0
	for i in range(count):
		total += frames.get_frame_duration(anim, i)
	return total / speed


func _on_animation_finished() -> void:
	if _current_anim == _oneshot_anim:
		_clear_oneshot()


func _clear_oneshot() -> void:
	_oneshot_anim = &""
	_oneshot_left = 0.0


func _use_sprite_mode(frames: SpriteFrames) -> void:
	_using_sprites = true
	_current_anim = &""
	_clear_oneshot()
	_polygon.visible = false
	_sprite.visible = true
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(sprite_scale, sprite_scale)
	_sprite.modulate = _base_modulate
	_apply_flip()
	if frames.has_animation(&"idle"):
		play(&"idle")
	elif frames.get_animation_names().size() > 0:
		play(StringName(frames.get_animation_names()[0]))


func _use_square_mode() -> void:
	_using_sprites = false
	_current_anim = &""
	_clear_oneshot()
	if _sprite:
		_sprite.visible = false
		_sprite.stop()
		_sprite.sprite_frames = null
	if _polygon:
		_polygon.visible = true
		apply_square()


func _apply_visual_offset() -> void:
	if _sprite:
		_sprite.position = Vector2(0.0, _y_offset)
	if _polygon:
		_polygon.position = Vector2(0.0, _y_offset)


func _apply_flip() -> void:
	if _sprite == null or not _using_sprites:
		return
	var face_right := _move_facing >= 0
	_sprite.flip_h = face_right != _art_faces_right


func _ensure_invuln_ring() -> void:
	if _invuln_ring != null and is_instance_valid(_invuln_ring):
		return
	_invuln_ring = Polygon2D.new()
	_invuln_ring.name = "InvulnRing"
	_invuln_ring.z_index = -1
	_invuln_ring.visible = false
	var pts: PackedVector2Array = PackedVector2Array()
	var radius := 10.0
	for i in range(12):
		var a := TAU * float(i) / 12.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	_invuln_ring.polygon = pts
	_invuln_ring.color = Color(0.95, 0.9, 0.45, 0.35)
	add_child(_invuln_ring)


func _set_invuln_ring_visible(on: bool) -> void:
	_ensure_invuln_ring()
	_invuln_ring.visible = on
	if on:
		_invuln_ring.position = Vector2(0.0, _y_offset)


func _update_invuln_indicator(_delta: float) -> void:
	if not bool(_buff_state.get("invincible", false)):
		return
	_ensure_invuln_ring()
	var pulse := 0.5 + 0.5 * absf(sin(float(Time.get_ticks_msec()) * 0.01))
	_invuln_ring.color = Color(0.98, 0.92, 0.4, 0.2 + 0.35 * pulse)
	_invuln_ring.scale = Vector2.ONE * (0.9 + 0.15 * pulse)
	# Soft gold pulse over the fighter art as well.
	var gold := Color(1.0, 0.95, 0.55, 1.0)
	if _using_sprites and _sprite:
		var base := _sprite.modulate
		_sprite.modulate = base.lerp(gold, 0.25 + 0.35 * pulse)
	elif _polygon:
		_polygon.color = color.lerp(gold, 0.25 + 0.35 * pulse)
