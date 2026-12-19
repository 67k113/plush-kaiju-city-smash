extends Node

var current_usd := 0

func _ready():
	EventBus.damage_scored.connect(add)

func add(amount: int):
	current_usd += amount
	EventBus.score_changed.emit(current_usd, amount)
