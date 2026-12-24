extends Node3D

# x, z, half-width and height for the 16 axis-aligned building envelopes.
var easy_front := false
var envelopes := PackedVector4Array()

func sync_reflections():
	var blocks = envelopes.duplicate()
	blocks.resize(20)
	for stories in [5,12,35]:
		preload("res://scenes/fx/facade.gd").glass(stories).set_shader_parameter("blocks",blocks)

func facade_changed(height, index):
	var updated = envelopes[index]
	updated.w = height
	envelopes[index] = updated
	sync_reflections()

func place(node, x, z):
	node.position = Vector3(x,0,z)
	add_child(node)

func _ready():
	add_child(preload("res://scenes/fx/building_vfx_spawner.gd").new())
	var site = preload("res://scenes/gadgets/ball_pickup.gd").new()
	place(site,-9,-9)
	preload("res://scenes/fx/urban_kit.gd").work_zone(self,site.position)
	add_child(preload("res://scenes/fx/decal_ring_pool.gd").new())
	add_child(preload("res://scenes/fx/effect_pool.gd").new())
	var asphalt = Color("45474a")
	var road = ShaderMaterial.new()
	road.shader = preload("res://shaders/street.gdshader")
	road.set_shader_parameter("asphalt",asphalt)
	preload("res://scenes/fx/surface_library.gd").attach(road,["asphalt","concrete"])
	$Ground/Asphalt.material_override = road
	$Ground/Asphalt.layers |= preload("res://scenes/fx/ground_contact.gd").ROAD
	var sidewalk = road.duplicate()
	sidewalk.set_shader_parameter("asphalt",Color("9e9c96"))
	sidewalk.set_shader_parameter("paving",true)
	var curb = Color("97a7b1")
	var details = preload("res://scenes/fx/cbd_details.gd").new()
	var apron = MeshFactory.box(self,Vector3(980,1,980),Vector3.DOWN*.68,asphalt)
	apron.layers = 2
	details.landscape(self)
	details.street_life(self)
	var shared = preload("res://scenes/fx/urban_kit.gd").new()
	shared.streets(self,details)
	shared.outer_blocks(self,details)
	add_child(preload("res://scenes/fx/boulevard.gd").new())
	for sx in [-1,1]:
		for sz in [-1,1]:
			MeshFactory.box(self,Vector3(124,0.3,124),Vector3(sx*78,0,sz*78),curb).material_override = road
			MeshFactory.box(self,Vector3(116,0.35,116),Vector3(sx*78,0,sz*78),asphalt).material_override = road
			var lots = [Vector2(37,39),Vector2(104,39),Vector2(97,107),Vector2(37,107)]
			if sz==1:
				lots = [Vector2(37,111),Vector2(104,39),Vector2(104,105),Vector2(37,52)]
			for i in lots.size():
				var building = preload("res://scenes/buildings/destructible_building.tscn").instantiate()
				var start_block = sx==1 and sz==-1
				var starter = start_block and i==0
				if starter or (i==1 and not start_block) or (i==2 and sx*sz<0):
					building.profile = preload("res://data/buildings/shop.tres")
				if i==3:
					building.profile = preload("res://data/buildings/market.tres")
				if starter:
					lots[0].y = 34
				var x = lots[i].x*sx
				var z = lots[i].y*sz
				var pad = building.profile.width+9
				MeshFactory.box(self,Vector3(pad,0.5,pad),Vector3(x,0,z),curb).material_override = sidewalk
				building.easy_front = easy_front
				place(building,x,z)
				building.height_changed.connect(facade_changed.bind(envelopes.size()))
				envelopes.append(Vector4(x,z,building.profile.width*.5,building.profile.height))
				details.store(building)
				details.roof(building,building.profile.width,building.profile.height)
			for point in [Vector2(52 if sz>0 else 77,6),Vector2(8,85)]:
				var tank = preload("res://scenes/props/fuel_tanker.tscn").instantiate()
				tank.rotation.y = -sz*PI/2 if point.x>point.y else (PI if sx<0 else 0.0)
				place(tank,point.x*sx,point.y*sz)
			for i in 15:
				var prop = preload("res://scenes/props/street_prop.tscn").instantiate()
				prop.kind = i%3
				var offset = [4,14,12][prop.kind]
				var a = [29,26,34,66 if sz>0 else 62,50,70,66,91,104,99,114,112,122,128,136][i]
				# Park some street props on the cross street between the southern blocks.
				if sz==1 and i in [6,8,10,12,14]:
					place(prop,sx*(76+(i-6)*6),72)
					continue
				place(prop,sx*(a if i%2 else offset),sz*(offset if i%2 else a))
	for axis in 2:
		var along = Vector3.RIGHT if axis else Vector3.BACK
		var across = Vector3.BACK if axis else Vector3.RIGHT
		for side in [-1,1]:
			var length = Vector3(280,0.12,50) if axis else Vector3(50,0.12,380)
			MeshFactory.box(self,length,across*165*side,asphalt).material_override = road
			for direction in [-1,1]:
				for span in [Vector2(16,61),Vector2(83,140)]:
					var center = along*direction*(span.y+span.x)*.5
					MeshFactory.box(self,along*(span.y-span.x)+across*4+Vector3.UP*.24,center+across*14*side,curb).material_override = sidewalk
			for i in range(-6,7):
				var seed_id = (i+7)*37+axis*71+side*29
				var height = 32+seed_id%66
				var base = along*i*35+across*side*(218+seed_id%13)
				if i!=0 and absi(i)<6:
					skyline_block(base,23+seed_id%10,height,details)
				var rear = along*(i*46+11)+across*side*(285+seed_id%35)
				skyline_block(rear,27+seed_id%16,55+(seed_id*13)%132,details)
				if absi(i)<6:
					var outer = along*(i*62-22)+across*side*(386+seed_id%30)
					skyline_block(outer,39+seed_id%14,90+(seed_id*31)%172,details)
	details.flush(self,2)
	for item in get_children():
		if item is MeshInstance3D and item.material_override in [road,sidewalk]:
			item.layers |= preload("res://scenes/fx/ground_contact.gd").ROAD
	sync_reflections()

