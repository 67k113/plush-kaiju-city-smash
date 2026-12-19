extends "res://tests/play_round.gd"

# Optional real-time rendering evidence. Record only the Godot viewport and Master bus.
const FPS = 24
const SECONDS = 64
const OUTPUT = "res://.verify/footage/"
var start := 0
var frame := 0

func _initialize():
	run(["record"])

func record():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p = game.get_node("Kaiju")
	var rig = game.get_node("Rig")
	game.rng.seed = 731
	game.ball_rng.seed = 91
	await create_timer(0.65,true,false,true).timeout
	var recorder = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,recorder)
	recorder.set_recording_active(true)
	start = Time.get_ticks_msec()
	RenderingServer.frame_post_draw.connect(snapshot)
	var used = false
	while frame<FPS*SECONDS:
		await physics_frame
		if paused:
			tap("pause_menu")
			continue
		var t = (Time.get_ticks_msec()-start)/1000.0
		if t<1.2 or p.finished:
			continue
		var offset = Vector3.ONE*1000
		for b in get_nodes_in_group("buildings"):
			var delta = (b.position-p.position).slide(Vector3.UP)
			if delta.length()<offset.length():
				offset = delta
		if game.first_ms<0:
			tap("attack_primary")
			continue
		if not used and not p.ball.stocked and t<9 and not get_nodes_in_group("ball_pickups").is_empty():
			offset = (get_first_node_in_group("ball_pickups").position-p.position).slide(Vector3.UP)
		elif p.ball.stocked and p.ball.remaining==0 and offset.length()<40:
			tap("gadget_use")
			used = true
		elif p.active_harpoons and p.rope.charges and not p.rope.active:
			tap("gadget_rope")
		elif offset.length()<35 and p.is_on_floor() and p.cooldown<=0:
			tap("jump" if int(t)%5<2 else "attack_primary")
		elif not p.is_on_floor() and p.velocity.y>0 and p.position.y>15 and not p.diving:
			tap("attack_heavy")
		walk(offset.normalized().rotated(Vector3.UP,-rig.rotation.y))
	RenderingServer.frame_post_draw.disconnect(snapshot)
	walk(Vector3.ZERO)
	recorder.set_recording_active(false)
	var wav = recorder.get_recording()
	AudioServer.remove_bus_effect(0,0)
	check(wav!=null and wav.save_to_wav(OUTPUT+"master.wav")==OK,"master recorded")
	print("TEST frames ",frame," elapsed_ms ",Time.get_ticks_msec()-start," ball ",used," USD ",game.get_node("Score").current_usd)
	check(frame==FPS*SECONDS and used and game.first_ms>0,"real-time recording")
	game.free()
	return true

func snapshot():
	var current = mini(FPS*SECONDS,1+int((Time.get_ticks_msec()-start)*FPS/1000))
	if current<=frame:
		return
	var img = root.get_texture().get_image()
	var data = img.save_jpg_to_buffer(0.91)
	while frame<current:
		var out = FileAccess.open(OUTPUT+"%05d.jpg"%frame,FileAccess.WRITE)
		out.store_buffer(data)
		out.close()
		frame += 1
	if current%(FPS*10)==0:
		print("TEST captured ",frame," frames")
