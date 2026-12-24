extends Node3D

signal height_changed(height: float)
enum State { INTACT, GLASS_BROKEN, FLOORS_DAMAGED, COLLAPSING }
const CELL_HP := 320
const CELL_USD := 658750
const Facade = preload("res://scenes/fx/facade.gd")
const Upper = preload("res://scenes/buildings/upper_tower_body.gd")
@export var profile: Resource = preload("res://data/buildings/tower.tres")
var easy_front := false
var reinforced := false
var state := State.INTACT
var scored_usd := 0
var tiers: int
var rise: float
var roof_height: float
var anchor := Marker3D.new()
var shell := Node3D.new()
var cells := []
var hp := [] # Positive = attached, zero = breached, -1 = removed with upper section.
var cracked := []
var tier_hp := []
var last_cell := -1
var top_cut := 4
var dropped := false
var collider_size: Vector3
var cell_centres: Array[Vector3] = []
var label_nodes := []
var roof_nodes := []
const Rooms = preload("res://scenes/buildings/room_backdrop.gd")

func lightweight():
	return not reinforced

func _ready():
	add_to_group("buildings")
	reinforced = profile.stories==35
	tiers = 4 if reinforced else 2
	top_cut = tiers
	rise = profile.height/tiers
	roof_height = profile.height
	anchor.name = "RoofAnchor"
	anchor.position.y = roof_height
	add_child(anchor)
	shell.name = "Sectors"
	add_child(shell)
	var r: float = profile.width*.5
	collider_size = Vector3(r,rise,r)
	var kit = MeshFactory.asset(self,"buildings/cells_%d"%int(profile.width))
	var mat = Facade.glass(profile.stories)
	for k in tiers:
		tier_hp.append(4*(CELL_HP if reinforced else profile.hp))
		for q in 4:
			var index = k*4+q
			var pos = Vector3((q%2-.5)*r,(k+.5)*rise,(q/2-.5)*r)
			cell_centres.append(pos)
			var body := StaticBody3D.new()
			body.name = "Cell_%02d"%index
			body.set_meta("cell",index)
			body.set_meta("tier",k)
			body.set_meta("qx",q%2)
			body.set_meta("qz",q/2)
			body.position = pos
			body.collision_layer = 4
			body.collision_mask = 90
			add_child(body)
			var shape = MeshFactory.solid(body,collider_size,Vector3.ZERO)
			shape.name = "CellCollider"
			var visuals := Node3D.new()
			visuals.name = "Sector_%02d"%index
			shell.add_child(visuals)
			for id in ["IntactFacade","InteriorSkeleton","BrokenStump"]:
				var mesh = kit.get_node("%s_%02d"%[id,index])
				mesh.reparent(visuals,false)
				mesh.name = id
				mesh.material_override = mat
				mesh.visible = id=="IntactFacade"
				mesh.set_instance_shader_parameter("lot_origin",global_position)
			cells.append({body=body,shape=shape,root=visuals,skin=visuals.get_child(0),
				frame=visuals.get_child(1),stump=visuals.get_child(2)})
			hp.append(CELL_HP if reinforced else profile.hp)
			cracked.append(0.)
	kit.free()
	preload("res://scenes/buildings/tower_fracture.gd").prepare(int(profile.width))

func remaining():
	var count := 0
	for value in hp:
		if value>0:
			count += 1
	return count

func bounds(index: int):
	return AABB(global_position+cell_centres[index]-collider_size*.5,collider_size)

func nearest_cell(point: Vector3, radius := INF):
	var best := -1
	var distance: float = radius*radius
	for i in cells.size():
		if hp[i]<=0:
			continue
		var d = (point-global_position-cell_centres[i]).abs()-collider_size*.5
		var d2 = d.max(Vector3.ZERO).length_squared()
		if d2<distance or (best<0 and d2<=distance):
			distance = d2
			best = i
	return best

func award(amount: int):
	if amount>0:
		assert(scored_usd+amount<=profile.total_usd)
		scored_usd += amount
		EventBus.damage_scored.emit(amount)

