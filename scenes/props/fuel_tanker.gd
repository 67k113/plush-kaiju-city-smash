extends CharacterBody3D

signal detonated_at(point: Vector3)

const HULL := Vector3(6,7.5,19)
const MID := HULL.y*.5

enum Mode { PARKED, HELD, MOVING, SPENT }
var mode := Mode.PARKED
var explosion := Impact.new(DemoConfig.TANK.radius)
var sweep := ShapeCast3D.new()
var probe := ShapeCast3D.new()
var route := PackedVector3Array()
var will_hit := false
var contact := Vector3.ZERO
var visual := Node3D.new()
var arena: Node3D
var edge := Vector2(139,139)

func outside(p):
	return absf(p.x)>edge.x or absf(p.z)>edge.y

var safe_drop := false
var aimed_surface: Variant = null

func _ready():
	add_to_group("tankers")
	arena = get_parent()
	collision_layer = 16
	collision_mask = 4|32
	var hull = MeshFactory.solid(self,HULL,Vector3.UP*MID)
	sweep.shape = hull.shape
	sweep.position.y = MID
	sweep.enabled = false
	sweep.collision_mask = 4|32
	sweep.collide_with_areas = true
	add_child(sweep)
	probe.top_level=true
	probe.enabled=false
	probe.shape=sweep.shape
	probe.collision_mask=sweep.collision_mask
	probe.collide_with_areas=true
	add_child(probe)
	add_child(explosion)
	add_child(visual)
	preload("res://scenes/fx/ground_contact.gd").attach(visual,10.,28.5)
	if MeshFactory.asset(visual,"vehicles/fuel_tanker"):
		return
	MeshFactory.box(visual,Vector3(4,1,13),Vector3.UP*1.4,Color("233342"))
	MeshFactory.box(visual,Vector3(4,4,3),Vector3(0,3,-5),Color("e43718"))
	MeshFactory.box(visual,Vector3(4.1,1,3.1),Vector3(0,4,-5),Color("234760"))
	MeshFactory.box(visual,Vector3(5,5,12),Vector3(0,3.7,1.5),Color("ff581c"),true)
	MeshFactory.box(visual,Vector3(5.1,5.1,2),Vector3(0,3.7,1.5),Color.WHITE,true)
	for x in [-2,2]:
		for z in [-4,3,5]:
			MeshFactory.box(visual,Vector3(1,2,2),Vector3(x,1,z),Color("172638"),true)

func grab(socket):
	mode = Mode.HELD
	collision_layer = 0
	collision_mask = 0
	reparent(socket,false)
	transform = Transform3D(Basis(Vector3.UP,PI/2),Vector3.ZERO)

static func launch(direction,pitch):
	return direction*76+Vector3.UP*clampf(-24.+(pitch+.34)*110.,-62.,43.)

# Account for the front of the chassis, including oblique wall contacts.
# Gravity is integrated before movement, as in _physics_process.
func shot(direction,pitch,hit):
	var at=global_position
	var v=launch(direction,pitch)
	if not hit.is_empty():
		var center=at+Vector3.UP*MID
		# At an angle the leading corner, not the bumper centre, reaches
		# a flat wall first. Offset the launch velocity by half the chassis
		# width over the flight. A closer obstacle still wins the sweep.
		var right: Vector3=direction.cross(Vector3.UP)
		var normal: Vector3=hit.normal
		var side:=normal.dot(right)
		var lateral:=0.
		if absf(normal.y)<.2 and normal.dot(direction)<-.015:
			lateral=(hit.position-center).dot(right)
			if absf(side)>.002: lateral+=signf(side)*HULL.x*.5
		var travel=(hit.position-center).dot(direction)-HULL.z*.5
		if travel<6.:
			at-=direction*(6.-travel)
			travel=6.
		var t=travel/76.
		v+=right*clampf(lateral/t,-39.,39.)
		var dt=1./Engine.physics_ticks_per_second
		var n=floorf(t/dt)
		var drop=60.*dt*(dt*n*(n+1.)*.5+(t-n*dt)*(n+1.))
		var rise=hit.position.y-center.y+drop
		v.y=clampf(rise/t,-95.,125.)
		if t<.32: at.y=maxf(.1,at.y+rise-v.y*t)
	return [at,v]

static func fall(y,vy,dt):
	return maxf(vy-60.*dt,(.1-y)/dt) if y>.101 else 0.

