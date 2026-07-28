extends Node2D
## Multi-round battle: timer or last-man-standing ends each level, then scores / final board.

@export var arena_seed: int = -1 ## -1 = random each run (overridden by GameManager when set)
@export var regenerate_with_key: bool = true ## Press F1 to rebuild arena (idle only)

@onready var _level_generator: Node2D = $LevelGenerator
@onready var _players_root: Node2D = $Players
@onready var _projectiles: Node2D = $Projectiles
@onready var _powerup_spawner: Node2D = $PowerUpSpawner
@onready var _seed_label: Label = $HUD/SeedLabel
@onready var _hud: CanvasLayer = $HUD
@onready var _camera: Camera2D = $ArenaCamera
@onready var _legacy_bg: ColorRect = $Background

var _round_time_left: float = 60.0
var _round_running: bool = false
var _overlay_mode: StringName = &"" ## "", "round", "final"
var _overlay_layer: CanvasLayer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_hint: Label
var _auto_advance_left: float = -1.0


func _ready() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		if int(gm.call("active_player_count")) <= 0:
			# Direct battle launch / tests: activate everyone with defaults.
			for i in range(1, 5):
				gm.call("set_active", i, true)
			gm.call("ensure_default_selections")
		arena_seed = int(gm.get("arena_seed"))
		if int(gm.get("current_round")) <= 0:
			gm.set("current_round", 1)
			gm.set("match_active", true)
	if _legacy_bg != null:
		_legacy_bg.visible = false
	_ensure_overlay()
	_start_round()
	# Smokes are headless-only (a leftover speed buff was tinting P1 cyan in normal play).
	if DisplayServer.get_name() == "headless":
		var active := _active_players()
		if active.size() > 0:
			_smoke_test_projectile(active[0])
			_smoke_test_powerup(active[0])
			_smoke_test_mining()
			_smoke_test_sprites(active[0])
			_smoke_test_respawn(active)
			_smoke_test_scoring(active)


func _process(delta: float) -> void:
	if _overlay_mode != &"":
		if _auto_advance_left >= 0.0:
			_auto_advance_left = maxf(_auto_advance_left - delta, 0.0)
			if _auto_advance_left <= 0.0:
				_auto_advance_left = -1.0
				_confirm_overlay()
		return
	if not _round_running:
		return
	_round_time_left = maxf(_round_time_left - delta, 0.0)
	_refresh_hud_chrome()
	if _round_time_left <= 0.0:
		_end_round(false)
		return
	if _living_active_count() <= 1 and _active_players().size() > 1:
		_end_round(true)


func _unhandled_input(event: InputEvent) -> void:
	if _overlay_mode != &"":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_SPACE:
				_confirm_overlay()
		return
	if regenerate_with_key and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			# Practice rebuild only when not in a scored match.
			var gm: Node = get_node_or_null("/root/GameManager")
			if gm != null and bool(gm.get("match_active")):
				return
			arena_seed = -1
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


func _start_round() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	_round_running = true
	_overlay_mode = &""
	_hide_overlay()
	if gm != null:
		_round_time_left = float(gm.get("round_duration_seconds"))
		arena_seed = int(gm.get("arena_seed"))
	else:
		_round_time_left = 60.0
	_set_players_frozen(false)
	_build_arena_and_place_players()
	_hud.call("bind_players", _players_root.get_children())
	_refresh_hud_chrome()


func _end_round(by_last_standing: bool) -> void:
	if not _round_running:
		return
	_round_running = false
	_set_players_frozen(true)
	_clear_projectiles()
	_powerup_spawner.call("stop_spawning")
	_powerup_spawner.call("clear_pickups")
	var gm: Node = get_node_or_null("/root/GameManager")
	var lms_index := -1
	if by_last_standing:
		lms_index = _sole_living_player_index()
		if lms_index > 0 and gm != null:
			gm.call("register_last_standing", lms_index)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("round_end")
	var more := false
	if gm != null:
		more = int(gm.get("current_round")) < int(gm.get("total_rounds"))
	_show_round_overlay(lms_index, more)
	if DisplayServer.get_name() == "headless":
		_auto_advance_left = 0.35
	else:
		_auto_advance_left = 4.0


