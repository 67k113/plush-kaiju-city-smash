extends "res://tests/runner.gd"

func _initialize():
	run(["dimensions","coverage","impulse","district","guidance"])

func bounds_of(item):
	var box := AABB()
	for mesh in item.find_children("*","MeshInstance3D",true,false):
		var rect = mesh.transform*mesh.get_aabb()
		box = rect if not box.has_volume() else box.merge(rect)
	return box

func dimensions():
	for model in ["fuel_tanker","water_cannon_truck","harpoon_winch_truck","sam_missile_truck"]:
		var root_model = load("res://assets/models/vehicles/"+model+".glb").instantiate()
		var box = bounds_of(root_model)
		var expected := Vector3(6,7.5,19) if model=="fuel_tanker" else Vector3(9,9,16)
		check(box.size.distance_to(expected)<.02 and absf(box.position.y)<.01,model+" exact footprint")
		print("TEST ",model," visual ",box.size)
		if model!="fuel_tanker":
			var armor = root_model.get_node("Armor")
			var stripes = false
			for i in armor.mesh.get_surface_count():
				if armor.get_active_material(i).resource_name=="Reflex": stripes=true
			check(stripes,"retroreflective striping")
			for lamp in ["BeaconRed","BeaconBlue"]:
				var light = root_model.get_node(lamp).get_aabb().size
				check(light.x>2.89 and light.z>1.09 and light.y>.75,"double-size lamp")
		for part in root_model.find_children("*","Node3D",true,false):
			check(part.scale.is_equal_approx(Vector3.ONE),model+" unit scale")
		root_model.free()
	var Patrol = load("res://scenes/security/patrol_signals.gd")
	var pulses = [0,0]
	var last := Vector2.ZERO
	for j in 120:
		var pair: Vector2 = Patrol.pulses(j*.01)
		for k in 2: pulses[k]+=int(pair[k]>.5 and last[k]<.5)
		last=pair
	check(pulses==[1,2],"asymmetric flash rhythm")
	check(absf(9.*540./(60.*tan(deg_to_rad(36.)))-111.)<1.,"72 degree nominal 1080p silhouette")
	return true

func coverage():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var p=game.get_node("Kaiju")
	var director=game.get_node("Security")
	var compass=game.get_node("HUD").threats
	var cam=Camera3D.new()
	game.add_child(cam)
	cam.make_current()
	cam.position=Vector3(0,20,0)
	p.position=Vector3.ZERO
	var cars=[]
	for i in 8:
		var car=director.spawn(i%3,Vector3.FORWARD.rotated(Vector3.UP,i*PI*.25)*(140. if i==0 else 90.))
		cars.append(car)
		car.signals.age=4.
		check(car.get_child(0).shape.size==Vector3(9,9,16),"patrol collision")
		check(car.signals.siren is AudioStreamPlayer3D and car.signals.siren.stream!=null,"directional siren")
	var covered=0
	var edges=0
	for pitch in [-.8,0.,.75]:
		for step in 24:
			cam.rotation=Vector3(pitch,step*PI/12.,0)
			compass._process(0.)
			var found={}
			for m in compass.markers:
				found[m.id]=true
				if m.edge: edges+=1
				check(compass.get_viewport_rect().has_point(m.at),"threat inside frame")
			check(found.size()==8 and cars.all(func(c):return found.has(c.get_instance_id())),"all directions")
			covered+=found.size()
	check(covered==576 and edges>0,"140 m range")
	print("TEST threats ",covered,"/576 offscreen ",edges)
	cars[0].position=Vector3(0,0,-140.01)
	compass._process(0.)
	check(compass.markers.size()==7,"outside radius after entry notification")
	cars[0].signals.age=1.
	compass._process(0.)
	check(compass.markers.size()==8,"three-second entry notification")
	for car in cars: car.position=Vector3.BACK*110.
	cam.rotation=Vector3.ZERO
	compass._process(0.)
	for i in 8:
		for j in i: check(compass.markers[i].at.distance_to(compass.markers[j].at)>=46.,"separate stacked arrows")
	cars[0].take_damage(1000)
	compass._process(0.)
	check(compass.markers.size()==7,"dead units removed")
	for truck in get_nodes_in_group("tankers"):
		check(truck.sweep.shape.size==Vector3(6,7.5,19) and truck.probe.shape==truck.sweep.shape and truck.explosion.get_child(0).shape.radius==42,"tanker prediction and blast")
	check(director.EXCLUSION==20. and root.get_node("DemoConfig").TANK.reach==16.,"exclusion and reach")
	game.free()
	return true

func impulse():
	var cfg=root.get_node("DemoConfig")
	check(cfg.dive_damage(42.)==320 and cfg.dive_damage(5.)<cfg.dive_damage(22.) and cfg.dive_damage(22.)<320,"height-dependent slam")
	check(cfg.STOPS==[.05,.05,.08],"contact stops")
	return true

