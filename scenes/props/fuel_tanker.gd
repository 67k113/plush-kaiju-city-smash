extends CharacterBody3D

enum Mode { PARKED, HELD, MOVING, SPENT }
var mode := Mode.PARKED
var explosion := Impact.new(DemoConfig.TANK.radius)
var sweep := ShapeCast3D.new()
var visual := Node3D.new()
var arena: Node3D
var safe_drop := false

func _ready():
	add_to_group("tankers")
	arena = get_parent()
	collision_layer = 16
	collision_mask = 4|32
	var hull = MeshFactory.solid(self,Vector3(4,5,13),Vector3.UP*2.6)
	sweep.shape = hull.shape
	sweep.position.y = 2.6
	sweep.enabled = false
	sweep.collision_mask = 4|32
	sweep.collide_with_areas = true
	add_child(sweep)
	add_child(explosion)
	add_child(visual)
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

func release(origin, direction, shoot):
	reparent(arena)
	safe_drop = not shoot
	if safe_drop:
		global_position = Vector3(origin.x,0.1,origin.z)
	look_at(global_position+direction)
	collision_layer = 16
	collision_mask = 4|32
	mode = Mode.MOVING if shoot else Mode.PARKED
	velocity = direction*76+Vector3.DOWN*24 if shoot else Vector3.ZERO

func _physics_process(delta):
	if mode != Mode.MOVING:
		return
	if position.y>0.101:
		velocity.y = maxf(velocity.y-60*delta,(0.1-position.y)/delta)
	else:
		velocity.y = 0
		visual.rotation.x -= delta*10
	sweep.target_position = basis.inverse()*velocity*delta
	sweep.force_shapecast_update()
	if sweep.is_colliding():
		position += velocity*delta*sweep.get_closest_collision_safe_fraction()
		detonate()
		return
	else:
		position += velocity*delta
	if position.y<0.101:
		position.y = 0.1
		velocity.y = 0
	if maxf(abs(position.x),abs(position.z))>139:
		position.x = clampf(position.x,-139,139)
		position.z = clampf(position.z,-139,139)
		if position.y>0.101:
			velocity.x = 0
			velocity.z = 0
			return
		mode = Mode.PARKED
		visual.rotation.x = 0

func can_ignite():
	return not safe_drop and mode in [Mode.PARKED, Mode.MOVING]

func detonate():
	if mode == Mode.SPENT:
		return
	mode = Mode.SPENT
	EventBus.damage_scored.emit(DemoConfig.TANK.usd)
	explosion.blast(DemoConfig.TANK.damage,true)
	HitFeedback.hitstop(0.08,0.65)
	var ball = MeshFactory.box(arena,Vector3.ONE,global_position+Vector3.UP*6,Color("ff8126"),true)
	var tween = ball.create_tween()
	tween.tween_property(ball,"scale",Vector3.ONE*48,0.16)
	tween.tween_property(ball,"scale",Vector3.ONE,0.22)
	tween.tween_callback(ball.queue_free)
	queue_free()
