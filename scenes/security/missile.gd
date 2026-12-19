extends Node3D

var locked_ground_pos: Vector3
var origin: Vector3
var elapsed := 0.0
var shell: MeshInstance3D

func _ready():
	add_to_group("missiles")
	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.outer_radius = DemoConfig.MISSILE.diameter/2
	torus.inner_radius = torus.outer_radius-1.2
	ring.mesh = torus
	ring.position = locked_ground_pos+Vector3.UP*0.6
	add_child(ring)
	var red = StandardMaterial3D.new()
	red.albedo_color = Color.RED
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.emission_enabled = true
	red.emission = Color("ff1100")
	red.emission_energy_multiplier = 1.3
	ring.material_override = red
	var pulse = preload("res://scenes/fx/signal_ring.gd").make(self,7,Color("ff1520"))
	pulse.position += locked_ground_pos
	var countdown = pulse.create_tween()
	pulse.set_process(false)
	countdown.tween_property(pulse,"scale",Vector3.ONE*0.04,DemoConfig.MISSILE.delay)
	var laser = MeshFactory.box(self,Vector3(0.4,0.4,origin.distance_to(ring.position)),(origin+ring.position)/2,Color.RED)
	laser.look_at(ring.position)
	laser.material_override = red
	shell = MeshFactory.box(self,Vector3.ONE*3,origin,Color.ORANGE,true)

func _physics_process(delta):
	elapsed += delta
	var t = clampf((elapsed-DemoConfig.MISSILE.delay)/0.8,0,1)
	shell.position = origin.lerp(locked_ground_pos,t)+Vector3.UP*300*t*(1-t)
	if t>=1:
		var p = get_parent().player
		if p.position.distance_to(locked_ground_pos)<=DemoConfig.MISSILE.diameter/2:
			p.missile_hit()
		disarm()

func disarm():
	hide()
	set_physics_process(false)
	queue_free()
