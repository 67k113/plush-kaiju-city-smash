extends "res://tests/runner.gd"

var score
var feedback
var field

func _initialize():
	run(["accounting","tanker","debris","hitstop","actions","play","throw_and_jump","stress","close_camera","patrols","controls","grapple","cotton","verdict","restart_rounds","reinforcement","clock_and_input"])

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
	check(player.buffer.pending.is_empty() and player.last_punch==-1 and player.rope.charges==1,"TC-14 hitstop")
	game.free()
	game = new_game()
	player = game.get_node("Kaiju")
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
	await create_timer(4.12,false,true).timeout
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
	check(player.get_node("VisualPivot").visible and rig.get_node("Arm").get_hit_length()>20 and (rig.auto_tilt<0 or rig.extra_yaw!=0),"wall camera")
	game.free()
	return true


func new_game():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	return game

func patrols():
	var game = new_game()
	var d = game.get_node("Security")
	var s = game.get_node("Score")
	var tier = 0
	for pct in [19,20,50,80]:
		s.add(pct*1000000-s.current_usd)
		d.reinforce()
		d.reinforce()
		check(d.wanted_star==tier and get_nodes_in_group("security").size()==[0,3,6,8][tier],"TC-06 tier %s"%tier)
		tier += 1
	for car in get_nodes_in_group("security"):
		check(car.position.length()>=140 and car.position.length()<=190 and car.collision_mask&2,"TC-06 spawns")
	d.update_star(0,0)
	check(d.wanted_star==3,"TC-06 monotonic")
	for i in 25:
		var car = d.spawn(0,Vector3.ZERO)
		var before = s.current_usd
		car.take_damage(120)
		check(s.current_usd-before==(800000 if i<18 else (600000 if i==18 else 0)),"TC-07 credit %d"%i)
	check(s.security_scored_usd==15000000 and get_nodes_in_group("truck_bursts").size()==25,"TC-07 bursts")
	game.free()
	return true

func tap(action):
	press(action)
	press(action,false)

func controls():
	var game = new_game()
	var d = game.get_node("Security")
	var p = d.player
	await physics_frame
	for i in 2:
		d.spawn(0,Vector3(15+i*11,0,12))
	for i in 4:
		await physics_frame
	check(is_equal_approx(p.effective_speed,17.6) and p.hp<1000,"TC-08 water")
	for c in d.get_children():
		c.free()
	p.wet = 0
	var trucks = []
	for i in 4:
		var car = d.spawn(1,Vector3(15+i*12,0,18))
		car.set_physics_process(false)
		trucks.append(car)
		p.attach(car)
	check(p.active_harpoons==3 and is_equal_approx(p.effective_speed,5.5),"TC-08 cap")
	tap("gadget_rope")
	await physics_frame
	var before = p.hp
	p.missile_hit()
	check(p.active_harpoons==0 and p.shield>0.79 and p.rope.charges==1 and p.hp==before and p.effective_speed==22,"TC-09 escape")
	p.rope.finish()
	p.shield = 0
	p.attach(trucks[0])
	for i in 3:
		tap("jump")
		await physics_frame
	check(p.active_harpoons==0,"TC-10 struggle")
	p.attach(trucks[1])
	trucks[1].position.x = -100
	await physics_frame
	check(p.active_harpoons==0,"TC-10 distance")
	p.attach(trucks[2])
	trucks[2].take_damage(90)
	check(p.active_harpoons==0 and p.effective_speed==22,"TC-10 destroy")
	game.free()
	return true

func grapple():
	var game = new_game()
	var p = game.get_node("Kaiju")
	await physics_frame
	await physics_frame
	tap("interact_grab")
	await physics_frame
	var tank = p.held
	check(tank!=null,"TC-05 grab")
	tap("gadget_rope")
	await physics_frame
	check(not p.held and is_instance_valid(tank) and tank.mode==0 and p.hp==1000 and tank.position.y<1,"TC-05 release")
	var target = p.rope.anchor
	var building_hit
	for b in get_nodes_in_group("buildings"):
		if b.get_node("RoofAnchor").global_position==target:
			building_hit = b
	check(building_hit!=null,"TC-11 anchor")
	for i in 70:
		await physics_frame
	check(not p.rope.active and building_hit.hp.min()==0 and p.position.z> -12,"TC-11 shop impact")
	game.free()
	game = new_game()
	p = game.get_node("Kaiju")
	# Check both receivers on the same path without changing the collision geometry.
	for b in get_nodes_in_group("buildings"):
		b.free()
	game.get_node("Rig").rotation.y = 0
	var tower = load("res://scenes/buildings/destructible_building.tscn").instantiate()
	tower.position = Vector3(37,0,-39)
	game.get_node("CBD").add_child(tower)
	await physics_frame
	tap("gadget_rope")
	for i in 60:
		await physics_frame
	check(not p.rope.active and tower.hp.min()==20 and p.position.z> -12,"TC-11 exposed tower impact 220")
	tower.free()
	p.position = Vector3(37,0.1,3)
	tower = load("res://scenes/buildings/destructible_building.tscn").instantiate()
	tower.reinforced = true
	tower.position = Vector3(37,0,-39)
	game.get_node("CBD").add_child(tower)
	await physics_frame
	tap("gadget_rope")
	for i in 60:
		await physics_frame
	check(not p.rope.active and tower.floor_hp.min()==tower.floor_strength-220 and p.position.z> -12,"TC-11 reinforced impact 220")
	game.free()
	game = new_game()
	p = game.get_node("Kaiju")
	for b in get_nodes_in_group("buildings"):
		b.free()
	p.position = Vector3.ZERO
	game.get_node("Rig").rotation.y = 0
	await physics_frame
	tap("gadget_rope")
	for i in 65:
		await physics_frame
	check(p.rope.charges==1 and absf(p.position.z+65)<0.2 and not p.rope.active,"TC-11 slide")
	p.position.z = -121
	tap("gadget_rope")
	for i in 20:
		await physics_frame
	check(absf(p.position.z+132)<0.1,"TC-11 clamp")
	p.rope.tick(7.0)
	check(p.rope.charges==1,"one refill")
	game.free()
	return true