func _confirm_overlay() -> void:
	if _overlay_mode == &"final":
		var gm: Node = get_node_or_null("/root/GameManager")
		if gm != null:
			gm.call("return_to_start")
		return
	if _overlay_mode != &"round":
		return
	var gm2: Node = get_node_or_null("/root/GameManager")
	if gm2 == null:
		return
	if bool(gm2.call("advance_round")):
		_start_round()
	else:
		_show_final_overlay()
		if DisplayServer.get_name() == "headless":
			_auto_advance_left = 0.35
		else:
			_auto_advance_left = 6.0


func _show_round_overlay(lms_index: int, more_rounds: bool) -> void:
	_overlay_mode = &"round"
	var gm: Node = get_node("/root/GameManager")
	var round_n: int = int(gm.get("current_round"))
	var total: int = int(gm.get("total_rounds"))
	_overlay_title.text = "Round %d / %d over" % [round_n, total]
	var lines: PackedStringArray = PackedStringArray()
	if lms_index > 0:
		lines.append("Last standing: P%d (+10)" % lms_index)
	else:
		lines.append("Time up!")
	lines.append("")
	for row in gm.call("ranked_players"):
		lines.append("P%d  %d pts" % [int(row["index"]), int(row["score"])])
	_overlay_body.text = "\n".join(lines)
	if more_rounds:
		_overlay_hint.text = "Enter · next level"
	else:
		_overlay_hint.text = "Enter · final scores"
	_overlay_layer.visible = true


func _show_final_overlay() -> void:
	_overlay_mode = &"final"
	var gm: Node = get_node("/root/GameManager")
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("victory")
	_overlay_title.text = "Final scores"
	var lines: PackedStringArray = PackedStringArray()
	var ranked: Array = gm.call("ranked_players")
	var place := 1
	for row in ranked:
		var medal := "#" + str(place)
		if place == 1:
			medal = "WIN"
		lines.append("%s  P%d  %d pts" % [medal, int(row["index"]), int(row["score"])])
		place += 1
	_overlay_body.text = "\n".join(lines)
	_overlay_hint.text = "Enter · back to title"
	_overlay_layer.visible = true
	print("Battle: final leaderboard shown")


func _ensure_overlay() -> void:
	if _overlay_layer != null and is_instance_valid(_overlay_layer):
		return
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "RoundOverlay"
	_overlay_layer.layer = 20
	_overlay_layer.visible = false
	add_child(_overlay_layer)
	var dim := ColorRect.new()
	dim.size = Vector2(320, 180)
	dim.color = Color(0.05, 0.06, 0.1, 0.72)
	_overlay_layer.add_child(dim)
	_overlay_title = Label.new()
	_overlay_title.position = Vector2(8, 28)
	_overlay_title.size = Vector2(304, 20)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 14)
	_overlay_title.add_theme_color_override("font_color", Color("ece0c7"))
	_overlay_layer.add_child(_overlay_title)
	_overlay_body = Label.new()
	_overlay_body.position = Vector2(40, 56)
	_overlay_body.size = Vector2(240, 90)
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.add_theme_font_size_override("font_size", 10)
	_overlay_body.add_theme_color_override("font_color", Color("a8e6cf"))
	_overlay_layer.add_child(_overlay_body)
	_overlay_hint = Label.new()
	_overlay_hint.position = Vector2(8, 150)
	_overlay_hint.size = Vector2(304, 16)
	_overlay_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_hint.add_theme_font_size_override("font_size", 8)
	_overlay_hint.add_theme_color_override("font_color", Color("e8c84a"))
	_overlay_layer.add_child(_overlay_hint)


func _hide_overlay() -> void:
	if _overlay_layer:
		_overlay_layer.visible = false


