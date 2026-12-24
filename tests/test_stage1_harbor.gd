extends "res://tests/runner.gd"

func _initialize():
	run(["ledger_and_shore","schedule","chain","wide_hit","winning_blast","damage_paths","tanker_bowling","punch_and_ball","flash_preference"])

func harbor():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	game.configure(load("res://data/stages/stage_01_harbor.tres"))
	root.add_child(game)
	return game

func ledger_and_shore():
	var game=harbor()
	var p=game.get_node("Kaiju")
	var d=game.get_node("Security")
	var s=game.get_node("Score")
	check(game.stage.goal==150000000 and s.police_cap==22000000,"port economy")
	check(p.position==Vector3(-10,.1,0) and p.limit==Vector2(190,150),"coastal boulevard start")
	var count=[0,0,0]
	var amount=0
	for b in get_nodes_in_group("buildings"):
		count[[35,12,5].find(b.profile.stories)]+=1
		amount+=b.profile.total_usd
	check(count==[8,6,6],"west towers, avenue shops, warehouses")
	for f in get_nodes_in_group("facilities"): amount+=f.usd
	for item in get_nodes_in_group("street"): amount+=[150000,100000,50000][item.kind]
	amount+=get_nodes_in_group("tankers").size()*1500000
	print("TEST harbor USD ",amount)
	check(amount==198000000,"static ledger exact")
	check(get_nodes_in_group("street").size()==90 and get_nodes_in_group("tankers").size()==10 and get_nodes_in_group("ball_pickups").size()==2,"street count")
	check(get_nodes_in_group("refineries").size()==6 and get_nodes_in_group("stations").size()==2,"tank and station count")
	check(d.roads.spawns.size()==7 and d.roads.spawns.all(func(e):return e.x==-225 or abs(e.z)==182),"land entries only")
	p.position=Vector3(188,.1,0)
	Input.action_press("move_forward")
	var far_x=0.
	for i in 183:
		await physics_frame
		far_x=maxf(far_x,p.position.x)
	Input.action_release("move_forward")
	check(far_x<=192 and far_x>=189.9 and p.position.y>-.1,"three seconds into shallow edge")
	p.rope.fire(Vector3.RIGHT)
	check(p.rope.endpoint.x<=172,"shore slide clamp")
	p.rope.finish()
	var drop=game.stage.drop_point(Vector3(204,0,-156))
	check(drop==Vector3(172,0,-132),"shore pickup")
	var car=d.spawn(1,Vector3(193,0,32))
	car.launch(Vector3(178,0,32),20)
	for i in 8: await physics_frame
	check(not is_instance_valid(car) and game.get_node("CBD").sea.last_geyser.x>=194,"van destroyed in bay")
	check(s.security_scored_usd==800000,"full dunk bounty")
	var dead=d.spawn(0,Vector3(193,0,30))
	dead.launch(Vector3(180,0,30),260)
	for i in 8: await physics_frame
	check(not is_instance_valid(dead) and s.security_scored_usd==1600000,"lethal launch never paid twice")
	for i in 31: s.security_kill()
	check(s.security_scored_usd==22000000,"cap")
	var time=Time.get_ticks_msec()
	game.restart()
	await process_frame
	await process_frame
	print("TEST harbor retry ",Time.get_ticks_msec()-time," ms")
	check(Time.get_ticks_msec()-time<1500 and s.current_usd==0 and get_nodes_in_group("refineries").size()==6,"port retry")
	game.free()
	return true

func schedule():
	var game=harbor()
	var s=game.get_node("Score")
	var d=game.get_node("Security")
	for usd in [22499999,22500000,60000000,105000000,127500000]:
		s.add(usd-s.current_usd)
		await physics_frame
		await physics_frame
		var expected={22499999:0,22500000:4,60000000:7,105000000:10,127500000:12}[usd]
		print("TEST wave ",usd," count ",d.patrols().size())
		check(d.patrols().size()==expected,"on duty "+str(expected))
	check(get_nodes_in_group("reinforcements").size()==5 and d.finale_sent,"dispatch once")
	s.add(5)
	await physics_frame
	check(get_nodes_in_group("reinforcements").size()==5 and not d.finale_pending,"no duplicate dispatch")
	d.timer=.001
	await physics_frame
	await physics_frame
	check(d.patrols().size()==10 and s.security_scored_usd==0 and d.finale_sent,"surge returns to ten without awarding recalls")
	game.free()
	return true

func chain():
	var game=harbor()
	var p=game.get_node("Kaiju")
	p.position=Vector3(112,.1,-116)
	await physics_frame
	await physics_frame
	var tank=get_nodes_in_group("refineries")[0]
	var s=game.get_node("Score")
	var t=Time.get_ticks_msec()
	tank.damage(260)
	for i in 35: await physics_frame
	print("TEST refinery count ",get_nodes_in_group("refineries").size()," explosion USD ",s.explosion_usd," frames 35, ms ",Time.get_ticks_msec()-t)
	check(s.explosion_usd==19500000 and p.hp==1000,"chain payout and no self damage")
	check(get_nodes_in_group("refineries").size()==3 and get_nodes_in_group("refineries").all(func(f):return f.position.z>0),"only northern cluster")
	game.free()
	return true

