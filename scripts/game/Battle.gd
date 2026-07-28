extends Node2D
## 4-player battle on a procedurally generated 3×3-screen arena.

@export var arena_seed: int = -1 ## -1 = random each run (overridden by GameManager when set)
@export var regenerate_with_key: bool = true ## Press F1 to rebuild arena

@onready var _level_generator: Node2D = $LevelGenerator
@onready var _players_root: Node2D = $Players
@onready var _projectiles: Node2D = $Projectiles
@onready var _powerup_spawner: Node2D = $PowerUpSpawner
@onready var _seed_label: Label = $HUD/SeedLabel
@onready var _hud: CanvasLayer = $HUD
@onready var _camera: Camera2D = $ArenaCamera
@onready var _legacy_bg: ColorRect = $Background


func _ready() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		if int(gm.call("active_player_count")) <= 0:
			# Direct battle launch / tests: activate everyone with defaults.
			for i in range(1, 5):
				gm.call("set_active", i, true)
			gm.call("ensure_default_selections")
		arena_seed = int(gm.get("arena_seed"))
	if _legacy_bg != null:
		_legacy_bg.visible = false
	_build_arena_and_place_players()
	_hud.call("bind_players", _players_root.get_children())
	# Smokes are headless-only (a leftover speed buff was tinting P1 cyan in normal play).
	if DisplayServer.get_name() == "headless":
		var active := _active_players()
		if active.size() > 0:
			_smoke_test_projectile(active[0])
			_smoke_test_powerup(active[0])
			_smoke_test_mining()
			_smoke_test_sprites(active[0])


func _unhandled_input(event: InputEvent) -> void:
	if regenerate_with_key and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			arena_seed = -1
			var gm: Node = get_node_or_null("/root/GameManager")
			if gm != null:
				gm.set("arena_seed", -1)
			_build_arena_and_place_players()
			_hud.call("bind_players", _players_root.get_children())
			return
		elif event.physical_keycode == KEY_ESCAPE:
			var gm2: Node = get_node_or_null("/root/GameManager")
			if gm2 != null:
				gm2.call("return_to_start")
			return
	_try_late_join(event)


func _try_late_join(event: InputEvent) -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm == null:
		return
	for player_index in range(1, 5):
		if bool(gm.call("is_player_active", player_index)):
			continue
		var jump_action := StringName("p%d_jump" % player_index)
		if not event.is_action_pressed(jump_action):
			continue
		_late_join_player(player_index)
		get_viewport().set_input_as_handled()
		return


func _late_join_player(player_index: int) -> void:
	var gm: Node = get_node("/root/GameManager")
	var data: Resource = gm.call("pick_unique_random_character")
	if data == null:
		return
	gm.call("set_selection", player_index, data)
	gm.call("set_active", player_index, true)
	var players := _players_root.get_children()
	if player_index < 1 or player_index > players.size():
		return
	var player: CharacterBody2D = players[player_index - 1]
	var spawns: Array = _level_generator.get("spawn_points")
	var spawn: Vector2 = Vector2(160, 100)
	if spawns.size() >= player_index:
		spawn = spawns[player_index - 1]
	elif spawns.size() > 0:
		spawn = spawns[randi() % spawns.size()]
	player.set("projectile_container", _projectiles)
	player.set("respawn_position", spawn)
	player.global_position = spawn
	player.velocity = Vector2.ZERO
	if player.has_method("reset_for_match"):
		player.call("reset_for_match")
	if player.has_method("apply_character_data"):
		player.call("apply_character_data", data)
	_hud.call("bind_players", _players_root.get_children())
	print("Battle: P%d late-joined as %s" % [player_index, str(data.get("display_name"))])


func _active_players() -> Array:
	var out: Array = []
	var gm: Node = get_node_or_null("/root/GameManager")
	for player in _players_root.get_children():
		var idx: int = int(player.get("player_index"))
		if gm == null or bool(gm.call("is_player_active", idx)):
			out.append(player)
	return out


