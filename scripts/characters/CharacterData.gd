class_name CharacterData
extends Resource
## Student-facing fighter definition.
## id / folder_path are filled by CharacterLibrary from the character folder —
## hidden from the inspector so students only edit display fields.

enum Facing { RIGHT, LEFT }

const ANIM_NAMES := [
	&"idle", &"run", &"jump", &"double_jump", &"fall", &"climb",
	&"shoot", &"melee", &"hurt", &"win",
]

@export var display_name: String = "Fighter"
@export var primary_color: Color = Color(0.91, 0.38, 0.29, 1.0)
## Which way your sprite art faces. Set Left if sheets face left.
@export var facing: Facing = Facing.RIGHT
## Nudge the sprite vs the hitbox (negative = up, positive = down).
@export var y_offset: float = 0.0
@export_group("Optional")
@export var portrait_path: String = ""
## Override SpriteFrames path. Default: <folder>/sprites/frames.tres
@export var sprite_frames_path: String = ""

## Filled at load time from the character folder (not edited by students).
@export_storage var id: String = ""
@export_storage var folder_path: String = ""


static func art_faces_right(data: Resource) -> bool:
	if data == null:
		return true
	return int(data.get("facing")) != int(Facing.LEFT)


static func sprite_y_offset(data: Resource) -> float:
	if data == null:
		return 0.0
	return float(data.get("y_offset"))


static func load_sprite_frames(data: Resource) -> SpriteFrames:
	## 1) Explicit export on CharacterData if set
	## 2) folder_path/sprites/frames.tres
	## 3) Build from folder_path/sprites/<anim>.png
	if data == null:
		return null
	var explicit: String = str(data.get("sprite_frames_path"))
	if not explicit.is_empty() and ResourceLoader.exists(explicit):
		var res: Resource = load(explicit)
		if res is SpriteFrames:
			return res as SpriteFrames
	var folder: String = str(data.get("folder_path")).rstrip("/")
	if folder.is_empty():
		return null
	var frames_path := "%s/sprites/frames.tres" % folder
	if ResourceLoader.exists(frames_path):
		var frames_res: Resource = load(frames_path)
		if frames_res is SpriteFrames:
			return frames_res as SpriteFrames
	return _build_frames_from_pngs(folder)


static func _build_frames_from_pngs(folder: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var any := false
	for anim in ANIM_NAMES:
		var path := "%s/sprites/%s.png" % [folder, String(anim)]
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex == null:
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 8.0)
		frames.set_animation_loop(
			anim,
			anim == &"idle" or anim == &"run" or anim == &"fall" or anim == &"climb" or anim == &"win",
		)
		frames.add_frame(anim, tex)
		any = true
	return frames if any else null
