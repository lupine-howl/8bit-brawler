class_name CharacterData
extends Resource
## Student-facing fighter definition.
## For characters/custom/<folder>/: id and folder_path are set by CharacterLibrary
## from the folder name — leave them blank in character.tres.

@export var id: String = "" ## Auto: folder name under characters/custom/
@export var display_name: String = "Fighter"
@export var folder_path: String = "" ## Auto: res://characters/custom/<folder>
@export var primary_color: Color = Color(0.91, 0.38, 0.29, 1.0)
@export var portrait_path: String = "" ## optional
## Optional override. Default lookup: folder_path/sprites/frames.tres
@export var sprite_frames_path: String = ""