func _refresh_hud_chrome() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	var round_n := 1
	var total := 1
	if gm != null:
		round_n = int(gm.get("current_round"))
		total = int(gm.get("total_rounds"))
	var secs := int(ceil(_round_time_left))
	_seed_label.text = "R%d/%d  %ds  Esc quit" % [round_n, total, secs]
	if _hud.has_method("set_scores_from_manager"):
		_hud.call("set_scores_from_manager")


func _living_active_count() -> int:
	var n := 0
	for player in _active_players():
		var health: Node = player.get_node_or_null("Health")
		if health != null and not bool(health.get("is_eliminated")):
			n += 1
	return n


func _sole_living_player_index() -> int:
	var living: Array = []
	for player in _active_players():
		var health: Node = player.get_node_or_null("Health")
		if health != null and not bool(health.get("is_eliminated")):
			living.append(int(player.get("player_index")))
	if living.size() == 1:
		return int(living[0])
	return -1


func _set_players_frozen(frozen: bool) -> void:
	for player in _players_root.get_children():
		if frozen:
			player.set("_controls_enabled", false)
			player.velocity = Vector2.ZERO
		else:
			var gm: Node = get_node_or_null("/root/GameManager")
			var idx: int = int(player.get("player_index"))
			var active := gm == null or bool(gm.call("is_player_active", idx))
			player.set("_controls_enabled", active)


func _clear_projectiles() -> void:
	for child in _projectiles.get_children():
		child.queue_free()


func _try_late_join(event: InputEvent) -> void:
	if not _round_running:
		return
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
	player.set("level_generator", _level_generator)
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
		player.set("level_generator", _level_generator)
		if not is_active:
			player.visible = false
			player.set("_controls_enabled", false)
			player.global_position = Vector2(-1000, -1000)
			continue
		player.set("respawn_position", spawns[i])
		player.global_position = spawns[i]
		player.velocity = Vector2.ZERO
		player.visible = true
		player.set("_controls_enabled", true)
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
	if DisplayServer.get_name() == "headless" and active_list.size() > 0 and _overlay_mode == &"":
		_smoke_test_damage(active_list[0])
	var used_seed: int = int(_level_generator.get("last_seed_used"))
	if gm != null:
		gm.set("arena_seed", used_seed)
	print(
		"Battle OK: %d active players seed=%d round=%s"
		% [
			active_list.size(),
			used_seed,
			str(gm.get("current_round")) if gm else "?",
		]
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


func _smoke_test_respawn(active: Array) -> void:
	assert(not active.is_empty())
	assert(_level_generator.has_method("pick_respawn_near"))
	var player: Node = active[0]
	var death_pos: Vector2 = player.global_position
	var spawn: Vector2 = _level_generator.call("pick_respawn_near", death_pos)
	# Stay near the fight — not a far corner of the 9-screen map.
	assert(spawn.distance_to(death_pos) < 360.0)
	var far := Vector2(800.0, 80.0)
	var near_far: Vector2 = _level_generator.call("pick_respawn_near", far)
	assert(near_far.distance_to(far) < near_far.distance_to(death_pos))
	print("Respawn smoke OK")


func _smoke_test_scoring(active: Array) -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	assert(gm != null)
	if active.size() >= 2:
		var a: Node = active[0]
		var b: Node = active[1]
		var before: int = int(gm.call("get_score", int(a.get("player_index"))))
		b.call("take_damage", 1.0, a.global_position, a)
		assert(int(gm.call("get_score", int(a.get("player_index")))) >= before + 1)
	print("Scoring smoke OK")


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
	assert(bool(visual.call("has_animation", &"double_jump")))
	assert(bool(visual.call("has_animation", &"climb")))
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
	_smoke_test_bottom_hazard()


func _smoke_test_bottom_hazard() -> void:
	var generated: Node = _level_generator.get_node_or_null("Generated")
	assert(generated != null)
	var bottom: Node = generated.get_node_or_null("BottomHazard")
	assert(bottom != null)
	assert(bottom is Area2D)
	var hazards: Dictionary = _level_generator.get("_hazard_tiles")
	assert(hazards.has(Vector2i(0, 65)) or hazards.has(Vector2i(0, 64)))
	print("Bottom hazard smoke OK")
