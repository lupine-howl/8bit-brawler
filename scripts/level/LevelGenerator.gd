extends Node2D
## Builds a 3×3 screen arena (9 viewports of 320×180 tile cells).
## 1-tile-high brown platforms with guaranteed vertical access
## (mountain/hill and/or tall ladder), plus springs/ladders so every
## floating shelf can be reached. Near-black solid borders fence the map.

const TILE := 8
const SCREEN_COLS := 40 # one viewport wide
const SCREEN_ROWS := 22 # one viewport tall (tile cells)
const SCREENS_X := 3
const SCREENS_Y := 3
const COLS := SCREEN_COLS * SCREENS_X # 120 → 960px
const ROWS := SCREEN_ROWS * SCREENS_Y # 66 → 528px
const BORDER := 2 # solid world-boundary thickness in tiles
const JUMP_REACH_Y := 3 # tiles a normal jump can clear
const JUMP_REACH_X := 4
const SPRING_REACH_Y := 6
## Empty tiles required above a walkable shelf so a 12px fighter fits (2 tiles
## ≈ 16px) with one tile of breathing room — also keeps ladder exits usable.
const MIN_WALK_CLEARANCE := 3
const MINE_HITS_TO_BREAK := 3

const HazardScript := preload("res://scripts/level/HazardBlock.gd")
const SpringScript := preload("res://scripts/level/SpringBoard.gd")
const MovingPlatformScript := preload("res://scripts/level/MovingPlatform.gd")
const LadderScript := preload("res://scripts/level/Ladder.gd")
const Palette := preload("res://scripts/level/ArenaPalette.gd")
const ChaserScript := preload("res://scripts/enemies/ChaserEnemy.gd")

@export var arena_seed: int = -1:
	set(value):
		arena_seed = value

@export var spring_strength: float = -280.0
@export var hazard_damage: float = 1.0
@export var hazard_tick_interval: float = 0.45
@export var platform_count_min: int = 14
@export var platform_count_max: int = 22
@export var hazard_count_min: int = 4
@export var hazard_count_max: int = 9
@export var spring_count_min: int = 1
@export var spring_count_max: int = 3
@export var moving_platform_count_min: int = 2
@export var moving_platform_count_max: int = 4
@export var moving_platform_speed: float = 36.0
@export var chaser_count_min: int = 2
@export var chaser_count_max: int = 4

## World-space spawn positions (center of player feet-ish), filled by generate().
var spawn_points: Array[Vector2] = []
var last_seed_used: int = 0
var last_background_color: Color = Palette.BACKGROUND

var _rng := RandomNumberGenerator.new()
var _solid: Array = [] # ROWS x COLS bool occupancy for platforms/ground
var _hazard_tiles: Dictionary = {} # Vector2i -> true
var _spring_tiles: Dictionary = {} # Vector2i -> true
var _ladder_tiles: Dictionary = {} # Vector2i -> true
var _platform_spans: Array = [] # {c0, c1, row} floating shelves to keep reachable
var _tile_bodies: Dictionary = {} # Vector2i -> StaticBody2D (destructible)
var _ground_row: int = ROWS - 2
var _generated_root: Node2D
var _chaser_count: int = 0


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
	_tile_bodies.clear()
	_chaser_count = 0
	_ground_row = ROWS - BORDER - 1
	for _r in range(ROWS):
		var row: Array = []
		row.resize(COLS)
		row.fill(false)
		_solid.append(row)

	_build_world_border()
	_build_background()
	_build_ground()
	_build_vertical_access()
	_build_floating_platforms()
	_ensure_accessibility()
	_place_moving_platforms()
	_place_hazards()
	_place_bonus_springs()
	_compute_spawns()
	_place_chasers()
	print(
		"LevelGenerator: seed=%d world=%dx%d spawns=%d ladders=%d movers=%d spans=%d chasers=%d bg=%s"
		% [
			last_seed_used,
			COLS * TILE,
			ROWS * TILE,
			spawn_points.size(),
			_ladder_tiles.size(),
			_count_movers(),
			_platform_spans.size(),
			_chaser_count,
			last_background_color.to_html(false),
		]
	)


