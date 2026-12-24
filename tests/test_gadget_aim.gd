extends "res://tests/runner.gd"

func _initialize():
	run(["focus","projection","throw_grid"])

func focus():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var p=game.get_node("Kaiju")
	var blocks=get_nodes_in_group("buildings")
	for b in blocks.slice(2): b.free()
	p.position=Vector3.ZERO
	blocks[0].position=Vector3(35,0,-49)
	blocks[1].position=Vector3(0,0,-100)
	var near=blocks[0].get_node("RoofAnchor")
	var far=blocks[1].get_node("RoofAnchor")
	check(p.rope.select_anchor(Vector3.FORWARD)==far,"centred roof wins over nearer side roof")
	var right=Vector3(35,0,-49).normalized()
	check(p.rope.select_anchor(right)==near,"turn switches roof")
	near.hide()
	check(p.rope.select_anchor(right)!=near,"invisible roof rejected")
	near.show()
	p.rope.fire(right)
	check(p.rope.tether==near,"lock and launch agree")
	game.free()
	return true

func projection():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	p.grab_pending=true
	for i in 4: await physics_frame
	p.buffer.push("attack_primary")
	for i in 3: await physics_frame
	rig.rotation=Vector3(.09,1.31,0)
	for i in 6: await physics_frame
	var tank=p.held
	var target=tank.contact
	var centre=rig.sight.get("position")
	check(tank.will_hit and tank.route.size()>6,"long shot")
	var hits=[]
	var expected_surface=tank.route[-1]
	var surfaces=[]
	tank.detonated_at.connect(func(point): surfaces.append(point))
	root.get_node("EventBus").effect.connect(func(kind,pos):
		if kind=="fire": hits.append(pos-Vector3.UP*6))
	p.release_pending=true
	for i in 248: await physics_frame
	print("TEST long throw ",target," actual ",hits," surface ",expected_surface," camera ",surfaces)
	check(hits.any(func(pos): return target.distance_to(pos)<.3),"long throw prediction")
	print("TEST wall centre ",centre," contact ",surfaces)
	check(centre!=null and surfaces.size()==1 and centre.distance_to(surfaces[0])<.05,"long oblique shot meets centre ray")
	check(surfaces.size()==1 and surfaces[0].distance_to(expected_surface)<.3,"predicted surface matches impact camera")
	check(not p.aiming and not rig.scope.current and p.pivot.visible,"camera restored")
	game.free()
	return true

func throw_grid():
	var field=Node3D.new()
	root.add_child(field)
	var wall=StaticBody3D.new()
	wall.collision_layer=4
	wall.collision_mask=0
	field.add_child(wall)
	MeshFactory.solid(wall,Vector3(250,115,4),Vector3(0,57.5,-72))
	var hand=Node3D.new()
	field.add_child(hand)
	await physics_frame
	var max_error=0.
	var max_height_error=0.
	var max_lateral=0.
	var tested=0
	for angle in [-.67,-.35,0.,.35,.67]:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,angle)
		for y in [14.,38.,63.]:
			var tank=load("res://scenes/props/fuel_tanker.tscn").instantiate()
			field.add_child(tank)
			hand.position=Vector3(dir.x*70./dir.z,24.,0.)
			tank.grab(hand)
			tank.set_physics_process(false)
			var point={"position":Vector3(0,y,-70),"normal":Vector3.BACK}
			tank.predict(dir,.1,point)
			var aim=tank.route[-1]
			check(tank.will_hit,"projected grid hit")
			var landed=[]
			tank.detonated_at.connect(func(p): landed.append(p))
			tank.release(hand.global_position,dir,true,.1,point)
			for tick in 105:
				tank._physics_process(1./Engine.physics_ticks_per_second)
				if not landed.is_empty(): break
			check(landed.size()==1,"one actual grid contact")
			if landed.size()==1:
				var error=aim.distance_to(landed[0])
				max_error=maxf(max_error,error)
				max_lateral=maxf(max_lateral,absf(landed[0].x))
				max_height_error=maxf(max_height_error,absf(landed[0].y-y))
				check(absf(landed[0].z+70.)<.05 and absf(landed[0].y-y)<.1,"wall plane and height")
				check(absf(landed[0].x)<.05,"leading bumper edge follows the reticle")
				check(error<.05,"camera and trajectory agree")
				tested+=1
			tank.free()
	print("TEST wall throws ",tested," worst offset ",max_error," aim height ",max_height_error," lateral ",max_lateral)
	field.free()
	await create_timer(.18,true,false,true).timeout
	return true
