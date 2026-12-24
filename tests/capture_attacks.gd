extends SceneTree

const DIR = "res://.verify/attacks"
func click(button,down):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	Input.parse_input_event(e)

func _initialize():
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var feedback=root.get_node("HitFeedback")
	feedback.clock=func(): return roundi(Engine.get_process_frames()*1e6/30.)
	feedback.last=feedback.clock.call()
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	preload("res://tests/movie_clock.gd").attach(self,game,30.)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	var b
	for tower in get_nodes_in_group("buildings"):
		if tower.position==Vector3(-37,0,-39): b=tower
	p.position=Vector3(-33,.1,5)
	p.rotation.y=0
	rig.rotation=Vector3(-.15,0,0)
	var gameplay="--gameplay" in OS.get_cmdline_user_args()
	var cam
	if not gameplay:
		game.get_node("HUD").hide()
		for label in game.find_children("*","Label3D",true,false): label.hide()
		rig.process_mode=Node.PROCESS_MODE_DISABLED
		cam=Camera3D.new()
		root.add_child(cam)
		cam.make_current()
		cam.fov=61
	var actions=[]
	var last=-1
	for i in range(-15,165):
		var arc=smoothstep(0.,160.,float(i))
		if cam:
			if "--low" in OS.get_cmdline_user_args():
				cam.position=Vector3(-108,16,-13).lerp(Vector3(-103,22,4),arc)
			else:
				cam.position=Vector3(38,25,4).lerp(Vector3(40,33,24),arc)
			cam.look_at(Vector3(-33,32,-7))
			var kick=feedback.punch_offset()
			cam.h_offset=kick.x
			cam.v_offset=kick.y
		if i==12: click(MOUSE_BUTTON_LEFT,true)
		if i==62: click(MOUSE_BUTTON_LEFT,false)
		if i==98:
			rig.rotation.x=.055
			click(MOUSE_BUTTON_RIGHT,true)
		if i==100: click(MOUSE_BUTTON_RIGHT,false)
		await RenderingServer.frame_post_draw
		if p.pending_style!=last:
			print("TEST frame ",i," style ",p.pending_style," hit ",p.landed_blow," hp ",b.hp[3]," ",b.hp[7])
			if p.pending_style>=0: actions.append(p.pending_style)
			last=p.pending_style
		if i>=0 and not "--movie" in OS.get_cmdline_user_args():
			var img=root.get_texture().get_image()
			if img.save_jpg(DIR+"/%03d.jpg"%i,.95)!=OK:
				quit(1)
				return
	var ok=actions==[0,1,2,3] and b.hp[3]==0 and b.hp[7]==60
	print("PASS player attacks" if ok else "FAIL player attacks")
	game.free()
	await process_frame
	quit(0 if ok else 1)