func cotton():
	var game = new_game()
	var p = game.get_node("Kaiju")
	var pickup = load("res://scenes/gadgets/gadget_pickup.gd")
	game.rng.seed = 3721
	for health in [900,350]:
		var n = 0
		for i in 1000:
			if pickup.drops(health,game.rng):
				n += 1
		print("TEST cotton ",health," ",n,"/1000")
		check(absi(n-(400 if health==900 else 850))<=40,"TC-12 probability")
	p.hp = 850
	var bale = load("res://scenes/gadgets/gadget_pickup.tscn").instantiate()
	bale.position = p.position
	game.get_node("CBD").add_child(bale)
	for i in 6:
		await physics_frame
	check(p.hp==1000 and p.dirt_scorch_amount==0 and not is_instance_valid(bale),"TC-12 contact")
	game.free()
	return true

func verdict():
	var game = new_game()
	var p = game.get_node("Kaiju")
	var d = game.get_node("Security")
	var truck = d.spawn(2,Vector3(150,0,0))
	await physics_frame
	await physics_frame
	var missile = get_first_node_in_group("missiles")
	var locked = missile.locked_ground_pos
	p.position.x += 12
	p.missile_hit()
	await create_timer(0.53,false,true).timeout
	p.missile_hit()
	check(missile.locked_ground_pos==locked and p.hp==780 and p.stun<=0,"TC-15 missile immunity")
	p.hp = 80
	p.missile_hit()
	game.get_node("Score").add(100000000)
	await physics_frame
	await physics_frame
	check(game.state==game.State.STAGE_CLEARED and p.hp==1 and p.finished and get_nodes_in_group("missiles").is_empty(),"TC-15 win first")
	game.free()
	game = new_game()
	game.get_node("Kaiju").hp = 0
	await physics_frame
	await physics_frame
	check(game.state==game.State.CAPTURED and game.has_node("CBD/CaptureNet"),"capture")
	await create_timer(2.6).timeout
	check(game.get_node("HUD/Result").visible,"retry")
	game.free()
	return true

func restart_rounds():
	var game = new_game()
	var counts = []
	for i in 3:
		var p = game.get_node("Kaiju")
		var car = game.get_node("Security").spawn(1,Vector3.ZERO)
		p.attach(car)
		game.set_pause(true)
		var start = Time.get_ticks_msec()
		game.restart()
		await process_frame
		await process_frame
		var elapsed = Time.get_ticks_msec()-start
		print("TEST restart ",elapsed,"ms")
		check(elapsed<1500 and not paused and game.get_node("Kaiju").active_harpoons==0 and get_nodes_in_group("security").is_empty(),"PV-02 restart")
		counts.append(game.find_children("*","",true,false).size())
	check(counts.min()==counts.max(),"PV-02 stable node count")
	game.free()
	return true


func reinforcement():
	var game = new_game()
	var p = game.get_node("Kaiju")
	var tower
	var towers = 0
	var protected_count = 0
	for b in get_nodes_in_group("buildings"):
		if b.profile.pillars==6:
			towers += 1
		if b.protected_floors():
			protected_count += 1
		if b.position==Vector3(104,0,-39):
			tower = b
	check(towers==6 and protected_count==11,"six towers and one starter")
	p.position = Vector3(104,0.1,-10)
	await physics_frame
	await physics_frame
	var hitbox = p.slam
	var score_node = game.get_node("Score")
	hitbox.blast(320)
	check(tower.floor_hp[3]==tower.floor_strength-320 and tower.hp.min()==240,"one shock per building")
	check(tower.scored_usd==2700000 and score_node.current_usd>=2700000,"first shock glass credit")
	for i in 15:
		hitbox.blast(320)
	check(tower.hp.min()==240 and not tower.protected_floors() and tower.scored_usd==9000000,"no same-wave pass through")
	hitbox.blast(320)
	check(tower.state==tower.State.COLLAPSING and tower.scored_usd==18000000,"exposed columns and full credit")
	game.free()
	return true

func clock_and_input():
	var game = new_game()
	var p = game.get_node("Kaiju")
	await physics_frame
	game.set_pause(true)
	var frozen = game.elapsed_ms()
	await real_delay(80)
	check(game.elapsed_ms()==frozen,"pause excluded from duration")
	game.set_pause(false)
	check(game.elapsed_ms()-frozen<25,"resume clock")
	var expected = {"move_forward":KEY_W,"move_left":KEY_A,"move_back":KEY_S,"move_right":KEY_D,"jump":KEY_SPACE,"gadget_rope":KEY_Q,"gadget_use":KEY_E,"interact_grab":KEY_F}
	for action in expected:
		var physical = InputEventKey.new()
		physical.physical_keycode = expected[action]
		physical.pressed = true
		check(physical.is_action_pressed(action),"PV-05 "+action)
	press("attack_primary")
	await create_timer(1.65).timeout
	check(p.last_punch==2 and p.get_node("Capsule").scale==Vector3.ONE,"held combo, stable capsule")
	game.set_pause(true)
	game.set_pause(false)
	check(not p.repeating,"no auto attack on resume")
	press("attack_primary",false)
	game.free()
	return true
