extends "res://scenes/main/cbd_arena.gd"

const Model = preload("res://scenes/props/port_models.gd")
const Contact = preload("res://scenes/fx/ground_contact.gd")
const TOWER = preload("res://data/buildings/tower.tres")
const SHOP = preload("res://data/buildings/shop.tres")
const DEPOT = preload("res://data/buildings/market.tres")
const BLOCKS = [
	[Vector2(-150,112),Vector2(-95,112),Vector2(-150,48),Vector2(-58,52)],
	[Vector2(-98,48),Vector2(42,108),Vector2(42,46)],
	[Vector2(80,110),Vector2(80,48),Vector2(132,36)]]
const REFINERIES = [Vector2(136,116),Vector2(168,116),Vector2(152,84)]
const TANKERS = [Vector2(-10,120),Vector2(-10,65),Vector2(102,80),Vector2(2,25)]
var effects = preload("res://scenes/fx/effect_pool.gd").new()
var sea = preload("res://scenes/fx/bay_effects.gd").new()
var model = Model.new()
var paving: ShaderMaterial
var ships := []

func _ready():
	name="CBD"
	add_child(preload("res://scenes/fx/building_vfx_spawner.gd").new())
	add_child(preload("res://scenes/fx/decal_ring_pool.gd").new())
	add_child(effects)
	add_child(sea)
	roads()
	var profiles=[TOWER,SHOP.duplicate(),DEPOT.duplicate()]
	profiles[1].total_usd=3500000
	profiles[2].total_usd=1600000
	for sign_z in [-1,1]:
		for kind in 3:
			for lot in BLOCKS[kind]:
				building_at(lot.x,lot.y*sign_z,profiles[kind])
		for i in 3:
			var tank=preload("res://scenes/props/refinery_fuel_tank.tscn").instantiate()
			tank.code="%02d"%(i+(1 if sign_z<0 else 4))
			place(tank,REFINERIES[i].x,REFINERIES[i].y*sign_z)
		place(preload("res://scenes/props/gas_station_canopy.tscn").instantiate(),36,18*sign_z)
		for at in TANKERS: park(at.x,at.y*sign_z)
		street_props(sign_z)
	park(-115,0)
	park(62,0)
	for x in [-32,102]:
		var site = preload("res://scenes/gadgets/ball_pickup.gd").new()
		site.marker_range=202.
		place(site,x,0)
		preload("res://scenes/fx/urban_kit.gd").work_zone(self,site.position)
	waterfront()
	horizon()
	sync_reflections()

func roads():
	var road = ShaderMaterial.new()
	road.shader=preload("res://shaders/street.gdshader")
	preload("res://scenes/fx/surface_library.gd").attach(road,["asphalt","concrete"])
	road.set_shader_parameter("asphalt",Color("484e53"))
	road.set_shader_parameter("coastal",true)
	paving=road.duplicate()
	paving.set_shader_parameter("paving",true)
	paving.set_shader_parameter("asphalt",Color("bcb6ad"))
	# Vertical edge of the pier remains visible above the tide.
	var base=MeshFactory.box(self,Vector3(680,7,2400),Vector3(-148,-3.5,0),Color.WHITE)
	base.material_override=road
	base.layers=2|Contact.ROAD
	var trees=preload("res://scenes/fx/avenue_trees.gd").new()
	var kit=preload("res://scenes/fx/urban_kit.gd").new()
	for s in [-1,1]:
		for side in [-1,1]:
			var x=-10+side*24
			pave(Vector3(x,.11,s*89),Vector3(4,.22,140))
			for i in 10:
				var spot=Vector3(x,.23,s*(25+14*i))
				model.box(spot,Vector3(2.7,.24,2.7),"604d39")
				trees.plant(spot,1.11+i%3*.08)
				kit.put("bench",spot+Vector3.BACK*5.,Vector3.LEFT*side)
				kit.put("bin",spot+Vector3.BACK*7.3,Vector3.LEFT*side)
			for i in 15:
				var spot=Vector3(-175+i*25,0,s*167)
				kit.put("lamp",spot,Vector3.FORWARD*s)
				kit.put("parked_"+["cecdcb","272f34","7a4540"][i%3],spot+Vector3.BACK*6,Vector3.RIGHT*s)
				trees.plant(spot+Vector3.LEFT*6,1.21)
		# Fan out from the boulevard to the four cross streets.
		for x in [-173,-79,-34,25,57,94]:
			for z in [26,62,92,127]:
				if x==25 and z==26: continue
				if x==-79 and z>88: continue
				var spot=Vector3(x,.03,z*s)
				model.box(spot+Vector3.UP*.12,Vector3(2.74,.24,2.74),"665341")
				trees.plant(spot+Vector3.UP*.23,.9+posmod(x+z,4)*.09)
				if z==62 or z==127:
					kit.put("bin",spot+Vector3.BACK*s*2.4,Vector3.RIGHT)
		for x in [-190,-126,-48,68,101]:
			for z in [20,72,133]:
				kit.put("lamp",Vector3(x,0,z*s),Vector3.RIGHT)
		for i in 6:
			var shelter=Vector3(-170+i*24,0,14*s)
			kit.put("planter",shelter,Vector3.FORWARD*s)
	trees.install(self,695.)
	kit.commit(self)
	model.flush(self)

