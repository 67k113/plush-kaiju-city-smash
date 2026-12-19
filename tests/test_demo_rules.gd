extends "res://tests/runner.gd"

var score
var feedback
var field

func _initialize():
	run(["accounting","tanker","debris","hitstop","actions","play","throw_and_jump","stress","close_camera"])

func building(pos,shop=false):
	var b = load("res://scenes/buildings/destructible_building.tscn").instantiate()
	if shop:
		b.profile = load("res://data/buildings/shop.tres")
	b.position = pos
	field.add_child(b)
	return b

func accounting():
	field = Node3D.new()
	root.add_child(field)
	score = load("res://scripts/core/score_manager.gd").new()
	field.add_child(score)
	feedback = root.get_node("HitFeedback")
	check(root.get_node("DemoConfig").GOAL == 100_000_000,"target")
	for path in 2:
		var b = building(Vector3.ZERO)
		var before = score.current_usd
		if path==0:
			b.punch(Vector3.ZERO,120,Vector3.RIGHT)
			check(b.scored_usd==2700000,"glass")
			for i in 4:
				b.punch(Vector3.ZERO,120,Vector3.RIGHT)
			check(b.scored_usd==9000000,"floors")
		for i in 3:
			b.hit_pillar(i,240,Vector3.RIGHT)
		b.hit_pillar(4,400,Vector3.RIGHT)
		check(b.scored_usd==18000000 and score.current_usd-before==18000000,"TC-01 path %d"%path)
		b.free()
	var shop = building(Vector3.ZERO,true)
	var initial = score.current_usd
	shop.hit_pillar(0,150,Vector3.RIGHT)
	check(shop.state==shop.State.INTACT,"TC-02 first")
	shop.hit_pillar(1,150,Vector3.RIGHT)
	check(shop.state==shop.State.COLLAPSING and shop.scored_usd==6500000 and score.current_usd-initial==6500000,"TC-02 second")
	shop.free()
	return true

func tanker():
	var player = load("res://scenes/kaiju/plush_kaiju.tscn").instantiate()
	var rig = load("res://scenes/kaiju/kaiju_camera_rig.tscn").instantiate()
	field.add_child(player_rig(player,rig))
	var tank = load("res://scenes/props/fuel_tanker.tscn").instantiate()
	field.add_child(tank)
	var b = building(Vector3(51,0,0))
	await physics_frame
	await physics_frame
	var before = score.current_usd
	check(player.global_position.distance_to(tank.global_position)<5 and tank.explosion.collision_mask&2==0,"TC-04 mask")
	tank.detonate()
	tank.detonate()
	check(player.hp==1000 and b.hp.count(0)==2,"TC-04 damage")
	check(score.current_usd-before==1500000+2700000,"TC-04 tanker + glass")
	player.get_parent().free()
	b.free()
	feedback.reset()
	return true

func player_rig(player,rig):
	var pair = Node3D.new()
	pair.add_child(player)
	pair.add_child(rig)
	return pair

func debris():
	var edge = building(Vector3(138,0,138))
	var neighbor = building(Vector3(75,0,138),true)
	await physics_frame
	for i in 3:
		edge.hit_pillar(i,260,Vector3.LEFT)
	check(edge.chunks[0].collision_mask & 2,"debris contacts player")
	check(edge.chunks.filter(func(c): return not c.freeze).size()==12,"TC-03 active")
	for i in 15:
		await physics_frame
	check(neighbor.state==neighbor.State.COLLAPSING,"domino")
	for i in 228:
		await physics_frame
	check(not is_instance_valid(edge),"TC-03 4.05s")
	var ruins = get_nodes_in_group("ruins")
	check(ruins.size()==1 and ruins[0].position==Vector3(122,0,122),"TC-03 clamp")
	for i in 18:
		await physics_frame
	check(field.find_children("*","RigidBody3D",true,false).is_empty(),"cleanup")
	field.free()
	return true

func real_delay(ms):
	var until = Time.get_ticks_usec()+ms*1000
	while Time.get_ticks_usec()<until:
		await process_frame

func hitstop():
	feedback.hitstop(0.05)
	await real_delay(30)
	feedback.hitstop(0.08)
	await real_delay(22)
	check(Engine.time_scale<1,"TC-13 overlap")
	await real_delay(200)
	check(Engine.time_scale==1,"TC-13 restore")
	var temp = feedback.get_script().new()
	root.add_child(temp)
	temp.hitstop(1.0)
	temp.free()
	check(Engine.time_scale==1,"TC-13 exit")
	return true

func actions():
	var buffer = load("res://scripts/core/action_buffer.gd").new()
	for i in buffer.ORDER.size():
		for a in buffer.ORDER.slice(i):
			buffer.push(a)
		check(buffer.consume()==buffer.ORDER[i] and buffer.consume()=="","TC-14 priority")
	buffer.push("attack_primary")
	buffer.advance(0.16)
	check(buffer.consume()=="","TC-14 expiry")
	return true

