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

func _process(delta):
	var stick = Input.get_vector("look_left","look_right","look_up","look_down")
	if stick.length()>0:
		turn(stick.normalized()*pow(stick.length(),1.35)*delta*3)
	if centering:
		rotation.y = lerp_angle(rotation.y,player.rotation.y,1-exp(-delta*9))
		rotation.x = lerp_angle(rotation.x,-0.34,1-exp(-delta*9))
		centering = absf(angle_difference(rotation.y,player.rotation.y))>0.01 or absf(rotation.x+0.34)>0.01
	position = player.position+Vector3.UP*31
	var shake = HitFeedback.trauma**2
	$Arm/Camera.h_offset = minf(21,$Arm.get_hit_length()*0.21) + randf_range(-2,2)*shake
	$Arm/Camera.v_offset = randf_range(-2,2)*shake
	$Arm/Camera.fov = lerpf($Arm/Camera.fov,60 if player.aiming else 72,1-exp(-delta*9))
	player.get_node("VisualPivot").visible = $Arm.get_hit_length()>20
