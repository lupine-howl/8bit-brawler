extends SceneTree
## Headless helper: builds characters/_template/sprites/frames.tres
## Run: godot --headless --path . -s res://tools/build_template_frames.gd


func _init() -> void:
	var anims := [
		"idle", "run", "jump", "double_jump", "fall", "climb", "shoot", "melee", "hurt", "win",
	]
	var speeds := {
		"idle": 4.0,
		"run": 8.0,
		"jump": 6.0,
		"double_jump": 10.0,
		"fall": 6.0,
		"climb": 8.0,
		"shoot": 10.0,
		"melee": 10.0,
		"hurt": 8.0,
		"win": 5.0,
	}
	var loops := {
		"idle": true,
		"run": true,
		"jump": false,
		"double_jump": false,
		"fall": true,
		"climb": true,
		"shoot": false,
		"melee": false,
		"hurt": false,
		"win": true,
	}
	var frames := SpriteFrames.new()
	# Remove the default "default" anim Godot may add.
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for anim_name in anims:
		var path := "res://characters/_template/sprites/%s.png" % anim_name
		if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):
			push_error("Missing %s" % path)
			quit(1)
			return
		var tex: Texture2D = load(path)
		if tex == null:
			push_error("Failed to load %s" % path)
			quit(1)
			return
		var key := StringName(anim_name)
		frames.add_animation(key)
		frames.set_animation_speed(key, float(speeds[anim_name]))
		frames.set_animation_loop(key, bool(loops[anim_name]))
		frames.add_frame(key, tex)
	var out := "res://characters/_template/sprites/frames.tres"
	var err := ResourceSaver.save(frames, out)
	if err != OK:
		push_error("Failed to save %s (%s)" % [out, err])
		quit(1)
		return
	print("Wrote ", out, " with ", anims.size(), " animations")
	quit(0)
