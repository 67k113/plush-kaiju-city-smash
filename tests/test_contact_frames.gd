extends "res://tests/runner.gd"

# Observe the frame *after* the gameplay and AnimationPlayer callbacks.
# Event ticks come from the gameplay properties and signals, independently
# of the timestamps recorded by the animation player.
class Watch extends Node:
	var p
	var rig
	var truck
	var launches := {}
	var poses := {}
	var ring_seen:=false
	func _physics_process(_delta):
		var tick:=Engine.get_physics_frames()
		if is_instance_valid(truck) and truck.mode==truck.Mode.MOVING and not launches.has("Throw"):
			launches.Throw=tick
		if p.rope.active and not launches.has("Latch"): launches.Latch=tick
		if p.rope.impact_point!=null and not launches.has("Swing"): launches.Swing=tick
		for clip in p.sampled_at:
			if p.sampled_at[clip]==tick:
				poses[clip]=[tick,p.animator.assigned_animation,p.animator.current_animation_position]
		if rig.view_mode==rig.View.IMPACT:
			var graphics=rig.get_parent().get_node("HUD").graphics
			if graphics.world_point!=null and graphics.strike_age>=0.: ring_seen=true

var game
var p
var rig
var hud
var watch: Watch
var fx
var sound
var dust:=[]

func _initialize():
	run(["strikes","release","rope","landing","motors"])

func particles(kind,_at):
	if kind=="dust": dust.append(Engine.get_physics_frames())

func start():
	fx=root.get_node("HitFeedback")
	sound=root.get_node("AudioManager")
	fx.reset()
	sound.reset()
	game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	p=game.get_node("Kaiju")
	hud=game.get_node("HUD")
	rig=game.get_node("Rig")
	watch=Watch.new()
	watch.p=p
	watch.rig=rig
	watch.process_physics_priority=900
	game.add_child(watch)
	dust.clear()
	root.get_node("EventBus").effect.connect(particles)
	await ticks(5)

func finish():
	root.get_node("EventBus").effect.disconnect(particles)
	game.free()
	fx.reset()
	sound.reset()

func ticks(n: int):
	for i in n: await physics_frame

func button(action,down):
	var event=InputMap.action_get_events(action)[0].duplicate()
	event.device=0
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func match_frame(tag: String, frame: int, expected: float):
	var sample=watch.poses.get(tag,[-500,"",-9.])
	var gap=absi(frame-sample[0])
	var diff=absf(sample[2]-expected)*Engine.physics_ticks_per_second
	print("TEST event ",tag," physics ",frame," pose ",sample[0]," clip ",sample[1]," sample error (ticks) ",snappedf(diff,.001))
	check(sample[1]==tag and gap<=1 and diff<=1.01,tag+" contact ±1 physics tick")

func strikes():
	await start()
	check(not hud.marker.visible and not p.punch_range.visible,"no passive crosshair")
	for style in 4:
		p.position=Vector3(37,.1,3)
		p.rotation.y=0.
		if style==0: await ticks(4)
		var tower=get_nodes_in_group("buildings").filter(func(b):return b.position==Vector3(37,0,-34))[0]
		# Keep the same facade standing through all four independent contacts.
		tower.hp.fill(4000)
		p.combo=mini(style,2)
		sound.reset()
		p.strike(style==3)
		hud.update_targets(p)
		check(p.punch_range.visible,"reach on grounded wind-up")
		check(sound.last_played.has("swish") and not sound.last_played.has("punch"),"anticipation sound only")
		var before=tower.hp.duplicate()
		var changed:=-1
		for i in 28:
			await physics_frame
			if before!=tower.hp:
				changed=Engine.get_physics_frames()-1
				break
		var kind="punch" if style<2 else "crush"
		var cue=sound.last_played.get(kind,-1000)
		var pose=watch.poses.get("Contact",[-400,"",-5.])
		var expected=load("res://scenes/kaiju/attack_motion.gd").CONTACT[style]
		print("TEST blow ",style+1," impact ",changed," pose ",pose[0]," cue ",cue," seconds ",pose[2])
		check(changed>0 and abs(changed-cue)<=1 and abs(pose[0]-changed)<=1,"TC-13 impact sound ±1")
		check(absf(pose[2]-expected)*Engine.physics_ticks_per_second<=1.01,"contact pose time")
		check(p.landed_blow and fx.deadline>0,"hitstop only on connection")
		await ticks(52)
	p.position=Vector3(0,.1,66)
	p.rotation.y=0.
	await ticks(5)
	for sweep in [false,true]:
		sound.reset()
		p.strike(sweep)
		await ticks(22)
		check(not p.landed_blow and fx.deadline==0 and Engine.time_scale==1.,"TC-14 miss has no stop")
		check(sound.last_played.keys()==["swish"],"TC-14 miss swish only")
	finish()
	return true

