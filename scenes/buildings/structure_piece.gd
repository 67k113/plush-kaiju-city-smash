extends RigidBody3D

# One dynamic body for a connected stack of fractured slabs, never per window.
static var hulls := {}
static var broken_materials := {}
var age := 0.0
var released := false
var struck := false
var half_height := 0.0
var shed := false
var speed := 0.0

func prepare(piece: MeshInstance3D, height: float):
	freeze = true
	hide()
	collision_layer = 0
	collision_mask = 0
	position = piece.position
	piece.reparent(self,false)
	piece.position = Vector3.ZERO
	half_height = height*.5
	# Project a concrete slab onto XZ. Discard overhanging rebar and inset
	# each shared fracture slightly to avoid explosive initial penetration.
	var mesh := piece.mesh
	for i in mesh.get_surface_count():
		var slot = mesh.surface_get_material(i).resource_name
		if slot in ["Cement","Brick"]:
			if not broken_materials.has(slot):
				var mat := ShaderMaterial.new()
				mat.shader = preload("res://shaders/fracture.gdshader")
				mat.set_shader_parameter("masonry",slot=="Brick")
				broken_materials[slot] = mat
			piece.set_surface_override_material(i,broken_materials[slot])
	if not hulls.has(mesh):
		var outline := PackedVector2Array()
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i).resource_name=="Cement":
				for pt in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					outline.append(Vector2(pt.x,pt.z)*.851)
		var points := PackedVector3Array()
		for p in Geometry2D.convex_hull(outline):
			for y in [-1,1]:
				points.append(Vector3(p.x,y*half_height*.94,p.y))
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		hulls[mesh] = hull
	var shape := CollisionShape3D.new()
	shape.shape = hulls[mesh]
	add_child(shape)
	gravity_scale = 4.4
	continuous_cd = true
	set_physics_process(false)

func release(axis: Vector3, height: float, index: int, peel: bool):
	if released:
		return
	released = true
	var fraction := position.y/height
	var outward := position.slide(Vector3.UP).normalized()
	var sample := sin(index*53.17+global_position.x*.382+global_position.z*.739)
	var side := Vector3.UP.cross(outward)
	var spin := sample*.85
	var speed_out := 7.3+2.6*sample
	if peel:
		speed_out += 9.
	show()
	collision_layer = 8
	collision_mask = 15
	max_contacts_reported = 2
	contact_monitor = true
	body_entered.connect(on_contact)
	freeze = false
	linear_velocity = axis*(3.2+13.0*fraction)+outward*speed_out+side*spin*4.6
	linear_velocity.y = 2.1*sample-4.0*(1.-fraction)
	angular_velocity = side*(.57+fraction*.59+spin*.6)+Vector3.UP*spin+outward*sample*.43
	set_physics_process(true)

func on_contact(other):
	if struck or age<.12 or speed<8. or other is RigidBody3D:
		return
	struck = true
	var point := global_position
	point.y = maxf(.45,point.y-half_height)
	EventBus.effect.emit("dust",point)
	preload("res://scenes/fx/spall.gd").burst(get_parent(),point,Vector3.UP,6.0,false)

func _physics_process(delta):
	age += delta
	speed = linear_velocity.length()
	if not shed and age>.25+half_height*.034 and half_height>2.:
		shed = true
		var axis := linear_velocity.normalized()
		preload("res://scenes/fx/spall.gd").burst(get_parent(),global_position,axis,half_height*.86,false)
		if half_height>10. and position.y>45.:
			EventBus.effect.emit("dust",global_position)
	if age>3.28:
		# Retire the large physics proxy in the settling cloud.
		get_child(0).scale = Vector3.ONE*maxf(.015,1.-(age-3.28)/.52)
		if age>3.79:
			hide()
			collision_layer = 0
			collision_mask = 0
			freeze = true
			set_physics_process(false)