func skyline_block(base: Vector3,width: float,height: float,details):
	var code:=absi(roundi(base.x*11.+base.z*7.+height*13.))
	var seed:=fposmod(base.x*.326+base.z*.234+height*.318,1.)
	var style:=floori(seed*8.)%8
	var setting:=code%9
	if setting==3 and height>54.:
		# One continuous curtain wall around a round corner tower. Service
		# rings and a recessed rooftop drum replace the rectangular crown.
		skyline_volume(base,width,height,style,seed,true)
		var trim: Color=Color(["97a6ad","918d85","61788a","7a858f"][style%4])
		for y in [height*.47,height-.24,height+1.]:
			roof_drum(base+Vector3.UP*y,width+.77,.79,trim)
		roof_drum(base+Vector3.UP*(height+3.1),width*.68,5.72,trim.darkened(.31))
		roof_drum(base+Vector3.UP*(height+6.3),width*.71,.91,trim)
		for i in 6:
			var p:=base+Vector3.UP*(height+8.2)+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6.)*width*.191
			details.box(p,Vector3(2.51,3.,2.51),"58646b")
			details.box(p+Vector3.UP*1.51,Vector3(2.14,.23,2.14),"293842")
	elif setting in [1,7] and height>70.:
		# A shallow stepped shoulder at the street side breaks up the eaves.
		var podium:=roundi(height*(.48+seed*.25))
		skyline_volume(base,width,podium,style,seed,false)
		var half_top:=height-podium
		var reduced:=width*.77
		var upper:=base+Vector3(signf(base.x)*width*.103,podium,signf(base.z)*width*.082)
		skyline_volume(upper,reduced,half_top,style,seed,false)
		details.box(base+Vector3.UP*podium,Vector3(width+.21,.73,width+.21),"90979d")
		details.crown(upper,reduced,half_top,style)
	else:
		skyline_volume(base,width,height,style,seed,false)
		details.crown(base,width,height,style)

func tower_drum(width: float,h: float) -> CylinderMesh:
	var tube:=CylinderMesh.new()
	tube.radial_segments=32
	tube.rings=1
	tube.top_radius=width*.5
	tube.bottom_radius=width*.5
	tube.height=h
	return tube

func roof_drum(spot: Vector3,width: float,h: float,trim: Color):
	var cap:=MeshInstance3D.new()
	cap.mesh=tower_drum(width,h)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=trim
	mat.roughness=.55
	cap.material_override=mat
	cap.position=spot
	cap.layers=2
	add_child(cap)

func skyline_volume(base: Vector3,width: float,h: float,style: int,seed: float,round_plan: bool):
	var block:=MeshInstance3D.new()
	if round_plan:
		block.mesh=tower_drum(width,h)
	else:
		var walls:=BoxMesh.new()
		walls.size=Vector3(width,h,width)
		block.mesh=walls
	block.position=base+Vector3.UP*h*.5
	block.layers=2
	block.material_override=preload("res://scenes/fx/facade.gd").skyline(style)
	block.set_instance_shader_parameter("facade_dims",Vector4(width,h,seed,float(round_plan)))
	add_child(block)