func release():
	await start()
	button("interact_grab",true)
	button("interact_grab",false)
	await ticks(4)
	check(p.held!=null,"grab at spawn")
	if not p.held:
		finish()
		return false
	watch.truck=p.held
	button("attack_primary",true)
	await ticks(5)
	rig.rotation=Vector3(.09,1.31,0)
	await ticks(23)
	hud.update_targets(p)
	check(hud.marker.visible and hud.graphics.world_point!=null and watch.truck.will_hit,"truck contact ring")
	check(not p.pivot.visible and not watch.truck.visual.visible,"sight clear")
	button("attack_primary",false)
	await ticks(2)
	match_frame("Throw",watch.launches.get("Throw",-100),6./30.)
	check(rig.view_mode==rig.View.TRUCK and not p.held,"throw camera follows on release")
	var returned:=false
	for i in 245:
		await physics_frame
		if rig.view_mode==rig.View.RETURN:
			returned=true
			break
	check(watch.ring_seen and returned,"truck actual contact ring and release blend")
	check(is_equal_approx(rig.return_time,.74) and is_equal_approx(rig.TRUCK_EASE_OUT,.15),"extra truck blend")
	finish()
	return true

func rope():
	await start()
	p.position=Vector3(-37,.1,8)
	rig.rotation=Vector3(.76,.02,0.)
	button("gadget_rope",true)
	await ticks(5)
	hud._process(0.)
	check(hud.graphics.charge_hold>0. and hud.graphics.charge_hold<1. and not p.hook_aim,"short Q fills hold arc")
	var previous:=0.
	for i in 8:
		previous=p.hook_time
		await physics_frame
		if p.hook_aim: break
	hud._process(0.)
	print("TEST Q transition ",previous," -> ",p.hook_time)
	check(hud.graphics.charge_hold==1. and p.hook_aim and previous<.12 and p.hook_time>=.12 and p.hook_time<.12+1./Engine.physics_ticks_per_second,"Q first tick at 120ms")
	await ticks(25)
	hud.update_targets(p)
	check(hud.graphics.world_point!=null and hud.marker.visible,"valid hook landing point")
	button("gadget_rope",false)
	await ticks(2)
	match_frame("Swing",watch.launches.get("Latch",-100),0.)
	for i in 88:
		await physics_frame
		if watch.launches.has("Swing"): break
	match_frame("Swing",watch.launches.get("Swing",-100),7./30.)
	await ticks(9)
	check(watch.ring_seen and not hud.marker.visible and not p.rope.active,"impact ring distinct from crosshair")
	check(fx.rumble_level==fx.RUMBLE.hook.y,"hook feedback at collision")
	finish()
	return true

func landing():
	await start()
	p.position=Vector3(0,15.,65.)
	p.velocity=Vector3.ZERO
	for i in 110:
		await physics_frame
		if not dust.is_empty(): break
	match_frame("Land",dust[0] if dust else -1,0.)
	await ticks(34)
	p.position=Vector3(0,33.,65.)
	p.velocity=Vector3.ZERO
	dust.clear()
	await ticks(2)
	p.buffer.push("attack_heavy")
	for i in 72:
		await physics_frame
		if not dust.is_empty(): break
	match_frame("Belly",dust[0] if dust else -1,9./30.)
	check(fx.rumble_level>=fx.RUMBLE.slam.y and p.recovery_after_slam,"landing impulse and compression")
	for i in 80:
		await physics_frame
		if p.animator.assigned_animation=="Land": break
	check(p.animator.assigned_animation=="Land" and not p.recovery_after_slam,"slam recovers into Land")
	var now:=Engine.get_physics_frames()
	p.missile_hit()
	await ticks(2)
	match_frame("Flinch",now,0.)
	check(p.stun>0. and p.animator.assigned_animation=="Flinch","missile recoil during stun")
	finish()
	return true

func motors():
	fx.reset()
	var previous:=Vector3.ZERO
	for action in ["hook","slam","collapse"]:
		var unit: Vector3=fx.RUMBLE[action]
		check(unit.x>previous.x and unit.y>previous.y and unit.z>previous.z,"graded rumble "+action)
		fx.rumble(action)
		check(fx.rumble_level==unit.y,"mixer promotes "+action)
		previous=unit
	fx.rumble("hook")
	check(fx.rumble_level==fx.RUMBLE.collapse.y,"no clipping concurrent collapse")
	print("TEST connected controllers ",Input.get_connected_joypads())
	fx.reset()
	return true
