extends "res://tests/runner.gd"

func _initialize():
	run(["sequence","early","skip_check"])

func start():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	game.configure(load("res://data/stages/stage_00_tutorial.tres"))
	root.add_child(game)
	return game

func frames(n):
	for i in n: await physics_frame

func tap(action):
	var e=InputMap.action_get_events(action)[0].duplicate()
	e.pressed=true
	Input.parse_input_event(e)
	var up=e.duplicate()
	up.pressed=false
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func protected_step(t,i):
	var p=t.p
	p.shield=0
	p.hurt(5000)
	p.hurt(5000)
	check(p.hp==250 and t.step==i and not p.finished,"protected step "+str(i))

func sequence():
	var game=start()
	var t=game.tutorial
	var p=t.p
	var d=t.police
	var score=t.score
	await frames(3)
	protected_step(t,1)
	check(t.objective().position==Vector3(37,0,-34),"front shop")
	tap("attack_primary")
	await frames(26)
	protected_step(t,2)
	check(score.current_usd==3200000 and d.wanted_star==0,"single hit, no patrols")
	var tower=t.objective()
	check(tower.reinforced,"nearest blue tower")
	tower.hit_cell(0,tower.position,320,Vector3.LEFT)
	tower.hit_cell(1,tower.position,320,Vector3.LEFT)
	await frames(3)
	protected_step(t,3)
	check(d.patrols().is_empty() and t.objective().is_in_group("tankers"),"truck")
	t.objective().detonate()
	await frames(4)
	protected_step(t,4)
	check(d.patrols().size()==3 and d.wanted_star==2 and t.anchors_left(),"controlled wave")
	for car in d.patrols():
		if car.kind==1: car.take_damage(300)
	tap("gadget_rope")
	await frames(8)
	protected_step(t,5)
	check(get_nodes_in_group("cotton").size()>=1,"guaranteed cotton")
	var ball=t.objective()
	check(ball and ball.is_in_group("ball_pickups"),"ball")
	ball.collect(p)
	tap("gadget_use")
	await frames(5)
	check(t.step==6 and p.health_floor==0 and p.ball.remaining>0,"graduation unlock")
	check(d.patrols().size()<=5 and d.patrols().filter(func(c):return c.kind==2).size()==2,"two missile trucks")
	p.shield=0
	p.hurt(5000)
	await frames(3)
	check(game.state==game.State.CAPTURED,"real risk at graduation")
	game.free()
	return true

func early():
	var game=start()
	var t=game.tutorial
	await frames(2)
	for tank in get_nodes_in_group("tankers"): tank.free()
	for ball in get_nodes_in_group("ball_pickups"): ball.free()
	t.fell(35)
	t.fell(12)
	await frames(4)
	check(t.step==3 and get_nodes_in_group("tankers").size()==1,"all trucks missing, recover")
	t.objective().detonate()
	await frames(4)
	var anchor=t.police.patrols().filter(func(car):return car.kind==1)[0]
	anchor.position=t.p.position+Vector3.RIGHT*40.
	t.p.attach(anchor)
	tap("gadget_rope")
	await frames(18)
	print("TEST cable escape step ",t.step," cables ",t.p.active_harpoons," items ",get_nodes_in_group("ball_pickups").map(func(i):return i.position))
	check(t.step==5 and not t.p.active_harpoons and get_nodes_in_group("ball_pickups").any(func(item):return item.position==Vector3(-9,0,-9)),"attached escape and restore ball")
	t.score.add(48000000-t.score.current_usd)
	await frames(3)
	check(t.step==6 and t.police.wanted_star==3,"48m bypass")
	game.free()
	return true

func skip_check():
	var game=start()
	await frames(2)
	var t=game.tutorial
	t.score.add(31000000)
	check(t.police.wanted_star==0,"no early chase")
	tap("skip_tutorial")
	await frames(3)
	check(t.skipped and not t.police.guided and t.police.wanted_star==2 and t.p.health_floor==0,"Tab restores normal schedule")
	t.p.hurt(5000)
	await frames(2)
	check(game.state==game.State.CAPTURED,"skip removes protection")
	game.restart()
	await process_frame
	await process_frame
	check(game.tutorial.step==1 and game.tutorial.p.health_floor==250,"retry re-arms training")
	game.free()
	return true
