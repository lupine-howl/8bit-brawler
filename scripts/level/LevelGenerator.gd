extends Node2D
## Builds a single-screen block arena inside 320×180.
## 1-tile-high brown platforms with guaranteed vertical access
## (mountain/hill and/or tall ladder), plus springs/ladders so every
## floating shelf can be reached.

const TILE := 8
const COLS := 40 # 320
const ROWS := 22 # 176; bottom strip leaves HUD-friendly margin
const JUMP_REACH_Y := 3 # tiles a normal jump can clear
const JUMP_REACH_X := 4
const SPRING_REACH_Y := 6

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
@export var spring_count_min: int = 0
@export var spring_count_max: int = 1
@export var moving_platform_count_min: int = 1
@export var moving_platform_count_max: int = 2
@export var moving_platform_speed: float = 36.0

## World-space spawn positions (center of player feet-ish), filled by generate().
var spawn_points: Array[Vector2] = []
var last_seed_used: int = 0

var _rng := RandomNumberGenerator.new()
var _solid: Array = [] # ROWS x COLS bool occupancy for platforms/ground
var _hazard_tiles: Dictionary = {} # Vector2i -> true
var _spring_tiles: Dictionary = {} # Vector2i -> true
var _ladder_tiles: Dictionary = {} # Vector2i -> true
var _platform_spans: Array = [] # {c0, c1, row} floating shelves to keep reachable
var _ground_row: int = ROWS - 2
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
	_platform_spans.clear()
	_ground_row = ROWS - 2
	for _r in range(ROWS):
		var row: Array = []
		row.resize(COLS)
		row.fill(false)
		_solid.append(row)

	_build_ground()
	_build_vertical_access()
	_build_floating_platforms()
	_ensure_accessibility()
	_place_moving_platforms()
	_place_hazards()
	_place_bonus_springs()
	_compute_spawns()
	print(
		"LevelGenerator: seed=%d spawns=%d ladders=%d movers=%d spans=%d"
		% [
			last_seed_used,
			spawn_points.size(),
			_ladder_tiles.size(),
			_count_movers(),
			_platform_spans.size(),
		]
	)


func _clear_generated() -> void:
	if _generated_root != null and is_instance_valid(_generated_root):
		_generated_root.queue_free()
	_generated_root = Node2D.new()
	_generated_root.name = "Generated"
	add_child(_generated_root)
	spawn_points.clear()


func _build_ground() -> void:
	## Single-row brown floor with an optional pit gap.
	var gap_col := -1
	var gap_width := 0
	if _rng.randf() < 0.75:
		gap_width = _rng.randi_range(3, 6)
		gap_col = _rng.randi_range(6, COLS - 6 - gap_width)

	for c in range(COLS):
		if gap_col >= 0 and c >= gap_col and c < gap_col + gap_width:
			continue
		_place_solid_tile(c, _ground_row)

	# Bridge above the gap so the pit stays dangerous but crossable.
	if gap_col >= 0:
		var bridge_row: int = _ground_row - _rng.randi_range(3, 5)
		var c0: int = maxi(gap_col - 1, 1)
		var c1: int = mini(gap_col + gap_width, COLS - 2)
		_place_span(c0, c1, bridge_row, true)


func _build_vertical_access() -> void:
	## Randomize mountain/hill and/or tall ladder on the sides so vertical
	## travel is always possible, but layouts stay varied.
	## Per side: 0=mountain, 1=ladder, 2=both, 3=none
	var left_roll := _rng.randi_range(0, 3)
	var right_roll := _rng.randi_range(0, 3)
	if left_roll == 3 and right_roll == 3:
		if _rng.randf() < 0.5:
			left_roll = _rng.randi_range(0, 2)
		else:
			right_roll = _rng.randi_range(0, 2)
	# Bias toward opposite features when both sides are active.
	if left_roll != 3 and right_roll != 3 and _rng.randf() < 0.5:
		right_roll = 1 if left_roll == 0 else (0 if left_roll == 1 else right_roll)

	if left_roll == 0 or left_roll == 2:
		_add_mountain(true)
	if left_roll == 1 or left_roll == 2:
		_add_tall_ladder(true)
	if right_roll == 0 or right_roll == 2:
		_add_mountain(false)
	if right_roll == 1 or right_roll == 2:
		_add_tall_ladder(false)