func get_world_rect() -> Rect2:
	return Rect2(0, 0, COLS * TILE, ROWS * TILE)


func _build_world_border() -> void:
	## Near-black hard walls on every edge of the 9-screen map.
	## Bottom edge is also a full-width hazard (pit falls hurt).
	## Mark occupancy for generation, then add four solid slabs (cheap colliders).
	for c in range(COLS):
		for t in range(BORDER):
			_solid[t][c] = true
			_solid[ROWS - 1 - t][c] = true
			_hazard_tiles[Vector2i(c, ROWS - 1 - t)] = true
	for r in range(ROWS):
		for t in range(BORDER):
			_solid[r][t] = true
			_solid[r][COLS - 1 - t] = true
	var w := float(COLS * TILE)
	var h := float(ROWS * TILE)
	var t := float(BORDER * TILE)
	_add_border_slab(0.0, 0.0, w, t) # top
	_add_border_slab(0.0, h - t, w, t, Palette.HAZARD_RED) # bottom
	_add_border_slab(0.0, 0.0, t, h) # left
	_add_border_slab(w - t, 0.0, t, h) # right
	_add_bottom_boundary_hazard()


func _build_background() -> void:
	last_background_color = Palette.random_background_color(_rng)
	var bg := ColorRect.new()
	bg.name = "WorldBackground"
	bg.size = Vector2(COLS * TILE, ROWS * TILE)
	bg.position = Vector2.ZERO
	bg.color = last_background_color
	bg.z_index = -10
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_generated_root.add_child(bg)


func _clear_generated() -> void:
	if _generated_root != null and is_instance_valid(_generated_root):
		_generated_root.queue_free()
	_generated_root = Node2D.new()
	_generated_root.name = "Generated"
	add_child(_generated_root)
	spawn_points.clear()


func _build_ground() -> void:
	## Brown floor above the bottom border, with a few pit gaps (hazard floor below).
	var gaps: Array = []
	var gap_count := _rng.randi_range(2, 4)
	for _i in range(gap_count):
		var gap_width := _rng.randi_range(4, 8)
		var gap_col := _rng.randi_range(BORDER + 4, COLS - BORDER - 4 - gap_width)
		gaps.append({"c0": gap_col, "c1": gap_col + gap_width - 1})

	for c in range(BORDER, COLS - BORDER):
		var in_gap := false
		for gap in gaps:
			if c >= int(gap["c0"]) and c <= int(gap["c1"]):
				in_gap = true
				break
		if in_gap:
			continue
		_place_solid_tile(c, _ground_row)

	for gap in gaps:
		var bridge_row: int = _ground_row - _rng.randi_range(3, 6)
		var c0: int = maxi(int(gap["c0"]) - 1, BORDER)
		var c1: int = mini(int(gap["c1"]) + 1, COLS - BORDER - 1)
		_place_span(c0, c1, bridge_row, true)


func _build_vertical_access() -> void:
	## Outer sides always get climb aids; mid-screen columns often do too.
	_roll_side_access(true)
	_roll_side_access(false)
	if _rng.randf() < 0.8:
		_add_mid_column_access(SCREEN_COLS)
	if _rng.randf() < 0.8:
		_add_mid_column_access(SCREEN_COLS * 2)


func _roll_side_access(on_left: bool) -> void:
	## Per side: 0=mountain, 1=ladder, 2=both
	var roll := _rng.randi_range(0, 2)
	if roll == 0 or roll == 2:
		_add_mountain(on_left)
	if roll == 1 or roll == 2:
		_add_tall_ladder(on_left)


