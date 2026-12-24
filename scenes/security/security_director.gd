extends Node3D

const MODELS = [preload("res://scenes/security/water_cannon_truck.tscn"),
	preload("res://scenes/security/harpoon_winch_truck.tscn"),
	preload("res://scenes/security/sam_missile_truck.tscn")]
const EXCLUSION := 20.
var roads = preload("res://scenes/security/road_waypoint_graph.gd").new()
var wanted_star := 0
var timer := 0.0
var mobilize := false
var next_anchor := 0.0
var next_missile := 0.0
var cursor := 0
var disabled := false
var guided := false
var finale_pending := false
var finale_sent := false
@onready var player = get_parent().get_node("Kaiju")
@onready var score = get_parent().get_node("Score")
@onready var stage = get_parent().stage

func _ready():
	guided = stage.is_tutorial
	if stage.coastal: roads.harbor()
	EventBus.score_changed.connect(update_star)

func update_star(usd,_gain):
	if guided or disabled: return
	var old = wanted_star
	for tier in range(1,4):
		if usd*100 >= stage.thresholds[tier]*stage.goal:
			wanted_star = maxi(wanted_star,tier)
	if wanted_star>old:
		mobilize = true
		timer = 0
	if stage.coastal and usd*100>=85*stage.goal and not finale_sent:
		finale_pending = true

func patrols():
	return get_children().filter(func(c): return c.is_in_group("security"))

func _physics_process(delta):
	if wanted_star==0 or disabled: return
	next_anchor -= delta
	next_missile -= delta
	if finale_pending:
		launch_finale()
		return
	if guided and wanted_star<3: return
	timer -= delta
	if timer<=0:
		if finale_sent:
			# The surge may exceed the three-star cap for one patrol interval.
			# Recall the farthest unengaged vehicles without awarding bounties.
			make_room(int(stage.quotas[3].dot(Vector3.ONE)))
		reinforce(10 if mobilize else 1)
		mobilize = false
		timer = stage.intervals[wanted_star]

func lead_lane():
	var best := -1
	var cost := INF
	var camera := get_viewport().get_camera_3d()
	for i in roads.spawns.size():
		var point = roads.spawns[i]
		var distance = point.distance_to(player.position)
		if distance<EXCLUSION: continue
		var penalty = 0. if camera and camera.is_position_in_frustum(point+Vector3.UP*6) else 40.
		if distance+penalty<cost:
			best=i
			cost=distance+penalty
	return best

func enter_training_wave(tier:int):
	wanted_star = tier
	timer = stage.intervals[tier]
	var entries = roads.spawns.duplicate()
	entries.sort_custom(func(a,b): return a.distance_squared_to(player.position)<b.distance_squared_to(player.position))
	var kinds = [1,1,0] if tier==2 else [2,2]
	for point in entries:
		if kinds.is_empty(): break
		if clear_entry(point): spawn(kinds.pop_front(),point)
	if not kinds.is_empty(): reinforce(kinds.size())

func end_training():
	guided = false
	wanted_star = 0
	update_star(score.current_usd,0)
	# Skip can happen before the equivalent damage threshold.
	var quota = stage.quotas[wanted_star]
	for car in patrols():
		if quota[car.kind]<=0: recall(car)
		else: quota[car.kind]-=1

func clear_entry(point):
	return point.distance_to(player.position)>=EXCLUSION and not patrols().any(func(c): return c.position.distance_to(point)<EXCLUSION)

func reinforce(budget := 8):
	var counts = [0,0,0]
	var active = patrols()
	for car in active: counts[car.kind] += 1
	var n = roads.spawns.size()
	if active.is_empty() and wanted_star==1:
		cursor = (lead_lane()+n-3)%n
	var quotas = Vector3(1,2,2) if guided and wanted_star==3 else Vector3(1,2,0) if guided else stage.quotas[wanted_star]
	budget = mini(budget,int(quotas.x+quotas.y+quotas.z)-active.size())
	if budget<=0: return
	for k in range(wanted_star-1,-1,-1):
		for i in range(counts[k],int(quotas[k])):
			for attempt in (n*2 if stage.coastal else n):
				cursor = (cursor+3)%n
				var point = roads.spawns[cursor]
				if attempt>=n:
					point += Vector3.LEFT*22. if cursor<3 else Vector3.BACK*signf(point.z)*22.
				if not clear_entry(point): continue
				spawn(k,point)
				budget -= 1
				if budget<=0: return
				break

func recall(car):
	car.stop()
	car.remove_from_group("security")
	car.collision_layer = 0
	car.hide()
	car.queue_free()

func make_room(limit):
	var active=patrols()
	if active.size()<=limit: return
	active.sort_custom(func(a,b):
		if (a in player.harpoons)!=(b in player.harpoons): return b in player.harpoons
		return a.position.distance_squared_to(player.position)>b.position.distance_squared_to(player.position))
	while active.size()>limit: recall(active.pop_front())

func launch_finale():
	finale_pending = false
	finale_sent = true
	mobilize = false
	timer = stage.intervals[3]
	make_room(7)
	for i in 5:
		var entry = roads.spawns[3+i%4]
		var point = entry
		for offset in [0,22,-22,44,-44,66,-66]:
			point = entry + Vector3.RIGHT*offset
			if clear_entry(point): break
		var car = spawn(2 if i<2 else 1,point)
		car.add_to_group("reinforcements")
	EventBus.mobilization.emit()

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
