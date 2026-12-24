extends SceneTree

# In-engine capture rig. The street and vehicle inspection cameras are
# separate from the 72 degree, 100 m player arm used for game sequences.
var game
var player
var director
var rig
var hud
var eye: Camera3D
var options := OS.get_cmdline_user_args()
var out := "res://.verify/album/"
var frame := 0

func _initialize():
	await process_frame
	root.borderless = true
	root.size = Vector2i(1920,1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	preload('res://tests/movie_clock.gd').attach(self,game,30.)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	player=game.get_node("Kaiju")
	director=game.get_node("Security")
	rig=game.get_node("Rig")
	hud=game.get_node("HUD")
	eye=Camera3D.new()
	eye.far=1200.
	eye.near=.18
	game.add_child(eye)
	print("TEST graphics ",RenderingServer.get_video_adapter_name()," viewport ",root.size," joypads ",Input.get_connected_joypads())
	if options.has("orbit"):
		await orbit()
	elif options.has("patrol"):
		await patrol()
	elif options.has("props"):
		await props()
	elif options.has("face"):
		await face()
	elif options.has("character"):
		await character()
	else:
		await street()
	game.free()
	await process_frame
	quit()

func shoot(id):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img.get_size()==Vector2i(1920,1080))
	var err=img.save_png(out+id+".png")
	print("TEST frame ",id," ",err," markers ",hud.threats.markers.size()," camera ",root.get_camera_3d().global_position)

func settle(count:=10):
	for i in count: await process_frame

func fixed(spot: Vector3, focus: Vector3, fov: float):
	rig.set_process(false)
	rig.restore_sightline()
	rig.set_physics_process(false)
	eye.global_position=spot
	eye.fov=fov
	eye.look_at(focus)
	eye.make_current()

