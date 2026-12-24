extends Node3D

enum State { PLAYING, STAGE_CLEARED, CAPTURED }
signal leave_stage
signal next_stage
var stage = preload("res://data/stages/free_demo.tres")
var tutorial
var cause := ""
var rank := ""
var final_hp := 0.
const TRAINER = preload("res://scenes/tutorial/tutorial_director.gd")
const PLAYER = preload("res://scenes/kaiju/plush_kaiju.tscn")
const RIG = preload("res://scenes/kaiju/kaiju_camera_rig.tscn")
const DIRECTOR = preload("res://scenes/security/security_director.gd")
const PICKUP = preload("res://scenes/gadgets/gadget_pickup.tscn")
var state := State.PLAYING
var ball_rng := RandomNumberGenerator.new()
var rng := RandomNumberGenerator.new()
var ending := 0.0
var restarting := false
var quality = preload("res://scenes/main/render_quality.gd").new()
var trial: FileAccess
var time_ms: Callable = Time.get_ticks_msec
var started_ms := 0
var pause_ms := 0
var first_ms := -1
var finish_ms := -1
var star_ms := [-1,-1,-1]

# Configure before entering the scene tree so the wrong arena never builds.
func configure(profile):
	stage = profile
	if $CBD.scene_file_path!=stage.arena_scene.resource_path:
		$CBD.free()
		var arena=stage.arena_scene.instantiate()
		arena.name="CBD"
		add_child(arena)
		move_child(arena,get_node("Kaiju").get_index())
	setup_player($Kaiju)
	$CBD.easy_front = stage.id>=0

func setup_player(player):
	player.position = stage.spawn
	player.rotation.y = stage.facing
	player.coastal = stage.coastal
	player.limit = stage.limit
	player.slide_limit = stage.slide

func prepare_round():
	$Score.police_cap = stage.police_cap
	cause = ""
	rank = ""
	if stage.id>=0:
		$Rig.rotation.y = .55 if stage.is_tutorial else stage.facing
	if stage.is_tutorial:
		tutorial = TRAINER.new()
		tutorial.name="TutorialDirector"
		tutorial.process_mode=PROCESS_MODE_PAUSABLE
		add_child(tutorial)
	$HUD.prepare_stage()

func elapsed_ms():
	if finish_ms>=0:
		return finish_ms
	return (pause_ms if pause_ms else time_ms.call())-started_ms

func clock_text():
	var seconds = elapsed_ms()/1000
	return "%02d:%02d"%[seconds/60,seconds%60]

func record_event(event):
	if trial:
		trial.store_csv_line(PackedStringArray([str(elapsed_ms()),event,str($Score.current_usd),str(ceili($Kaiju.hp))]))
		trial.flush()

func reset_clock():
	started_ms = time_ms.call()
	pause_ms = 0
	first_ms = -1
	finish_ms = -1
	star_ms.fill(-1)

func track_score(usd,_amount):
	for i in 3:
		if star_ms[i]<0 and usd*100>=stage.thresholds[i+1]*stage.goal:
			star_ms[i] = elapsed_ms()
			record_event("star_%d"%(i+1))


func _ready():
	# Static reflection grid. Capture only the outer streets and skyline.
	# The destructible lots stay live in the facade shader and SSR.
	if stage.coastal:
		var env=$World.environment.duplicate()
		var sky=Sky.new()
		var atmosphere=ShaderMaterial.new()
		atmosphere.shader=preload("res://shaders/bay_sky.gdshader")
		atmosphere.set_shader_parameter("weather",preload("res://scenes/fx/effect_pool.gd").eddies)
		sky.sky_material=atmosphere
		env.sky=sky
		env.fog_density=.00021
		env.fog_light_color=Color("c9d6e1")
		env.fog_height_density=.00026
		env.adjustment_saturation=1.14
		$World.environment=env
	$CityReflection.add_to_group("reflection_grid")
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			if x==0 and z==0: continue
			var probe=$CityReflection.duplicate()
			probe.name="CityReflection_%d_%d"%[x+1,z+1]
			probe.position+=Vector3(x,0,z)*108.
			probe.add_to_group("reflection_grid")
			add_child(probe)
	quality.name="RenderQuality"
	add_child(quality)
	process_mode = PROCESS_MODE_ALWAYS
	process_physics_priority = 1000
	for child in get_children():
		child.process_mode = PROCESS_MODE_PAUSABLE
	$HUD.process_mode = PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().has("trial"):
		var path = "res://.verify/field-%d.csv"%int(Time.get_unix_time_from_system()*1000)
		trial = FileAccess.open(path,FileAccess.WRITE)
		if trial:
			trial.store_line("elapsed_ms,event,usd,hp")
			EventBus.trial_event.connect(record_event)
	prepare_round()
	reset_clock()
	record_event("blind_start" if $HUD.blind else "start")
	EventBus.score_changed.connect(track_score)
	EventBus.shop_ruined.connect(drop_cotton)
	EventBus.tower_collapsed.connect(drop_ball)
	EventBus.collapsed.connect(collapse_feedback)
	set_pause(false)

