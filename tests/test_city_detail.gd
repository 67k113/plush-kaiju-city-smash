extends "res://tests/runner.gd"

func _initialize():
	run(["locations","repeated","progression","thresholds","light","input_height","neighbour_impact"])

func locations():
	var scene = load("res://scenes/buildings/destructible_building.tscn")
	for index in 16:
		var b = scene.instantiate()
		root.add_child(b)
		var at = b.cell_centres[index]
		at.z = signf(at.z)*18.
		b.punch(at,120,Vector3.FORWARD)
		check(b.tier_hp[index/4]==1160 and b.hp[index]==200,"debit "+str(index))
		check(b.cracked[index]==.75 and b.remaining()==16,"only local cracks")
		b.punch(at,260,Vector3.FORWARD)
		await physics_frame
		for j in 16:
			var c = b.cells[j]
			check(c.skin.visible and c.stump.visible==(j==index) and (j!=index or c.skin.get_instance_shader_parameter("cut0").w>8.),"local mesh %d/%d"%[index,j])
			check(c.shape.disabled==(j==index),"local collider")
			if j in b.neighbours(index):
				check(b.cracked[j]==.6 and c.frame.visible,"adjacent rim")
		check(b.scored_usd==2518750 and b.remaining()==15,"one cell only")
		b.free()
	return true

func progression():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var tower
	for b in get_nodes_in_group("buildings"):
		if b.position==Vector3(-37,0,-39):
			tower=b
		check(b.cells.size()==(16 if b.reinforced else 8),"cells per building")
	var player = game.get_node("Kaiju")
	check(player.collision_mask&8==0,"no debris player collision")
	for i in [13,6,7]:
		tower.hit_cell(i,tower.global_position+tower.cell_centres[i],320,Vector3.FORWARD)
	check(tower.scored_usd==8447500,"same-frame upper score including old hole")
	check(tower.remaining()==6 and tower.anchor.position.y==33.75,"stump anchor")
	await process_frame
	var bodies = get_nodes_in_group("upper_towers")
	check(bodies.size()==1,"one compound body")
	var upper = bodies[0]
	check(upper.collision_mask==5 and upper.continuous_cd and upper.max_contacts_reported==4,"contact settings")
	check(tower.cells[13].stump.is_visible_in_tree() and tower.cells[13].skin.get_instance_shader_parameter("cut0").w>8.,"old hole intact")
	check(upper.is_ancestor_of(tower.cells[13].root),"torn sector transferred")
	check(upper.breakup.pieces.size()==180,"ten fragments per deck")
	check(upper.breakup.pieces.all(func(p):return p.shape.size.y<4.),"no stacked slab chunks")
	check(upper.freeze and upper.phase==0,"yield")
	var start = upper.global_position.y
	await create_timer(.31,false,true).timeout
	check(upper.global_position.y<start and not upper.freeze,"tilt")
	await create_timer(.78,false,true).timeout
	var count = upper.breakup.released
	check(count>1 and count<upper.breakup.pieces.size(),"staggered release during tilt")
	var debris = get_nodes_in_group("falling_slabs")
	check(debris.size()>=count-upper.breakup.impacts and debris[0].collision_mask==5 and debris[0].collision_layer==0,"slabs collide with street and adjacent buildings")
	check(debris[0].angular_velocity.distance_to(debris[1].angular_velocity)>.1,"independent rotations")
	check(upper.breakup.pieces.any(func(p):return p.mesh.get_meta("cut_count",0)>0),"wounds survive mesh separation")
	for i in 230:
		await physics_frame
		if upper.phase==2:
			break
	check(upper.phase==2,"floor or timeout")
	check(upper.breakup.released==upper.breakup.pieces.size(),"entire crown fragmented before landing")
	check(upper.breakup.impacts>0,"independent floor contacts")
	check(upper.breakup.base_hits>0 and upper.breakup.ground_hits>0,"secondary impacts on stump and street")
	await create_timer(.08,false,true).timeout
	check(upper.freeze and upper.collision_layer==0 and upper.collision_mask==0,"clear in 50ms")
	await create_timer(.6,false,true).timeout
	check(upper.dissolve>0 and upper.dissolve<1,"dissolve")
	await create_timer(.5,false,true).timeout
	check(not is_instance_valid(upper) and get_nodes_in_group("ruins").is_empty(),"no blocking rubble")
	check(get_nodes_in_group("falling_slabs").is_empty(),"no detached slabs left after cleanup")
	check(get_first_node_in_group("building_effects").marks[0].visible,"ash decal")
	tower.hit_cell(0,tower.position,320,Vector3.LEFT)
	tower.hit_cell(2,tower.position,320,Vector3.LEFT)
	check(not tower.anchor.visible and tower.remaining()==2,"second cut")
	await process_frame
	for i in [1,3]:
		tower.hit_cell(i,tower.position,320,Vector3.LEFT)
	check(tower.scored_usd==12400000,"second cut and stump cleanup")
	game.free()
	return true

