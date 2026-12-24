extends SceneTree

func _initialize():
	await process_frame
	root.borderless=true
	root.size=Vector2i(1920,1080)
	for i in [1,0]:
		var game=load("res://scenes/main/game_root.tscn").instantiate()
		game.configure(load("res://data/stages/"+("stage_01_harbor" if i else "stage_00_tutorial")+".tres"))
		root.add_child(game)
		for f in 40: await process_frame
		await capture("in_game_"+str(i))
		game.get_node("HUD").hide()
		game.get_node("Rig").process_mode=Node.PROCESS_MODE_DISABLED
		var cam=Camera3D.new()
		cam.fov=55.
		cam.far=1500.
		game.add_child(cam)
		cam.make_current()
		if i:
			cam.position=Vector3(14,289,214)
			cam.look_at(Vector3(14,10,-12))
		else:
			cam.position=Vector3(3,85,-58)
			cam.look_at(Vector3(6,30,2))
		for f in 14: await process_frame
		await capture("card_"+str(i))
		if i:
			cam.position=Vector3(24,368,219)
			cam.fov=48
			cam.look_at(Vector3(20,8,-16))
			for f in 14: await process_frame
			await capture("overview")
			cam.fov=55.
			cam.position=Vector3(77,78,14)
			cam.look_at(Vector3(175,9,-85))
			for f in 12: await process_frame
			await capture("pier")
			var mascot=game.get_node("Kaiju")
			mascot.position=Vector3(66,.1,-17)
			mascot.rotation.y=-2.11
			mascot.set_physics_process(false)
			mascot.play_pose("Cheer")
			cam.position=Vector3(137,85,103)
			cam.look_at(Vector3(64,33,-20))
			cam.fov=53
			for f in 12: await process_frame
			await capture("avenue")
			var tank=get_nodes_in_group("refineries")[0]
			tank.damage(260)
			await create_timer(1.38,true,false,true).timeout
			game.get_node("CBD").splash(Vector3(194,0,-34),true)
			await create_timer(.47,true,false,true).timeout
			await capture("blast")
			cam.position=Vector3(116,74,123)
			cam.look_at(Vector3(83,26,-21))
			for f in 6: await process_frame
			await capture("boulevard")
			mascot.play_pose("Idle")
			mascot.position=Vector3(111,.1,69)
			mascot.rotation.y=-.99
			cam.position=Vector3(149,62,-23)
			cam.fov=48
			cam.look_at(Vector3(136,30,79))
			for f in 16: await process_frame
			await capture("east")
			get_nodes_in_group("refineries")[0].damage(260)
			await create_timer(1.15,true,false,true).timeout
			await capture("port_action")
			await create_timer(.55,true,false,true).timeout
			await capture("port_smoke")
			await create_timer(.49,true,false,true).timeout
			await capture("cinders")
			cam.fov=52.
			cam.position=Vector3(149,35,-32)
			cam.look_at(Vector3(196,12,20))
			game.get_node("CBD").splash(Vector3(196,0,15),true)
			await create_timer(.65,true,false,true).timeout
			await capture("splash")
		game.free()
		await process_frame
	quit()

func capture(id):
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	print("capture ",id," ",pic.get_size())
	pic.save_png("res://.verify/"+id+".png")
