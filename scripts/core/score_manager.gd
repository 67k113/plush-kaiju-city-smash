extends Node

var current_usd := 0
var security_scored_usd := 0
var explosion_usd := 0
var police_cap := DemoConfig.POLICE.cap
var locked := false

func _ready():
	EventBus.damage_scored.connect(add)
	EventBus.explosion_scored.connect(credit_explosion)

func reset():
	locked = false
	current_usd = 0
	security_scored_usd = 0
	explosion_usd = 0

func add(amount: int):
	if locked or amount<=0: return
	current_usd += amount
	EventBus.score_changed.emit(current_usd,amount)

func credit_explosion(amount: int):
	if locked: return
	explosion_usd += amount
	add(amount)

func security_kill():
	if locked: return
	var credit = mini(DemoConfig.POLICE.usd,police_cap-security_scored_usd)
	security_scored_usd += credit
	add(credit)