func _add_mid_column_access(center_col: int) -> void:
	if _rng.randf() < 0.5:
		_add_mountain_at(center_col, _rng.randi_range(6, 12), _rng.randf() < 0.5)
	else:
		_add_tall_ladder_at(center_col)


func _add_mountain(on_left: bool) -> void:
	var peak := _rng.randi_range(8, 14)
	var base_col := BORDER if on_left else COLS - BORDER - 1
	# Left side grows toward center (right); right side grows toward center (left).
	_add_mountain_at(base_col, peak, on_left)


func _add_mountain_at(base_col: int, peak: int, toward_right: bool = true) -> void:
	## Walkable stair/hill built from 1-high brown tiles.
	for i in range(peak):
		var col: int = base_col + i if toward_right else base_col - i
		var height: int = i + 1
		if col < BORDER or col >= COLS - BORDER:
			continue
		for h in range(height):
			var row: int = _ground_row - 1 - h
			if row < BORDER + 2:
				break
			if not _solid[row][col]:
				_place_solid_tile(col, row)
	var top_col: int = base_col + peak - 1 if toward_right else base_col - (peak - 1)
	var top_row: int = _ground_row - peak
	if top_row >= BORDER + 3:
		var c0: int = top_col if toward_right else top_col - 2
		var c1: int = top_col + 2 if toward_right else top_col
		c0 = clampi(c0, BORDER, COLS - BORDER - 3)
		c1 = clampi(c1, c0, COLS - BORDER - 1)
		_place_span(c0, c1, top_row, false)


func _add_tall_ladder(on_left: bool) -> void:
	var land_c0: int = (
		_rng.randi_range(BORDER + 1, BORDER + 4)
		if on_left
		else _rng.randi_range(COLS - BORDER - 6, COLS - BORDER - 4)
	)
	_add_tall_ladder_at(land_c0 + 1)


func _add_tall_ladder_at(near_col: int) -> void:
	## Tall climb; ladder sits beside the landing shelf.
	var land_row: int = _ground_row - _rng.randi_range(10, 18)
	if land_row < BORDER + MIN_WALK_CLEARANCE + 1:
		land_row = BORDER + MIN_WALK_CLEARANCE + 1
	var land_c0: int = clampi(near_col - 1, BORDER, COLS - BORDER - 4)
	var land_c1: int = mini(land_c0 + 2, COLS - BORDER - 1)
	# Landing needs standable headroom even though it isn't a tracked floater.
	if not _span_has_player_clearance(land_c0, land_c1, land_row):
		return
	_place_span(land_c0, land_c1, land_row, false)
	var side_cols: Array[int] = []
	side_cols.assign([land_c1 + 1, land_c0 - 1, land_c1 + 2, land_c0 - 2])
	var top: int = land_row
	var height: int = _ground_row - top
	if height < 4:
		return
	for c in side_cols:
		if c < BORDER or c >= COLS - BORDER:
			continue
		if _column_air_free(c, top, height):
			_add_ladder(c, top, height)
			return