# Keep one shared local impact history. Rank only cuts which can reach this
# mesh, including across a storey or corner, before uploading the uniform set.
const CUTS = [&"cut0",&"cut1",&"cut2",&"cut3",&"cut4",&"cut5",&"cut6",&"cut7"]
var wounds: Array[Vector4] = []

func cuts_for(box: AABB):
	var picked := []
	var maximum = box.end
	for mark in wounds:
		var p := Vector3(mark.x,mark.y,mark.z)
		var distance := p.distance_to(p.clamp(box.position,maximum))
		if distance<mark.w*2.14+1.:
			picked.append([distance-mark.w,mark])
	if picked.size()>CUTS.size():
		picked.sort_custom(func(a,b):return a[0]<b[0])
		picked.resize(CUTS.size())
	return picked

func mark_mesh(mesh: MeshInstance3D, cuts: Array):
	var previous: int = mesh.get_meta("cut_count",0)
	for j in maxi(cuts.size(),previous):
		mesh.set_instance_shader_parameter(CUTS[j],cuts[j][1] if j<cuts.size() else Vector4.ZERO)
	mesh.set_meta("cut_count",cuts.size())

func carve(at: Vector3, radius: float):
	var slot := -1
	# Widen repeated strikes at the same spot. A glancing hit elsewhere
	# in the same structural sector leaves its own, independent scar.
	for i in wounds.size():
		var w := wounds[i]
		var d := at.distance_to(Vector3(w.x,w.y,w.z))
		if d<maxf(1.5,w.w*.5):
			if radius<w.w: return
			slot=i
			break
	var mark := Vector4(at.x,at.y,at.z,radius)
	if slot<0:
		wounds.append(mark)
	else:
		wounds[slot]=mark
	for i in cells.size():
		if hp[i]<0: continue
		var cell = cells[i]
		var box := AABB(cell_centres[i]-collider_size*.5,collider_size)
		var cuts = cuts_for(box)
		if cuts.is_empty(): continue
		cell.frame.show()
		for mesh in [cell.skin,cell.stump,cell.frame]:
			mark_mesh(mesh,cuts)

func entry_point(local: Vector3, direction: Vector3) -> Vector3:
	var half_size: float = profile.width*.5
	var start := local.clamp(Vector3(-half_size,0,-half_size),Vector3(half_size,roof_height,half_size))
	if maxf(absf(start.x),absf(start.z))>=half_size-.001: return start
	# Backtrack a deep fist contact to the first wall, even for oblique blows.
	var back := -direction.slide(Vector3.UP).normalized()
	if back.is_zero_approx(): return start
	var distance := INF
	for axis in [0,2]:
		if absf(back[axis])>.0001:
			distance=minf(distance,(signf(back[axis])*half_size-start[axis])/back[axis])
	return start+back*distance

func punch(point: Vector3, damage: int, direction: Vector3):
	if state==State.COLLAPSING or damage<=0: return
	var point_on_wall := entry_point(point-global_position,direction)
	if (point-global_position-point_on_wall).length()>16.01 and nearest_cell(point,16.01)<0: return
	var k := clampi(floori(minf(point_on_wall.y,roof_height-.001)/rise),0,tiers-1)
	var index := k*4+int(point_on_wall.x>=0)+2*int(point_on_wall.z>=0)
	if hp[index]==0:
		# A punch through an existing opening chips its lip. Never charge a
		# different support just because its collision shape was still active.
		var reach: float = profile.width*.305
		for w in wounds:
			if point_on_wall.distance_to(Vector3(w.x,w.y,w.z))<w.w*.5:
				reach=maxf(reach,minf(w.w+1.45,profile.width*.44))
		carve(point_on_wall,reach)
		preload("res://scenes/fx/spall.gd").burst(get_parent(),global_position+point_on_wall,-direction,reach*.37,false)
		EventBus.building_burst.emit(global_position+point_on_wall,-direction,reach*.52,false)
	elif hp[index]>0:
		hit_cell(index,global_position+point_on_wall,damage,direction,lightweight() and damage>=DemoConfig.PUNCH[0])

