extends Node2D
## Builds a single-screen block arena inside 320×180.
## Platforms brown/green/white, hazards red, springs pink.

const TILE := 8
const COLS := 40 # 320
const ROWS := 22 # 176; bottom strip leaves HUD-friendly margin

const HazardScript := preload("res://scripts/level/HazardBlock.gd")
const SpringScript := preload("res://scripts/level/SpringBoard.gd")
const Palette := preload("res://scripts/level/ArenaPalette.gd")

@export var arena_seed: int = -1:
	set(value):
		arena_seed = value

@export var spring_strength: float = -280.0
@export var hazard_damage: float = 1.0
@export var hazard_tick_interval: float = 0.45
@export var platform_count_min: int = 4
@export var platform_count_max: int = 7
@export var hazard_count_min: int = 1
@export var hazard_count_max: int = 3
@export var spring_count_min: int = 1
@export var spring_count_max: int = 2

## World-space spawn positions (center of player feet-ish), filled by generate().
var spawn_points: Array[Vector2] = []
var last_seed_used: int = 0

var _rng := RandomNumberGenerator.new()
var _solid: Array = [] # ROWS x COLS bool occupancy for platforms/ground
var _hazard_tiles: Dictionary = {} # Vector2i -> true
var _spring_tiles: Dictionary = {} # Vector2i -> true
var _generated_root: Node2D


func generate(seed_override: int = -999999) -> void:
	var seed_to_use := arena_seed if seed_override == -999999 else seed_override
	if seed_to_use < 0:
		seed_to_use = int(Time.get_unix_time_from_system()) ^ randi()
	last_seed_used = seed_to_use
	_rng.seed = seed_to_use

	_clear_generated()
	_solid = []
	_hazard_tiles.clear()
	_spring_tiles.clear()
	for _r in range(ROWS):
		var row: Array = []
		row.resize(COLS)
		row.fill(false)
		_solid.append(row)

	_build_ground()
	_build_floating_platforms()
	_place_hazards()
	_place_springs()
	_compute_spawns()
	print("LevelGenerator: seed=%d spawns=%d" % [last_seed_used, spawn_points.size()])


func _clear_generated() -> void:
	if _generated_root != null and is_instance_valid(_generated_root):
		_generated_root.queue_free()
	_generated_root = Node2D.new()
	_generated_root.name = "Generated"
	add_child(_generated_root)
	spawn_points.clear()


func _build_ground() -> void:
	# Continuous floor on bottom two tile rows, with one optional gap.
	var ground_row := ROWS - 2
	var gap_col := -1
	var gap_width := 0
	if _rng.randf() < 0.55:
		gap_width = _rng.randi_range(2, 4)
		gap_col = _rng.randi_range(8, COLS - 8 - gap_width)

	for c in range(COLS):
		if gap_col >= 0 and c >= gap_col and c < gap_col + gap_width:
			continue
		_solid[ground_row][c] = true
		_solid[ground_row + 1][c] = true
		_add_platform_tile(c, ground_row, Palette.PLATFORM_BROWN)
		_add_platform_tile(c, ground_row + 1, Palette.PLATFORM_BROWN)

	# Bridge platforms above the gap so the arena stays traversable.
	if gap_col >= 0:
		var bridge_row: int = ground_row - _rng.randi_range(3, 5)
		for c in range(gap_col - 1, gap_col + gap_width + 1):
			if c < 0 or c >= COLS:
				continue
			_solid[bridge_row][c] = true
			_add_platform_tile(c, bridge_row, Palette.PLATFORM_GREEN)


func _build_floating_platforms() -> void:
	var count := _rng.randi_range(platform_count_min, platform_count_max)
	for _i in range(count):
		var width := _rng.randi_range(3, 7)
		var row := _rng.randi_range(6, ROWS - 6)
		var col := _rng.randi_range(1, COLS - width - 1)
		if not _rect_free(col, row, width, 1):
			continue
		var color: Color = Palette.random_platform_color(_rng)
		for c in range(col, col + width):
			_solid[row][c] = true
			_add_platform_tile(c, row, color)


