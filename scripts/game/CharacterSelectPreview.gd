extends Node2D
## Start-screen fighter preview: idle SpriteFrames when available, else color square.
## Battle y_offset is ignored here so the portrait stays centered in the slot.

const SQUARE_SIZE := 12.0
const PREVIEW_HEIGHT := 16.0

var _polygon: Polygon2D
var _sprite: AnimatedSprite2D
var _color: Color = Color(0.5, 0.5, 0.5, 1.0)
var _shown_id: String = ""


func _ready() -> void:
	_polygon = Polygon2D.new()
	_polygon.name = "Fallback"
	var half := SQUARE_SIZE * 0.5
	_polygon.polygon = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	_polygon.color = _color
	add_child(_polygon)

	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.visible = false
	add_child(_sprite)


func set_character(data: Resource) -> void:
	var cid := ""
	if data != null:
		cid = str(data.get("id"))
	if cid == _shown_id and (_sprite.visible or _polygon.visible):
		return
	_shown_id = cid
	if data == null:
		_show_square(Color(0.3, 0.3, 0.35, 1.0))
		return
	_color = data.get("primary_color")
	var frames: SpriteFrames = CharacterData.load_sprite_frames(data)
	if frames == null or not frames.has_animation(&"idle"):
		_show_square(_color)
		return
	_polygon.visible = false
	_sprite.visible = true
	_sprite.sprite_frames = frames
	_sprite.position = Vector2.ZERO
	_sprite.scale = _fit_scale(frames)
	# Present facing right on the select screen.
	_sprite.flip_h = not CharacterData.art_faces_right(data)
	_sprite.play(&"idle")


func set_slot_state(is_ready: bool, is_joined: bool) -> void:
	if is_ready:
		modulate = Color(1, 1, 1, 1)
	elif is_joined:
		modulate = Color(1, 1, 1, 0.55)
	else:
		modulate = Color(1, 1, 1, 0.25)


func _fit_scale(frames: SpriteFrames) -> Vector2:
	var tex: Texture2D = frames.get_frame_texture(&"idle", 0)
	if tex == null:
		return Vector2.ONE
	var h := float(tex.get_height())
	if h <= PREVIEW_HEIGHT:
		return Vector2.ONE
	var s := PREVIEW_HEIGHT / h
	return Vector2(s, s)


func _show_square(color: Color) -> void:
	_color = color
	if _sprite:
		_sprite.visible = false
		_sprite.stop()
		_sprite.sprite_frames = null
	if _polygon:
		_polygon.visible = true
		_polygon.color = color
		_polygon.position = Vector2.ZERO
