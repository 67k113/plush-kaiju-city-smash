extends Node3D

const MODELS = [preload("res://scenes/security/water_cannon_truck.tscn"),
	preload("res://scenes/security/harpoon_winch_truck.tscn"),
	preload("res://scenes/security/sam_missile_truck.tscn")]
var roads = preload("res://scenes/security/road_waypoint_graph.gd").new()
var wanted_star := 0
var timer := 0.0
var mobilize := false
var next_anchor := 0.0
var next_missile := 0.0
var cursor := 0
var disabled := false
@onready var player = get_parent().get_node("Kaiju")
@onready var score = get_parent().get_node("Score")

func _ready():
	EventBus.score_changed.connect(update_star)

func update_star(usd,_gain):
	var old = wanted_star
	for tier in range(1,4):
		if usd*100 >= DemoConfig.POLICE.thresholds[tier]*DemoConfig.GOAL:
			wanted_star = maxi(wanted_star,tier)
	if wanted_star>old:
		mobilize = true
		timer = 0

func _physics_process(delta):
	if wanted_star==0 or disabled:
		return
	next_anchor -= delta
	next_missile -= delta
	timer -= delta
	if timer<=0:
		reinforce(8 if mobilize else 1)
		mobilize = false
		timer = DemoConfig.POLICE.intervals[wanted_star]

func reinforce(budget := 8):
	var counts = [0,0,0]
	for car in get_children():
		if car.is_in_group("security"):
			counts[car.kind] += 1
	var quotas = [[0,0,0],[3,0,0],[3,3,0],[3,3,2]][wanted_star]
	for k in range(wanted_star-1,-1,-1):
		for i in range(counts[k],quotas[k]):
			for attempt in 8:
				cursor = (cursor+3)%8
				var point = roads.spawns[cursor]
				if get_children().any(func(c): return c.is_in_group("security") and c.position.distance_to(point)<12):
					continue
				spawn(k,point)
				budget -= 1
				if budget<=0:
					return
				break

func spawn(kind,point):
	var car = MODELS[kind].instantiate()
	car.position = point
	add_child(car)
	return car

func shutdown():
	disabled = true
	for node in get_children():
		if node.is_in_group("security"):
			node.stop()
		elif node.is_in_group("missiles"):
			node.disarm()
