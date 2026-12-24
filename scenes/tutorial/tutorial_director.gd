extends Node

# Each observation survives out-of-order play. Training never pauses combat.
signal advanced(step: int)
var step := 1
var skipped := false
var light_down := false
var tower_down := false
var belly_hit := false
var ignited := false
var escaped := false
var ball_used := false
var elapsed := 0.
var check_timer := 0.
var last_rescue := 0.
@onready var game = get_parent()
@onready var p = game.get_node("Kaiju")
@onready var city = game.get_node("CBD")
@onready var police = game.get_node("Security")
@onready var score = game.get_node("Score")

func _ready():
	process_physics_priority = 900
	p.health_floor = 250
	EventBus.building_fell.connect(fell)
	EventBus.slam_connected.connect(func(): belly_hit=true)
	EventBus.tanker_exploded.connect(func(): ignited=true)
	EventBus.hook_fired.connect(hook)
	EventBus.trial_event.connect(observe)

func fell(stories):
	if stories==35: tower_down = true
	else: light_down = true

func observe(event):
	if event=="ball": ball_used = true

func anchors_left():
	return police.patrols().any(func(car): return car.kind==1)

func hook(was_held):
	if step==4 and (was_held or not anchors_left()): escaped = true

func skip():
	if skipped or p.finished: return
	skipped = true
	p.health_floor = 0
	police.end_training()
	advanced.emit(0)
	set_physics_process(false)

func can_finish():
	return skipped or step==6

func complete():
	match step:
		1: return light_down
		2: return tower_down or belly_hit
		3: return ignited
		4: return escaped
		5: return ball_used or score.current_usd>=48_000_000
	return false

func _physics_process(delta):
	if p.finished or skipped: return
	elapsed += delta
	check_timer -= delta
	if check_timer<=0:
		check_timer = .5
		if step==3 and not ignited and not p.held and elapsed-last_rescue>6.: ensure_tank()
		if step==4 and elapsed-last_rescue>14. and anchors_left() and not p.active_harpoons:
			# Recover an anchor van blocked by debris, without awarding a kill.
			for car in police.patrols():
				if car.kind==1:
					police.recall(car)
					police.spawn(1,clear_spot(39))
					last_rescue = elapsed
					break
	if not complete(): return
	step += 1
	elapsed = 0.
	last_rescue = 0.
	match step:
		3:
			if not ignited: ensure_tank()
		4:
			police.enter_training_wave(2)
		5:
			supply()
		6:
			p.health_floor = 0
			police.enter_training_wave(3)
	advanced.emit(step)
	EventBus.trial_event.emit("step_%d"%step)

func clear_spot(distance):
	var facing = -p.basis.z
	for radius in [distance,30.,45.,60.]:
		for i in 16:
			var offset = (i+1)/2*(1 if i%2 else -1)
			var spot = (p.position+facing.rotated(Vector3.UP,offset*PI/8.)*radius).slide(Vector3.UP)
			if maxf(absf(spot.x),absf(spot.z))>127.: continue
			if get_tree().get_nodes_in_group("buildings").any(func(b):
				var v = (b.position-spot).abs()
				return maxf(v.x,v.z)<b.profile.width*.5+10.): continue
			if police.patrols().any(func(c): return c.position.distance_to(spot)<15): continue
			return spot
	return Vector3(0,0,20)

func ensure_tank():
	var nearby = nearest("tankers")
	if nearby and (nearby.global_position-p.position).slide(Vector3.UP).length()<=80: return
	var tank = preload("res://scenes/props/fuel_tanker.tscn").instantiate()
	tank.position = clear_spot(36.)
	city.add_child(tank)
	last_rescue = elapsed

func supply():
	if not nearest("cotton"):
		var bale = preload("res://scenes/gadgets/gadget_pickup.tscn").instantiate()
		bale.position = clear_spot(22.)
		city.add_child(bale)
	if not p.ball.stocked and not get_tree().get_nodes_in_group("ball_pickups").any(
		func(item): return not item.spent and item.position.distance_to(Vector3(-9,0,-9))<1.):
		var ball = preload("res://scenes/gadgets/ball_pickup.gd").new()
		ball.position = Vector3(-9,0,-9)
		city.add_child(ball)

func nearest(group,filter:Callable=Callable()):
	var best
	var distance := INF
	for target in get_tree().get_nodes_in_group(group):
		if target.is_queued_for_deletion() or (filter.is_valid() and not filter.call(target)): continue
		var d = (target.global_position-p.position).slide(Vector3.UP).length_squared()
		if d<distance:
			best = target
			distance = d
	return best

func objective():
	var building = func(b): return b.reinforced and b.roof_height>0
	match step:
		1: return nearest("buildings",func(b): return b.lightweight())
		2: return nearest("buildings",building)
		3:
			if p.held: return nearest("buildings")
			return nearest("tankers",func(t): return t.mode==t.Mode.PARKED)
		4:
			var high = nearest("buildings",func(b):
				var d = (b.position-p.position).slide(Vector3.UP).length()
				return b.reinforced and b.anchor.visible and d>=25 and d<=140)
			return high if high else nearest("buildings",func(b): return b.anchor.visible)
		5:
			if not p.ball.stocked: return nearest("ball_pickups")
			return nearest("cotton")
		6:
			var tower = nearest("buildings",building)
			if tower: return tower
			if not p.held: return nearest("tankers")
	return nearest("buildings")

func instruction(pad=false):
	match step:
		1: return ["左摇杆  +  X" if pad else "WASD  +  左键","走向红砖楼，正面一拳拆倒它"]
		2: return ["A  →  B" if pad else "空格  →  右键","靠近玻璃楼，跳起拍地，或打穿同层相邻两格"]
		3:
			if p.held: return ["按住 X" if pad else "按住左键","对准楼体，松开投出油罐车"]
			return ["RT" if pad else "F","靠近红头油罐车，抓起后瞄准大楼投掷"]
		4:
			var msg = "等锚车钩住你，再轻点抓钩挣脱"
			if p.active_harpoons: msg = "钢缆已收紧！立刻用抓钩解开全部钢缆"
			elif not anchors_left(): msg = "锚车已清空，轻点抓钩飞荡或滑行"
			return ["LB" if pad else "Q",msg]
		5: return ["RB" if pad else "E","开启铁球横扫，碰棉花包回复 300" if p.ball.stocked else "拾取路口铁球再启动，棉花包回血 300"]
	return ["毕业实战","红圈 1.8 秒后爆炸！躲开并冲到 6,000 万"]
