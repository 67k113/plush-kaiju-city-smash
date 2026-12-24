extends RefCounted

# Only the connected core handles game contacts, item drops and damage.
# The released Voronoi cells are Jolt bodies with their own ground impacts.
const KITS = {
	18:preload("res://assets/models/buildings/shards_18.glb"),
	24:preload("res://assets/models/buildings/shards_24.glb"),
	36:preload("res://assets/models/buildings/shards_36.glb")
}
const Spall = preload("res://scenes/fx/spall.gd")
static var library := {}
var pieces := []
var decks := {}
var schedule := []
var contacts := []
var deck_step:=0.
var deck_pitch:=0.
var crush_start:=-1.
var landing_velocity:=Vector3.ZERO
var landing_spin:=Vector3.ZERO
# The pressure wave continues into the floors above the first street
# contact. Avoid adding all the remaining Jolt bodies in one physics tick.
const CRUSH_TIME:=.18
const RELEASE_LIMIT:=16
var original := []
var started := false
var released := 0
var wall_hits := 0
var base_hits := 0
var ground_hits := 0
var impacts := 0
var bursts := 0
var duration := 0.
var dust_delay := 0.
var acceleration := 0.
var mark_time := 0.
var built := 0
var retiring := []
var next_retire := 0
var lot: Vector3
var material: Material
var base_y: float

static func prepare(width: int):
	if library.has(width): return
	Spall.prepare()
	var kit = KITS[width].instantiate()
	var data := []
	for child in kit.get_children():
		if not child is MeshInstance3D: continue
		var box: AABB = child.mesh.get_aabb()
		var shape := BoxShape3D.new()
		# Inset the proxy so chipped slab tips do not make debris float.
		shape.size = (box.size*.69).max(Vector3.ONE*.24)
		data.append({tier=int(child.name.get_slice("_",1)),floor_index=int(child.name.get_slice("_",2)),mesh=child.mesh,
			box=box,shape=shape,mid=box.get_center()})
	kit.free()
	library[width]=data

func setup(core,building,first: int,stop: int,visuals: Array):
	var r: float = building.profile.width*.5
	var y0: float = building.rise*first+core.height*.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 5678+int(absf(core.start.x*23.+core.start.z*37.))+first*19
	var floors := 9 if building.reinforced else (6 if core.width==24 else 3)
	var pitch: float = building.rise/floors
	duration = clampf(.48+core.height*.018,.74,2.25)
	deck_step=duration/((stop-first)*floors)
	deck_pitch=pitch
	material = building.cells[0].skin.material_override.duplicate()
	base_y=y0
	lot=building.global_position
	for node in visuals:
		if node.name.begins_with("Sector_"):
			original.append(node)
	for item in library[int(core.width)]:
		if item.tier<first or item.tier>=stop: continue
		var injuries: Array = building.cuts_for(item.box)
		var edge = first*building.rise if first>0 and item.tier==first else 0.
		var center: Vector3 = item.mid-Vector3.UP*y0
		var deck: int = (item.tier-first)*floors+item.floor_index
		var start_at: float = deck_step*(deck+.88-.32*center.dot(core.fall)/r+rng.randf_range(-.14,.14))
		var out := center.slide(Vector3.UP).normalized()
		var sideways := Vector3.UP.cross(out)
		var velocity: Vector3 = core.fall*6.5+out*rng.randf_range(7.8,18.6)+sideways*rng.randf_range(-3.2,3.2)
		velocity.y=rng.randf_range(-6.8,-1.4)
		var spin := sideways*rng.randf_range(-1.12,1.2)+out*rng.randf_range(-.93,.93)+Vector3.UP*rng.randf_range(-.84,.84)
		pieces.append({item=item,edge=edge,injuries=injuries,mesh=null,center=center,shape=item.shape,at=start_at,spin=spin,
			deck=deck,normal=Vector3.UP,kick=velocity,body=null,age=0.,ground=-1.,extras=[]})
	schedule=pieces.duplicate()
	schedule.sort_custom(func(a,b):return a.at<b.at)
	# Signage and rooftop plant follow the nearest section, never an empty pivot.
	for node in visuals:
		if node in original or not node.visible: continue
		var target: Vector3 = node.position
		if node is GeometryInstance3D:
			target=node.transform*node.get_aabb().get_center()
		var closest = null
		var distance := INF
		for part in pieces:
			var d: float = part.center.distance_squared_to(target)
			if d<distance:
				distance=d
				closest=part
		if closest: closest.extras.append(node)

# Spread mesh uploads over the yielding interval, before the first drop.
func build_batch(core,limit: int):
	while built<mini(limit,pieces.size()):
		var part=pieces[built]
		var mesh := MeshInstance3D.new()
		mesh.mesh=part.item.mesh
		mesh.material_override=material
		mesh.set_instance_shader_parameter("lot_origin",lot)
		mesh.set_instance_shader_parameter("split_pivot",part.item.mid)
		mesh.position=Vector3.DOWN*base_y
		mesh.hide()
		for j in part.injuries.size():
			mesh.set_instance_shader_parameter("cut%d"%j,part.injuries[j][1])
		mesh.set_meta("cut_count",part.injuries.size())
		if part.edge>0.:
			mesh.set_instance_shader_parameter("tear_plane",Vector2(part.edge,1.))
		if not decks.has(part.deck):
			var layer := Node3D.new()
			core.add_child(layer)
			decks[part.deck]=layer
		decks[part.deck].add_child(mesh)
		for extra in part.extras: extra.reparent(decks[part.deck],true)
		part.mesh=mesh
		built+=1

