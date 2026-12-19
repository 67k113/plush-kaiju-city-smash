extends Node3D

enum State { INTACT, GLASS_BROKEN, FLOORS_DAMAGED, COLLAPSING, RUIN }
@export var profile: Resource = preload("res://data/buildings/tower.tres")
@export var reinforced := false
var floor_strength := 120
var bands := []
var state := State.INTACT
var scored_usd := 0
var pillars := []
var hp := []
var floors := []
var floor_hp := [120,120,120,120]
var chunks := []
var shell := Node3D.new()
var elapsed := 0.0
var fall := Vector3.FORWARD
var frontage := Area3D.new()
var envelope := Area3D.new()

func body(label, size, pos):
	var part := StaticBody3D.new()
	part.name = label
	part.collision_layer = 4
	part.collision_mask = 90
	part.position = pos
	add_child(part)
	MeshFactory.solid(part,size,Vector3.ZERO)
	return part

func _ready():
	add_to_group("buildings")
	var w: float = profile.width
	if reinforced:
		floor_strength = DemoConfig.FLOOR_STRENGTH.tower if profile.pillars==6 else DemoConfig.FLOOR_STRENGTH.shop
		floor_hp.fill(floor_strength)
	var h: float = profile.height
	var anchor := Marker3D.new()
	anchor.name = "RoofAnchor"
	anchor.position.y = h
	add_child(anchor)
	shell.name = "CurtainGlass"
	add_child(shell)
	var steel := Color("344557")
	var trim := Color("d8e2e5")
	var id = {35:"glass_tower_35f",12:"brick_shop_12f",5:"market_5f"}.get(profile.stories,"")
	var model = MeshFactory.asset(self,"buildings/"+id)
	var r = w * 0.39
	for i in profile.pillars:
		var x = lerpf(-r,r,float(i/2)/(profile.pillars/2-1))
		var p = body("Pillar_%02d"%(i+1),Vector3(3,12,3),Vector3(x,6,r if i%2 else -r))
		if model:
			model.get_node("Pillar_%02d"%(i+1)).reparent(p)
		else:
			MeshFactory.box(p,Vector3(3,12,3),Vector3.ZERO,Color("ffab37"))
		pillars.append(p)
		hp.append(profile.hp)
	# A rolling tanker strikes the facade even between two supports.
	frontage.collision_layer = 4
	frontage.collision_mask = 0
	frontage.monitoring = false
	add_child(frontage)
	MeshFactory.solid(frontage,Vector3(w,12,w),Vector3.UP*6)
	var segment = (h-12)/4
	for i in 4:
		var f = body("FloorChunk_%d"%i,Vector3(w,segment,w),Vector3(0,12+segment*(i+0.5),0))
		if model:
			model.get_node("FloorChunk_%d"%i).reparent(f)
		else:
			MeshFactory.box(f,Vector3(w-3,segment-1,w-3),Vector3.ZERO,steel)
			MeshFactory.box(f,Vector3(w,1,w),Vector3.UP*(segment-1)/2,trim)
		floors.append(f)
		if reinforced:
			var band = MeshFactory.box(f,Vector3(w+0.8,2.0,w+0.8),Vector3.DOWN*(segment-2)/2,Color("ffa63b"))
			bands.append(band)
	if model:
		var facade = model.get_node("CurtainGlass")
		preload("res://scenes/fx/facade.gd").install(facade,profile.stories)
		facade.reparent(shell)
	else:
		MeshFactory.box(shell,Vector3(w+0.2,h-12,w+0.2),Vector3.UP*(h+12)/2,profile.facade)
		for i in profile.stories:
			var tint = trim if i%5==0 else steel
			MeshFactory.box(shell,Vector3(w+0.5,0.55,w+0.5),Vector3.UP*(12+i*(h-12)/profile.stories),tint)
		for k in [-1,1]:
			for j in [-1,1]:
				MeshFactory.box(shell,Vector3(1,h-12,1),Vector3(k*w/2,(h+12)/2,j*w/2),trim)
		MeshFactory.box(shell,Vector3(w*0.5,3,w*0.6),Vector3.UP*(h+1.5),steel)
	for i in 12:
		var chunk := RigidBody3D.new()
		chunk.freeze = true
		chunk.visible = false
		chunk.collision_layer = 0
		chunk.collision_mask = 0
		chunk.position.y = (i+0.5)*h/12
		chunk.gravity_scale = 4
		add_child(chunk)
		var size = Vector3(w-1,h/12-0.3,w-1)
		MeshFactory.solid(chunk,size,Vector3.ZERO)
		if model:
			var piece = floors[i/3].find_child("Fracture_%02d"%i,true,false).duplicate()
			chunk.add_child(piece)
			piece.position = Vector3.ZERO
			piece.scale.y = size.y/((h-12)/12)
		else:
			MeshFactory.box(chunk,size,Vector3.ZERO,profile.facade.darkened(0.32))
			MeshFactory.box(chunk,Vector3(w,0.6,w),Vector3.UP*size.y*0.4,trim)
		chunks.append(chunk)
	envelope.collision_layer = 0
	envelope.collision_mask = 4
	envelope.monitoring = false
	add_child(envelope)
	MeshFactory.solid(envelope,Vector3(w,12,h),Vector3(0,6,-h/2))
	set_physics_process(false)

