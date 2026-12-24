extends "res://tests/runner.gd"

# Unscripted physics, no teleports, HP/score changes or skipped tutorials.
var game
var player
var rig
var seed_id=731
var last_pos=Vector3.ZERO
var stuck=0.
var steps=[]
var thrown=false
var hook_used=false
var strikes=0
var age=0.

func _initialize():
	run(["campaign"])

func button(action,pressed):
	var e = InputMap.action_get_events(action)[0].duplicate()
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(action):
	button(action,true)
	button(action,false)

func walk(v):
	var axis=v.normalized().rotated(Vector3.UP,-rig.rotation.y)
	for action in ["move_forward","move_back","move_left","move_right"]:
		Input.action_release(action)
	if axis.length()>0:
		Input.action_press("move_right" if axis.x>0 else "move_left",absf(axis.x))
		Input.action_press("move_back" if axis.z>0 else "move_forward",absf(axis.z))

func campaign():
	var flags=OS.get_cmdline_user_args()
	var settings=root.get_node("SettingsManager")
	settings.progress_path="user://qa_play_"+str(Time.get_ticks_usec())+".cfg"
	for index in [0,1]:
		if flags.has("intro") and index==1 or flags.has("harbor") and index==0: continue
		game=load("res://scenes/main/game_root.tscn").instantiate()
		game.configure(load("res://data/stages/"+("stage_00_tutorial" if index==0 else "stage_01_harbor")+".tres"))
		root.add_child(game)
		game.rng.seed=seed_id
		game.ball_rng.seed=seed_id
		player=game.get_node("Kaiju")
		rig=game.get_node("Rig")
		await drive(index)
		game.free()
		await process_frame
	if FileAccess.file_exists(settings.progress_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.progress_path))
	return true

func drive(index):
	var report=0
	var t=game.tutorial
	age=0.
	steps.clear()
	strikes=0
	thrown=false
	hook_used=false
	stuck=0
	last_pos=player.position
	var score=game.get_node("Score")
	var d=game.get_node("Security")
	var prior=0
	var start=game.time_ms.call()
	var next_decision=0.
	var action_due=0.
	var pressed_at=0.
	var target
	var step_time=0.
	var try_for_cotton=false
	while game.state==0 and age< (180 if index==0 else 360):
		await physics_frame
		if paused:
			tap("pause_menu")
			continue
		age=(game.time_ms.call()-start)/1000.
		var step=t.step if t else 6
		if step!=prior or report<=age:
			print("TEST at %.2f stage %d step %d hp %d USD %d star %d pos "%[age,index,step,player.hp,score.current_usd,d.wanted_star],player.position)
			report=age+8
		if step!=prior:
			print("TEST step ",step," at render frame ",Engine.get_frames_drawn())
			steps.append(step)
			step_time=age
			prior=step
			next_decision=0.
			stuck=0.
			try_for_cotton=step==5
		if player.rope.active: continue
		if player.active_harpoons and player.rope.charges and age>action_due:
			tap("gadget_rope")
			hook_used=true
			action_due=age+.45
			continue
		if step==4:
			walk(Vector3.ZERO)
			if not t.anchors_left() and age>action_due:
				tap("gadget_rope")
				action_due=age+.5
			continue
		if step==5 and player.ball.stocked:
			tap("gadget_use")
		if step==3 and player.held:
			walk(Vector3.ZERO)
			if not player.aiming:
				button("attack_primary",true)
				pressed_at=age
			elif age-pressed_at>.72:
				button("attack_primary",false)
				thrown=true
				action_due=age+2.
			continue
		if age>=next_decision:
			if player.position.distance_to(last_pos)<.65 and player.is_on_floor(): stuck+=.22
			else: stuck=0
			last_pos=player.position
			next_decision=age+.22
			if step==5 and try_for_cotton and age-step_time>3.: try_for_cotton=false
			target=t.objective() if step<6 else nearest()
			if step==5 and try_for_cotton and get_nodes_in_group("cotton").size(): target=get_nodes_in_group("cotton")[0]
		if step==1:
			if age-step_time>.35 and player.cooldown<=0: tap("attack_primary")
			continue
		if not is_instance_valid(target):
			walk(Vector3.ZERO)
			continue
		var v=(target.global_position-player.global_position).slide(Vector3.UP)
		var dist=v.length()
		if step==3 and player.nearest_tanker() and age>action_due:
			tap("interact_grab")
			walk(Vector3.ZERO)
			continue
		if step==6 and player.ball.stocked and player.ball.remaining<=0 and dist<32: tap("gadget_use")
		if step==3 and age<action_due:
			walk(Vector3.ZERO)
			continue
		if not player.is_on_floor() and player.velocity.y>0 and player.position.y>41.5 and not player.diving:
			tap("attack_heavy")
		if step in [2,6] and dist<=35 and player.is_on_floor() and player.cooldown<=0:
			if player.active_harpoons or target.is_in_group("facilities"): tap("attack_heavy")
			elif step==2 or (target.is_in_group("buildings") and target.reinforced and strikes%3==0):
				tap("jump")
			else: tap("attack_primary")
			strikes+=1
		if stuck>1.5 and dist>35 and player.cooldown<=0:
			tap("jump")
			stuck=0
		walk(v)
	walk(Vector3.ZERO)
	print("TEST final stage ",index," HUD ms ",game.finish_ms," rank ",game.rank," HP ",player.hp," USD ",score.current_usd," steps ",steps," thrown ",thrown," escape ",hook_used)
	check(game.state==game.State.STAGE_CLEARED,"campaign win "+str(index))
	if index==0:
		check(steps==[1,2,3,4,5,6],"six steps")
		check(thrown and hook_used and t.ball_used,"throw, escape and ball through input")
	else: check(d.finale_sent,"final alarm")

func nearest():
	var best
	var min_dist=INF
	for b in get_nodes_in_group("buildings")+get_nodes_in_group("facilities"):
		var dist=(b.position-player.position).slide(Vector3.UP).length()
		if b.is_in_group("buildings") and b.dropped and b.remaining()<4: dist+=100
		if dist<min_dist:
			min_dist=dist
			best=b
	return best