func pave(p,dimensions):
	var slab=MeshFactory.box(self,dimensions,p,Color.WHITE)
	slab.material_override=paving
	slab.layers|=Contact.ROAD

func building_at(x,z,profile):
	var b=preload("res://scenes/buildings/destructible_building.tscn").instantiate()
	b.profile=profile
	b.easy_front=true
	var width=profile.width
	pave(Vector3(x,.12,z),Vector3(width+4,.24,width+5))
	place(b,x,z)
	b.height_changed.connect(facade_changed.bind(envelopes.size()))
	envelopes.append(Vector4(x,z,width*.5,profile.height))
	if profile.stories==5 and x>108:
		model.warehouse(b)
	else:
		model.store(b)
		model.roof(b,width,profile.height)

func park(x,z):
	var truck=preload("res://scenes/props/fuel_tanker.tscn").instantiate()
	truck.edge=Vector2(189,149)
	truck.rotation.y=PI/2 if z==0 else PI if z<0 else 0.
	place(truck,x,z)

func street_props(s):
	# 15 sets on each bank. Per set 150k + 100k + 50k.
	for i in 15:
		for kind in 3:
			var prop=preload("res://scenes/props/street_prop.tscn").instantiate()
			prop.kind=kind
			var x=[-26,11,-32][kind]
			var z=21+i*12
			if i>=10:
				x=[-176,61,94][kind]
				z=29+23*(i-10)
			if i>=13:
				x=183-kind*5
				z=25+(i-13)*32+kind*5
			place(prop,x,s*z)

func waterfront():
	var water = MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(2000,3800)
	plane.subdivide_width=190
	plane.subdivide_depth=316
	water.mesh=plane
	water.position=Vector3(1188,-2.65,0)
	var material=ShaderMaterial.new()
	material.shader=preload("res://shaders/bay_water.gdshader")
	material.set_shader_parameter("waves",preload("res://scenes/fx/effect_pool.gd").eddies)
	water.material_override=material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.layers=2
	add_child(water)
	for i in range(-46,47):
		var edge=Vector3(192,0,i*9)
		model.box(edge+Vector3(0,-2,0),Vector3(1,4,1.16),"43484b")
		model.box(edge+Vector3(-.76,.41,0),Vector3(.65,.82,8.9),"a5aba6")
		for j in 4: model.box(edge+Vector3(-.76,.85,j*2.2-3.3),Vector3(.7,.11,1.09),"faa91b")
		model.box(edge+Vector3(-.4,.78,0),Vector3(.72,1.51,.8),"313642")
	model.flush(self,2)
	for s in [-1,1]:
		pave(Vector3(152,.08,101*s),Vector3(65,.16,64))
		model.oil_yard(s)
		model.quay(s)
		model.crane(Vector3(184,0,71*s))
		model.crane(Vector3(175,0,178*s))
		for i in 12:
			for j in range(1+i%3):
				model.cargo(Vector3(113+i*3.1,2.67*j,148*s),i+2*j)
		for i in 6:
			model.cargo(Vector3(109+3.2*i,0,32*s),i+3)
		model.flush(self,2)
		ships.append(model.vessel(self,Vector3(222,-2.65,82*s),s))

func horizon():
	for side in [-1,1]:
		for i in range(-6,6):
			for j in 3:
				var spot=Vector3(i*36-43+9*j,0,side*(227+j*58+abs(i*3)))
				if spot.x<120: skyline_block(spot,23+posmod(i*7,9),28+posmod(i*17+35*j,70)+j*16,model)
				if i>=0: continue
				var west=Vector3(-265-j*54,0,(i+6)*39*side+11*j)
				skyline_block(west,28+posmod(i*5,11),54+posmod(i*31+41*j,107)+34*j,model)
	model.flush(self,2)

func _process(_delta):
	var t=Time.get_ticks_msec()*.001
	for i in ships.size():
		ships[i].rotation.z=.012*sin(t*.6+i)
		ships[i].position.y=-2.65+.22*sin(t*.82+i)

func burst(p,large):
	sea.burst(p,large)

func splash(p,large):
	sea.splash(p,large)
