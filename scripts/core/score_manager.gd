extends Node

var current_usd := 0
var security_scored_usd := 0
var locked := false

func _ready():
	EventBus.damage_scored.connect(add)

func add(amount: int):
	if locked:
		return
	current_usd += amount
	EventBus.score_changed.emit(current_usd,amount)

func security_kill():
	if locked:
		return
	var credit = mini(DemoConfig.POLICE.usd,DemoConfig.POLICE.cap-security_scored_usd)
	security_scored_usd += credit
	if credit>0:
		add(credit)