# A box cast can report either end of the same contact edge. Choose the
# aimed point when it lies on that edge, otherwise project its midpoint
# and verify a face really exists there (partial walls may have holes).
func surface_point(cast: ShapeCast3D, center: Vector3, frame: Basis, desired) -> Vector3:
	var actual:=cast.get_collision_point(0)
	if actual.distance_squared_to(center)>pow(HULL.length()*.5+.5,2.): return center
	var normal:=cast.get_collision_normal(0)
	if normal.length_squared()<.99: return actual
	var half:=HULL*.5
	var local_n:=frame.transposed()*normal
	var local:=frame.transposed()*(actual-center)
	for i in 3:
		if absf(local_n[i])<.002: local[i]=0.
	var candidate:=center+frame*local
	if desired is Vector3 and absf(normal.dot(desired-actual))<.12:
		var offset: Vector3=(frame.transposed()*(desired-center)).abs()-half
		if offset[offset.max_axis_index()]<=.20: candidate=desired
	var ray:=PhysicsRayQueryParameters3D.create(candidate+normal*.38,candidate-normal*.38,cast.collision_mask)
	ray.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.normal.dot(normal)>.99:
		return hit.position
	return actual

# Sample the same upright chassis and discrete gravity used by the moving truck.
# Check a short chord first, then refine a possible contact one tick at a time.
func predict(direction: Vector3,pitch: float,hit={}):
	var dt=1./Engine.physics_ticks_per_second
	var solution=shot(direction,pitch,hit)
	var at=solution[0]
	var v=solution[1]
	var frame=Basis.looking_at(direction)
	var center=Vector3.UP*MID
	route=PackedVector3Array([at+center])
	will_hit=false
	var left=ceili(6./dt)
	while left>0:
		var count=mini(left,6 if at.y>.101 else 12)
		var end=at
		var old_v=v
		for j in count:
			v.y=fall(end.y,v.y,dt)
			end+=v*dt
			if outside(end):
				count=j+1
				break
		probe.global_transform=Transform3D(frame,at+center)
		probe.target_position=frame.inverse()*(end-at)
		probe.force_shapecast_update()
		if probe.is_colliding():
			v=old_v
			for j in count:
				v.y=fall(at.y,v.y,dt)
				probe.global_position=at+center
				probe.target_position=frame.inverse()*v*dt
				probe.force_shapecast_update()
				if probe.is_colliding():
					will_hit=true
					contact=at+v*dt*probe.get_closest_collision_safe_fraction()
					route.append(contact+center)
					var surface:=surface_point(probe,contact+center,frame,hit.get("position"))
					if not surface.is_equal_approx(contact+center): route.append(surface)
					return
				at+=v*dt
		at=end
		left-=count
		if outside(at):
			at.x=clampf(at.x,-edge.x,edge.x)
			at.z=clampf(at.z,-edge.y,edge.y)
			if at.y>.101: route.append(at+center)
			at.y=.1
			route.append(at+center)
			break
		route.append(at+center)
	contact=at

func release(origin, direction, shoot,pitch=-.34,hit={}):
	var solution=shot(direction,pitch,hit)
	visual.show()
	reparent(arena)
	global_position=solution[0]
	safe_drop = not shoot
	if safe_drop:
		global_position = Vector3(origin.x,0.1,origin.z)
	global_basis=Basis.looking_at(direction)
	aimed_surface=hit.get("position") if shoot else null
	collision_layer = 16
	collision_mask = 4|32
	mode = Mode.MOVING if shoot else Mode.PARKED
	velocity = solution[1] if shoot else Vector3.ZERO

func _physics_process(delta):
	if mode != Mode.MOVING:
		return
	velocity.y=fall(position.y,velocity.y,delta)
	if position.y<=.101:
		visual.rotation.x -= delta*10
	sweep.target_position = basis.inverse()*velocity*delta
	sweep.force_shapecast_update()
	if sweep.is_colliding():
		position += velocity*delta*sweep.get_closest_collision_safe_fraction()
		var center := global_position+Vector3.UP*MID
		detonate(true,surface_point(sweep,center,global_basis,aimed_surface))
		return
	else:
		position += velocity*delta
	if position.y<0.101:
		position.y = 0.1
		velocity.y = 0
	if outside(position):
		position.x = clampf(position.x,-edge.x,edge.x)
		position.z = clampf(position.z,-edge.y,edge.y)
		if position.y>0.101:
			velocity.x = 0
			velocity.z = 0
			return
		mode = Mode.PARKED
		visual.rotation.x = 0

func can_ignite():
	return not safe_drop and mode in [Mode.PARKED, Mode.MOVING]

func detonate(propagate := true, surface = null):
	if mode == Mode.SPENT:
		return
	mode = Mode.SPENT
	# Camera and reticle use the actual contact. The fuel source remains
	# attached to the chassis so playback can recover its swept position.
	detonated_at.emit(global_position+Vector3.UP*MID if surface==null else surface)
	EventBus.explosion_scored.emit(DemoConfig.TANK.usd)
	EventBus.tanker_exploded.emit()
	explosion.blast(DemoConfig.TANK.damage,propagate)
	HitFeedback.hitstop(0.08,0.65)
	EventBus.effect.emit("fire",global_position+Vector3.UP*6)
	queue_free()
