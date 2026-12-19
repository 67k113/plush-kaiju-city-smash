extends "res://tests/runner.gd"

func _initialize():
	run(["opening"])

func capture(label):
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	frame.resize(960,540)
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
		if get_nodes_in_group("buildings").size()<12:
			break
	var elapsed = (Time.get_ticks_msec()-start)/1000.0
	print("TEST rendered first collapse ",elapsed,"s")
	check(elapsed<=15 and get_nodes_in_group("buildings").size()<12,"rendered opening")
	await create_timer(0.8).timeout
	await capture("collapse")
	for b in get_nodes_in_group("buildings"):
		for i in b.profile.pillars/2:
			b.hit_pillar(i,400,Vector3.RIGHT)
	await create_timer(4.2).timeout
	check(get_nodes_in_group("ruins").size()==12,"rendered cleanup")
	await capture("settled")
	game.free()
	return true
