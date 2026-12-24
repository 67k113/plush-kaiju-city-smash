extends "res://tests/runner.gd"

func _initialize():
	run(["opening","ball_preview"])

func capture(label):
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	frame.resize(960,540)
	if label in ["wall","patrol","opening"]:
		var cream = 0
		for y in range(112,390,5):
			for x in range(270,660,5):
				var c = frame.get_pixel(x,y)
				if c.r>0.66 and c.g>0.57 and c.b>0.46 and c.r>c.b:
					cream += 1
		check(cream>120,label+" subject visible in rendered image")
	frame.save_png("res://.verify/"+label+".png")

func opening():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	await capture("opening")
	var start = Time.get_ticks_msec()
	for i in 30:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		Input.parse_input_event(event)
		await physics_frame
		var up = event.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await create_timer(0.32).timeout
		if get_nodes_in_group("buildings").size()<16:
			break
	var elapsed = (Time.get_ticks_msec()-start)/1000.0
	print("TEST rendered first collapse ",elapsed,"s")
	check(elapsed<=15 and get_nodes_in_group("buildings").size()<16,"rendered opening")
	await create_timer(0.8).timeout
	await capture("collapse")
	for b in get_nodes_in_group("buildings"):
		b.collapse(Vector3.RIGHT)
	await create_timer(1.2).timeout
	await capture("cheer")
	await create_timer(3.8).timeout
	check(get_nodes_in_group("ruins").is_empty() and get_nodes_in_group("upper_towers").is_empty(),"rendered cleanup")
	await capture("settled")
	check(game.state==game.State.STAGE_CLEARED and game.get_node("HUD/Result").visible,"rendered victory")
	for i in 3:
		var start_retry = Time.get_ticks_msec()
		game.restart()
		await process_frame
		await RenderingServer.frame_post_draw
		await physics_frame
		var elapsed_retry = Time.get_ticks_msec()-start_retry
		print("TEST graphical restart ",elapsed_retry,"ms")
		check(elapsed_retry<1500 and game.state==game.State.PLAYING,"rendered restart")
	game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"PV-05 focus loss releases mouse")
	game.set_pause(false)
	check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"PV-05 resume")
	var player = game.get_node("Kaiju")
	player.position = Vector3(37,0.1,-10)
	game.get_node("Rig").rotation.y = PI
	await physics_frame
	await physics_frame
	await create_timer(0.35).timeout
	await capture("wall")
	game.set_pause(true)
	game.get_node("HUD").slider.value = 0
	await capture("pause")
	game.get_node("HUD").slider.value = 100
	game.set_pause(false)
	check(player.get_node("VisualPivot").visible and game.get_node("Rig/Arm").get_hit_length()>20,"PV-06 wall framing")
	player.position = Vector3(37,0.1,3)
	game.get_node("Rig").rotation.y = 0.32
	await physics_frame
	await physics_frame
	var d = game.get_node("Security")
	game.get_node("Score").add(72000000)
	d.spawn(1,Vector3(12,0,8))
	d.spawn(2,Vector3(150,0,0))
	await create_timer(0.65).timeout
	await capture("patrol")
	check(game.get_node("HUD").warning.visible and not game.get_node("HUD").warning.text.is_empty(),"PV-06 missile lock")
	check(not game.get_node("HUD").marker.visible,"no passive reticle")
	check(player.active_harpoons>0,"anchor attached")
	var key = InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	Input.parse_input_event(key)
	await create_timer(0.15).timeout
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	check(player.active_harpoons==0 and player.rope.charges==1,"escape")
	await capture("escape")
	player.hp = 350
	var bale = load("res://scenes/gadgets/gadget_pickup.tscn").instantiate()
	bale.position = player.position
	game.get_node("CBD").add_child(bale)
	await create_timer(0.12).timeout
	check(player.hp==650,"heal")
	player.hp = 185
	await create_timer(0.15).timeout
	await capture("low_hp")
	player.hp = 0
	await create_timer(1.7).timeout
	await capture("net")
	await create_timer(1.0).timeout
	await capture("retry")
	check(game.state==game.State.CAPTURED and game.get_node("HUD/Result").visible,"rendered capture")
	game.free()
	return true


func ball_preview():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player = game.get_node("Kaiju")
	player.position = get_first_node_in_group("ball_pickups").position
	await create_timer(0.2).timeout
	check(player.ball.stocked,"rendered E pickup")
	var key = InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await physics_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await create_timer(0.35).timeout
	check(player.ball.visible and player.ball.pulses>=1,"rendered E spin")
	await capture("wrecking_ball")
	var tank = get_first_node_in_group("tankers")
	tank.position = player.position+Vector3(30,0,-23)
	tank.detonate()
	player.fluff()
	await create_timer(0.26).timeout
	await capture("particles")
	game.free()
	return true