func wave(origin: Vector3, damage: int, radius: float, direct: bool):
	var index = nearest_cell(origin,radius)
	if index<0:
		return
	var full_hit := false
	if lightweight() and direct:
		# A shock must reach both the building centre in plan and a support in 3D.
		if (global_position-origin).slide(Vector3.UP).length()>radius:
			return
		var r = profile.width*.39
		for x in [-r,r]:
			for z in [-r,r]:
				if origin.distance_to(global_position+Vector3(x,6,z))<=radius:
					full_hit = true
		if not full_hit:
			return
	# After shear failure an exposed stump has no upper slab to brace it.
	# Only shock loading is amplified, never a punch through an existing hole.
	if dropped and reinforced:
		damage = roundi(damage*1.70)
	hit_cell(index,origin,damage,global_position-origin,full_hit)

func crack(index: int, local: Vector3, strength: float):
	if hp[index]<=0 or cracked[index]>strength:
		return
	var p = local
	cracked[index] = strength
	cells[index].skin.set_instance_shader_parameter("crack_origin",p)
	cells[index].skin.set_instance_shader_parameter("crack_amount",strength)

func neighbours(index: int):
	var list = [index^1,index^2]
	if index>=4:
		list.append(index-4)
	if index+4<hp.size():
		list.append(index+4)
	return list

func disable_cell(index: int):
	var cell = cells[index]
	cell.body.collision_layer = 0
	cell.body.collision_mask = 0
	cell.shape.set_deferred("disabled",true)

func hit_cell(index: int, point: Vector3, damage: int, direction: Vector3, direct := false):
	if state==State.COLLAPSING or index<0 or index>=hp.size() or hp[index]<=0 or damage<=0:
		return
	if direct and lightweight():
		# A light frame distributes a direct blow down the struck bay and
		# its closest adjoining bay. Never remove an intact building by fiat.
		var across := index ^ (1 if absf(direction.z)>=absf(direction.x) else 2)
		var load_per_bay := maxi(1,roundi(damage*.6))
		if easy_front and damage>=DemoConfig.PUNCH[0]: load_per_bay=maxi(load_per_bay,profile.hp)
		hit_cell(index,point,load_per_bay,direction)
		hit_cell(across,point,load_per_bay,direction)
		return
	last_cell = index
	var k := index/4
	var local = point-global_position
	var center = cell_centres[index]
	var extent = collider_size*.5
	var contact = local.clamp(center-extent,center+extent)
	var fall := direction.slide(Vector3.UP).normalized()
	if fall.is_zero_approx():
		fall = -center.slide(Vector3.UP).normalized()
	# Blasts and domino impacts can originate inside the envelope.
	if maxf(absf(contact.x),absf(contact.z))<profile.width*.5-.001:
		var axis = fall.abs().max_axis_index()
		contact[axis] = signf(center[axis])*profile.width*.5
	if state==State.INTACT:
		state = State.GLASS_BROKEN
		award(profile.total_usd*15/100)
	var debit = mini(damage,hp[index])
	hp[index] -= debit
	tier_hp[k] -= debit
	if hp[index]>0:
		crack(index,contact,.75)
		var severity: float = 1.-float(hp[index])/(CELL_HP if reinforced else profile.hp)
		var cut_size: float=profile.width*(.015+.108*severity*severity)
		carve(contact,cut_size)
		Rooms.reveal(self,index,contact,cut_size)
		EventBus.building_burst.emit(global_position+contact,-fall,0.,false)
		preload("res://scenes/fx/spall.gd").burst(get_parent(),global_position+contact,-fall,profile.width*.064,false)
		return
	state = State.FLOORS_DAMAGED
	var cell = cells[index]
	disable_cell(index)
	cell.skin.name = "PiercedFacade"
	cell.stump.show()
	carve(contact,profile.width*.305)
	Rooms.reveal(self,index,contact,profile.width*.305)
	for other in neighbours(index):
		if hp[other]>0:
			cells[other].frame.show()
			crack(other,contact,.6)
	refresh_details()
	EventBus.building_burst.emit(global_position+contact,-fall,profile.width*.31,false)
	preload("res://scenes/fx/spall.gd").burst(get_parent(),global_position+contact,-fall,profile.width*.18,false)
	if lightweight():
		if hp.count(0)>=2:
			collapse(fall)
		else:
			award(profile.total_usd*35/400)
		return
	award(CELL_USD)
	var lost := 0
	var gap := Vector3.ZERO
	for j in range(4*k,4*k+4):
		if hp[j]==0:
			lost += 1
			gap += cell_centres[j].slide(Vector3.UP)
	var above := false
	for j in range(4*(k+1),hp.size()):
		if hp[j]>0:
			above = true
			break
	# Opposite corners cancel in plan. Only adjacent losses have a common edge.
	if lost==4:
		for i in range(4*k,4*k+4):
			cells[i].root.hide()
	if lost>=3:
		top_cut = mini(top_cut,k)
	if above and (lost>=3 or (lost==2 and not gap.is_zero_approx())):
		detach(k,gap.normalized() if not gap.is_zero_approx() else fall)
	else:
		update_roof()
	if remaining()==0:
		retire(fall)