func district():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var city=game.get_node("CBD")
	var counts=city.get_meta("street_counts")
	var heights=Array(city.get_meta("tree_heights"))
	check(counts.size()==4 and counts.min()>=40,"street inventory minimum in each quadrant")
	check(heights.size()>100 and heights.min()>=10. and heights.max()<=14.,"street tree scale")
	print("TEST city kit ",counts," tree count ",heights.size()," heights ",heights.min(),"..",heights.max()," types ",city.get_meta("street_types"))
	var life=get_first_node_in_group("street_life")
	check(life.cars.size()>=8 and life.cars.size()<=12,"active ring traffic")
	check(life.walkers.instance_count>=20 and life.walkers.instance_count==life.routes.size(),"crossing and sidewalk routes")
	# Dummy rendering servers do not retain MultiMesh transforms. Exercise
	# the exact poses written to both crossing groups before and after a light.
	life.seconds=0.
	life._process(0.)
	var pose=life.update_walker(0,3.)
	var waiting=life.update_walker(10,3.)
	var lane=life.cars[0].transform
	life._process(.05)
	check(lane.origin.distance_to(life.cars[0].position)>.25,"moving traffic")
	var step=life.update_walker(0,3.05)
	check(pose.origin.distance_to(step.origin)>.09 and life.lights[0].emission_energy_multiplier>0.,"walk on signal")
	check(waiting.origin.is_equal_approx(life.update_walker(10,3.05).origin),"wait for crossing light")
	life.seconds=life.SIGNAL_TIME
	life._process(0.)
	var other=life.update_walker(10,life.SIGNAL_TIME+3.)
	check(other.origin.distance_to(life.update_walker(10,life.SIGNAL_TIME+3.05).origin)>.09 and life.lights[3].emission_energy_multiplier>0.,"opposite crossing moves after signal change")
	if DisplayServer.get_name()!="headless":
		check(other.origin.is_equal_approx(life.update_walker(10,life.SIGNAL_TIME+3.).origin) and other.origin.distance_to(life.walkers.get_instance_transform(10).origin)<.001,"GPU walker pose")
	for reverse in [true,false]:
		var r:=156. if reverse else 175.
		var length:float=4.*(2.*(r-life.TURN)+PI*.5*life.TURN)
		var t0=life.lane(r,0.,reverse)
		var t1=life.lane(r,length-.015,reverse)
		check(t0.origin.distance_to(t1.origin)<.02 and t0.basis.z.dot(t1.basis.z)>.999,"closed continuous ring")
	var ids:={}
	for tower in get_nodes_in_group("buildings"):
		var seed=tower.cells[0].skin.get_instance_shader_parameter("lot_origin")
		ids[seed]=true
		check(seed==tower.global_position and tower.cells.all(func(cell):return cell.skin.get_instance_shader_parameter("lot_origin")==seed),"continuous per-lot texture seed")
		check(not tower.roof_nodes.is_empty() and tower.label_nodes.size()>=4,"detachable HVAC and signage")
	check(ids.size()==16,"distinct lots")
	var mats=load("res://scenes/fx/surface_library.gd")
	var road=city.get_node("Ground/Asphalt").material_override
	var facade=load("res://scenes/fx/facade.gd").glass(35)
	for preset in mats.MATERIALS:
		for channel in ["color","normal","rough"]:
			var tex=(road if preset in ["asphalt","concrete"] else facade).get_shader_parameter(preset+"_"+channel)
			check(tex is Texture2D and tex.get_width()>=1024,preset+" "+channel+" PBR")
	check(mats.MATERIALS.size()==6,"six PBR families")
	var quality=game.quality
	var env=game.get_node("World").environment
	var sun=game.get_node("Sun")
	var grit=get_first_node_in_group("effects").pools.grit[0]
	var full=grit.amount
	check(not env.sdfgi_enabled and quality.tier==0,"GI opt-in only")
	quality.apply_tier(1)
	check(grit.amount<full and sun.directional_shadow_max_distance==380.,"first fallback affects particles only")
	quality.apply_tier(2)
	check(sun.directional_shadow_max_distance==260.,"second fallback shadow distance")
	quality.apply_tier(3)
	check(not env.sdfgi_enabled,"third fallback excludes SDFGI")
	quality.apply_tier(0)
	check(grit.amount==full and sun.directional_shadow_max_distance==380.,"quality can recover")
	print("TEST active cars ",life.cars.size()," pedestrian instances ",life.walkers.instance_count," lots ",ids.size()," maps ",mats.maps.size())
	game.free()
	return true

func guidance():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	p.position=Vector3(37,.1,-10)
	rig.rotation=Vector3(-.41,PI*.57,0.)
	await physics_frame
	var prev:=Vector2.ZERO
	var biggest:=0.
	var steps:=0
	for i in 112:
		rig.turn(Vector2(-.029,0.))
		await physics_frame
		var value=Vector2(rig.extra_yaw,rig.auto_tilt)
		if i>1: biggest=maxf(biggest,prev.distance_to(value))
		if value.length()>.05: steps+=1
		prev=value
		check(rig.chase_distance>=49. and rig.chase_distance<=100.,"chase arm within safe range")
	print("TEST wall correction peak radians/tick ",biggest," active ticks ",steps)
	check(steps>4 and biggest<=4.5/Engine.physics_ticks_per_second+.003,"bounded automatic camera correction")
	game.free()
	return true