func thresholds():
	var field := Node3D.new()
	root.add_child(field)
	var tower=load("res://scenes/buildings/destructible_building.tscn").instantiate()
	field.add_child(tower)
	for i in [4,7,12,13]:
		tower.hit_cell(i,tower.position,320,Vector3.RIGHT)
	await process_frame
	check(tower.remaining()==12 and get_nodes_in_group("upper_towers").is_empty(),"diagonal supports and no cap above top")
	tower.hit_cell(5,tower.position,320,Vector3.RIGHT)
	check(tower.remaining()==5,"three sectors fail")
	await process_frame
	field.free()
	return true

func light():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var b
	for item in get_nodes_in_group("buildings"):
		if item.position==Vector3(37,0,-34):
			b=item
	b.punch(b.position+Vector3(4,17,12),120,Vector3.FORWARD)
	check(b.hp[2]==78 and b.hp[3]==78 and b.hp.count(150)==6 and b.scored_usd==480000,"two supports take local damage")
	b.punch(b.position+Vector3(4,17,12),260,Vector3.FORWARD)
	check(b.scored_usd==3200000 and b.state==b.State.COLLAPSING,"two local breaches")
	await process_frame
	var upper=get_first_node_in_group("upper_towers")
	check(upper.meshes.filter(func(m):return m.name=="IntactFacade" and m.visible).size()==6,"light double breach")
	await create_timer(4.9,false,true).timeout
	check(not is_instance_valid(upper),"light dissolves")
	check(get_nodes_in_group("falling_slabs").is_empty(),"light debris cleared")
	game.free()
	return true


func input_height():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player = game.get_node("Kaiju")
	var b
	for item in get_nodes_in_group("buildings"):
		if item.position==Vector3(-37,0,-39):
			b=item
	player.position = Vector3(-28,.1,-10)
	player.rotation.y = 0
	await physics_frame
	await physics_frame
	player.strike(false)
	while player.pending_style>=0: await physics_frame
	check(b.hp[3]==200 and b.remaining()==16,"low punch enters near right wall")
	check(b.cells[3].skin.get_instance_shader_parameter("crack_origin").z==18.,"crack is on entry face")
	game.get_node("Rig").rotation.x = .05
	player.strike(false)
	while player.pending_style>=0: await physics_frame
	player.strike(false)
	while player.pending_style>=0: await physics_frame
	check(b.hp[7]==0 and b.hp[3]==200 and b.remaining()==15,"high punch preserves base")
	player.position.x = -46
	await physics_frame
	player.strike(false)
	while player.pending_style>=0: await physics_frame
	player.strike(true)
	while player.pending_style>=0: await physics_frame
	check(b.hp[6]==0 and b.remaining()==6,"side-step moves punch to other support")
	await process_frame
	game.free()
	return true


func repeated():
	var tower=load("res://scenes/buildings/destructible_building.tscn").instantiate()
	root.add_child(tower)
	var first = Vector3(2.25,38,18)
	tower.punch(first,120,Vector3.FORWARD)
	var chip = tower.wounds[0].w
	tower.punch(first,260,Vector3.FORWARD)
	var breach = tower.wounds[0].w
	check(chip>0 and chip<breach,"chip grows at impact point")
	check(tower.wounds.size()==1 and tower.wounds[0]==Vector4(2.25,38,18,breach),"sub-sector impact origin")
	for other in [6,3]:
		check(tower.cells[other].skin.get_instance_shader_parameter("cut0")==tower.wounds[0] and tower.hp[other]==320,"cut crosses seams without health leakage")
	tower.punch(first,260,Vector3.FORWARD)
	check(tower.wounds[0].w>breach and tower.remaining()==15 and tower.hp[6]==320,"no ghost hit inside opening")
	tower.punch(Vector3(15.,59.,18.),260,Vector3.FORWARD)
	check(tower.wounds.size()==2 and tower.scored_usd==2518750,"distinct hole within a broken sector")
	tower.punch(Vector3(-8.,20.,11.),120,Vector3(-.5,0,-1))
	check(tower.wounds[2].x==-4.5 and tower.wounds[2].z==18.,"oblique surface intersection")
	tower.free()
	return true

func neighbour_impact():
	var arena := Node3D.new()
	root.add_child(arena)
	var scene=load("res://scenes/buildings/destructible_building.tscn")
	var tower=scene.instantiate()
	var adjacent=scene.instantiate()
	adjacent.position.z=44.
	arena.add_child(tower)
	arena.add_child(adjacent)
	for i in [6,7]:
		tower.hit_cell(i,tower.cell_centres[i],320,Vector3.FORWARD)
	await process_frame
	var upper=get_first_node_in_group("upper_towers")
	await create_timer(.85,false,true).timeout
	for i in 90:
		await physics_frame
		if upper.breakup.wall_hits>1:
			break
	await physics_frame
	check(upper.breakup.wall_hits>0,"adjacent building triggers a secondary fracture")
	check(upper.breakup.pieces.any(func(p):return p.ground>0. and is_instance_valid(p.mesh) and p.normal.z<-.5 and p.mesh.get_instance_shader_parameter("collision_burst").w>0.),"wall contact ejects chips away from wall")
	print("TEST wall impacts ",upper.breakup.wall_hits," base ",upper.breakup.base_hits," released ",upper.breakup.released," t ",upper.age," pos ",upper.global_position," dir ",upper.fall)
	arena.free()
	return true
