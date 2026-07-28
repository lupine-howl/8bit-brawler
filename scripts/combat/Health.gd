extends Node
## Centralized HP + stocks for fighters.
## HP reaches 0 → lose a stock and refill (unless stocks hit 0 → eliminated).

signal health_changed(current_health: float, max_health: float)
signal stocks_changed(stocks: int)
signal knocked_out(stocks_remaining: int)
signal eliminated
signal state_changed

@export var max_health: float = 3.0
@export var starting_stocks: int = 3

var current_health: float = 3.0
var stocks: int = 3
var is_eliminated: bool = false


func _ready() -> void:
	reset_match()


func reset_match() -> void:
	is_eliminated = false
	stocks = starting_stocks
	current_health = max_health
	_emit_all()


func refill_health() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)
	state_changed.emit()


## Returns true if damage was applied to HP.
func apply_damage(amount: float) -> bool:
	if is_eliminated or amount <= 0.0:
		return false
	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, max_health)
	state_changed.emit()
	if current_health <= 0.0:
		_lose_stock()
	return true


## Instant stock loss (e.g. fell out of the arena).
func force_stock_loss() -> void:
	if is_eliminated:
		return
	current_health = 0.0
	health_changed.emit(current_health, max_health)
	_lose_stock()


func _lose_stock() -> void:
	stocks = maxi(stocks - 1, 0)
	stocks_changed.emit(stocks)
	if stocks <= 0:
		is_eliminated = true
		eliminated.emit()
		state_changed.emit()
		return
	refill_health()
	knocked_out.emit(stocks)
	state_changed.emit()


func _emit_all() -> void:
	health_changed.emit(current_health, max_health)
	stocks_changed.emit(stocks)
	state_changed.emit()
