extends Node3D

const CFG = DemoConfig.BALL
var stocked := false
var remaining := 0.0
var pulses := 0
@onready var player = get_parent()

static func model(parent,spinning=false):
	var asset = MeshFactory.asset(parent,"gadgets/wrecking_ball")
	if asset:
		asset.position.y = -4.5
		asset.get_node("Chain").visible = not spinning
		return
	var ball = MeshFactory.box(parent,Vector3.ONE*9,Vector3.ZERO,Color("273245"),true)
	ball.material_override.metallic = 0.8
	for i in 2:
		var ring = MeshInstance3D.new()
		ring.mesh = TorusMesh.new()
		ring.mesh.inner_radius = 4.1
		ring.mesh.outer_radius = 4.8
		ring.rotation.z = PI/2*i
		ring.material_override = StandardMaterial3D.new()
		ring.material_override.albedo_color = Color("ffb730")
		parent.add_child(ring)

func _ready():
	hide()
	var head = Node3D.new()
	add_child(head)
	head.position = Vector3(CFG.radius,6,0)
	model(head,true)
	add_trail()
	for i in 12:
		var link = MeshInstance3D.new()
		link.mesh = TorusMesh.new()
		link.mesh.inner_radius = 0.62
		link.mesh.outer_radius = 1.08
		link.mesh.rings = 12
		link.mesh.ring_segments = 6
		link.scale.x = 1.75
		link.rotation.x = PI/2*(i%2)
		link.position.x = 9+i*1.45
		link.position.y = 24-(link.position.x-9)*18/(CFG.radius-9)
		link.rotation.z = -0.76
		add_child(link)

func add_trail():
	var trail = MeshInstance3D.new()
	var strip = ImmediateMesh.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,mat)
	for i in 33:
		var t = i/32.0
		var radial = Vector3(cos(t*PI),0,sin(t*PI))
		for side in [-1,1]:
			strip.surface_set_color(Color(1,0.65,0.12,0.8*(1-t)))
			strip.surface_add_vertex(radial*(CFG.radius+side*1.45*(1-t))+Vector3.UP*6)
	strip.surface_end()
	trail.mesh = strip
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)

func activate():
	if not stocked or remaining>0 or player.finished:
		return
	stocked = false
	remaining = CFG.duration
	pulses = 0
	show()
	EventBus.trial_event.emit("ball")

func _physics_process(delta):
	if remaining<=0:
		return
	if player.finished:
		remaining = 0
		hide()
		return
	remaining = maxf(0,remaining-delta)
	var elapsed = CFG.duration-remaining
	global_rotation.y = TAU*elapsed/CFG.interval
	while (pulses+1)*CFG.interval<=elapsed+0.00001:
		pulses += 1
		sweep()
	if remaining<0.00001:
		remaining = 0
		hide()

func sweep():
	var center = global_position+Vector3.UP*6
	for b in get_tree().get_nodes_in_group("buildings"):
		for i in b.pillars.size():
			if b.hp[i]>0 and center.distance_to(b.pillars[i].global_position)<=CFG.radius:
				b.shatter()
				b.hit_pillar(i,CFG.damage,b.global_position-center)
				if b.state>=b.State.COLLAPSING:
					break
	for car in get_tree().get_nodes_in_group("security"):
		if global_position.distance_to(car.global_position)<=CFG.radius:
			car.launch(global_position,CFG.damage)