func press(action,down=true):
	var bindings = InputMap.action_get_events(action)
	var event = bindings[0].duplicate()
	event.device = 0
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func play():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player = game.get_node("Kaiju")
	await physics_frame
	await physics_frame
	check(get_nodes_in_group("buildings").size()==12 and get_nodes_in_group("tankers").size()==8 and get_nodes_in_group("street").size()==60,"layout")
	check(game.get_node("Score").current_usd==0,"clean start")
	await create_timer(0.25).timeout
	feedback.hitstop(0.05)
	for a in ["attack_primary","jump","gadget_rope"]:
		press(a)
		press(a,false)
	var cutoff = Time.get_ticks_usec()+250000
	while feedback.deadline and Time.get_ticks_usec()<cutoff:
		await process_frame
	await physics_frame
	await physics_frame
	check(player.buffer.pending.is_empty() and player.last_punch==-1 and player.position.y<1,"TC-14 hitstop")
	player.buffer.push("attack_primary")
	game.set_pause(true)
	press("attack_primary")
	await process_frame
	game.set_pause(false)
	press("attack_primary",false)
	await physics_frame
	check(player.buffer.pending.is_empty() and player.last_punch==-1,"TC-14 pause")
	var start = Time.get_ticks_msec()
	for i in 30:
		press("attack_primary")
		await physics_frame
		press("attack_primary",false)
		await create_timer(0.32).timeout
		if get_nodes_in_group("buildings").size()<12:
			break
	var elapsed = (Time.get_ticks_msec()-start)/1000.0
	print("TEST first collapse ",elapsed,"s")
	check(elapsed<=15 and get_nodes_in_group("buildings").size()<12,"opening")
	game.free()
	return true


func throw_and_jump():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player = game.get_node("Kaiju")
	await physics_frame
	await physics_frame
	press("pause_menu")
	check(paused,"Esc pauses")
	press("pause_menu",false)
	press("pause_menu")
	press("pause_menu",false)
	check(not paused,"Esc resumes")
	press("interact_grab")
	for i in 4:
		await physics_frame
	press("interact_grab",false)
	check(player.held!=null and player.held.collision_layer==0,"F grab")
	press("attack_primary")
	for i in 15:
		await physics_frame
	check(player.aiming,"aim")
	var projectile = player.held
	press("attack_primary",false)
	for i in 40:
		await physics_frame
	if is_instance_valid(projectile):
		print("TEST tank ",projectile.global_position, projectile.velocity, projectile.mode, projectile.collision_mask, projectile.is_physics_processing())
	print("TEST after shot ",player.held," tankers ",get_nodes_in_group("tankers").size()," score ",game.get_node("Score").current_usd)
	check(player.held==null and get_nodes_in_group("tankers").size()==7 and player.hp==1000,"roll into tower")
	check(get_nodes_in_group("buildings").size()<=11,"blast collapse")
	game.free()
	game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	player = game.get_node("Kaiju")
	for i in 3:
		await physics_frame
	press("move_forward")
	var start = player.position
	for i in 12:
		await physics_frame
	press("move_forward",false)
	check(absf(player.position.distance_to(start)-4.4)<0.45,"W speed")
	press("jump")
	var peak = 0.0
	for i in 72:
		await physics_frame
		peak = maxf(peak,player.position.y)
	press("jump",false)
	print("TEST jump ",peak,"m")
	check(abs(peak-42)<0.15,"jump")
	press("attack_heavy")
	for i in 34:
		await physics_frame
	press("attack_heavy",false)
	check(player.is_on_floor() and get_nodes_in_group("buildings").size()<12,"slam")
	game.free()
	return true

func stress():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	for b in get_nodes_in_group("buildings"):
		for i in b.profile.pillars/2:
			b.hit_pillar(i,400,Vector3.RIGHT)
	check(game.get_node("Score").current_usd==147000000,"12 buildings ledger")
	for i in 245:
		await physics_frame
	check(get_nodes_in_group("ruins").size()==12 and game.find_children("*","RigidBody3D",true,false).is_empty(),"144 debris cleaned")
	game.free()
	return true


func close_camera():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player = game.get_node("Kaiju")
	var rig = game.get_node("Rig")
	player.position = Vector3(37,0.1,-10)
	rig.rotation.y = PI
	for i in 10:
		await physics_frame
	check(player.collision_mask==45,"player layers")
	check(player.get_node("VisualPivot").visible and rig.get_node("Arm").get_hit_length()>20 and rig.get_node("Arm").rotation.x<0,"wall camera")
	game.free()
	return true
