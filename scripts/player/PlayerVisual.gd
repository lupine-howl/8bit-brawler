class_name PlayerVisual
extends Node2D
## Presentation seam for a fighter.
## Prefers AnimatedSprite2D + SpriteFrames from the character folder;
## falls back to a colored square when no frames are available.

const ANIM_NAMES := [
	&"idle", &"run", &"jump", &"fall", &"shoot", &"melee", &"hurt", &"win",
]

@export var square_size: float = 12.0
@export var color: Color = Color(0.91, 0.38, 0.29, 1.0)
@export var sprite_scale: float = 1.0

@onready var _polygon: Polygon2D = $Polygon2D
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var _using_sprites: bool = false
var _current_anim: StringName = &""
var _base_modulate: Color = Color(1, 1, 1, 1)


func _ready() -> void:
	if _sprite:
		_sprite.visible = false
		_sprite.centered = true
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	apply_square()


func set_color(new_color: Color) -> void:
	color = new_color
	if _polygon:
		_polygon.color = color


func set_facing(facing: int) -> void:
	if _sprite and _using_sprites:
		_sprite.flip_h = facing < 0


func apply_character_data(data: Resource) -> void:
	if data == null:
		_use_square_mode()
		return
	set_color(data.get("primary_color"))
	var frames := _load_sprite_frames(data)
	if frames != null and _sprite != null:
		_use_sprite_mode(frames)
	else:
		_use_square_mode()


func set_buff_tint(speed_on: bool, jump_on: bool, bullets_on: bool) -> void:
	if not (speed_on or jump_on or bullets_on):
		if _using_sprites and _sprite:
			_sprite.modulate = _base_modulate
		elif _polygon:
			_polygon.color = color
		return
	if _using_sprites and _sprite:
		var tint := _base_modulate
		if speed_on:
			tint = tint.lerp(Color("4ac8e8"), 0.45)
		if jump_on:
			tint = tint.lerp(Color("e8c84a"), 0.35)
		if bullets_on:
			tint = tint.lerp(Color("e88a4a"), 0.35)
		_sprite.modulate = tint
		return
	if _polygon == null:
		return
	var poly_tint := color
	if speed_on:
		poly_tint = poly_tint.lerp(Color("4ac8e8"), 0.55)
	if jump_on:
		poly_tint = poly_tint.lerp(Color("e8c84a"), 0.45)
	if bullets_on:
		poly_tint = poly_tint.lerp(Color("e88a4a"), 0.45)
	_polygon.color = poly_tint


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
	if animation_name == &"":
		return
	if not _using_sprites or _sprite == null or _sprite.sprite_frames == null:
		return
	var frames: SpriteFrames = _sprite.sprite_frames
	var key := animation_name
	if not frames.has_animation(key):
		if frames.has_animation(&"idle"):
			key = &"idle"
		else:
			return
	if _current_anim == key and _sprite.is_playing():
		return
	_current_anim = key
	_sprite.play(key)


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


func _use_sprite_mode(frames: SpriteFrames) -> void:
	_using_sprites = true
	_current_anim = &""
	_polygon.visible = false
	_sprite.visible = true
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(sprite_scale, sprite_scale)
	_sprite.modulate = _base_modulate
	if frames.has_animation(&"idle"):
		play(&"idle")
	elif frames.get_animation_names().size() > 0:
		play(StringName(frames.get_animation_names()[0]))


func _use_square_mode() -> void:
	_using_sprites = false
	_current_anim = &""
	if _sprite:
		_sprite.visible = false
		_sprite.stop()
		_sprite.sprite_frames = null
	if _polygon:
		_polygon.visible = true
		apply_square()


func _load_sprite_frames(data: Resource) -> SpriteFrames:
	## 1) Explicit export on CharacterData if set
	## 2) folder_path/sprites/frames.tres
	## 3) Build from folder_path/sprites/<anim>.png
	var explicit: String = str(data.get("sprite_frames_path"))
	if not explicit.is_empty() and ResourceLoader.exists(explicit):
		var res: Resource = load(explicit)
		if res is SpriteFrames:
			return res
	var folder: String = str(data.get("folder_path")).rstrip("/")
	if folder.is_empty():
		return null
	var frames_path := "%s/sprites/frames.tres" % folder
	if ResourceLoader.exists(frames_path):
		var frames_res: Resource = load(frames_path)
		if frames_res is SpriteFrames:
			return frames_res
	return _build_frames_from_pngs(folder)


func _build_frames_from_pngs(folder: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var any := false
	for anim in ANIM_NAMES:
		var path := "%s/sprites/%s.png" % [folder, String(anim)]
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		if tex == null:
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 8.0)
		frames.set_animation_loop(anim, anim == &"idle" or anim == &"run" or anim == &"fall" or anim == &"win")
		frames.add_frame(anim, tex)
		any = true
	return frames if any else null
