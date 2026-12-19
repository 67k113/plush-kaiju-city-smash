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

# Keep manual pitch independent from the automatic overhead view.
func _physics_process(_delta):
	var space = get_world_3d().direct_space_state
	var back = Basis(Vector3.UP,rotation.y).z
	var safe_pitch = rotation.x
	for pitch in [rotation.x,-0.82,-1.15,-1.48,-PI/2]:
		if pitch > rotation.x:
			continue
		safe_pitch = pitch
		var offset = (back*cos(pitch)-Vector3.UP*sin(pitch))*48.0
		var ray = PhysicsRayQueryParameters3D.create(global_position,global_position+offset,4)
		if space.intersect_ray(ray).is_empty():
			break
	$Arm.rotation.x = safe_pitch-rotation.x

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
	$Arm/Camera.h_offset = minf(21,$Arm.get_hit_length()*0.21)*clampf(1.0+2.0*$Arm.rotation.x,0,1) + randf_range(-2,2)*shake
	$Arm/Camera.v_offset = randf_range(-2,2)*shake
	$Arm/Camera.fov = lerpf($Arm/Camera.fov,60 if player.aiming else 72,1-exp(-delta*9))
