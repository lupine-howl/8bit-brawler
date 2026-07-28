extends Node2D
## 4-player battle on a procedurally generated one-screen arena.

@export var arena_seed: int = -1 ## -1 = random each run (overridden by GameManager when set)
@export var regenerate_with_key: bool = true ## Press F1 to rebuild arena

@onready var _level_generator: Node2D = $LevelGenerator
@onready var _players_root: Node2D = $Players
@onready var _projectiles: Node2D = $Projectiles
@onready var _powerup_spawner: Node2D = $PowerUpSpawner
@onready var _seed_label: Label = $HUD/SeedLabel
@onready var _hud: CanvasLayer = $HUD


func _ready() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("ensure_default_selections")
		arena_seed = int(gm.get("arena_seed"))
	_build_arena_and_place_players()
	_hud.call("bind_players", _players_root.get_children())
	_smoke_test_projectile()
	_smoke_test_powerup()


func _unhandled_input(event: InputEvent) -> void:
	if regenerate_with_key and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1:
			arena_seed = -1
			var gm: Node = get_node_or_null("/root/GameManager")
			if gm != null:
				gm.set("arena_seed", -1)
			_build_arena_and_place_players()
			_hud.call("bind_players", _players_root.get_children())
		elif event.physical_keycode == KEY_ESCAPE:
			var gm2: Node = get_node_or_null("/root/GameManager")
			if gm2 != null:
				gm2.call("return_to_start")


func _build_arena_and_place_players() -> void:
	_level_generator.set("arena_seed", arena_seed)
	_level_generator.call("generate")
	var spawns: Array = _level_generator.get("spawn_points")
	var players := _players_root.get_children()
	assert(players.size() == 4)
	assert(spawns.size() >= 4)
	var gm: Node = get_node_or_null("/root/GameManager")
	for i in range(players.size()):
		var player: CharacterBody2D = players[i]
		player.set("respawn_position", spawns[i])
		player.set("projectile_container", _projectiles)
		player.global_position = spawns[i]
		player.velocity = Vector2.ZERO
		if gm != null:
			var data: Resource = gm.call("get_selection", i + 1)
			if data != null and player.has_method("apply_character_data"):
				player.call("apply_character_data", data)
		if player.has_method("reset_for_match"):
			player.call("reset_for_match")
			# Re-apply color after reset clears buff tint.
			if gm != null:
				var data2: Resource = gm.call("get_selection", i + 1)
				if data2 != null and player.has_method("apply_character_data"):
					player.call("apply_character_data", data2)
		assert(int(player.get("player_index")) == i + 1)
		assert(player.get_node_or_null("Health") != null)
		assert(player.get_node_or_null("MeleeHitbox") != null)
	_powerup_spawner.set("level_generator", _level_generator)
	_powerup_spawner.call("clear_pickups")
	_powerup_spawner.call("start_spawning")
	_smoke_test_damage(players[0])
	var used_seed: int = int(_level_generator.get("last_seed_used"))
	_seed_label.text = "seed %d  (F1 new, Esc menu)" % used_seed
	print("Battle OK: 4 players seed=%d (character select wired)" % used_seed)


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


func _smoke_test_projectile() -> void:
	var player: Node = _players_root.get_child(0)
	player.call("_spawn_projectile")
	assert(_projectiles.get_child_count() >= 1)
	for child in _projectiles.get_children():
		child.queue_free()
	print("Projectile smoke OK")


func _smoke_test_powerup() -> void:
	var player: Node = _players_root.get_child(0)
	player.call("apply_buff", &"speed", 30.0)
	assert(str(player.call("active_buff_codes")).contains("S"))
	player.call("apply_buff", &"speed", 30.0) # refresh
	assert(str(player.call("active_buff_codes")).contains("S"))
	print("PowerUp smoke OK")
