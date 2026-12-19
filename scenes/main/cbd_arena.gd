extends Node3D

func place(node, x, z):
	node.position = Vector3(x,0,z)
	add_child(node)

func _ready():
	var site = preload("res://scenes/gadgets/ball_pickup.gd").new()
	place(site,-9,-9)
	for x in [-1,1]:
		for z in [-1,1]:
			var cone = site.position+Vector3(x*7,0,z*7)
			MeshFactory.box(self,Vector3(2,3,2),cone+Vector3.UP*1.5,Color("f47819"))
			MeshFactory.box(self,Vector3(2.1,0.6,2.1),cone+Vector3.UP*2,Color.WHITE)
	add_child(preload("res://scenes/fx/decal_ring_pool.gd").new())
	add_child(preload("res://scenes/fx/effect_pool.gd").new())
	var asphalt = Color("394758")
	var road = ShaderMaterial.new()
	road.shader = preload("res://shaders/street.gdshader")
	road.set_shader_parameter("asphalt",asphalt)
	$Ground/Asphalt.material_override = road
	var sidewalk = road.duplicate()
	sidewalk.set_shader_parameter("asphalt",Color("9aa9b2"))
	sidewalk.set_shader_parameter("paving",true)
	var curb = Color("97a7b1")
	var paint = Color("f9deb0")
	for sx in [-1,1]:
		for sz in [-1,1]:
			MeshFactory.box(self,Vector3(124,0.3,124),Vector3(sx*78,0,sz*78),curb)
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
				building.reinforced = building.profile.pillars==6
				if starter:
					lots[0].y = 34
				var x = lots[i].x*sx
				var z = lots[i].y*sz
				var pad = building.profile.width+9
				MeshFactory.box(self,Vector3(pad,0.5,pad),Vector3(x,0,z),curb).material_override = sidewalk
				place(building,x,z)
			for point in [Vector2(52 if sz>0 else 77,6),Vector2(8,85)]:
				var tank = preload("res://scenes/props/fuel_tanker.tscn").instantiate()
				place(tank,point.x*sx,point.y*sz)
			for i in 15:
				var prop = preload("res://scenes/props/street_prop.tscn").instantiate()
				prop.kind = i%3
				var offset = [4,14,12][prop.kind]
				var a = [18,19,34,62,50,70,66,91,104,99,114,112,122,128,136][i]
				# Park some street props on the cross street between the southern blocks.
				if sz==1 and i in [6,8,10,12,14]:
					place(prop,sx*(76+(i-6)*6),72)
					continue
				place(prop,sx*(a if i%2 else offset),sz*(offset if i%2 else a))
	for axis in 2:
		var along = Vector3.RIGHT if axis else Vector3.BACK
		var across = Vector3.BACK if axis else Vector3.RIGHT
		for side in [-1,1]:
			var length = Vector3(380,0.12,50) if axis else Vector3(50,0.12,380)
			MeshFactory.box(self,length,across*165*side,asphalt)
			for offset in [14,140,189]:
				MeshFactory.box(self,along*380+across*(4 if offset==14 else 0.7)+Vector3.UP*0.16,across*offset*side,curb)
			for i in range(-17,18):
				if abs(i)>3:
					MeshFactory.box(self,along*5+Vector3.UP*0.16+across*0.42,along*i*8+across*side*5,paint)
				MeshFactory.box(self,along*5+Vector3.UP*0.18+across*0.6,along*i*10+across*side*165,paint)
			for i in range(-6,7):
				var height = 30+abs(i*37+axis*13)%69
				var base = along*i*35+across*side*224
				skyline_block(base,28,height)
				var second = 52+abs(i*53+axis*17+side*24)%136
				skyline_block(base*1.34+along*15,38,second)

func skyline_block(base,width,height):
	var block = MeshFactory.box(self,Vector3(width,height,width),base+Vector3.UP*height/2,Color.WHITE)
	block.layers = 2
	block.material_override = preload("res://scenes/fx/facade.gd").skyline()
	var crown = MeshFactory.box(self,Vector3(width*0.64,6,width*0.64),base+Vector3.UP*(height+3),Color("586374"))
	crown.layers = 2
