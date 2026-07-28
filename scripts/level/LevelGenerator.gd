extends Node2D
## Builds a single-screen block arena inside 320×180.
## Platforms brown/green/white, hazards red, springs pink,
## moving slate platforms, ochre ladders.

const TILE := 8
const COLS := 40 # 320
const ROWS := 22 # 176; bottom strip leaves HUD-friendly margin

const HazardScript := preload("res://scripts/level/HazardBlock.gd")
const SpringScript := preload("res://scripts/level/SpringBoard.gd")
const MovingPlatformScript := preload("res://scripts/level/MovingPlatform.gd")
const LadderScript := preload("res://scripts/level/Ladder.gd")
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
@export var moving_platform_count_min: int = 1
@export var moving_platform_count_max: int = 2
@export var moving_platform_speed: float = 36.0
@export var ladder_count_min: int = 1
@export var ladder_count_max: int = 2

## World-space spawn positions (center of player feet-ish), filled by generate().
var spawn_points: Array[Vector2] = []
var last_seed_used: int = 0

var _rng := RandomNumberGenerator.new()
var _solid: Array = [] # ROWS x COLS bool occupancy for platforms/ground
var _hazard_tiles: Dictionary = {} # Vector2i -> true
var _spring_tiles: Dictionary = {} # Vector2i -> true
var _ladder_tiles: Dictionary = {} # Vector2i -> true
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
	_ladder_tiles.clear()
	for _r in range(ROWS):
		var row: Array = []
		row.resize(COLS)
		row.fill(false)
		_solid.append(row)

	_build_ground()
	_build_floating_platforms()
	_place_ladders()
	_place_moving_platforms()
	_place_hazards()
	_place_springs()
	_compute_spawns()
	print(
		"LevelGenerator: seed=%d spawns=%d ladders=%d movers=%d"
		% [last_seed_used, spawn_points.size(), _ladder_tiles.size(), _count_movers()]
	)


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


func _place_ladders() -> void:
	var count := _rng.randi_range(ladder_count_min, ladder_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 50:
		attempts += 1
		var height := _rng.randi_range(4, 7)
		var col := _rng.randi_range(3, COLS - 4)
		var top_row := _rng.randi_range(4, ROWS - height - 3)
		if not _column_air_free(col, top_row, height):
			continue
		# Prefer ladders that start above a solid foothold or end under a ledge.
		var bottom_row: int = top_row + height - 1
		var has_foothold: bool = false
		var has_ledge: bool = false
		if bottom_row + 1 < ROWS:
			has_foothold = _solid[bottom_row + 1][col] == true
		if top_row - 1 >= 0:
			has_ledge = _solid[top_row - 1][col] == true
		if (not has_foothold) and (not has_ledge) and _rng.randf() < 0.55:
			continue
		_add_ladder(col, top_row, height)
		placed += 1


func _place_moving_platforms() -> void:
	var count := _rng.randi_range(moving_platform_count_min, moving_platform_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 40:
		attempts += 1
		var width := _rng.randi_range(3, 5)
		var row := _rng.randi_range(6, ROWS - 7)
		var col := _rng.randi_range(2, COLS - width - 8)
		if not _rect_free(col, row, width + 6, 1):
			continue
		# Keep clear of ladder columns.
		var blocked := false
		for c in range(col, col + width + 6):
			if _ladder_tiles.has(Vector2i(c, row)):
				blocked = true
				break
		if blocked:
			continue
		var from_pos := Vector2((col + width * 0.5) * TILE, (row + 0.5) * TILE)
		var travel_tiles := _rng.randi_range(4, 7)
		var vertical := _rng.randf() < 0.35
		var to_pos := from_pos
		if vertical:
			to_pos = from_pos + Vector2(0, -travel_tiles * TILE)
			# Ensure vertical corridor is mostly free.
			if not _rect_free(col, row - travel_tiles, width, travel_tiles):
				continue
		else:
			to_pos = from_pos + Vector2(travel_tiles * TILE, 0)
		_add_moving_platform(from_pos, to_pos, width)
		placed += 1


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
		if _hazard_tiles.has(key) or _spring_tiles.has(key) or _ladder_tiles.has(key):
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
		if _hazard_tiles.has(key) or _spring_tiles.has(key) or _ladder_tiles.has(key):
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
			if _ladder_tiles.has(Vector2i(c, r)):
				return false
	return true


func _column_air_free(col: int, top_row: int, height: int) -> bool:
	for r in range(top_row, top_row + height):
		if r < 0 or r >= ROWS or col < 0 or col >= COLS:
			return false
		if _solid[r][col]:
			return false
		if _ladder_tiles.has(Vector2i(col, r)):
			return false
	return true


func _count_movers() -> int:
	if _generated_root == null:
		return 0
	var n := 0
	for child in _generated_root.get_children():
		if child is AnimatableBody2D:
			n += 1
	return n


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


func _add_ladder(col: int, top_row: int, height: int) -> void:
	var root := Area2D.new()
	root.set_script(LadderScript)
	var center_y := (top_row + height * 0.5) * TILE
	root.position = Vector2((col + 0.5) * TILE, center_y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 2, height * TILE)
	shape.shape = rect
	root.add_child(shape)
	# Rung visuals (every tile).
	for i in range(height):
		var r := top_row + i
		_ladder_tiles[Vector2i(col, r)] = true
		var rung := ColorRect.new()
		rung.size = Vector2(TILE - 2, 2)
		rung.position = Vector2(-(TILE - 2) * 0.5, (i - height * 0.5) * TILE + TILE * 0.5 - 1)
		rung.color = Palette.LADDER
		root.add_child(rung)
		var rail_l := ColorRect.new()
		rail_l.size = Vector2(2, TILE)
		rail_l.position = Vector2(-TILE * 0.5 + 1, (i - height * 0.5) * TILE)
		rail_l.color = Palette.LADDER.darkened(0.15)
		root.add_child(rail_l)
		var rail_r := ColorRect.new()
		rail_r.size = Vector2(2, TILE)
		rail_r.position = Vector2(TILE * 0.5 - 3, (i - height * 0.5) * TILE)
		rail_r.color = Palette.LADDER.darkened(0.15)
		root.add_child(rail_r)
	_generated_root.add_child(root)


func _add_moving_platform(from_pos: Vector2, to_pos: Vector2, width_tiles: int) -> void:
	var body := AnimatableBody2D.new()
	body.set_script(MovingPlatformScript)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width_tiles * TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	var visual := ColorRect.new()
	visual.size = Vector2(width_tiles * TILE, TILE)
	visual.position = Vector2(-width_tiles * TILE * 0.5, -TILE * 0.5)
	visual.color = Palette.MOVING_PLATFORM
	body.add_child(visual)
	_generated_root.add_child(body)
	body.call("setup", from_pos, to_pos, moving_platform_speed)
