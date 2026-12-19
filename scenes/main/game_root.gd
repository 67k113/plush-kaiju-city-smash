extends Node3D

enum State { PLAYING, STAGE_CLEARED, CAPTURED }
const ARENA = preload("res://scenes/main/cbd_arena.tscn")
const PLAYER = preload("res://scenes/kaiju/plush_kaiju.tscn")
const RIG = preload("res://scenes/kaiju/kaiju_camera_rig.tscn")
const DIRECTOR = preload("res://scenes/security/security_director.gd")
const PICKUP = preload("res://scenes/gadgets/gadget_pickup.tscn")
var state := State.PLAYING
var ball_rng := RandomNumberGenerator.new()
var rng := RandomNumberGenerator.new()
var ending := 0.0
var restarting := false
var trial: FileAccess
var started_ms := 0
var pause_ms := 0
var first_ms := -1
var finish_ms := -1
var star_ms := [-1,-1,-1]

func elapsed_ms():
	if finish_ms>=0:
		return finish_ms
	return (pause_ms if pause_ms else Time.get_ticks_msec())-started_ms

func clock_text():
	var seconds = elapsed_ms()/1000
	return "%02d:%02d"%[seconds/60,seconds%60]

func record_event(event):
	if trial:
		trial.store_csv_line(PackedStringArray([str(elapsed_ms()),event,str($Score.current_usd),str(ceili($Kaiju.hp))]))
		trial.flush()

func reset_clock():
	started_ms = Time.get_ticks_msec()
	pause_ms = 0
	first_ms = -1
	finish_ms = -1
	star_ms.fill(-1)

func track_score(usd,_amount):
	for i in 3:
		if star_ms[i]<0 and usd*100>=DemoConfig.POLICE.thresholds[i+1]*DemoConfig.GOAL:
			star_ms[i] = elapsed_ms()
			record_event("star_%d"%(i+1))


func _ready():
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
		HitFeedback.hitstop(0.11,0.9)

func drop_ball(at):
	if state==State.PLAYING and ball_rng.randf()<DemoConfig.BALL.chance:
		var pickup = preload("res://scenes/gadgets/ball_pickup.gd").new()
		pickup.position = at
		$CBD.add_child(pickup)

func drop_cotton(at):
	if state==State.PLAYING and preload("res://scenes/gadgets/gadget_pickup.gd").drops($Kaiju.hp,rng):
		var item = PICKUP.instantiate()
		item.position = at
		$CBD.add_child(item)

func _input(event):
	if state==State.PLAYING and event.is_action_pressed("pause_menu"):
		set_pause(not get_tree().paused)
		get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and DisplayServer.get_name()!="headless" and state==State.PLAYING:
		set_pause(true)

func set_pause(value):
	if value and not pause_ms:
		pause_ms = Time.get_ticks_msec()
	elif not value and pause_ms:
		started_ms += Time.get_ticks_msec()-pause_ms
		pause_ms = 0
	get_tree().paused = value
	$Kaiju.clear_actions()
	$HUD.pause_panel.visible = value
	if value:
		$HUD.resume.grab_focus()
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
	var won = $Score.current_usd>=DemoConfig.GOAL
	var p = $Kaiju
	if not won and p.hp>0:
		return
	state = State.STAGE_CLEARED if won else State.CAPTURED
	finish_ms = elapsed_ms()
	record_event("win" if won else "captured")
	$Score.locked = true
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
	for node in [$Security,$Rig,$Kaiju,$CBD]:
		node.free()
	$Score.locked = false
	$Score.current_usd = 0
	$Score.security_scored_usd = 0
	state = State.PLAYING
	ending = 0
	var player = PLAYER.instantiate()
	player.position = Vector3(37,0.1,3)
	var director = DIRECTOR.new()
	director.name = "Security"
	var rig = RIG.instantiate()
	for node in [ARENA.instantiate(),player,rig,director]:
		node.process_mode = PROCESS_MODE_PAUSABLE
		add_child(node)
	player.rig = rig
	reset_clock()
	record_event("start")
	$HUD.reset()
	set_pause(false)
	restarting = false

func _exit_tree():
	HitFeedback.reset()
	AudioManager.reset()