func award(amount: int):
	scored_usd += amount
	EventBus.damage_scored.emit(amount)

func shatter():
	if state == State.INTACT:
		state = State.GLASS_BROKEN
		EventBus.effect.emit("glass",global_position+Vector3.UP*profile.height*0.57)
		shell.hide()
		award(profile.total_usd*15/100)

func lightweight():
	return profile.pillars==4 and not reinforced

func punch(point: Vector3, damage: int, direction: Vector3):
	if state >= State.COLLAPSING:
		return
	if lightweight() and damage>=DemoConfig.PUNCH[0]:
		collapse(direction)
		return
	if state == State.INTACT:
		shatter()
		return
	if absorb(damage):
		return
	var closest = nearest_support(point)
	if closest>=0:
		hit_pillar(closest,damage,direction)

func protected_floors():
	return reinforced and floor_hp[0]>0

# Break top down, keeping the lower collision and support line intact.
func absorb(damage):
	for i in range(floors.size()-1,-1,-1):
		if floor_hp[i]<=0:
			continue
		floor_hp[i] = maxi(0,floor_hp[i]-damage)
		if reinforced:
			var ratio = float(floor_hp[i])/floor_strength
			bands[i].material_override.albedo_color = Color("ed462c").lerp(Color("ffa63b"),ratio)
			var section = floors[i].get_child(1)
			if section is MeshInstance3D:
				section.material_override.albedo_color = Color("a95239").lerp(Color("344557"),ratio)
		if floor_hp[i]==0:
			state = State.FLOORS_DAMAGED
			floors[i].hide()
			floors[i].collision_layer = 0
			floors[i].collision_mask = 0
			award(profile.total_usd*35/400)
		return true
	return false

func nearest_support(point):
	var closest = -1
	var dist = INF
	for i in hp.size():
		var d = point.distance_squared_to(pillars[i].global_position)
		if hp[i]>0 and d<dist:
			dist = d
			closest = i
	return closest

func hit_pillar(index, damage, direction):
	if state >= State.COLLAPSING or hp[index]<=0:
		return
	hp[index] = maxi(0,hp[index]-damage)
	if hp[index]==0:
		pillars[index].hide()
		pillars[index].collision_layer = 0
		pillars[index].collision_mask = 0
		if hp.count(0)*2 >= hp.size():
			collapse(direction)

func collapse(direction):
	if state>=State.COLLAPSING:
		return
	if state==State.INTACT:
		EventBus.effect.emit("glass",global_position+Vector3.UP*profile.height*0.57)
	state = State.COLLAPSING
	award(profile.total_usd-scored_usd)
	fall = direction.slide(Vector3.UP).normalized()
	if fall.is_zero_approx():
		fall = Vector3.FORWARD
	remove_from_group("buildings")
	frontage.collision_layer = 0
	shell.hide()
	for part in pillars+floors:
		part.hide()
		part.collision_layer = 0
		part.collision_mask = 0
	envelope.look_at(global_position+fall)
	envelope.monitoring = true
	for c in chunks:
		c.show()
		c.collision_layer = 8
		c.collision_mask = 15
		c.continuous_cd = true
		c.freeze = false
		var t = c.position.y/profile.height
		c.linear_velocity = fall*(4+36*t)+Vector3.UP*t*4
		c.angular_velocity = Vector3.UP.cross(fall)*(0.4+t)
	set_physics_process(true)
	EventBus.collapsed.emit(global_position,fall)
	EventBus.effect.emit("dust",global_position)
	if profile.pillars==6:
		EventBus.tower_collapsed.emit(global_position)

func _physics_process(delta):
	var previous = elapsed
	elapsed += delta
	if previous < DemoConfig.CHAIN_DELAY and elapsed >= DemoConfig.CHAIN_DELAY:
		for part in envelope.get_overlapping_bodies():
			var other = part.get_parent()
			if other.is_in_group("buildings") and part in other.pillars:
				if other.protected_floors():
					other.shatter()
					other.absorb(DemoConfig.DOMINO)
				else:
					other.hit_pillar(other.pillars.find(part),DemoConfig.DOMINO,fall)
		envelope.monitoring = false
	if elapsed >= DemoConfig.SETTLE:
		state = State.RUIN
		var mound = preload("res://scenes/buildings/ruin_mound.tscn").instantiate()
		get_parent().add_child(mound)
		var limit = DemoConfig.RUIN_LIMIT
		mound.global_position = global_position.clamp(Vector3(-limit,0,-limit),Vector3(limit,0,limit))
		MeshFactory.solid(mound,Vector3(profile.width,3,profile.width),Vector3.UP*1.5)
		var rubble = MeshFactory.asset(mound,"buildings/ruin_mound")
		if rubble:
			rubble.scale = Vector3.ONE*profile.width/30
		else:
			for i in 6:
				var slab = MeshFactory.box(mound,Vector3(profile.width*0.74,2.5,profile.width*0.63),Vector3.UP*(1+i),Color("566679").lightened(i*0.055))
				slab.rotation = Vector3(0.06*i,i*1.7,-0.12)
		if profile==preload("res://data/buildings/shop.tres"):
			EventBus.shop_ruined.emit(mound.global_position)
		queue_free()