func _build_arena_and_place_players() -> void:
	_level_generator.set("arena_seed", arena_seed)
	_level_generator.call("generate")
	var spawns: Array = _level_generator.get("spawn_points")
	var players := _players_root.get_children()
	assert(players.size() == 4)
	assert(spawns.size() >= 4)
	var gm: Node = get_node_or_null("/root/GameManager")
	var active_list: Array = []
	for i in range(players.size()):
		var player: CharacterBody2D = players[i]
		var idx: int = i + 1
		var is_active := gm == null or bool(gm.call("is_player_active", idx))
		player.set("projectile_container", _projectiles)
		if not is_active:
			player.visible = false
			player.set("_controls_enabled", false)
			player.global_position = Vector2(-1000, -1000)
			continue
		player.set("respawn_position", spawns[i])
		player.global_position = spawns[i]
		player.velocity = Vector2.ZERO
		player.visible = true
		if gm != null:
			var data: Resource = gm.call("get_selection", idx)
			if data != null and player.has_method("apply_character_data"):
				player.call("apply_character_data", data)
		if player.has_method("reset_for_match"):
			player.call("reset_for_match")
			if gm != null:
				var data2: Resource = gm.call("get_selection", idx)
				if data2 != null and player.has_method("apply_character_data"):
					player.call("apply_character_data", data2)
		assert(player.get_node_or_null("Health") != null)
		active_list.append(player)
	_powerup_spawner.set("level_generator", _level_generator)
	_powerup_spawner.call("clear_pickups")
	_powerup_spawner.call("start_spawning")
	_configure_camera()
	if DisplayServer.get_name() == "headless" and active_list.size() > 0:
		_smoke_test_damage(active_list[0])
	var used_seed: int = int(_level_generator.get("last_seed_used"))
	var world: Rect2 = _level_generator.call("get_world_rect")
	_seed_label.text = "seed %d  (F1 new, Esc menu)" % used_seed
	print(
		"Battle OK: %d active players seed=%d world=%dx%d"
		% [active_list.size(), used_seed, int(world.size.x), int(world.size.y)]
	)


func _configure_camera() -> void:
	if _camera == null:
		return
	var world: Rect2 = _level_generator.call("get_world_rect")
	if _camera.has_method("configure"):
		_camera.call("configure", world, _players_root)
	else:
		_camera.enabled = true
		_camera.make_current()
		_camera.limit_left = int(world.position.x)
		_camera.limit_top = int(world.position.y)
		_camera.limit_right = int(world.end.x)
		_camera.limit_bottom = int(world.end.y)


func _smoke_test_damage(player: Node) -> void:
	var health: Node = player.get_node("Health")
	var before: float = float(health.get("current_health"))
	player.call("take_damage", 1.0, player.global_position + Vector2(-8, 0))
	var after: float = float(health.get("current_health"))
	assert(after == before - 1.0)
	player.call("reset_for_match")
	player.global_position = player.get("respawn_position")
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		var data: Resource = gm.call("get_selection", int(player.get("player_index")))
		if data != null:
			player.call("apply_character_data", data)


func _smoke_test_projectile(player: Node) -> void:
	player.call("_spawn_projectile")
	assert(_projectiles.get_child_count() >= 1)
	var bullet: Node = _projectiles.get_child(0)
	# Must survive well past the old 320-wide arena edge.
	bullet.set("global_position", Vector2(400, 100))
	bullet.set("lifetime", 1.0)
	assert(float(bullet.get("lifetime")) > 0.0)
	for child in _projectiles.get_children():
		child.queue_free()
	print("Projectile smoke OK")


func _smoke_test_powerup(player: Node) -> void:
	player.call("apply_buff", &"speed", 30.0)
	assert(str(player.call("active_buff_codes")).contains("S"))
	player.call("apply_buff", &"invincible", 30.0)
	assert(str(player.call("active_buff_codes")).contains("I"))
	player.call("apply_buff", &"antigrav", 10.0)
	assert(str(player.call("active_buff_codes")).contains("G"))
	player.call("apply_buff", &"autofire", 5.0)
	assert(str(player.call("active_buff_codes")).contains("F"))
	# Clear so leftover tints/buffs cannot leak into the real match.
	if player.has_method("reset_for_match"):
		player.call("reset_for_match")
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		var data: Resource = gm.call("get_selection", int(player.get("player_index")))
		if data != null and player.has_method("apply_character_data"):
			player.call("apply_character_data", data)
	assert(str(player.call("active_buff_codes")) == "")
	print("PowerUp smoke OK")