func _place_hazards() -> void:
	var count := _rng.randi_range(hazard_count_min, hazard_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 40:
		attempts += 1
		var c := _rng.randi_range(2, COLS - 3)
		var r := _rng.randi_range(4, ROWS - 3)
		# Overlay a hurt zone on an exposed solid tile top.
		if not _solid[r][c]:
			continue
		if r - 1 < 0 or _solid[r - 1][c]:
			continue
		var key := Vector2i(c, r)
		if _hazard_tiles.has(key) or _spring_tiles.has(key):
			continue
		_hazard_tiles[key] = true
		_add_hazard_tile(c, r)
		placed += 1


func _place_springs() -> void:
	var count := _rng.randi_range(spring_count_min, spring_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 40:
		attempts += 1
		var c := _rng.randi_range(2, COLS - 3)
		var r := _rng.randi_range(5, ROWS - 3)
		if not _solid[r][c]:
			continue
		if r - 1 < 0 or _solid[r - 1][c]:
			continue
		var key := Vector2i(c, r)
		if _hazard_tiles.has(key) or _spring_tiles.has(key):
			continue
		_spring_tiles[key] = true
		_add_spring_tile(c, r)
		placed += 1


func _compute_spawns() -> void:
	# Prefer four safe columns near quarters, standing on top of solid ground.
	var targets := [4, 14, 25, 35]
	for target in targets:
		var point := _find_spawn_near(target)
		spawn_points.append(point)


## Safe pickup anchors slightly above solid non-hazard tops.
func get_powerup_positions() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for r in range(3, ROWS - 1):
		for c in range(1, COLS - 1):
			if not _solid[r][c] or _solid[r - 1][c]:
				continue
			var key := Vector2i(c, r)
			if _hazard_tiles.has(key):
				continue
			points.append(Vector2((c + 0.5) * TILE, r * TILE - 12.0))
	return points


func _find_spawn_near(target_col: int) -> Vector2:
	for radius in range(0, 12):
		for sign in [-1, 1, 0]:
			var c: int = clampi(target_col + sign * radius, 1, COLS - 2)
			for r in range(ROWS - 2, 3, -1):
				if not _solid[r][c] or _solid[r - 1][c]:
					continue
				var key := Vector2i(c, r)
				if _hazard_tiles.has(key) or _spring_tiles.has(key):
					continue
				# Spawn centered above the tile.
				return Vector2((c + 0.5) * TILE, r * TILE - 8.0)
	# Fallback center-ish.
	return Vector2(target_col * TILE, 140.0)


func _rect_free(col: int, row: int, width: int, height: int) -> bool:
	for r in range(row, row + height):
		for c in range(col, col + width):
			if r < 0 or r >= ROWS or c < 0 or c >= COLS:
				return false
			if _solid[r][c]:
				return false
			# Keep a little air above so platforms aren't glued together.
			if r - 1 >= 0 and _solid[r - 1][c]:
				return false
	return true


func _add_platform_tile(col: int, row: int, color: Color) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2((col + 0.5) * TILE, (row + 0.5) * TILE)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	var visual := ColorRect.new()
	visual.size = Vector2(TILE, TILE)
	visual.position = Vector2(-TILE * 0.5, -TILE * 0.5)
	visual.color = color
	body.add_child(visual)
	_generated_root.add_child(body)


func _add_hazard_tile(col: int, row: int) -> void:
	# Visual + hurt area over an existing solid tile (no second collider).
	var root := Node2D.new()
	root.position = Vector2((col + 0.5) * TILE, (row + 0.5) * TILE)
	root.z_index = 1
	_generated_root.add_child(root)

	var visual := ColorRect.new()
	visual.size = Vector2(TILE, TILE)
	visual.position = Vector2(-TILE * 0.5, -TILE * 0.5)
	visual.color = Palette.HAZARD_RED
	root.add_child(visual)

	var hurt := Area2D.new()
	hurt.set_script(HazardScript)
	hurt.set("damage", hazard_damage)
	hurt.set("tick_interval", hazard_tick_interval)
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = Vector2(TILE - 1, TILE + 2)
	hurt_shape.shape = hurt_rect
	hurt.add_child(hurt_shape)
	root.add_child(hurt)


func _add_spring_tile(col: int, row: int) -> void:
	# Replace top look of an existing solid with pink spring trigger on top.
	var root := Node2D.new()
	root.position = Vector2((col + 0.5) * TILE, (row + 0.5) * TILE)
	_generated_root.add_child(root)

	var visual := ColorRect.new()
	visual.size = Vector2(TILE, TILE)
	visual.position = Vector2(-TILE * 0.5, -TILE * 0.5)
	visual.color = Palette.SPRING_PINK
	visual.z_index = 1
	root.add_child(visual)

	var spring := Area2D.new()
	spring.set_script(SpringScript)
	spring.set("spring_strength", spring_strength)
	var spring_shape := CollisionShape2D.new()
	var spring_rect := RectangleShape2D.new()
	spring_rect.size = Vector2(TILE - 2, 4)
	spring_shape.shape = spring_rect
	spring_shape.position = Vector2(0, -TILE * 0.5 - 1)
	spring.add_child(spring_shape)
	root.add_child(spring)
