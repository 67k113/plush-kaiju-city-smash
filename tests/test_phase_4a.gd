extends "res://tests/runner.gd"

func _initialize():
	run(["iron","pools"])

func tap(action):
	for down in [true,false]:
		var event = InputMap.action_get_events(action)[0].duplicate()
		event.device = 0
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func iron():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p = game.get_node("Kaiju")
	var ball = p.ball
	var drops = get_nodes_in_group("ball_pickups")
	check(drops.size()==1 and not ball.stocked,"one fixed construction pickup")
	for b in get_nodes_in_group("buildings"):
		b.free()
	p.position = drops[0].position
	for i in 5:
		await physics_frame
	check(ball.stocked and get_nodes_in_group("ball_pickups").is_empty(),"collision fills E slot")
	var tower = load("res://scenes/buildings/destructible_building.tscn").instantiate()
	tower.position = p.position+Vector3(41.5,0,14.04)
	game.get_node("CBD").add_child(tower)
	tower.hp.fill(5000)
	var car = game.get_node("Security").spawn(0,p.position+Vector3.LEFT*20)
	car.cooldown = 10
	var far = game.get_node("Security").spawn(0,p.position+Vector3.BACK*29)
	far.cooldown = 10
	tap("gadget_use")
	for frame in range(1,421):
		await physics_frame
		if frame==1:
			check(not ball.stocked and ball.visible,"E activation")
		if frame==20:
			check(tower.hp[0]==5000 and car.hp==80,"no early damage")
		if frame==22:
			check(car.dead and car.position.y>0 and far.hp==80,"TC-16 launch and outside radius")
		if frame%21==0:
			check(tower.hp[0]==5000-160*(frame/21) and tower.hp[1]==5000,"TC-16 pulse %d"%frame)
	check(ball.pulses==20 and not ball.visible and ball.remaining==0,"TC-16 stops after seven seconds")
	game.ball_rng.seed = 72
	var expected = RandomNumberGenerator.new()
	expected.seed = 72
	var count = 0
	for i in 40:
		if expected.randf()<0.35:
			count += 1
		game.drop_ball(Vector3(110,0,110))
	check(count>1 and get_nodes_in_group("ball_pickups").size()==count,"35 percent seeded tower drops")
	var loot = get_nodes_in_group("ball_pickups")
	loot[0].collect(p)
	loot[1].collect(p)
	check(ball.stocked and not loot[1].spent,"one slot, excess stays on map")
	tap("gadget_use")
	await physics_frame
	tap("jump")
	for i in 10:
		await physics_frame
	check(p.position.y>5 and ball.remaining>6,"jump during swing")
	game.free()
	return true

# Read real audio frames, independent of physics catch-up after a large scene load.
func capture_peak(capture):
	var limit = Time.get_ticks_msec()+1300
	var peak = 0.0
	var frames = 0
	while Time.get_ticks_msec()<limit and frames<AudioServer.get_mix_rate()*0.55:
		await process_frame
		var samples = capture.get_buffer(capture.get_frames_available())
		for sample in samples:
			peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
		frames += samples.size()
	check(frames>=AudioServer.get_mix_rate()*0.55,"mixer delivered sample window")
	return peak

func pools():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var marks = get_first_node_in_group("footprints")
	for i in 31:
		marks.step(Transform3D(Basis.IDENTITY,Vector3(0,0,i)),i%2)
	check(marks.get_child_count()==30 and marks.cursor==1 and marks.get_child(0).position.z==27,"three toe decal ring wraps")
	var fx = get_first_node_in_group("effects")
	var parked = get_nodes_in_group("street").filter(func(node):return node.kind==0)[0]
	parked.crush()
	check(parked.crushed and parked.collision_layer==0 and fx.next.grit==1,"street crush feeds the grit pool")
	parked.crush()
	check(fx.next.grit==1,"a crushed prop emits once")
	for kind in ["glass","dust","fire","cotton"]:
		fx.burst(kind,Vector3.ZERO)
	for kind in fx.pools:
		check(fx.next[kind]>0 and fx.pools[kind].size()==4 and fx.pools[kind][0].process_material.collision_mode==0,"pooled nonphysical "+kind)
	var sound = root.get_node("AudioManager")
	sound.reset()
	var capture = AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0,capture)
	await create_timer(0.12,true,false,true).timeout
	capture.clear_buffer()
	for kind in ["glass","rumble","siren"]:
		check(sound.cue(kind) and not sound.cue(kind),"immediate cooldown "+kind)
		var cap = 3 if kind=="glass" else 2
		for i in range(1,cap):
			sound.ready_at[kind] = 0
			check(sound.cue(kind),"layer "+kind)
		sound.ready_at[kind] = 0
		check(not sound.cue(kind) and sound.pools[kind].size()==cap,"voice cap "+kind)
		var voice = sound.pools[kind][0]
		check(voice.playing and voice.bus==&"Master" and voice.stream.get_length()>0.4,"routed WAV "+kind)
	var peak = await capture_peak(capture)
	print("TEST simultaneous audio peak ",peak)
	check(peak>0.001 and peak<0.995,"audible mix with headroom")
	sound.reset()
	await create_timer(0.24).timeout
	capture.clear_buffer()
	var towers = get_nodes_in_group("buildings").filter(func(b): return b.reinforced)
	towers[0].collapse(Vector3.LEFT)
	towers[1].collapse(Vector3.RIGHT)
	get_first_node_in_group("tankers").detonate()
	var burst_peak = await capture_peak(capture)
	print("TEST PV-08 two towers and tanker peak ",burst_peak)
	check(burst_peak>0.001 and burst_peak<0.995,"PV-08 concurrent collapse and explosion")
	AudioServer.remove_bus_effect(0,0)
	game.free()
	return true
