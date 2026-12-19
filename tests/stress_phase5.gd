extends SceneTree

func _initialize():
	await process_frame
	root.borderless = true
	root.size = Vector2i(1920,1080)
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p = game.get_node("Kaiju")
	var d = game.get_node("Security")
	p.position = Vector3(70,0.1,61)
	game.get_node("Rig").rotation.y = PI
	var towers = get_nodes_in_group("buildings").filter(func(b): return b.reinforced and b.position.z>90 and b.position.x>0)
	assert(towers.size()==2)
	await create_timer(3.5).timeout
	d.update_star(72000000,0)
	var spots = [Vector3(47,0,66),Vector3(74,0,30),Vector3(99,0,68),Vector3(57,0,39),Vector3(91,0,37),Vector3(63,0,86),Vector3(163,0,35),Vector3(163,0,87)]
	for i in 8:
		d.spawn(0 if i<3 else 1 if i<6 else 2,spots[i])
	await create_timer(0.45).timeout
	var times = []
	var physics = []
	var calls = []
	var stamps = []
	var active_chunks = 0
	var hits = 0
	var first = Time.get_ticks_usec()
	var last = first
	var cars = get_nodes_in_group("security").size()
	var pixels = root.get_texture().get_size()
	var start_hp = p.hp
	print("GPU ",RenderingServer.get_video_adapter_name()," window ",root.size," pixels ",pixels," star ",d.wanted_star," cars ",get_nodes_in_group("security").size())
	while last-first<5600000:
		if hits<2 and last-first>=hits*400000:
			var tower = towers[hits]
			for i in 3:
				tower.hit_pillar(i,400,Vector3(-1 if tower.position.x>70 else 1,0,0))
			hits += 1
			for chunk in tower.chunks:
				if not chunk.freeze:
					active_chunks += 1
		await process_frame
		var now = Time.get_ticks_usec()
		times.append((now-last)*0.001)
		stamps.append(now-first)
		last = now
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000)
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var duration = (last-first)/1000000.0
	var worst = 10000
	var left = 0
	for i in stamps.size():
		if stamps[i]<1000000:
			continue
		while stamps[i]-stamps[left]>=1000000:
			left += 1
		worst = mini(worst,i-left+1)
	times.sort()
	physics.sort()
	var avg = times.size()/duration
	var ph = physics.max()
	print("TEST PV-01 duration %.3f frames %d avg %.2f fps min_1s %d frame_p95 %.2f ms p99 %.2f ms max %.2f ms physics_p95 %.3f ms physics_max %.3f ms peak_calls %d released_chunks %d hp_lost %d"%[duration,times.size(),avg,worst,times[int(times.size()*0.95)],times[int(times.size()*0.99)],times.max(),physics[int(physics.size()*0.95)],ph,calls.max(),active_chunks,start_hp-p.hp])
	var ok = pixels==Vector2(1920,1080) and cars==8 and active_chunks>=24 and get_nodes_in_group("ruins").size()>=2 and d.wanted_star==3 and p.hp<start_hp and avg>=60 and worst>=60 and ph>0 and ph<6
	print("PASS PV-01" if ok else "FAIL PV-01")
	game.free()
	await create_timer(0.3).timeout
	quit(0 if ok else 1)
