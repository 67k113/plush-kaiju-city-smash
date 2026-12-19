extends Node3D

var centering := false
@onready var player = get_parent().get_node("Kaiju")

func _ready():
	rotation.x = -0.43
	rotation.y = 0.32
	position = player.position + Vector3.UP*31

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative*0.003)
	if event.is_action_pressed("camera_reset"):
		centering = true

func turn(amount):
	centering = false
	rotation.y -= amount.x
	rotation.x = clampf(rotation.x-amount.y,-PI/4,PI/12)

var obscuring := []
var veiled := []
var faded := []
var corridor := BoxShape3D.new()
var extra_yaw := 0.0
var auto_tilt := 0.0
var shoulder := 0.0

func _physics_process(_delta):
	var space = get_world_3d().direct_space_state
	var focus = player.global_position+Vector3.UP*31
	# Test the preferred position first. In narrow alleys look along the wall.
	for candidate in [Vector2(0,rotation.x),Vector2(0,-0.86),Vector2(0,-1.15),
			Vector2(1.25,-0.55),Vector2(-1.25,-0.55),Vector2(1.57,-0.55),
			Vector2(-1.57,-0.55),Vector2(0,-1.56)]:
		extra_yaw = candidate.x
		auto_tilt = candidate.y-rotation.x
		var back = Basis(Vector3.UP,rotation.y+extra_yaw).z
		var offset = (back*cos(candidate.y)-Vector3.UP*sin(candidate.y))*56
		var ray = PhysicsRayQueryParameters3D.create(focus,focus+offset,4)
		if not space.intersect_ray(ray).is_empty():
			continue
		var side = back.cross(Vector3.UP)*9
		var clear = true
		for edge in [focus+side,focus-side]:
			ray.from = edge.move_toward(focus+offset,6)
			ray.hit_from_inside = true
			if not space.intersect_ray(ray).is_empty():
				clear = false
				break
		if clear:
			break
	$Arm.global_basis = Basis(Vector3.UP,rotation.y+extra_yaw)*Basis(Vector3.RIGHT,rotation.x+auto_tilt)
	# SpringArm sweeps the centre line only. Check the actual shoulder view too.
	shoulder = minf(21,$Arm.get_hit_length()*0.21)*clampf(1.0+2.0*auto_tilt-absf(extra_yaw),0,1)
	var eye = focus+$Arm.global_basis.z*$Arm.get_hit_length()
	while shoulder>0:
		var shifted = eye+$Arm.global_basis.x*shoulder
		var scan = PhysicsRayQueryParameters3D.create(focus,shifted,4)
		scan.hit_from_inside = true
		if space.intersect_ray(scan).is_empty():
			break
		shoulder = maxf(0,shoulder-4.2)
	fade_blockers(space,focus)

func fade_blockers(space,focus):
	for mesh in faded:
		if is_instance_valid(mesh):
			mesh.transparency = 0
	faded.clear()
	var eye = $Arm/Camera.get_camera_transform().origin
	var length = eye.distance_to(focus)
	if length<1:
		return
	corridor.size = Vector3(39,64,length+12)
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = corridor
	query.transform = Transform3D($Arm.global_basis,(eye+focus)/2)
	query.collision_mask = 12 if absf(extra_yaw)>0 or auto_tilt< -0.5 else 8
	for hit in space.intersect_shape(query,144):
		var part = hit.collider
		var meshes = part.get_children()
		if part.collision_layer==4:
			var tower = part.get_parent()
			if not tower.is_in_group("buildings") or player.position.distance_to(tower.position)>45:
				continue
			meshes = part.find_children("*","MeshInstance3D",true,false)
			meshes += tower.shell.get_children()
		for mesh in meshes:
			if mesh is MeshInstance3D:
				mesh.transparency = 0.96 if part.collision_layer==8 else 0.82
				faded.append(mesh)

# Test the rendered camera after SpringArm, character and shoulder motion.
# Leave node visibility and all collision shapes under the destruction system.
func clear_sightline():
	for mesh in obscuring:
		if is_instance_valid(mesh):
			mesh.layers = 1
	obscuring.clear()
	for mesh in veiled:
		if is_instance_valid(mesh) and mesh not in faded:
			mesh.transparency = 0
	veiled.clear()
	var view = $Arm/Camera.get_camera_transform()
	var eye = view.origin
	var center = player.global_position+Vector3.UP*32
	var across = view.basis.x*11
	var samples = [center,center+Vector3.UP*21,center+across,center-across]
	for b in get_tree().get_nodes_in_group("buildings"):
		var w = b.profile.width+1.2
		var height = 12+(b.profile.height-12)*0.25*(4-b.floor_hp.count(0))
		var bounds = AABB(b.global_position-Vector3(w/2,0,w/2),Vector3(w,height+1,w))
		var blocked = bounds.has_point(eye)
		for point in samples:
			# Ignore the final metres of the segment where an arm touches its target.
			var end = point.move_toward(eye,7)
			if bounds.intersects_segment(eye,end)!=null:
				blocked = true
				break
		if blocked:
			# Keep supports and a faint facade visible so the target stays readable.
			for branch in [b.shell]+b.floors:
				for mesh in branch.find_children("*","MeshInstance3D",true,false):
					if bounds.grow(2).has_point(eye):
						mesh.layers = 0
						obscuring.append(mesh)
					else:
						mesh.transparency = 0.91
						veiled.append(mesh)
	# Tumbling debris can cross the camera after the physics sweep.
	for mesh in faded:
		if is_instance_valid(mesh) and mesh.get_parent() is RigidBody3D:
			var local_eye = mesh.to_local(eye)
			if mesh.get_aabb().grow(2).has_point(local_eye):
				mesh.layers = 0
				obscuring.append(mesh)

func _process(delta):
	var stick = Input.get_vector("look_left","look_right","look_up","look_down")
	if player.finished:
		rotation.y = lerp_angle(rotation.y,player.rotation.y+PI,1-exp(-delta*3))
		rotation.x = lerpf(rotation.x,-0.18,1-exp(-delta*4))
		$Arm.spring_length = lerpf($Arm.spring_length,76,1-exp(-delta*5))
		centering = false
	elif stick.length()>0:
		turn(stick.normalized()*pow(stick.length(),1.35)*delta*3)
	if centering:
		rotation.y = lerp_angle(rotation.y,player.rotation.y,1-exp(-delta*9))
		rotation.x = lerp_angle(rotation.x,-0.34,1-exp(-delta*9))
		centering = absf(angle_difference(rotation.y,player.rotation.y))>0.01 or absf(rotation.x+0.34)>0.01
	position = player.position+Vector3.UP*31
	var shake = HitFeedback.trauma**2*HitFeedback.intensity
	$Arm/Camera.h_offset = shoulder + randf_range(-2,2)*shake
	$Arm/Camera.v_offset = randf_range(-2,2)*shake
	$Arm/Camera.fov = lerpf($Arm/Camera.fov,60 if player.aiming else 72,1-exp(-delta*9))

	clear_sightline()
