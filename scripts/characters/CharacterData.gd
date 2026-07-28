class_name CharacterData
extends Resource
## Student-facing fighter definition. Register instances in CharacterLibrary.

@export var id: String = ""
@export var display_name: String = "Fighter"
@export var folder_path: String = ""
@export var primary_color: Color = Color(0.91, 0.38, 0.29, 1.0)
@export var portrait_path: String = "" ## optional
## Optional override. Default lookup: folder_path/sprites/frames.tres
@export var sprite_frames_path: String = ""