func _add_mountain(on_left: bool) -> void:
	## Walkable stair/hill built from 1-high brown tiles.
	var peak := _rng.randi_range(5, 8)
	var base_col := 1 if on_left else COLS - 2
	for i in range(peak):
		var col: int = base_col + i if on_left else base_col - i
		var height: int = i + 1 # steps up toward center
		if col < 1 or col >= COLS - 1:
			continue
		for h in range(height):
			var row: int = _ground_row - 1 - h
			if row < 3:
				break
			if not _solid[row][col]:
				_place_solid_tile(col, row)
	# Small landing ledge at the top toward the arena center.
	var top_col: int = base_col + peak - 1 if on_left else base_col - (peak - 1)
	var top_row: int = _ground_row - peak
	if top_row >= 4:
		var c0: int = top_col if on_left else top_col - 2
		var c1: int = top_col + 2 if on_left else top_col
		c0 = clampi(c0, 1, COLS - 3)
		c1 = clampi(c1, c0, COLS - 2)
		_place_span(c0, c1, top_row, false)


func _add_tall_ladder(on_left: bool) -> void:
	## Tall climb near a side wall; ladder sits beside the landing shelf.
	var land_row: int = _ground_row - _rng.randi_range(7, 10)
	if land_row < 3:
		land_row = 3
	var land_c0: int = _rng.randi_range(2, 4) if on_left else _rng.randi_range(COLS - 6, COLS - 4)
	var land_c1: int = land_c0 + 2
	land_c1 = mini(land_c1, COLS - 2)
	_place_span(land_c0, land_c1, land_row, false)
	# Prefer the inward face so the climb feeds into the arena.
	var side_cols: Array[int] = []
	if on_left:
		side_cols.assign([land_c1 + 1, land_c0 - 1, land_c1 + 2])
	else:
		side_cols.assign([land_c0 - 1, land_c1 + 1, land_c0 - 2])
	var top: int = land_row
	var height: int = _ground_row - top
	if height < 4:
		return
	for c in side_cols:
		if c < 1 or c >= COLS - 1:
			continue
		if _column_air_free(c, top, height):
			_add_ladder(c, top, height)
			return