func collapse_feedback(_pos,_dir):
	if state==State.PLAYING:
		if first_ms<0:
			first_ms = elapsed_ms()
			record_event("first_collapse")
		HitFeedback.trauma = maxf(HitFeedback.trauma,.9)
		HitFeedback.rumble("collapse")

func drop_ball(at):
	if state==State.PLAYING and ball_rng.randf()<DemoConfig.BALL.chance:
		var pickup = preload("res://scenes/gadgets/ball_pickup.gd").new()
		pickup.position = stage.drop_point(at) if stage.coastal else at
		$CBD.add_child(pickup)

func drop_cotton(at):
	if state==State.PLAYING and rng.randf()<(DemoConfig.COTTON.pity if $Kaiju.hp<stage.pity_below else stage.cotton_chance):
		var item = PICKUP.instantiate()
		item.position = stage.drop_point(at) if stage.coastal else at
		$CBD.add_child(item)

func _input(event):
	if state!=State.PLAYING: return
	if not get_tree().paused and tutorial and event.is_action_pressed("skip_tutorial"):
		tutorial.skip()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu")) and $HUD.go_back():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_menu") or (get_tree().paused and event.is_action_pressed("ui_cancel")):
		set_pause(not get_tree().paused)
		get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and DisplayServer.get_name()!="headless" and state==State.PLAYING:
		set_pause(true)

func set_pause(value):
	if value and not pause_ms:
		pause_ms = time_ms.call()
	elif not value and pause_ms:
		started_ms += time_ms.call()-pause_ms
		pause_ms = 0
	get_tree().paused = value
	$Kaiju.clear_actions()
	$HUD.pause_screen(value)
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
		if not value:
			DisplayServer.window_set_ime_active(false)

func _physics_process(delta):
	if get_tree().paused or restarting:
		return
	if state==State.PLAYING:
		resolve()
	elif ending>0:
		ending -= delta
		if ending<=0:
			$HUD.result(state==State.STAGE_CLEARED,$Score)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resolve():
	if state!=State.PLAYING:
		return
	var won = $Score.current_usd>=stage.goal and (not tutorial or tutorial.can_finish())
	var p = $Kaiju
	if not won and p.hp>0:
		return
	state = State.STAGE_CLEARED if won else State.CAPTURED
	finish_ms = elapsed_ms()
	# Credit every tank already committed to the winning blast. The other
	# fuses keep playing under the victory pose, with no duplicate payout.
	if won and stage.coastal:
		for tank in get_tree().get_nodes_in_group("refineries"):
			tank.credit()
	record_event("win" if won else "captured")
	$Score.locked = true
	final_hp = maxf(1,p.hp) if won else p.hp
	cause = "cable" if p.active_harpoons else p.last_damage
	if won:
		rank = stage.grade($Score.current_usd,finish_ms,final_hp)
		SettingsManager.record(stage.id,rank,$Score.current_usd)
	p.finished = true
	p.shield = INF
	p.clear_all_harpoons()
	p.drop_tank()
	p.rope.finish()
	p.position.y = 0
	$Security.shutdown()
	$Rig.set_process_unhandled_input(false)
	ending = 2.5
	var visual = p.get_node("VisualPivot")
	visual.position = Vector3.ZERO
	visual.rotation = Vector3.ZERO
	p.play_pose("Cheer" if won else "Sit")
	if won:
		p.hp = maxf(1,p.hp)
		var t = p.create_tween().set_loops(5)
		t.tween_property(visual,"position:y",9.0,0.25).set_trans(Tween.TRANS_SINE)
		if p.tail:
			t.parallel().tween_property(p.tail,"rotation:y",0.55,0.25)
		t.tween_property(visual,"position:y",0.0,0.25).set_trans(Tween.TRANS_SINE)
		if p.tail:
			t.parallel().tween_property(p.tail,"rotation:y",-0.55,0.25)
		for arm in p.arms:
			arm.position.y = 43
			arm.rotation.z = -signf(arm.position.x)*0.8
	else:
		p.fluff()
		p.create_tween().tween_property(visual,"scale",Vector3(1.16,0.62,1.16),0.55)
		$CBD.add_child(preload("res://scenes/security/capture_net_prop.tscn").instantiate())
		$CBD/CaptureNet.position.x = p.position.x
		$CBD/CaptureNet.position.z = p.position.z

func restart():
	if not restarting:
		restarting = true
		call_deferred("reset_round")

func reset_round():
	record_event("restart")
	HitFeedback.reset()
	AudioManager.reset()
	if tutorial:
		tutorial.free()
		tutorial = null
	for node in [$Security,$Rig,$Kaiju,$CBD]:
		node.free()
	$Score.reset()
	state = State.PLAYING
	ending = 0
	var player = PLAYER.instantiate()
	setup_player(player)
	var director = DIRECTOR.new()
	director.name = "Security"
	var rig = RIG.instantiate()
	var arena = stage.arena_scene.instantiate()
	arena.easy_front = stage.id>=0
	for node in [arena,player,rig,director]:
		node.process_mode = PROCESS_MODE_PAUSABLE
		add_child(node)
	player.rig = rig
	quality.refresh_particles()
	prepare_round()
	reset_clock()
	record_event("start")
	$HUD.reset()
	set_pause(false)
	restarting = false

func _exit_tree():
	HitFeedback.reset()
	AudioManager.reset()
