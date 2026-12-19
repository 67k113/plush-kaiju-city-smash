extends "res://tests/runner.gd"

# Drive the real player through the input map. Never write position, HP, or score.
func _initialize():
	run(["round_trip"])

func tap(action):
	var e = InputMap.action_get_events(action)[0].duplicate()
	e.device = 0
	e.pressed = true
	Input.parse_input_event(e)
	var up = e.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func walk(axis):
	for action in ["move_forward","move_back","move_left","move_right"]:
		Input.action_release(action)
	if axis.length()>0:
		Input.action_press("move_right" if axis.x>0 else "move_left",absf(axis.x))
		Input.action_press("move_back" if axis.z>0 else "move_forward",absf(axis.z))

func round_trip():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var mode = "mixed" if OS.get_cmdline_user_args().has("mixed") else "rush"
	game.rng.seed = 731 if mode=="mixed" else 91
	var p = game.get_node("Kaiju")
	var rig = game.get_node("Rig")
	var director = game.get_node("Security")
	var peak = 0
	var escaped = false
	var elapsed = 0.0
	var progress = 0
	var prior = -1
	var last_slam = 0.0
	var started = Time.get_ticks_msec()
	var bus = root.get_node("EventBus")
	bus.collapsed.connect(func(pos,_dir): print("TEST collapse ",(Time.get_ticks_msec()-started)/1000.0," ",pos," USD ",game.get_node("Score").current_usd))
	while elapsed<245 and game.state==game.State.PLAYING:
		await physics_frame
		if paused:
			print("TEST focus lost, resume via Escape")
			tap("pause_menu")
			continue
		elapsed += p.get_physics_process_delta_time()
		peak = maxi(peak,get_nodes_in_group("security").size())
		if elapsed>progress:
			print("TEST ",mode," time ",game.clock_text()," HP ",int(p.hp)," USD ",game.get_node("Score").current_usd)
			progress += 15
		if director.wanted_star!=prior:
			prior = director.wanted_star
			print("TEST round ",snappedf(elapsed,0.1),"s star ",prior," HP ",int(p.hp))
		if p.active_harpoons and p.rope.charges and not p.rope.active:
			tap("gadget_rope")
			escaped = true
		var offset = Vector3.ONE*1000
		for b in get_nodes_in_group("buildings"):
			var v = (b.position-p.position).slide(Vector3.UP)
			if v.length()<offset.length():
				offset = v
		if offset.length()<35 and p.is_on_floor() and p.cooldown<=0 and not p.active_harpoons:
			if mode=="mixed" and (elapsed-last_slam<5.0 or offset.length()>31):
				tap("attack_primary")
			else:
				tap("jump")
				last_slam = elapsed
		elif not p.is_on_floor() and p.velocity.y>0 and p.position.y>(21 if mode=="mixed" else 4) and not p.diving:
			tap("attack_heavy")
		elif p.is_on_floor() and p.active_harpoons and p.cooldown<=0:
			tap("attack_heavy")
		walk(offset.normalized().rotated(Vector3.UP,-rig.rotation.y))
	walk(Vector3.ZERO)
	print("TEST wall ",(Time.get_ticks_msec()-started)/1000.0,"s round ",snappedf(elapsed,0.1),"s USD ",game.get_node("Score").current_usd," HP ",int(p.hp)," peak ",peak," used_escape ",escaped)
	print("TEST timings ",mode," first_ms ",game.first_ms," stars_ms ",game.star_ms," finish_ms ",game.finish_ms)
	check(game.state==game.State.STAGE_CLEARED and peak>0,"input-only victory")
	check(game.first_ms>0 and game.first_ms<=15000,"PV-03 automated opening")
	check(game.finish_ms>=150000 and game.finish_ms<=210000,"PV-04 duration")
	check(game.star_ms[0]>=30000 and game.star_ms[0]<=40000,"PV-04 first star")
	check(director.wanted_star==3,"all tiers")
	game.free()
	return true
