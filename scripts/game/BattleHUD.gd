extends CanvasLayer
## Compact traditional HP bars + stock pips in a single top row.

const SLOT_W := 76.0
const BAR_W := 42.0
const BAR_H := 5.0

var _players: Array = []
var _bar_fills: Dictionary = {} # player_index -> ColorRect
var _stock_rows: Dictionary = {} # player_index -> HBoxContainer
var _buff_labels: Dictionary = {} # player_index -> Label
var _tag_labels: Dictionary = {} # player_index -> Label
var _root: HBoxContainer


func _ready() -> void:
	_ensure_row()


func bind_players(players: Array) -> void:
	for player in _players:
		if not is_instance_valid(player):
			continue
		var old_health: Node = player.get_node_or_null("Health")
		if old_health and old_health.state_changed.is_connected(_on_any_state_changed):
			old_health.state_changed.disconnect(_on_any_state_changed)
		if player.buffs_changed.is_connected(_on_any_state_changed):
			player.buffs_changed.disconnect(_on_any_state_changed)
	_players = []
	for player in players:
		if player != null and player.visible and player.get("character_data") != null:
			_players.append(player)
		elif player != null and bool(player.get("_controls_enabled")) and player.visible:
			_players.append(player)
	# Prefer GameManager active flags when available.
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		_players.clear()
		for player in players:
			var idx: int = int(player.get("player_index"))
			if bool(gm.call("is_player_active", idx)):
				_players.append(player)
	for player in _players:
		var health: Node = player.get_node_or_null("Health")
		if health and not health.state_changed.is_connected(_on_any_state_changed):
			health.state_changed.connect(_on_any_state_changed)
		if not player.buffs_changed.is_connected(_on_any_state_changed):
			player.buffs_changed.connect(_on_any_state_changed)
	_rebuild_slots()
	_refresh()


func _ensure_row() -> void:
	if _root != null and is_instance_valid(_root):
		return
	# Hide legacy text widgets if present.
	var hint := get_node_or_null("Hint")
	if hint:
		hint.visible = false
	var life := get_node_or_null("LifeLabel")
	if life:
		life.visible = false
	_root = HBoxContainer.new()
	_root.name = "HealthRow"
	_root.position = Vector2(4, 4)
	_root.add_theme_constant_override("separation", 4)
	add_child(_root)


func _rebuild_slots() -> void:
	_ensure_row()
	for child in _root.get_children():
		child.queue_free()
	_bar_fills.clear()
	_stock_rows.clear()
	_buff_labels.clear()
	_tag_labels.clear()
	for player in _players:
		var idx: int = int(player.get("player_index"))
		var color: Color = player.get("player_color")
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(SLOT_W, 14)
		_root.add_child(slot)

		var tag := ColorRect.new()
		tag.size = Vector2(6, 6)
		tag.position = Vector2(0, 4)
		tag.color = color
		slot.add_child(tag)

		var label := Label.new()
		label.name = "Tag"
		label.text = "P%d" % idx
		label.position = Vector2(8, 0)
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", Color("ece0c7"))
		slot.add_child(label)
		_tag_labels[idx] = label

		var buffs := Label.new()
		buffs.name = "Buffs"
		buffs.position = Vector2(8, 8)
		buffs.add_theme_font_size_override("font_size", 6)
		buffs.add_theme_color_override("font_color", Color("a8e6cf"))
		slot.add_child(buffs)
		_buff_labels[idx] = buffs

		var back := ColorRect.new()
		back.size = Vector2(BAR_W, BAR_H)
		back.position = Vector2(26, 5)
		back.color = Color(0.15, 0.15, 0.2, 1)
		slot.add_child(back)

		var fill := ColorRect.new()
		fill.size = Vector2(BAR_W, BAR_H)
		fill.position = Vector2(26, 5)
		fill.color = color
		slot.add_child(fill)
		_bar_fills[idx] = fill

		var stocks := HBoxContainer.new()
		stocks.position = Vector2(26, 11)
		stocks.add_theme_constant_override("separation", 1)
		slot.add_child(stocks)
		_stock_rows[idx] = stocks


func set_scores_from_manager() -> void:
	_refresh()


func _on_any_state_changed() -> void:
	_refresh()


func _refresh() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	for player in _players:
		if not is_instance_valid(player):
			continue
		var idx: int = int(player.get("player_index"))
		var health: Node = player.get_node_or_null("Health")
		if health == null:
			continue
		var fill: ColorRect = _bar_fills.get(idx)
		if fill:
			var hp: float = float(health.get("current_health"))
			var max_hp: float = maxf(float(health.get("max_health")), 1.0)
			var ratio: float = 0.0 if bool(health.get("is_eliminated")) else clampf(hp / max_hp, 0.0, 1.0)
			fill.size = Vector2(BAR_W * ratio, BAR_H)
			fill.color = player.get("player_color")
		var tag_label: Label = _tag_labels.get(idx)
		if tag_label:
			var score := 0
			if gm != null:
				score = int(gm.call("get_score", idx))
			tag_label.text = "P%d %d" % [idx, score]
		var buff_label: Label = _buff_labels.get(idx)
		if buff_label and player.has_method("active_buff_codes"):
			buff_label.text = str(player.call("active_buff_codes"))
		var stock_row: HBoxContainer = _stock_rows.get(idx)
		if stock_row:
			for child in stock_row.get_children():
				child.queue_free()
			var stocks: int = 0 if bool(health.get("is_eliminated")) else int(health.get("stocks"))
			for _s in range(stocks):
				var pip := ColorRect.new()
				pip.custom_minimum_size = Vector2(3, 3)
				pip.color = Color("ece0c7")
				stock_row.add_child(pip)
