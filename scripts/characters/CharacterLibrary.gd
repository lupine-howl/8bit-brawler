extends Node
## Editor-visible library of CharacterData resources.
## Autoloaded from scenes/CharacterLibrary.tscn.
## Students: add a character.tres then append it to `characters` in the inspector.

signal library_changed

@export var characters: Array[Resource] = []


func _ready() -> void:
	if characters.is_empty():
		_load_builtin_placeholders()
	print("CharacterLibrary: %d fighters registered" % characters.size())


func get_all() -> Array[Resource]:
	var out: Array[Resource] = []
	for entry in characters:
		if entry != null:
			out.append(entry)
	return out


func get_count() -> int:
	return get_all().size()


func get_at(index: int) -> Resource:
	var all := get_all()
	if all.is_empty():
		return null
	var i := posmod(index, all.size())
	return all[i]


func find_by_id(character_id: String) -> Resource:
	for entry in get_all():
		if str(entry.get("id")) == character_id:
			return entry
	return null


func register_character(data: Resource) -> void:
	if data == null:
		return
	characters.append(data)
	library_changed.emit()


func _load_builtin_placeholders() -> void:
	## Never auto-load characters/_template — that folder is a copy source only.
	var paths := [
		"res://characters/square_red/character.tres",
		"res://characters/square_cyan/character.tres",
		"res://characters/square_yellow/character.tres",
		"res://characters/square_green/character.tres",
	]
	for path in paths:
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res != null:
				characters.append(res)