func start():
	if started: return
	started=true
	for node in original: node.hide()
	for part in pieces: part.mesh.show()

func eject(core,part,smash: bool):
	part.center.y+=decks[part.deck].position.y
	var body := RigidBody3D.new()
	body.name="DetachedSlab"
	body.top_level=true
	body.collision_layer=0
	body.collision_mask=5
	body.gravity_scale=5.45
	body.angular_damp=.24
	body.mass=maxf(1.,part.shape.size.length()*7.)
	body.contact_monitor=true
	body.max_contacts_reported=1
	var shape := CollisionShape3D.new()
	shape.shape=part.shape
	body.add_child(shape)
	body.transform=core.global_transform*Transform3D(Basis.IDENTITY,part.center)
	core.add_child(body)
	body.add_to_group("falling_slabs")
	part.mesh.reparent(body,true)
	for item in part.extras:
		item.reparent(body,true)
	var radial: Vector3 = core.global_basis*part.center
	var linear: Vector3=landing_velocity if smash else core.linear_velocity
	var spin: Vector3=landing_spin if smash else core.angular_velocity
	var v: Vector3 = linear+spin.cross(radial-core.global_basis*core.center_of_mass)
	var kick: Vector3 = core.global_basis*part.kick
	if smash:
		v*=.46
		kick=kick*1.65+Vector3.UP*4.
	body.linear_velocity = (v+kick).limit_length(86.)
	body.angular_velocity = spin+core.global_basis*part.spin*(1.8 if smash else 1.)
	body.body_entered.connect(struck.bind(part),CONNECT_ONE_SHOT)
	part.body=body
	part.mesh.set_instance_shader_parameter("fatigue",-mark_time)
	released+=1
	if not smash and released%12==1:
		var at: Vector3 = body.global_position
		EventBus.building_burst.emit(at,kick.normalized(),7.,false)
		Spall.burst(core.get_parent(),at,kick.normalized(),5.,false)

func struck(other,part):
	if other.collision_layer & 4:
		var box: AABB = other.get_parent().bounds(other.get_meta("cell"))
		var point: Vector3 = part.body.global_position
		part.normal=(point-point.clamp(box.position,box.end)).normalized()
		if part.normal.is_zero_approx(): part.normal=Vector3.UP
		if other.get_parent().get_instance_id()==part.body.get_parent().source_id:
			base_hits+=1
		else:
			wall_hits+=1
	else:
		ground_hits+=1
	part.ground=0.
	contacts.append(part)
	impacts+=1

func advance(core,delta: float,landing: bool):
	if not started: return
	dust_delay-=delta
	mark_time+=delta
	material.set_shader_parameter("collapse_clock",Vector2(mark_time,smoothstep(.25,1.09,core.elapsed) if landing else 0.))
	while next_retire<retiring.size() and mark_time-retiring[next_retire].ground>=1.15:
		retiring[next_retire].mesh.queue_free()
		next_retire+=1
	var clock: float = mark_time+acceleration
	if landing:
		if crush_start<0.:
			crush_start=clock
			landing_velocity=core.linear_velocity
			landing_spin=core.angular_velocity
		var front:=lerpf(crush_start,duration+deck_step,clampf(core.elapsed/CRUSH_TIME,0.,1.))
		clock=maxf(clock,front)
	if released<schedule.size():
		# Move a deck only once, regardless of its number of fragments.
		# Equipment is parented to the same deck until it is detached.
		var front: float=clock/deck_step
		var travel:=deck_pitch*(.68 if core.pivots_on_ground else .38)
		for level in decks:
			var node: Node3D=decks[level]
			if node.get_child_count()>0: node.position.y=-minf(level,front)*travel
		var end:=mini(released+RELEASE_LIMIT,schedule.size())
		while released<end and clock>=schedule[released].at:
			eject(core,schedule[released],landing)
		for i in range(released,schedule.size()):
			var part=schedule[i]
			if clock<part.at-.25: break
			part.mesh.set_instance_shader_parameter("fatigue",.8*smoothstep(part.at-.25,part.at,clock))
	# One callback per first impact, with no per-frame scan of flying bodies.
	for part in contacts:
		var body: RigidBody3D = part.body
		# Keep the exact world transform for the four GPU sub-fragments.
		# Release the solver body as soon as its first contact is consumed.
		part.mesh.top_level=true
		part.mesh.reparent(core,true)
		body.queue_free()
		retiring.append(part)
		if dust_delay<=0. or (part.normal.y<.6 and bursts<15):
			var at := body.global_position
			if at.y<6.: at.y=1.2
			Spall.burst(core.get_parent(),at,part.normal*.6,3.8,false)
			EventBus.building_burst.emit(at,part.normal,7.,false)
			bursts+=1
			dust_delay=.105
		# Stamp contact once. The material handles the remaining animation.
		part.ground=mark_time
		part.mesh.set_instance_shader_parameter("collision_burst",Vector4(part.normal.x,part.normal.y,part.normal.z,mark_time))
	contacts.clear()