func refresh_details():
	for entry in label_nodes:
		if is_instance_valid(entry.node):
			entry.node.visible = hp[entry.a]>0 and hp[entry.b]>0
	for entry in roof_nodes:
		if is_instance_valid(entry.node):
			entry.node.visible = hp[entry.index]>0

func update_roof():
	roof_height = 0.
	for i in hp.size():
		if hp[i]>0:
			roof_height = (i/4+1)*rise
	anchor.position.y = minf(roof_height,top_cut*rise)
	anchor.visible = anchor.position.y>=DemoConfig.ROPE.min_y
	height_changed.emit(roof_height)

func retire(fall: Vector3):
	state = State.COLLAPSING
	remove_from_group("buildings")
	height_changed.emit(0.)
	if not dropped:
		EventBus.collapsed.emit(global_position,fall)
		EventBus.tower_collapsed.emit(global_position)
	queue_free()

# The ownership and score transfer is synchronous. Scene-tree work is deferred.
func detach(k: int, fall: Vector3):
	var first := (k+1)*4
	var stop := hp.size()
	while stop>first and hp[stop-1]<0:
		stop -= 1
	var live := []
	var visuals := []
	for i in range(first,stop):
		if hp[i]>0:
			live.append(i)
			tier_hp[i/4] -= hp[i]
			disable_cell(i)
			if i/4==k+1:
				cells[i].frame.show()
		if hp[i]>=0:
			visuals.append(cells[i].root)
		hp[i] = -1
	if k>=0:
		for i in range(k*4,k*4+4):
			if hp[i]>0:
				cells[i].frame.show()
			for mesh in [cells[i].skin,cells[i].frame,cells[i].stump]:
				mesh.set_instance_shader_parameter("tear_plane",Vector2((k+1)*rise,-1.))
		top_cut = mini(k,top_cut)
		award(live.size()*CELL_USD)
	else:
		state = State.COLLAPSING
		remove_from_group("buildings")
		award(profile.total_usd-scored_usd)
	for entry in roof_nodes:
		if entry.index>=first:
			visuals.append(entry.node)
	roof_nodes.clear()
	if k<0:
		for entry in label_nodes:
			visuals.append(entry.node)
		label_nodes.clear()
	update_roof()
	EventBus.collapsed.emit(global_position,fall)
	EventBus.building_fell.emit(profile.stories)
	var drop := not dropped
	dropped = true
	spawn_upper.call_deferred(first/4,ceili(stop/4.),live,visuals,fall,drop)

func spawn_upper(first,stop,live,visuals,fall,drop):
	var body := Upper.new()
	get_parent().add_child(body)
	body.setup(self,first,stop,live,visuals,fall,drop)
	if first==0 or remaining()==0:
		queue_free()

func collapse(direction: Vector3):
	if state==State.COLLAPSING:
		return
	var fall := direction.slide(Vector3.UP).normalized()
	if fall.is_zero_approx():
		fall = Vector3.FORWARD
	detach(-1,fall)
