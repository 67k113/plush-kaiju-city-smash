extends SceneTree

# Exercise the actual game camera, FX, HUD, ambient sound and wanted director.
# Sample wall time, including all hit stops and first-use pipeline compilation.
var ignitions=[]
var start=0
var begin_frame=0
var flashes=[]
var timing=[]
var shot_started=0

# Per-stage wall time makes a physics stall distinguishable from a render stall.
func mark(event):
	if shot_started: timing.append([event,snappedf((Time.get_ticks_usec()-shot_started)*.001,.01)])

func watch_effect(kind,_at):
	mark(kind)

func watch_score(_usd):
	mark("award")
	mark.call_deferred("deferred")

func watch_fall(_stories):
	mark("fall")

func record(usd):
	if usd==6500000:
		ignitions.append((Time.get_ticks_usec()-start)/1000.)
		flashes.append(Engine.get_physics_frames()-begin_frame)

func _initialize():
	await process_frame
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var settings=root.get_node("SettingsManager")
	settings.progress_path="user://qa_stress_"+str(Time.get_ticks_usec())+".cfg"
	settings.options=settings.DEFAULTS.duplicate()
	settings.apply(false)
	root.get_node("AudioManager").broadcast(true,false)
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	game.configure(load("res://data/stages/stage_01_harbor.tres"))
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var director=game.get_node("Security")
	var ledger=game.get_node("Score")
	p.position=Vector3(112,.1,-96)
	p.rotation.y=-1.33
	game.get_node("Rig").rotation.y=-1.33
	root.get_node("EventBus").explosion_scored.connect(record)
	await create_timer(2.7).timeout
	ledger.add(105000000-ledger.current_usd)
	await create_timer(.55).timeout
	ledger.add(127500000-ledger.current_usd)
	await physics_frame
	await physics_frame
	var count=director.patrols().size()
	var pixels=root.get_texture().get_size()
	var tier=game.quality.tier
	var scale=root.scaling_3d_scale
	print("TEST harbor ",RenderingServer.get_video_adapter_name()," pixels ",pixels," scale ",scale," tier ",tier," police ",count)
	# Console writes can stall frames when the release output is redirected.
	# Defer all diagnostics until after the last sample.
	var diagnostics=[]
	var times=[]
	var stamps=[]
	var peak_calls=0
	var previous_state=game.state
	var visible_result=false
	var peak_threat=0
	var tank=get_nodes_in_group("refineries")[0]
	physics_frame.connect(mark.bind("physics"))
	RenderingServer.frame_pre_draw.connect(mark.bind("pre_draw"))
	RenderingServer.frame_post_draw.connect(mark.bind("post_draw"))
	var events=root.get_node("EventBus")
	events.effect.connect(watch_effect)
	events.explosion_scored.connect(watch_score)
	events.building_fell.connect(watch_fall)
	start=Time.get_ticks_usec()
	shot_started=start
	begin_frame=Engine.get_physics_frames()
	var last=start
	tank.damage(260)
	while last-start<4000000:
		await process_frame
		var now=Time.get_ticks_usec()
		if now-last>30000:
			diagnostics.append("TEST slow frame at %.2f ms cost %.2f ms state %s score %d timings %s" % [
				(last-start)*.001, (now-last)*.001, game.state, ledger.current_usd, timing])
		timing.clear()
		shot_started=now
		if previous_state!=game.state or visible_result!=game.get_node("HUD").overlay.visible:
			previous_state=game.state
			visible_result=game.get_node("HUD").overlay.visible
			diagnostics.append("TEST score %d state %s result %s after %.2f ms" % [
				ledger.current_usd, game.state, visible_result, (now-start)*.001])
		peak_threat=maxi(peak_threat,director.patrols().size())
		times.append((now-last)*.001)
		stamps.append(now-start)
		last=now
		peak_calls=maxi(peak_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	shot_started=0
	for info in diagnostics: print(info)
	var left=0
	var minimum=9999
	for i in stamps.size():
		if stamps[i]<1000000: continue
		while stamps[i]-stamps[left]>=1000000: left+=1
		minimum=mini(minimum,i-left+1)
	var average=times.size()*1e6/(last-start)
	times.sort()
	var chain=ignitions.size()==3 and flashes[0]>=14 and flashes[2]<=31 and ignitions[2]<600 and ledger.explosion_usd==19500000
	var ok=chain and pixels==Vector2(1920,1080) and is_equal_approx(scale,1.) and count==12 and tier==0 and average>=60 and minimum>=60
	print("TEST peak police ",peak_threat," final score ",ledger.current_usd)
	print("TEST ignitions ms ",ignitions," physics ticks ",flashes," explosion USD ",ledger.explosion_usd)
	print("TEST harbor frames %d avg %.2f fps min_1s %d frame_p95 %.2f ms p99 %.2f ms max %.2f ms peak_calls %d"%[times.size(),average,minimum,times[int(times.size()*.95)],times[int(times.size()*.99)],times.max(),peak_calls])
	print("PASS Harbor" if ok else "FAIL Harbor")
	game.free()
	root.get_node("AudioManager").broadcast(false)
	if FileAccess.file_exists(settings.progress_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.progress_path))
	await create_timer(.27).timeout
	quit(0 if ok else 1)
