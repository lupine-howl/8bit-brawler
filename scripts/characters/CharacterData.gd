class_name CharacterData
extends Resource
## Student-facing fighter definition.
## id / folder_path are filled by CharacterLibrary from the character folder —
## hidden from the inspector so students only edit display fields.

@export var display_name: String = "Fighter"
@export var primary_color: Color = Color(0.91, 0.38, 0.29, 1.0)
@export_group("Optional")
@export var portrait_path: String = ""
## Override SpriteFrames path. Default: <folder>/sprites/frames.tres
@export var sprite_frames_path: String = ""

## Filled at load time from the character folder (not edited by students).
@export_storage var id: String = ""
@export_storage var folder_path: String = ""
