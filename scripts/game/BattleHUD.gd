extends CanvasLayer
## Minimal life display: stocks + HP pips + active buff codes per player.

var _players: Array = []


func bind_players(players: Array) -> void:
	for player in _players:
		var old_health: Node = player.get_node_or_null("Health")
		if old_health and old_health.state_changed.is_connected(_on_any_state_changed):
			old_health.state_changed.disconnect(_on_any_state_changed)
		if player.buffs_changed.is_connected(_on_any_state_changed):
			player.buffs_changed.disconnect(_on_any_state_changed)
	_players = players
	for player in _players:
		var health: Node = player.get_node_or_null("Health")
		if health and not health.state_changed.is_connected(_on_any_state_changed):
			health.state_changed.connect(_on_any_state_changed)
		if not player.buffs_changed.is_connected(_on_any_state_changed):
			player.buffs_changed.connect(_on_any_state_changed)
	_refresh()


func _on_any_state_changed() -> void:
	_refresh()


func _refresh() -> void:
	var label: Label = $LifeLabel
	var parts: PackedStringArray = PackedStringArray()
	for player in _players:
		var idx: int = int(player.get("player_index"))
		var health: Node = player.get_node_or_null("Health")
		if health == null:
			parts.append("P%d ?" % idx)
			continue
		if bool(health.get("is_eliminated")):
			parts.append("P%d OUT" % idx)
			continue
		var stocks: int = int(health.get("stocks"))
		var hp: int = int(health.get("current_health"))
		var max_hp: int = int(health.get("max_health"))
		var buffs: String = str(player.call("active_buff_codes"))
		var buff_txt := (" " + buffs) if buffs != "" else ""
		parts.append("P%d s%d %s%s" % [idx, stocks, _hp_pips(hp, max_hp), buff_txt])
	label.text = "  ".join(parts)


func _hp_pips(current: int, maximum: int) -> String:
	var filled := mini(current, maximum)
	var empty := maxi(maximum - filled, 0)
	return "#".repeat(filled) + ".".repeat(empty)
