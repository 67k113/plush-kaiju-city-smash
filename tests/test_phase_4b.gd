extends "res://tests/runner.gd"

const ROOT = "res://assets/models/"
const HERO = "kaiju/plush_platypus_kaiju"
const FLOORS = {"glass_tower_35f":[6,135],"brick_shop_12f":[4,46],"market_5f":[4,24]}

func _initialize():
	run(["models","gameplay"])

func inspect_asset(path,low,high):
	var item = load(ROOT+path+".glb").instantiate()
	var count = 0
	for mesh in item.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			count += mesh.mesh.surface_get_array_index_len(i)/3
			check(mesh.get_active_material(i)!=null,path+" material")
	for node in item.find_children("*","Node3D",true,false):
		check(node.scale.is_equal_approx(Vector3.ONE),path+" unit scale "+str(node.name))
	check(count>=low and count<=high,path+" triangles "+str(count))
	check(item.find_children("*","CollisionObject3D",true,false).is_empty(),path+" no physics overrides")
	print("TEST model ",path," tris ",count)
	return item

func models():
	var hero = inspect_asset(HERO,12000,20000)
	root.add_child(hero)
	var rig = hero.find_children("*","Skeleton3D",true,false)[0]
	var animator = hero.find_children("*","AnimationPlayer",true,false)[0]
	check(rig.get_bone_count()>=7,"skeleton")
	for clip in ["Idle","Walk","Punch1","Punch2","Punch3","Grab","Throw","Belly","Swing","Cheer","Sit"]:
		check(animator.has_animation(clip),clip)
		animator.play(clip)
		animator.seek(0,true)
		var before = []
		for i in rig.get_bone_count():
			before.append(rig.get_bone_pose(i))
		animator.seek(animator.current_animation_length*0.32,true)
		var moved = false
		for i in rig.get_bone_count():
			if not rig.get_bone_pose(i).is_equal_approx(before[i]):
				moved = true
		check(moved,clip+" changes pose")
	hero.free()
	for id in FLOORS:
		var tower = id=="glass_tower_35f"
		var b = inspect_asset("buildings/"+id,6000 if tower else 4000,10000 if tower else 7000)
		check(b.has_node("CurtainGlass") and b.get_node("RoofAnchor").position.y==FLOORS[id][1],id+" roof")
		for i in FLOORS[id][0]:
			check(b.has_node("Pillar_%02d"%(i+1)),id+" pillar")
		for i in 4:
			check(b.get_node("FloorChunk_%d"%i).get_child_count()==3,id+" fragments")
		b.free()
	inspect_asset("buildings/ruin_mound",3500,5000).free()
	for id in ["fuel_tanker","taxi","sedan","water_cannon_truck","harpoon_winch_truck","sam_missile_truck"]:
		var car = inspect_asset("vehicles/"+id,1500,7000)
		if id.ends_with("truck"):
			var mount = {"water_cannon_truck":"WaterTurret","harpoon_winch_truck":"Winch","sam_missile_truck":"Launcher"}[id]
			check(car.has_node("BeaconRed") and car.has_node("BeaconBlue") and car.has_node(mount),id+" attachment")
		car.free()
	for id in ["grapple_claw","cotton_bale","wrecking_ball","capture_net"]:
		inspect_asset("gadgets/"+id,1000,4000).free()
	return true

func gameplay():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var p = game.get_node("Kaiju")
	check(p.fleece!=null and p.fleece.get_shader_parameter("nap") is Texture2D,"plush normal")
	check(p.animator.assigned_animation=="Idle","idle")
	check(p.get_node("Capsule").shape.height==65 and p.get_node("Capsule").shape.radius==10,"capsule unchanged")
	for b in get_nodes_in_group("buildings"):
		check(b.shell.has_node("CurtainGlass"),"live facade")
		check(b.pillars[0].get_child(0).shape.size==Vector3(3,12,3),"pillar dimensions")
		check(b.chunks.size()==12 and b.chunks[0].has_node("Fracture_00"),"debris contract")
	check(p.slam.get_child(0).shape.radius==45 and get_first_node_in_group("tankers").explosion.get_child(0).shape.radius==42,"blast radii")
	p.strike(false)
	check(p.animator.assigned_animation=="Punch1","attack animation")
	await create_timer(0.15,true,false,true).timeout
	check(load("res://scripts/core/mesh_factory.gd").fallbacks==0,"no asset fallback")
	game.free()
	return true
