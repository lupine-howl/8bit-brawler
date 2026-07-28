extends CharacterBody2D
## Slow pursuer: aggro in a detection zone, follow the player, explode on walls
## (blasting nearby destructible tiles) and heavily damage fighters on contact.

const TILE := 8

@export var move_speed: float = 32.0
@export var detect_radius: float = 56.0
@export var contact_damage: float = 2.5
@export var blast_radius_tiles: int = 2
@export var body_color: Color = Color("c45cff")
@export var detect_color: Color = Color(0.77, 0.36, 1.0, 0.12)

var level_generator: Node = null

var _target: Node2D = null
var _aggro: bool = false
var _dead: bool = false
var _hit_cooldown: float = 0.0
var _detect: Area2D
var _players_in_zone: Dictionary = {} # instance_id -> Node2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 # world + players
	motion_mode = MOTION_MODE_FLOATING
	_build_visuals()
	_build_detection()


func setup(generator: Node) -> void:
	level_generator = generator


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_hit_cooldown = maxf(_hit_cooldown - delta, 0.0)
	_retarget()
	if not _aggro or _target == null or not is_instance_valid(_target):
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 2.0 * delta)
		move_and_slide()
		return
	var to_target := _target.global_position - global_position
	if to_target.length_squared() > 1.0:
		velocity = to_target.normalized() * move_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_handle_collisions()


func _handle_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider == null:
			continue
		if collider is Node and collider.is_in_group("players"):
			_hit_player(collider)
			continue
		# Solid world / platforms → explode and carve tiles.
		if collider is CollisionObject2D:
			var layers: int = int(collider.collision_layer)
			if (layers & 1) != 0:
				_explode(col.get_position())
				return


func _hit_player(player: Node) -> void:
	if _hit_cooldown > 0.0:
		return
	if player.has_method("take_damage"):
		player.call("take_damage", contact_damage, global_position)
		_hit_cooldown = 0.6


func _explode(at_world: Vector2) -> void:
	if _dead:
		return
	_dead = true
	velocity = Vector2.ZERO
	if level_generator != null and level_generator.has_method("destroy_tiles_near"):
		level_generator.call("destroy_tiles_near", at_world, blast_radius_tiles)
	_spawn_burst()
	queue_free()


func _spawn_burst() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(8):
		var spark := ColorRect.new()
		spark.size = Vector2(3, 3)
		spark.color = body_color.lightened(0.25)
		spark.z_index = 5
		parent.add_child(spark)
		spark.global_position = global_position + Vector2(-1.5, -1.5)
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * randf_range(10.0, 22.0)
		var tween := spark.create_tween()
		tween.tween_property(spark, "global_position", spark.global_position + dir, 0.28)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.28)
		tween.tween_callback(spark.queue_free)


func _retarget() -> void:
	var best: Node2D = null
	var best_d := INF
	for player in _players_in_zone.values():
		if player == null or not is_instance_valid(player):
			continue
		if not bool(player.get("visible")):
			continue
		if player.get("_controls_enabled") == false:
			continue
		var d := global_position.distance_squared_to(player.global_position)
		if d < best_d:
			best_d = d
			best = player
	_target = best
	_aggro = best != null


func _build_visuals() -> void:
	var body := ColorRect.new()
	body.size = Vector2(10, 10)
	body.position = Vector2(-5, -5)
	body.color = body_color
	add_child(body)
	var eye := ColorRect.new()
	eye.size = Vector2(2, 2)
	eye.position = Vector2(-1, -2)
	eye.color = Color("1a1020")
	add_child(eye)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 10)
	shape.shape = rect
	add_child(shape)


func _build_detection() -> void:
	_detect = Area2D.new()
	_detect.collision_layer = 0
	_detect.collision_mask = 2
	_detect.monitoring = true
	_detect.monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = detect_radius
	shape.shape = circle
	_detect.add_child(shape)
	var ring := ColorRect.new()
	var side := detect_radius * 2.0
	ring.size = Vector2(side, side)
	ring.position = Vector2(-detect_radius, -detect_radius)
	ring.color = detect_color
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detect.add_child(ring)
	add_child(_detect)
	_detect.body_entered.connect(_on_detect_entered)
	_detect.body_exited.connect(_on_detect_exited)


func _on_detect_entered(body: Node) -> void:
	if body != null and body.is_in_group("players"):
		_players_in_zone[body.get_instance_id()] = body


func _on_detect_exited(body: Node) -> void:
	if body != null:
		_players_in_zone.erase(body.get_instance_id())
