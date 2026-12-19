extends Area3D

var head := Node3D.new()
var spent := false

func _ready():
	add_to_group("ball_pickups")
	collision_layer = 0
	collision_mask = 2
	MeshFactory.solid(self,Vector3(13,16,13),Vector3.UP*8)
	preload("res://scenes/fx/signal_ring.gd").make(self,9.7,Color("ffae1a"))
	add_child(head)
	preload("res://scenes/gadgets/wrecking_ball.gd").model(head)
	for i in 16:
		var a = TAU*i/16
		var stripe = MeshFactory.box(self,Vector3(1,0.5,3),Vector3(8*cos(a),0.6,8*sin(a)),Color("ffba22") if i%2 else Color("262833"))
		stripe.rotation.y = -a
	var label = Label3D.new()
	label.text = "50 t"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 80
	label.pixel_size = 0.065
	label.modulate = Color("ffcf47")
	label.position.y = 24
	add_child(label)
	body_entered.connect(collect)

func _process(delta):
	head.rotation.y += delta*2
	head.position.y = 9+sin(head.rotation.y)*1.3

func collect(player):
	if spent or player.finished or player.ball.stocked:
		return
	spent = true
	player.ball.stocked = true
	EventBus.trial_event.emit("ball_pickup")
	queue_free()