func _build_floating_platforms() -> void:
	var count := _rng.randi_range(platform_count_min, platform_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 200:
		attempts += 1
		var width := _rng.randi_range(3, 7)
		var row := _rng.randi_range(BORDER + 4 + MIN_WALK_CLEARANCE, _ground_row - 3)
		var col := _rng.randi_range(BORDER + 1, COLS - BORDER - width - 1)
		if not _rect_free(col, row, width, 1):
			continue
		# Prefer shelves a normal jump (or spring) can reach from below.
		var support := _nearest_support_below(col + width / 2, row)
		var dy: int = support - row
		if dy > SPRING_REACH_Y + 1:
			continue
		# Skip cramped stacks even if rect_free raced another shelf.
		if not _span_has_player_clearance(col, col + width - 1, row):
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
		if c < BORDER or c >= COLS - BORDER:
			continue
		if _column_air_free(c, top, height):
			_add_ladder(c, top, height)
			return


func _add_access_spring(col: int, support_row: int, span_c0: int, span_c1: int) -> void:
	# Prefer a 2-wide pad on the support under the shelf.
	var c := clampi(col, span_c0, span_c1)
	c = clampi(c, BORDER, COLS - BORDER - 2)
	for try_c in [c, c - 1, c + 1, span_c0, span_c1]:
		var cc: int = clampi(try_c, BORDER, COLS - BORDER - 2)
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
		c = clampi(c, BORDER, COLS - BORDER - 1)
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
	# Tracked shelves (floaters / bridges) must leave room for a standing player.
	if track and not _span_has_player_clearance(c0, c1, row):
		return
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


func destroy_tiles_near(world_pos: Vector2, radius_tiles: int = 2) -> void:
	## Blow a hole in destructible brown tiles (world border slabs are spared).
	var center := Vector2i(int(world_pos.x / TILE), int(world_pos.y / TILE))
	for dy in range(-radius_tiles, radius_tiles + 1):
		for dx in range(-radius_tiles, radius_tiles + 1):
			if dx * dx + dy * dy > radius_tiles * radius_tiles + 1:
				continue
			_destroy_tile_at(center.x + dx, center.y + dy)


## Melee mining via world position (cell under the probe + neighbours).
func mine_at_world(world_pos: Vector2) -> bool:
	var base := Vector2i(int(floor(world_pos.x / float(TILE))), int(floor(world_pos.y / float(TILE))))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cell := Vector2i(base.x + dx, base.y + dy)
			if not _tile_bodies.has(cell):
				continue
			var body: Node = _tile_bodies[cell]
			if apply_melee_mine(body):
				return true
	return false


## Melee mining: fade the tile, break it after MINE_HITS_TO_BREAK hits.
func apply_melee_mine(body: Node) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	if not body.is_in_group("mineable"):
		return false
	if not body.has_meta("tile_cell"):
		return false
	var cell: Vector2i = body.get_meta("tile_cell")
	if not _tile_bodies.has(cell) or _tile_bodies[cell] != body:
		return false
	var hits: int = int(body.get_meta("mine_hits", 0)) + 1
	body.set_meta("mine_hits", hits)
	var visual := _tile_visual(body)
	if visual != null:
		var left := maxi(MINE_HITS_TO_BREAK - hits, 0)
		visual.modulate.a = clampf(float(left) / float(MINE_HITS_TO_BREAK), 0.15, 1.0)
		visual.modulate = Color(
			minf(1.0 + 0.1 * float(hits), 1.35),
			visual.modulate.g,
			visual.modulate.b,
			visual.modulate.a,
		)
	if hits >= MINE_HITS_TO_BREAK:
		_destroy_tile_at(cell.x, cell.y)
	return true


func _tile_visual(body: Node) -> CanvasItem:
	for child in body.get_children():
		if child is ColorRect:
			return child
	return null


func _destroy_tile_at(col: int, row: int) -> void:
	if row < BORDER or row >= ROWS - BORDER or col < BORDER or col >= COLS - BORDER:
		return
	var key := Vector2i(col, row)
	if not _tile_bodies.has(key):
		return
	var body: Node = _tile_bodies[key]
	_tile_bodies.erase(key)
	_solid[row][col] = false
	_hazard_tiles.erase(key)
	_spring_tiles.erase(key)
	if is_instance_valid(body):
		body.queue_free()


func _place_chasers() -> void:
	var count := _rng.randi_range(chaser_count_min, chaser_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 120:
		attempts += 1
		var c := _rng.randi_range(BORDER + 4, COLS - BORDER - 5)
		var r := _rng.randi_range(BORDER + 4, _ground_row - 2)
		if _solid[r][c] or _solid[r][c + 1]:
			continue
		# Prefer air just above a surface so they start “on” the stage.
		if r + 2 >= ROWS or not _solid[r + 2][c]:
			if _rng.randf() < 0.55:
				continue
		var pos := Vector2((c + 0.5) * TILE, (r + 0.5) * TILE)
		var too_close := false
		for spawn in spawn_points:
			if pos.distance_to(spawn) < 48.0:
				too_close = true
				break
		if too_close:
			continue
		var enemy := CharacterBody2D.new()
		enemy.set_script(ChaserScript)
		enemy.position = pos
		enemy.set("body_color", Palette.CHASER)
		_generated_root.add_child(enemy)
		enemy.call("setup", self)
		placed += 1
	_chaser_count = placed


func _place_moving_platforms() -> void:
	var count := _rng.randi_range(moving_platform_count_min, moving_platform_count_max)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 80:
		attempts += 1
		var width := _rng.randi_range(3, 5)
		var row := _rng.randi_range(BORDER + 5, _ground_row - 3)
		var col := _rng.randi_range(BORDER + 2, COLS - BORDER - width - 8)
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
	while placed < count and attempts < 100:
		attempts += 1
		var width := _roll_hazard_width()
		var c := _rng.randi_range(BORDER + 3, COLS - BORDER - width - 3)
		var r := _rng.randi_range(BORDER + 3, _ground_row)
		# Keep outer climb routes clearer of chip damage.
		if c <= BORDER + 6 or c + width - 1 >= COLS - BORDER - 7:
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
	while placed < count and attempts < 80:
		attempts += 1
		var c := _rng.randi_range(BORDER + 2, COLS - BORDER - 4)
		var r := _rng.randi_range(BORDER + 4, _ground_row)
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


func _walkable_spawn_candidates() -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	for r in range(BORDER + 2, ROWS - BORDER):
		for c in range(BORDER, COLS - BORDER):
			if not _solid[r][c] or _solid[r - 1][c]:
				continue
			var key := Vector2i(c, r)
			if _hazard_tiles.has(key) or _spring_tiles.has(key):
				continue
			candidates.append(Vector2((c + 0.5) * TILE, r * TILE - 8.0))
	return candidates


func _screen_size() -> Vector2:
	return Vector2(float(SCREEN_COLS * TILE), float(SCREEN_ROWS * TILE))


## Pick a safe platform near `anchor`, preferring the same viewport screen so
## stock-loss respawns do not yank the shared camera across the 9-screen map.
func pick_respawn_near(anchor: Vector2) -> Vector2:
	var candidates := _walkable_spawn_candidates()
	var screen := _screen_size()
	if candidates.is_empty():
		if not spawn_points.is_empty():
			return spawn_points[0]
		return Vector2(screen.x * 1.5, screen.y * 1.5)
	var sx := clampi(int(floor(anchor.x / screen.x)), 0, SCREENS_X - 1)
	var sy := clampi(int(floor(anchor.y / screen.y)), 0, SCREENS_Y - 1)
	var same_screen := Rect2(float(sx) * screen.x, float(sy) * screen.y, screen.x, screen.y)
	var best := _nearest_in_rect(candidates, same_screen, anchor)
	if best != Vector2.INF:
		return best
	# Fall back to nearest walkable point anywhere in the arena.
	return _nearest_in_rect(candidates, Rect2(Vector2.ZERO, screen * Vector2(SCREENS_X, SCREENS_Y)), anchor)


func _nearest_in_rect(candidates: Array[Vector2], zone: Rect2, anchor: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_d := INF
	for p in candidates:
		if not zone.has_point(p):
			continue
		var d := p.distance_squared_to(anchor)
		if d < best_d:
			best_d = d
			best = p
	return best


func _compute_spawns() -> void:
	## Spread fighters across different regions of the 9-screen arena.
	var candidates := _walkable_spawn_candidates()
	var screen := _screen_size()
	if candidates.is_empty():
		spawn_points = [
			Vector2(screen.x * 0.5, screen.y * 2.5),
			Vector2(screen.x * 1.5, screen.y * 1.5),
			Vector2(screen.x * 2.5, screen.y * 2.5),
			Vector2(screen.x * 1.5, screen.y * 2.5),
		]
		return
	# Prefer opposite corners / mid screens so the camera starts usefully wide.
	var zones := [
		Rect2(0.0, screen.y * 2.0, screen.x, screen.y),
		Rect2(screen.x * 2.0, screen.y * 2.0, screen.x, screen.y),
		Rect2(0.0, 0.0, screen.x, screen.y),
		Rect2(screen.x * 2.0, 0.0, screen.x, screen.y),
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
			if _ladder_tiles.has(Vector2i(c, r)):
				return false
			# Enough empty tiles above to stand / walk through.
			for up in range(1, MIN_WALK_CLEARANCE + 1):
				var ru: int = r - up
				if ru < 0 or ru >= ROWS:
					return false
				if _solid[ru][c]:
					return false
			# Don't sit so close above another shelf that *it* loses headroom.
			for down in range(1, MIN_WALK_CLEARANCE + 1):
				var rd: int = r + down
				if rd < 0 or rd >= ROWS:
					break
				if _is_surface(c, rd):
					return false
	return true


func _span_has_player_clearance(c0: int, c1: int, row: int) -> bool:
	## True when every column of the shelf has MIN_WALK_CLEARANCE air above
	## and won't crush headroom of a surface below.
	if row < BORDER + MIN_WALK_CLEARANCE or row >= ROWS:
		return false
	for c in range(c0, c1 + 1):
		if c < 0 or c >= COLS:
			return false
		if _solid[row][c]:
			# Already filled (e.g. mountain peak) — only require air above.
			for up in range(1, MIN_WALK_CLEARANCE + 1):
				var ru: int = row - up
				if ru < 0 or _solid[ru][c]:
					return false
			continue
		for up in range(1, MIN_WALK_CLEARANCE + 1):
			var ru2: int = row - up
			if ru2 < 0 or _solid[ru2][c]:
				return false
		for down in range(1, MIN_WALK_CLEARANCE + 1):
			var rd: int = row + down
			if rd >= ROWS:
				break
			if _is_surface(c, rd):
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


func _add_border_slab(x: float, y: float, w: float, h: float, color: Color = Palette.WORLD_BORDER) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x + w * 0.5, y + h * 0.5)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape.shape = rect
	body.add_child(shape)
	var visual := ColorRect.new()
	visual.size = Vector2(w, h)
	visual.position = Vector2(-w * 0.5, -h * 0.5)
	visual.color = color
	body.add_child(visual)
	_generated_root.add_child(body)


func _add_bottom_boundary_hazard() -> void:
	## Full-width hurt zone on the bottom border so pit falls tick damage.
	var w := float(COLS * TILE)
	var t := float(BORDER * TILE)
	var h := float(ROWS * TILE)
	var hurt := Area2D.new()
	hurt.name = "BottomHazard"
	hurt.set_script(HazardScript)
	hurt.set("damage", hazard_damage)
	hurt.set("tick_interval", hazard_tick_interval)
	hurt.position = Vector2(w * 0.5, h - t * 0.5)
	hurt.z_index = 1
	_generated_root.add_child(hurt)

	var visual := ColorRect.new()
	visual.size = Vector2(w, t)
	visual.position = Vector2(-w * 0.5, -t * 0.5)
	visual.color = Palette.HAZARD_RED
	hurt.add_child(visual)

	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	# Slightly taller so standing on the top edge of the border still ticks.
	hurt_rect.size = Vector2(w, t + 2.0)
	hurt_shape.shape = hurt_rect
	hurt.add_child(hurt_shape)


func _add_platform_tile(col: int, row: int, color: Color) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2((col + 0.5) * TILE, (row + 0.5) * TILE)
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("mineable")
	body.set_meta("tile_cell", Vector2i(col, row))
	body.set_meta("mine_hits", 0)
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
	_tile_bodies[Vector2i(col, row)] = body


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
