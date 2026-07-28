extends Node
## Character library autoload.
## Student fighters: drop a folder in res://characters/custom/<id>/ with
## character.tres — they are scanned and appended automatically.
## Built-in square_* placeholders stay on disk but are off by default.
## Never auto-loads characters/_template/.

signal library_changed

const CUSTOM_ROOT := "res://characters/custom"

## When true, load the colored square_* placeholders (kept for later demos).
@export var include_builtin_placeholders: bool = false
@export var characters: Array[Resource] = []


func _ready() -> void:
	if not include_builtin_placeholders:
		characters.clear()
	elif characters.is_empty():
		_load_builtin_placeholders()
	_apply_identities_from_resource_path()
	_load_custom_characters()
	print("CharacterLibrary: %d fighters registered" % characters.size())
	if include_builtin_placeholders:
		print("CharacterLibrary: builtin square placeholders ENABLED")
	else:
		print("CharacterLibrary: builtin square placeholders disabled")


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
	if _has_id(str(data.get("id"))):
		return
	characters.append(data)
	library_changed.emit()


func _load_builtin_placeholders() -> void:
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


func _load_custom_characters() -> void:
	## Autoload every characters/custom/<folder>/character.tres
	## id = folder name, folder_path = that folder (always; tres fields ignored).
	var dir := DirAccess.open(CUSTOM_ROOT)
	if dir == null:
		print("CharacterLibrary: no custom folder at %s (create it to drop student fighters)" % CUSTOM_ROOT)
		return
	var names: PackedStringArray = dir.get_directories()
	names.sort()
	var added := 0
	for folder_name in names:
		if str(folder_name).begins_with("."):
			continue
		if str(folder_name) == "_template":
			continue
		var folder_path := "%s/%s" % [CUSTOM_ROOT, folder_name]
		var tres_path := "%s/character.tres" % folder_path
		if not ResourceLoader.exists(tres_path) and not FileAccess.file_exists(tres_path):
			push_warning("CharacterLibrary: skip %s (missing character.tres)" % folder_name)
			continue
		var res: Resource = load(tres_path)
		if res == null:
			push_warning("CharacterLibrary: failed to load %s" % tres_path)
			continue
		var cid := str(folder_name)
		if cid.is_empty() or cid == "_template":
			push_warning("CharacterLibrary: skip %s (invalid folder name)" % tres_path)
			continue
		if _has_id(cid):
			push_warning("CharacterLibrary: skip duplicate id '%s'" % cid)
			continue
		res.set("id", cid)
		res.set("folder_path", folder_path)
		characters.append(res)
		added += 1
	if added > 0:
		print("CharacterLibrary: autoloaded %d custom fighter(s) from %s" % [added, CUSTOM_ROOT])
		library_changed.emit()


func _apply_identities_from_resource_path() -> void:
	## Built-ins: always derive id / folder_path from character.tres location.
	for entry in characters:
		if entry == null:
			continue
		var res_path := str(entry.resource_path)
		if res_path.is_empty():
			continue
		var folder := res_path.get_base_dir()
		var folder_name := folder.get_file()
		entry.set("folder_path", folder)
		entry.set("id", folder_name)


func _has_id(character_id: String) -> bool:
	if character_id.is_empty():
		return false
	for entry in characters:
		if entry != null and str(entry.get("id")) == character_id:
			return true
	return false
