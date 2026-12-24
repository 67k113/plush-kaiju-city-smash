extends Area3D

var head := Node3D.new()
var spent := false
static var platform: CylinderMesh

var marker_range:=0.

func _ready():
	add_to_group("ball_pickups")
	collision_layer = 0
	collision_mask = 2
	MeshFactory.solid(self,Vector3(13,16,13),Vector3.UP*8)
	if not platform:
		platform=CylinderMesh.new()
		platform.top_radius=8.48
		platform.bottom_radius=8.69
		platform.radial_segments=64
		platform.rings=1
		platform.height=.42
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/lifting_pad.gdshader")
		mat.set_shader_parameter("plate",preload("res://assets/surfaces/steel_color.jpg"))
		platform.material=mat
	var plate:=MeshInstance3D.new()
	plate.mesh=platform
	plate.position.y=.237
	add_child(plate)
	preload("res://scenes/fx/ground_contact.gd").attach(self,15.,15.,.96)
	var ring=preload("res://scenes/fx/signal_ring.gd").make(self,9.25,Color("ffae1a"))
	ring.position.y=.48
	ring.mesh.inner_radius=8.93
	add_child(head)
	preload("res://scenes/gadgets/wrecking_ball.gd").model(head)
	var label = Label3D.new()
	label.text = "50 t"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 80
	label.fixed_size = true
	label.pixel_size = .00037 if marker_range else .00054
	label.visibility_range_end=marker_range
	if marker_range: label.visibility_range_end_margin=7.
	label.modulate = Color("ffcf47")
	label.position.y = 20.8
	add_child(label)
	body_entered.connect(collect)

func _process(delta):
	head.rotation.y += delta*2
	head.position.y = 5.97+sin(head.rotation.y)*.43

func collect(player):
	if spent or player.finished or player.ball.stocked:
		return
	spent = true
	player.ball.stocked = true
	EventBus.trial_event.emit("ball_pickup")
	queue_free()