func _build_floating_platforms() -> void:
	var count := _rng.randi_range(platform_count_min, platform_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 80:
		attempts += 1
		var width := _rng.randi_range(3, 7)
		var row := _rng.randi_range(5, _ground_row - 3)
		var col := _rng.randi_range(2, COLS - width - 2)
		if not _rect_free(col, row, width, 1):
			continue
		# Prefer shelves a normal jump (or spring) can reach from below.
		var support := _nearest_support_below(col + width / 2, row)
		var dy: int = support - row
		if dy > SPRING_REACH_Y + 1:
			continue
		_place_span(col, col + width - 1, row, true)
		placed += 1


func _ensure_accessibility() -> void:
	## Every floating shelf must be reachable via jump, spring, ladder, or steps.
	for span in _platform_spans.duplicate():
		if _span_has_path(span):
			continue
		_make_span_reachable(span)


func _span_has_path(span: Dictionary) -> bool:
	var c0: int = int(span["c0"])
	var c1: int = int(span["c1"])
	var row: int = int(span["row"])
	var mid: int = int((c0 + c1) / 2.0)
	var support := _nearest_support_below(mid, row)
	var dy: int = support - row
	if dy <= JUMP_REACH_Y:
		# Also need a foothold roughly under/near the shelf.
		if _has_support_near(c0, c1, row, JUMP_REACH_Y, JUMP_REACH_X):
			return true
	if dy <= SPRING_REACH_Y and _has_spring_under(c0, c1, row, support):
		return true
	if _has_ladder_to(c0, c1, row, support):
		return true
	# Step chain: any intermediate surface within jump of both.
	if _has_step_chain(c0, c1, row, support):
		return true
	return false


func _make_span_reachable(span: Dictionary) -> void:
	var c0: int = int(span["c0"])
	var c1: int = int(span["c1"])
	var row: int = int(span["row"])
	var mid: int = int((c0 + c1) / 2.0)
	var support := _nearest_support_below(mid, row)
	var dy: int = support - row
	var choice := _rng.randi_range(0, 2)
	# Too high for a spring → prefer ladder or steps.
	if dy > SPRING_REACH_Y:
		choice = 0 if _rng.randf() < 0.6 else 2
	elif dy > JUMP_REACH_Y:
		choice = _rng.randi_range(0, 1) # ladder or spring

	match choice:
		0:
			_add_access_ladder(c0, c1, row, support)
		1:
			_add_access_spring(mid, support, c0, c1)
		_:
			_add_access_steps(mid, row, support)


func _add_access_ladder(span_c0: int, span_c1: int, platform_row: int, support_row: int) -> void:
	## Climb beside the shelf (not under it) so you can step onto the top.
	var top: int = platform_row
	var height: int = support_row - top
	if height < 2:
		return
	var candidates: Array[int] = [
		span_c0 - 1, span_c1 + 1, span_c0 - 2, span_c1 + 2,
	]
	for c in candidates:
		if c < 1 or c >= COLS - 1:
			continue
		if _column_air_free(c, top, height):
			_add_ladder(c, top, height)
			return


func _add_access_spring(col: int, support_row: int, span_c0: int, span_c1: int) -> void:
	# Prefer a 2-wide pad on the support under the shelf.
	var c := clampi(col, span_c0, span_c1)
	c = clampi(c, 1, COLS - 3)
	for try_c in [c, c - 1, c + 1, span_c0, span_c1]:
		var cc: int = clampi(try_c, 1, COLS - 3)
		if not _solid[support_row][cc] or not _solid[support_row][cc + 1]:
			continue
		if support_row - 1 >= 0 and (_solid[support_row - 1][cc] or _solid[support_row - 1][cc + 1]):
			continue
		var key_a := Vector2i(cc, support_row)
		var key_b := Vector2i(cc + 1, support_row)
		if _hazard_tiles.has(key_a) or _hazard_tiles.has(key_b):
			continue
		if _spring_tiles.has(key_a) or _spring_tiles.has(key_b):
			return
		_spring_tiles[key_a] = true
		_spring_tiles[key_b] = true
		_add_springboard(cc, support_row, 2)
		return


func _add_access_steps(col: int, platform_row: int, support_row: int) -> void:
	## Small stair mountain connecting support up to the shelf.
	var dy: int = support_row - platform_row
	if dy < 2:
		return
	var on_left := col < COLS / 2
	var steps: int = mini(dy, 6)
	for i in range(steps):
		var c: int = col - steps + i if on_left else col + steps - i
		c = clampi(c, 1, COLS - 2)
		var row: int = support_row - 1 - i
		if row <= platform_row:
			break
		if not _solid[row][c]:
			_place_solid_tile(c, row)


func _nearest_support_below(col: int, row: int) -> int:
	col = clampi(col, 0, COLS - 1)
	for r in range(row + 1, ROWS):
		for dc in range(-JUMP_REACH_X, JUMP_REACH_X + 1):
			var c: int = col + dc
			if c < 0 or c >= COLS:
				continue
			if _is_surface(c, r):
				return r
	return _ground_row


func _has_support_near(c0: int, c1: int, row: int, max_dy: int, max_dx: int) -> bool:
	for c in range(c0, c1 + 1):
		for dc in range(-max_dx, max_dx + 1):
			var cc: int = c + dc
			if cc < 0 or cc >= COLS:
				continue
			for r in range(row + 1, mini(ROWS, row + max_dy + 1)):
				if _is_surface(cc, r):
					return true
	return false


func _has_spring_under(c0: int, c1: int, platform_row: int, support_row: int) -> bool:
	for c in range(maxi(0, c0 - 2), mini(COLS, c1 + 3)):
		if _spring_tiles.has(Vector2i(c, support_row)):
			return true
		# Spring on any surface between support and platform.
		for r in range(platform_row + 1, support_row + 1):
			if _spring_tiles.has(Vector2i(c, r)):
				return true
	return false


func _has_ladder_to(c0: int, c1: int, platform_row: int, support_row: int) -> bool:
	for c in range(maxi(0, c0 - 2), mini(COLS, c1 + 3)):
		var covers_top := false
		var covers_bottom := false
		for r in range(platform_row, support_row + 1):
			if not _ladder_tiles.has(Vector2i(c, r)):
				continue
			if r <= platform_row + 1:
				covers_top = true
			if r >= support_row - 1:
				covers_bottom = true
		if covers_top and covers_bottom:
			return true
		# Partial ladders that bridge most of the gap still count.
		var hits := 0
		for r in range(platform_row + 1, support_row):
			if _ladder_tiles.has(Vector2i(c, r)):
				hits += 1
		if hits >= maxi(2, support_row - platform_row - 2):
			return true
	return false


func _has_step_chain(c0: int, c1: int, platform_row: int, support_row: int) -> bool:
	## True if intermediate surfaces form a jumpable staircase.
	var cursor := support_row
	var guard := 0
	while cursor > platform_row and guard < 12:
		guard += 1
		var next_row := -1
		for c in range(maxi(0, c0 - JUMP_REACH_X), mini(COLS, c1 + JUMP_REACH_X + 1)):
			for r in range(maxi(platform_row, cursor - JUMP_REACH_Y), cursor):
				if _is_surface(c, r):
					if next_row < 0 or r < next_row:
						next_row = r
		if next_row < 0:
			return false
		if next_row <= platform_row:
			return true
		cursor = next_row
	return cursor <= platform_row


func _is_surface(col: int, row: int) -> bool:
	if row < 0 or row >= ROWS or col < 0 or col >= COLS:
		return false
	if not _solid[row][col]:
		return false
	return row == 0 or not _solid[row - 1][col]


func _place_span(c0: int, c1: int, row: int, track: bool) -> void:
	if row < 0 or row >= ROWS:
		return
	c0 = clampi(c0, 0, COLS - 1)
	c1 = clampi(c1, 0, COLS - 1)
	if c1 < c0:
		var tmp := c0
		c0 = c1
		c1 = tmp
	for c in range(c0, c1 + 1):
		if not _solid[row][c]:
			_place_solid_tile(c, row)
	if track and row < _ground_row:
		_platform_spans.append({"c0": c0, "c1": c1, "row": row})


func _place_solid_tile(col: int, row: int) -> void:
	if row < 0 or row >= ROWS or col < 0 or col >= COLS:
		return
	if _solid[row][col]:
		return
	_solid[row][col] = true
	_add_platform_tile(col, row, Palette.PLATFORM_BROWN)


func _place_moving_platforms() -> void:
	var count := _rng.randi_range(moving_platform_count_min, moving_platform_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 40:
		attempts += 1
		var width := _rng.randi_range(3, 5)
		var row := _rng.randi_range(6, _ground_row - 3)
		var col := _rng.randi_range(2, COLS - width - 8)
		if not _rect_free(col, row, width + 6, 1):
			continue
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
	while placed < count and attempts < 50:
		attempts += 1
		var width := _roll_hazard_width()
		var c := _rng.randi_range(2, COLS - width - 2)
		var r := _rng.randi_range(4, _ground_row)
		# Keep side mountains / tall climbs clear of cheap chip damage.
		if c <= 5 or c + width - 1 >= COLS - 6:
			continue
		if not _hazard_span_clear(c, r, width):
			continue
		for dc in range(width):
			_hazard_tiles[Vector2i(c + dc, r)] = true
		_add_hazard_span(c, r, width)
		placed += 1


func _roll_hazard_width() -> int:
	## 2–5 tiles; smaller widths are more common.
	var roll := _rng.randf()
	if roll < 0.45:
		return 2
	if roll < 0.75:
		return 3
	if roll < 0.92:
		return 4
	return 5


func _hazard_span_clear(col: int, row: int, width: int) -> bool:
	for dc in range(width):
		var c: int = col + dc
		if c < 0 or c >= COLS or row < 0 or row >= ROWS:
			return false
		if not _solid[row][c]:
			return false
		if row - 1 >= 0 and _solid[row - 1][c]:
			return false
		var key := Vector2i(c, row)
		if _hazard_tiles.has(key) or _spring_tiles.has(key) or _ladder_tiles.has(key):
			return false
	return true


func _place_bonus_springs() -> void:
	## Optional extra springs for juice (accessibility already placed its own).
	var count := _rng.randi_range(spring_count_min, spring_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 40:
		attempts += 1
		var c := _rng.randi_range(2, COLS - 4)
		var r := _rng.randi_range(5, _ground_row)
		if not _solid[r][c] or not _solid[r][c + 1]:
			continue
		if r - 1 < 0 or _solid[r - 1][c] or _solid[r - 1][c + 1]:
			continue
		var key_a := Vector2i(c, r)
		var key_b := Vector2i(c + 1, r)
		if _hazard_tiles.has(key_a) or _hazard_tiles.has(key_b):
			continue
		if _spring_tiles.has(key_a) or _spring_tiles.has(key_b) or _ladder_tiles.has(key_a):
			continue
		_spring_tiles[key_a] = true
		_spring_tiles[key_b] = true
		_add_springboard(c, r, 2)
		placed += 1


func _compute_spawns() -> void:
	## Spread fighters across different regions of the arena.
	var candidates: Array[Vector2] = []
	for r in range(3, ROWS - 1):
		for c in range(1, COLS - 1):
			if not _solid[r][c] or _solid[r - 1][c]:
				continue
			var key := Vector2i(c, r)
			if _hazard_tiles.has(key) or _spring_tiles.has(key):
				continue
			candidates.append(Vector2((c + 0.5) * TILE, r * TILE - 8.0))
	if candidates.is_empty():
		spawn_points = [
			Vector2(40, 140), Vector2(120, 100), Vector2(200, 140), Vector2(280, 100),
		]
		return
	var zones := [
		Rect2(0, 0, 160, 100),
		Rect2(160, 0, 160, 100),
		Rect2(0, 80, 160, 100),
		Rect2(160, 80, 160, 100),
	]
	var chosen: Array[Vector2] = []
	for zone in zones:
		var best: Vector2 = Vector2.INF
		var best_d := -1.0
		for p in candidates:
			if not zone.has_point(p):
				continue
			var mind := 9999.0
			for cpoint in chosen:
				mind = minf(mind, p.distance_to(cpoint))
			if chosen.is_empty():
				mind = 9999.0
			if mind > best_d:
				best_d = mind
				best = p
		if best != Vector2.INF:
			chosen.append(best)
	while chosen.size() < 4 and candidates.size() > 0:
		var best2: Vector2 = candidates[0]
		var best_d2 := -1.0
		for p2 in candidates:
			var mind2 := 9999.0
			for c2 in chosen:
				mind2 = minf(mind2, p2.distance_to(c2))
			if chosen.is_empty() or mind2 > best_d2:
				best_d2 = mind2
				best2 = p2
		chosen.append(best2)
		candidates.erase(best2)
	spawn_points = chosen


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


func _rect_free(col: int, row: int, width: int, height: int) -> bool:
	for r in range(row, row + height):
		for c in range(col, col + width):
			if r < 0 or r >= ROWS or c < 0 or c >= COLS:
				return false
			if _solid[r][c]:
				return false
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


func _add_hazard_span(col: int, row: int, width_tiles: int) -> void:
	var width_px := float(width_tiles * TILE)
	var hurt := Area2D.new()
	hurt.set_script(HazardScript)
	hurt.set("damage", hazard_damage)
	hurt.set("tick_interval", hazard_tick_interval)
	hurt.position = Vector2((col + width_tiles * 0.5) * TILE, (row + 0.5) * TILE)
	hurt.z_index = 1
	_generated_root.add_child(hurt)

	for i in range(width_tiles):
		var visual := ColorRect.new()
		visual.size = Vector2(TILE, TILE)
		visual.position = Vector2(-width_px * 0.5 + i * TILE, -TILE * 0.5)
		visual.color = Palette.HAZARD_RED
		hurt.add_child(visual)

	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = Vector2(width_px - 1, TILE + 2)
	hurt_shape.shape = hurt_rect
	hurt.add_child(hurt_shape)


func _add_springboard(col: int, row: int, width_tiles: int = 2) -> void:
	## Dark pink pad top is flush with the platform surface (recessed, not a tall cap).
	var width_px := float(width_tiles * TILE)
	var root := Node2D.new()
	root.position = Vector2((col + width_tiles * 0.5) * TILE, row * TILE)
	root.z_index = 2
	_generated_root.add_child(root)

	var board := ColorRect.new()
	board.size = Vector2(width_px - 2, 3)
	board.position = Vector2(-(width_px - 2) * 0.5, 0)
	board.color = Palette.SPRING_PINK
	root.add_child(board)
	var lip := ColorRect.new()
	lip.size = Vector2(width_px - 4, 1)
	lip.position = Vector2(-(width_px - 4) * 0.5, 0)
	lip.color = Palette.SPRING_PINK.lightened(0.15)
	root.add_child(lip)

	var spring := Area2D.new()
	spring.set_script(SpringScript)
	spring.set("spring_strength", spring_strength)
	var spring_shape := CollisionShape2D.new()
	var spring_rect := RectangleShape2D.new()
	spring_rect.size = Vector2(width_px - 2, 5)
	spring_shape.shape = spring_rect
	spring_shape.position = Vector2(0, -1)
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