func patrol():
	# Equal conditions for each viewer. Simulate actual trucks in a crossfire,
	# with standard 72° arm, normal AI, collision and shot timings.
	player.position=Vector3(134,.1,134)
	player.rotation.y=PI*.25
	rig.rotation=Vector3(-.735,PI*.25,0.)
	var lanes=[Vector3(84,0,151),Vector3(119,0,175),Vector3(172,0,117),Vector3(142,0,91),Vector3(168,0,143)]
	var fleet=[]
	for i in 5:
		var truck=director.spawn([1,0,0,0,1][i],lanes[i])
		var to_lane: Vector3 = lanes[i]-player.position
		truck.rotation.y=atan2(to_lane.x,to_lane.z)
		fleet.append(truck)
	var covered := 0
	var active := 0
	var fails := 0
	var trace := []
	var origin := Engine.get_frames_drawn()
	for i in (90 if options.has("short") else 300):
		await process_frame
		if i>90: rig.rotation.y=PI*.25+sin((i-90)*.022)*.39
		if i in [2,18,48,87,156,271]: await shoot("patrol_%03d"%i)
		else: await RenderingServer.frame_post_draw
		var list=get_nodes_in_group("security")
		var marks=hud.threats.markers
		var marker_ids={}
		for m in marks: marker_ids[m.id]=m
		var positions := []
		var camera=root.get_camera_3d()
		for car in list:
			var mid: Vector2=camera.unproject_position(car.global_position+Vector3.UP*4.5)
			var id=car.get_instance_id()
			var mark=marker_ids.get(id,{"at":Vector2(-1,-1)})
			positions.append([fleet.find(car),roundi(mid.x),roundi(mid.y),roundi(mark.at.x),roundi(mark.at.y)])
			covered+=int(marker_ids.has(id))
		active+=list.size()
		if list.size()!=marker_ids.size() or covered!=active: fails+=1
		trace.append(positions)
	var file=FileAccess.open(out+"patrol_track.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"fps":30,"width":1920,"height":1080,"track":trace}))
	file.close()
	print("TEST patrol HUD ",covered,"/",active," mismatched frames ",fails," offset ",origin," frames ",trace.size())
	assert(fails==0 and active==trace.size()*5)

func props():
	hud.hide()
	player.position=Vector3(115,.1,0)
	player.hide()
	var life=get_nodes_in_group("street_life")[0]
	life.seconds=5.
	for t in life.traffic: t.progress=t.station+life.seconds*t.pace
	life._process(0.)
	life.set_process(false)
	var tank=get_nodes_in_group("tankers")[0]
	var auto=get_nodes_in_group("street").filter(func(v):return v.kind==0)[0]
	var patrol_car=director.spawn(0,Vector3(0,.1,69))
	patrol_car.set_physics_process(false)
	var lens := Vector3(65,10.,-165.)
	for i in 3:
		var car=[tank,patrol_car,auto][i]
		var angle:=deg_to_rad([-20.,0.,16.][i])
		var depth:float=lens.y-[3.75,4.5,1.4][i]-.074
		var radius:=sqrt(3600.-depth*depth)
		car.global_position=Vector3(lens.x-radius*cos(angle),.074,lens.z-radius*sin(angle))
		car.rotation.y=PI*1.17-angle
		print("TEST centre distance ",lens.distance_to(car.global_position+Vector3.UP*(lens.y-depth-.074)))
	fixed(lens,Vector3(5,3.1,-165),72.)
	await settle(36)
	await shoot("fleet_60m")
	fixed(lens,Vector3(5,3.1,-161),38.)
	await settle()
	await shoot("fleet_detail")
	fixed(Vector3(29,8,-155),Vector3(5,4,-165),56.)
	await settle()
	await shoot("patrol_detail")

func face():
	hud.hide()
	player.position=Vector3(1,.1,36)
	player.rotation.y=0.
	player.set_physics_process(false)
	player.animator.play("Idle")
	player.animator.seek(.0,true)
	player.animator.pause()
	var p=player.position+Vector3(0,50,-11)
	for angle in [46,80,100,0]:
		fixed(p+Vector3(0,2.6,-42).rotated(Vector3.UP,deg_to_rad(angle)),p,32.)
		await settle(65 if angle==46 else 14)
		await shoot("face_%d"%angle)

func orbit():
	player.position=Vector3(0,.1,-139)
	player.rotation.y=.55
	rig.rotation=Vector3(-.37,.55,0.)
	var short=options.has("short")
	var duration:=50 if short else 239
	var prev:=0.
	var wander:=0.
	for i in duration+192:
		var value:=smoothstep(0.,54.,i-duration)-smoothstep(112.,163.,i-duration)
		if value!=prev:
			rig.turn(Vector2(1.33,.07)*(value-prev))
			prev=value
		await process_frame
		if i<duration: wander=maxf(wander,player.gaze.current.length())
		if i in [duration-9,duration+38,duration+97,duration+181]:
			await shoot(["look_still","look_turn","look_side","look_return"][[duration-9,duration+38,duration+97,duration+181].find(i)])
			print("TEST arm ",rig.get_node("Arm").get_hit_length()," gaze ",player.gaze.current," marker ",hud.marker.visible)
	print("TEST idle drift ",wander," seconds ",duration/30.)
	assert(wander==0. and player.gaze.current.length()<.001 and is_equal_approx(player.rotation.y,.55))
	print("PASS input-only gaze")

func character():
	player.position=Vector3(137,.1,67)
	rig.rotation=Vector3(-.28,0.,0.)
	await settle(36)
	await shoot("chase")
	for v in [0.,.92,2.45,PI]:
		player.rotation.y=v
		await settle(17)
		await shoot("hero_%03d"%roundi(rad_to_deg(v)))

func street():
	player.position=Vector3(-120,.1,-10)
	player.hide()
	hud.hide()
	var focal := rad_to_deg(2.*atan(36./(2.*26.*16./9.)))
	var cams={
		"street_16":[Vector3(6,1.6,64),Vector3(3,5,-25)],
		"avenue_30":[Vector3(4,30,86),Vector3(18,22,-35)],
		"corner_16":[Vector3(9,1.6,9),Vector3(41,9,-26)],
		"plaza_30":[Vector3(53,30,75),Vector3(6,13,0)],
		"boulevard_16":[Vector3(66,1.6,42),Vector3(74,6,-24)],
		"roofs":[Vector3(133,100,82),Vector3(65,52,0)],
		"outer":[Vector3(108,1.6,169),Vector3(74,5,202)],
		"pedestrian":[Vector3(11.65,1.6,24.35),Vector3(4,1.14,18)],
		"crossing":[Vector3(12,1.6,24),Vector3(-15,3.4,12)],
		"signal":[Vector3(-8,1.6,-40),Vector3(5,3.9,5)],
		"bus":[Vector3(7.3,1.6,46.3),Vector3(14.49,2.25,36.34)],
		"stop":[Vector3(8.3,1.6,28.2),Vector3(14.49,2.25,36.34)],
		"streetmarket":[Vector3(-17.7,1.6,55.2),Vector3(-30,3.2,48.44)],
		"ring30":[Vector3(179,30,67),Vector3(150,21,-70)]}
	for name in cams:
		fixed(cams[name][0],cams[name][1],focal)
		await settle(90 if name=="street_16" else 22)
		await shoot(name)
	print("TEST 26mm horizontal format V FOV ",focal)
