extends SceneTree

const BASE = "res://assets/models/"
var stage = Node3D.new()
var cam = Camera3D.new()

func _initialize():
	await process_frame
	root.add_child(stage)
	var world = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.environment.background_color = Color("283244")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("fff7ef")
	world.environment.ambient_light_energy = 0.38
	stage.add_child(world)
	for i in 2:
		var light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-42,145 if i==0 else -30,0)
		light.light_energy = 1.05 if i==0 else 0.6
		stage.add_child(light)
	stage.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 90
	cam.position = Vector3(0,35,-160)
	cam.look_at(Vector3.UP*35)
	var path = "kaiju/plush_platypus_kaiju"
	for i in 3:
		var doll = show_model(path,Vector3((i-1)*51,0,0),[0,PI/2,-0.57][i],1)
		var animator = doll.find_children("*","AnimationPlayer",true,false)[0]
		print(animator.get_animation_list())
		animator.play("Idle")
		animator.seek(0.0,true)
		animator.pause()
	await shot("character")
	cam.position = Vector3(0,90,-170)
	cam.look_at(Vector3.UP*33)
	var paths = ["buildings/glass_tower_35f","buildings/brick_shop_12f","buildings/market_5f","buildings/ruin_mound"]
	for i in 4:
		show_model(paths[i],Vector3(60-39*i,0,0),-0.45,[0.52,1.12,1.55,1.05][i])
	await shot("buildings")
	cam.size = 98
	cam.position = Vector3(0,148,-160)
	cam.look_at(Vector3.UP*30)
	paths = ["fuel_tanker","water_cannon_truck","harpoon_winch_truck","sam_missile_truck","taxi","sedan"]
	for i in 6:
		show_model("vehicles/"+paths[i],Vector3(52-(i%3)*52,0,-5 if i<3 else 66),-0.9,[3.3,4,4,4,7,7][i])
	await shot("vehicles")
	cam.size = 90
	paths = ["grapple_claw","cotton_bale","wrecking_ball","capture_net"]
	for i in 4:
		show_model("gadgets/"+paths[i],Vector3(60-i*40,14,0),-0.48,[3.5,2.1,3.15,0.69][i])
	await shot("gadgets")
	print("PASS 4 preview sheets")
	quit()

func show_model(path,pos,yaw,factor):
	var item = load(BASE+path+".glb").instantiate()
	stage.add_child(item)
	item.position = pos
	item.rotation.y = yaw
	item.scale *= factor
	item.add_to_group("preview")
	return item

func shot(label):
	await process_frame
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	frame.resize(1024,576)
	frame.save_png("res://.verify/"+label+".png")
	for item in get_nodes_in_group("preview"):
		item.free()
