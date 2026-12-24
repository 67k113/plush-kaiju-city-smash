extends "res://tests/play_campaign.gd"

# Optional Movie Maker run. Navigate through the production menus and drive
# the actual player. All step transitions, attacks and bills come from gameplay.
func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func take(label,frames):
	print("SHOT ",label," ",Engine.get_frames_drawn())
	for i in frames: await process_frame

# Rendered frames can take longer than their playback time. Use the capture
# frame clock for the on-screen stopwatch and hit stops in Movie Maker only.
func movie_us():
	return roundi(Engine.get_process_frames()*1000000./30.)

func movie_ms():
	return roundi(movie_us()/1000.)

func campaign():
	root.borderless=true
	root.size=Vector2i(1920,1080)
	if OS.get_cmdline_user_args().has("film30"):
		root.get_node("HitFeedback").clock=movie_us
		node_added.connect(func(node):
			if node is Node3D and node.has_method("reset_clock"):
				node.time_ms=movie_ms)
	var preferences=root.get_node("SettingsManager")
	preferences.progress_path="user://qa_movie_"+str(Time.get_ticks_usec())+".cfg"
	preferences.settings_path=preferences.progress_path+".options"
	preferences.load_files()
	var app=load("res://scenes/main/app_shell.tscn").instantiate()
	root.add_child(app)
	await take("title",101)
	key(KEY_DOWN)
	await take("choose",6)
	key(KEY_ENTER)
	await take("map",78)
	key(KEY_ENTER)
	await take("opening",50)
	game=app.game
	if paused: key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	await take("pause",33)
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await take("preferences",54)
	key(KEY_ESCAPE)
	await take("pause2",7)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await take("guide",67)
	key(KEY_ESCAPE)
	await take("pause3",8)
	if paused: key(KEY_ESCAPE)
	await take("resume",35)
	for index in 2:
		game=app.game
		check(game and game.stage.id==index,"live scene "+str(index))
		player=game.get_node("Kaiju")
		rig=game.get_node("Rig")
		game.rng.seed=seed_id
		game.ball_rng.seed=seed_id
		if paused: key(KEY_ESCAPE)
		await take("play"+str(index),1)
		await drive(index)
		await take("settle"+str(index),141)
		if game.state!=game.State.STAGE_CLEARED: break
		if index==0:
			key(KEY_ENTER)
			await take("port",58)
		else:
			key(KEY_RIGHT)
			await take("return",6)
			key(KEY_ENTER)
			await take("earned",85)
	app.free()
	if FileAccess.file_exists(preferences.progress_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(preferences.progress_path))
	return true