func damage_paths():
	var game=harbor()
	var p=game.get_node("Kaiju")
	p.position=Vector3(9,.1,-18)
	p.rotation.y=-PI/2
	await physics_frame
	await physics_frame
	p.resolve_punch(0)
	for i in 27: await physics_frame
	check(get_nodes_in_group("stations").is_empty() and game.get_node("Score").explosion_usd==5200000,"station punch and relay")
	check(not get_nodes_in_group("buildings").any(func(b):return b.position.x==42 and abs(b.position.z)==46),"station clears nearby shops")
	check(p.hp==1000,"station zero self damage")
	game.free()
	return true

func wide_hit():
	var game=harbor()
	await physics_frame
	await physics_frame
	var slam=load("res://scripts/core/impact.gd").new(45.)
	slam.position=Vector3(152,3,104)
	game.get_node("CBD").add_child(slam)
	slam.blast(320,false,true)
	var ticks=[]
	var previous=6
	for i in 36:
		await physics_frame
		var active=get_nodes_in_group("refineries").size()
		if previous!=active:
			previous=active
			ticks.append(i)
	print("TEST simultaneous slam, ignition ticks ",ticks)
	check(ticks.size()==3 and ticks[0]>=14 and ticks[2]<=30 and ticks[1]-ticks[0]>=6 and ticks[2]-ticks[1]>=6,"one slam still staggers all three blasts")
	check(game.get_node("Score").explosion_usd==19500000,"simultaneous hit paid once per tank")
	game.free()
	return true

func winning_blast():
	var settings=root.get_node("SettingsManager")
	var previous_path=settings.progress_path
	settings.progress_path="user://qa_blast_"+str(Time.get_ticks_usec())+".cfg"
	settings.load_files()
	var game=harbor()
	var score=game.get_node("Score")
	score.add(149000000)
	get_nodes_in_group("refineries")[0].damage(260)
	for i in 36: await physics_frame
	check(score.locked and score.explosion_usd==19500000 and game.rank=="SSS","winning blast keeps pending chain on final bill")
	check(settings.best(1).usd==score.current_usd and settings.best(1).rank=="SSS","saved bill matches settled total")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.progress_path))
	settings.progress_path=previous_path
	settings.load_files()
	return true

func button(action,pressed):
	var e=InputMap.action_get_events(action)[0].duplicate()
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tanker_bowling():
	var game=harbor()
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	var score=game.get_node("Score")
	p.position=Vector3(97,.1,-80)
	p.rotation.y=-PI/2
	rig.rotation=Vector3(-.32,-PI/2,0)
	for i in 3: await physics_frame
	button("interact_grab",true)
	button("interact_grab",false)
	for i in 3: await physics_frame
	check(p.held and p.held.mode==p.held.Mode.HELD,"grab on north quay")
	button("attack_primary",true)
	for i in 10: await physics_frame
	var sight=rig.trace_center()
	check(p.aiming and not sight.is_empty() and sight.collider.is_in_group("refineries"),"aim for the lowest north tank")
	button("attack_primary",false)
	for i in 102: await physics_frame
	print("TEST bowling USD ",score.explosion_usd," refineries ",get_nodes_in_group("refineries").size())
	check(get_nodes_in_group("refineries").size()==3 and get_nodes_in_group("tankers").size()==9,"tanker impact ignites one group")
	check(score.explosion_usd==21000000 and p.hp==1000,"rolling tanker and chain breakdown")
	game.free()
	return true

func punch_and_ball():
	var game=harbor()
	var p=game.get_node("Kaiju")
	p.position=Vector3(114,.1,84)
	p.rotation.y=-PI/2
	for i in 3: await physics_frame
	p.resolve_punch(2)
	for i in 34: await physics_frame
	check(get_nodes_in_group("refineries").size()==3 and game.get_node("Score").explosion_usd==19500000,"third punch sets off south yard")
	game.restart()
	await process_frame
	await process_frame
	p=game.get_node("Kaiju")
	p.position=Vector3(102,.1,0)
	for i in 6: await physics_frame
	check(p.ball.stocked,"quay ball can be picked up")
	p.position=Vector3(184,.1,11)
	var patrol=game.get_node("Security").spawn(0,Vector3(191,0,11))
	button("gadget_use",true)
	button("gadget_use",false)
	for i in 32: await physics_frame
	check(not is_instance_valid(patrol) and game.get_node("CBD").sea.last_geyser.x>=194,"E sends police into water")
	check(game.get_node("Score").security_scored_usd==800000,"E dunk paid just once")
	game.free()
	return true

func flash_preference():
	var game=harbor()
	var settings=root.get_node("SettingsManager")
	var old=settings.options.reduce_flash
	settings.options.reduce_flash=true
	settings.apply(false)
	var city=game.get_node("CBD")
	city.burst(Vector3(136,0,116),true)
	check(city.sea.plumes[0][2].light_energy==0.,"refinery flash suppressed")
	var lights=city.find_children("*","OmniLight3D",true,false)
	check(lights.size()>=5 and lights.all(func(light): return light.light_energy==0.),"no legacy flash through shared pool")
	check(city.effects.hot_materials.all(func(mat): return mat.get_shader_parameter("reduced")),"reduce particles in all fire materials")
	settings.options.reduce_flash=old
	settings.apply(false)
	game.free()
	return true