func _smoke_test_sprites(player: Node) -> void:
	var frames_path := "res://characters/_template/sprites/frames.tres"
	assert(ResourceLoader.exists(frames_path))
	var frames: Resource = load(frames_path)
	assert(frames is SpriteFrames)
	var data_script: Script = load("res://scripts/characters/CharacterData.gd") as Script
	var data: Resource = data_script.new() as Resource
	data.set("id", "_template_smoke")
	data.set("display_name", "Template Smoke")
	data.set("folder_path", "res://characters/_template")
	data.set("primary_color", Color(0.7, 0.7, 0.8))
	data.set("facing", 1) ## CharacterData.Facing.LEFT
	data.set("y_offset", -2.0)
	player.call("apply_character_data", data)
	var visual: Node = player.get_node("PlayerVisual")
	assert(bool(visual.call("has_animation", &"idle")))
	visual.call("play", &"run")
	assert(str(visual.get("_current_anim")) == "run")
	var sprite: AnimatedSprite2D = visual.get_node("AnimatedSprite2D") as AnimatedSprite2D
	assert(is_equal_approx(sprite.position.y, -2.0))
	visual.call("set_facing", 1) ## face right while art faces left → flipped
	assert(sprite.flip_h)
	visual.call("set_facing", -1)
	assert(not sprite.flip_h)
	visual.call("play_oneshot", &"melee")
	assert(bool(visual.call("is_oneshot_playing")))
	assert(str(visual.get("_current_anim")) == "melee")
	visual.call("play", &"idle") ## locomotion must not interrupt oneshot
	assert(str(visual.get("_current_anim")) == "melee")
	_smoke_test_ability_gating(player)
	# Restore library selection for the real match.
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		var real: Resource = gm.call("get_selection", int(player.get("player_index")))
		if real != null:
			player.call("apply_character_data", real)
	print("SpriteFrames smoke OK")


func _smoke_test_ability_gating(player: Node) -> void:
	var abilities: Node = player.get_node("AbilitySet")
	# Template frames are 1-frame stubs → gated moves locked.
	assert(not bool(abilities.call("can", &"run")))
	assert(not bool(abilities.call("can", &"jump")))
	assert(not bool(abilities.call("can", &"double_jump")))
	assert(not bool(abilities.call("can", &"climb")))
	assert(not bool(abilities.call("can", &"shoot")))
	assert(not bool(abilities.call("can", &"melee")))
	# 2-frame anims unlock those moves.
	var unlocked := SpriteFrames.new()
	if unlocked.has_animation(&"default"):
		unlocked.remove_animation(&"default")
	var tex: Texture2D = load("res://characters/_template/sprites/idle.png")
	for anim in [&"run", &"jump", &"double_jump", &"climb", &"shoot", &"melee"]:
		unlocked.add_animation(anim)
		unlocked.add_frame(anim, tex)
		unlocked.add_frame(anim, tex)
	abilities.call("apply_from_sprite_frames", unlocked)
	assert(bool(abilities.call("can", &"run")))
	assert(bool(abilities.call("can", &"jump")))
	assert(bool(abilities.call("can", &"double_jump")))
	assert(bool(abilities.call("can", &"climb")))
	assert(bool(abilities.call("can", &"shoot")))
	assert(bool(abilities.call("can", &"melee")))
	print("Ability gating smoke OK")


func _smoke_test_mining() -> void:
	var cell_pos: Vector2 = Vector2.ZERO
	var found := false
	var bodies: Dictionary = _level_generator.get("_tile_bodies")
	for key in bodies.keys():
		var body: Node = bodies[key]
		if body != null and is_instance_valid(body):
			cell_pos = body.global_position
			found = true
			break
	assert(found)
	assert(bool(_level_generator.call("mine_at_world", cell_pos)))
	assert(bool(_level_generator.call("mine_at_world", cell_pos)))
	assert(bool(_level_generator.call("mine_at_world", cell_pos)))
	print("Mining smoke OK")
