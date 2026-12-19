extends CharacterBody3D

const GRAVITY = 70.0
var finished := false
var wet := 0.0
var stun := 0.0
var immunity := 0.0
var shield := 0.0
var struggle := 0
var harpoons := []
var active_harpoons: int:
	get: return harpoons.size()
var effective_speed: float:
	get:
		var tether = maxf(0.25,1-active_harpoons*DemoConfig.HARPOON.slow)
		return DemoConfig.SPEED*tether*(DemoConfig.WATER.speed if wet>0 else 1.0)
var dirt_scorch_amount := 0.0
var hp: float = 1000.0:
	set(value):
		hp = clampf(value,0,DemoConfig.MAX_HP)
		dirt_scorch_amount = clampf(1.0-hp/DemoConfig.MAX_HP,0,0.85)
		if fleece:
			fleece.set_shader_parameter("dirt_scorch_amount",dirt_scorch_amount)
		if is_node_ready():
			for mesh in pivot.get_children():
				if mesh is MeshInstance3D and mesh.has_meta("clean"):
					mesh.material_override.albedo_color = mesh.get_meta("clean").darkened(dirt_scorch_amount*0.76)
var ball = preload("res://scenes/gadgets/wrecking_ball.gd").new()
var rope = preload("res://scenes/gadgets/grapple_rope.gd").new()
var puff_cooldown := 0.0
var tail: MeshInstance3D
var buffer := ActionBuffer.new()
var fist := Impact.new(16)
var feet := Impact.new(11)
var slam := Impact.new(DemoConfig.SLAM.radius)
var held = null
var aiming := false
var diving := false
var airtime := 0.0
var cooldown := 0.0
var combo := 0
var chain_time := 0.0
var stride := 0.0
var squash := 0.0
var animator: AnimationPlayer
var fleece: ShaderMaterial
var arms := []
var legs := []
var last_punch := -1
var guide: MeshInstance3D
var repeating := false
var grab_pending := false
var release_pending := false
@onready var rig = get_parent().get_node_or_null("Rig")
@onready var pivot = $VisualPivot

func _ready():
	add_child(rope)
	add_child(ball)
	add_child(fist)
	add_child(feet)
	add_child(slam)
	guide = MeshFactory.box(self,Vector3(0.65,0.12,85),Vector3(0,0.42,-55),Color("ffe357"))
	guide.hide()
	fist.position = Vector3(0,17,-19)
	feet.position.y = 2
	var actor = MeshFactory.model(pivot,"res://assets/models/kaiju/plush_platypus_kaiju.glb",build_plush)

	if actor!=pivot:
		animator = actor.find_children("*","AnimationPlayer",true,false)[0]
		for clip in ["Walk","Idle","Cheer","Swing"]:
			animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		for mesh in actor.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var mat = mesh.get_active_material(i)
				if mat and mat.resource_name=="Plush":
					fleece = ShaderMaterial.new()
					fleece.shader = preload("res://shaders/plush_rim_fuzz.gdshader")
					fleece.set_shader_parameter("plush_color",mat.albedo_color)
					fleece.set_shader_parameter("nap",mat.normal_texture)
					fleece.set_shader_parameter("dirt_scorch_amount",dirt_scorch_amount)
					mesh.set_surface_override_material(i,fleece)
				elif mat and mat.resource_name in ["Eye","Bill"]:
					var detail = mat.duplicate()
					if mat.resource_name=="Eye":
						detail.roughness = 0.06
					else:
						detail.albedo_color = Color("f2d479")
					mesh.set_surface_override_material(i,detail)
		play_pose("Idle")

func play_pose(clip):
	if animator and animator.assigned_animation!=clip:
		animator.play(clip,0.085)

func oval(size,pos,tint):
	var mesh = MeshFactory.box(pivot,size,pos,tint,true)
	mesh.set_meta("clean",tint)
	return mesh

func build_plush():
	var cream := Color("fff0d3")
	var gold := Color("ffac26")
	oval(Vector3(32,43,31),Vector3.UP*26,cream)
	oval(Vector3(38,32,35),Vector3.UP*49,cream)
	oval(Vector3(24,7,17),Vector3(0,45,-17),gold)
	tail = oval(Vector3(16,7,30),Vector3(0,10,20),Color("c88648"))
	tail.rotation.x = 0.24
	for s in [-1,1]:
		oval(Vector3(3.5,4,4),Vector3(8*s,52,-15),Color("211925"))
		oval(Vector3.ONE*1.2,Vector3(8*s+0.5,52.7,-16.8),Color.WHITE)
		oval(Vector3(5,2,3),Vector3(12*s,47,-12),Color("fc9585"))
		arms.append(oval(Vector3(10,22,11),Vector3(s*15,28,0),cream))
		legs.append(oval(Vector3(14,11,18),Vector3(s*8,5.5,-3),gold))
	return pivot

func clear_actions():
	buffer.clear()
	repeating = false
	grab_pending = false
	aiming = false
	release_pending = false

func _input(event):
	if finished:
		return
	if event.is_action_pressed("interact_grab"):
		grab_pending = true
	for action in ActionBuffer.ORDER:
		if event.is_action_pressed(action):
			buffer.push(action)
	if event.is_action_released("attack_primary"):
		repeating = false
		if held and (aiming or buffer.pending.has("attack_primary")):
			release_pending = true

func nearest_tanker():
	var nearest = null
	var dist = DemoConfig.TANK.reach
	for tank in get_tree().get_nodes_in_group("tankers"):
		var d = global_position.distance_to(tank.global_position)
		if tank.mode == tank.Mode.PARKED and d<=dist:
			dist = d
			nearest = tank
	return nearest

# Keep deep penetration recovery horizontal, even during stun or rope travel.
func resolve_floor_overlap():
	var radius: float = $Capsule.shape.radius
	for b in get_tree().get_nodes_in_group("buildings"):
		var half_width: float = b.profile.width*0.5
		var local = Vector2(position.x-b.position.x,position.z-b.position.z)
		if maxf(absf(local.x),absf(local.y))>half_width+radius:
			continue
		var edge = local.clampf(-half_width,half_width)
		var offset = local-edge
		if offset.length_squared()>=radius*radius or b.floor_hp[0]<=0:
			continue
		var roof = 12.0+(b.profile.height-12.0)*(4-b.floor_hp.count(0))/4
		var gap = maxf(0,position.y+radius-roof)
		var reach = sqrt(maxf(0,radius*radius-gap*gap))
		if offset.length()+0.001>=reach:
			continue
		if offset.is_zero_approx():
			var axis = local.abs().max_axis_index()
			edge[axis] = half_width if local[axis]>=0 else -half_width
			offset[axis] = signf(edge[axis])
		var corrected = edge+offset.normalized()*(reach+0.01)
		position.x = b.position.x+corrected.x
		position.z = b.position.z+corrected.y

func _physics_process(delta):
	if finished:
		return
	resolve_floor_overlap()
	wet = maxf(0,wet-delta)
	shield = maxf(0,shield-delta)
	stun = maxf(0,stun-delta)
	immunity = maxf(0,immunity-delta)
	puff_cooldown -= delta
	for car in harpoons.duplicate():
		if not is_instance_valid(car) or position.distance_to(car.position)>DemoConfig.HARPOON.snap:
			detach(car)
	if active_harpoons:
		hurt(active_harpoons*DemoConfig.HARPOON.dps*delta)
	buffer.advance(delta)
	if not HitFeedback.deadline and buffer.pending.has("gadget_rope"):
		buffer.consume()
		rope.fire(Vector3.FORWARD.rotated(Vector3.UP,rig.rotation.y+rig.extra_yaw))
	elif not HitFeedback.deadline and buffer.pending.has("gadget_use"):
		buffer.consume()
		ball.activate()
	var swinging = rope.active
	rope.tick(delta)
	if swinging:
		animate(delta,0)
		return
	if stun>0:
		velocity = Vector3.DOWN*35
		move_and_slide()
		return
	cooldown -= delta
	chain_time -= delta
	if chain_time<=0:
		combo = 0
	var axis = Input.get_vector("move_left","move_right","move_forward","move_back",0.2)
	var dir = Vector3(axis.x,0,axis.y).rotated(Vector3.UP,rig.rotation.y)
	if held and not rig.centering:
		rotation.y = rig.rotation.y+rig.extra_yaw
	elif dir.length()>0.05:
		rotation.y = lerp_angle(rotation.y,atan2(-dir.x,-dir.z),1-exp(-delta*16))
	velocity.x = dir.x*effective_speed
	velocity.z = dir.z*effective_speed
	velocity.y -= GRAVITY*delta
	if not HitFeedback.deadline and cooldown<=0 and not diving:
		if grab_pending and not held:
			held = nearest_tanker()
			if held:
				clear_actions()
				held.grab($Hands)
				rig.centering = true
		grab_pending = false
		var action = buffer.consume()
		if action=="" and repeating and Input.is_action_pressed("attack_primary") and not held and is_on_floor():
			action = "attack_primary"
		match action:
			"jump":
				if active_harpoons:
					struggle += 1
					if struggle>=DemoConfig.HARPOON.presses:
						detach(harpoons[0])
				elif is_on_floor():
					velocity.y = sqrt(2*GRAVITY*DemoConfig.JUMP_HEIGHT)-GRAVITY*delta/2
					squash = -0.2
			"attack_primary":
				if held:
					aiming = true
					rotation.y = rig.rotation.y+rig.extra_yaw
				else:
					repeating = Input.is_action_pressed("attack_primary")
					strike(false)
			"attack_heavy":
				if not held:
					if is_on_floor() or (position.y<=0.11 and velocity.y<=0):
						strike(true)
					else:
						diving = true
						velocity.y = -105
	if aiming and release_pending:
		play_pose("Throw")
		held.release(global_position,-basis.z,true)
		held = null
		clear_actions()
	move_and_slide()
	position.x = clampf(position.x,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	position.z = clampf(position.z,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	if not is_on_floor():
		airtime += delta
	else:
		if diving:
			diving = false
			slam.blast(DemoConfig.SLAM.damage)
			HitFeedback.hitstop(DemoConfig.SLAM.stop,DemoConfig.SLAM.trauma)
			cooldown = maxf(DemoConfig.SLAM_RECOVERY,DemoConfig.SLAM_CYCLE-airtime)
			last_punch = -1
			squash = 0.36
		airtime = 0.0
		for hit in feet.targets():
			if hit.collider.is_in_group("street"):
				hit.collider.crush()
		if dir.length()>0:
			var before = int(stride/PI)
			stride += delta*8
			if int(stride/PI)>before:
				EventBus.footstep.emit(global_transform,before%2)
				HitFeedback.trauma = maxf(0.15,HitFeedback.trauma)
	guide.visible = aiming
	animate(delta,dir.length())

func strike(sweep):
	var n = 2 if sweep else combo
	play_pose("Punch%d"%(n+1))
	last_punch = n
	cooldown = DemoConfig.SWEEP_RECOVERY if sweep else DemoConfig.PUNCH_RECOVERY[n]
	chain_time = cooldown+0.65
	combo = (n+1)%3
	squash = 0.14
	var touched = {}
	for hit in fist.targets():
		if hit.collider.is_in_group("security"):
			hit.collider.take_damage(DemoConfig.PUNCH[n])
			touched[hit.collider] = true
			continue
		var b = hit.collider.get_parent()
		if b.is_in_group("buildings") and not touched.has(b):
			b.punch(fist.global_position,DemoConfig.PUNCH[n],-basis.z)
			touched[b] = true
			if not sweep:
				break
	if not touched.is_empty():
		HitFeedback.hitstop(DemoConfig.STOPS[n],DemoConfig.SHAKE[n])

func animate(delta,motion):
	squash = lerpf(squash,0,1-exp(-delta*8))
	pivot.scale = Vector3(1+squash*0.4,1-squash,1+squash*0.4)
	pivot.rotation.x = lerpf(pivot.rotation.x,-0.7 if diving else 0.0,1-exp(-delta*15))
	# Pivot the flip at the belly. Keep the head outside the wall on close slams.
	var lean = -sin(pivot.rotation.x)
	pivot.position.z = lean*28
	if lean>0.01:
		var head = global_position+Vector3.UP*42
		var ray = PhysicsRayQueryParameters3D.create(head,head-basis.z*42,4)
		var wall = get_world_3d().direct_space_state.intersect_ray(ray)
		if wall:
			var room = maxf(0,head.distance_to(wall.position)-14)
			pivot.position.z = maxf(pivot.position.z,lean*51-room)
	pivot.position.y = 9 if diving else abs(sin(stride))*motion
	pivot.rotation.z = cos(stride)*motion*0.05
	if animator:
		if rope.active:
			play_pose("Swing")
		elif diving:
			play_pose("Belly")
		elif held:
			play_pose("Grab")
		elif not animator.is_playing() or animator.assigned_animation not in ["Punch1","Punch2","Punch3","Throw"]:
			play_pose("Walk" if motion>0.05 else "Idle")
		return
	for i in arms.size():
		var swing = sin(stride+i*PI)*motion
		legs[i].position.z = -3+swing*5
		legs[i].position.y = 5.5+maxf(0,swing)*3
		var recovery = DemoConfig.PUNCH_RECOVERY[last_punch]
		var reach = clampf((cooldown-recovery+0.32)*5,0,1) if last_punch in [2,i] else 0.0
		if held:
			reach = 0.8
		arms[i].position = Vector3((i*2-1)*(15-6*reach),28,-swing*3-15*reach)
		arms[i].rotation.x = reach*1.45


func drop_tank():
	if held:
		held.release(global_position,-basis.z,false)
		held = null
	clear_actions()
	guide.hide()

func attach(car):
	if shield>0 or finished or car in harpoons or active_harpoons>=DemoConfig.HARPOON.limit:
		return false
	harpoons.append(car)
	EventBus.trial_event.emit("hooked")
	if held:
		drop_tank()
	return true

func detach(car):
	if car not in harpoons:
		return
	harpoons.erase(car)
	struggle = 0
	if is_instance_valid(car):
		car.cooldown = 11.0
		car.beam.hide()

func clear_all_harpoons():
	for car in harpoons.duplicate():
		detach(car)

func spray(delta):
	if shield<=0 and not finished:
		wet = DemoConfig.WATER.dry
		hurt(DemoConfig.WATER.dps*delta)

func hurt(amount):
	if shield>0 or finished:
		return
	hp -= amount
	if puff_cooldown<=0:
		puff_cooldown = 0.5
		fluff()

func missile_hit():
	if shield>0 or finished:
		return
	hurt(DemoConfig.MISSILE.damage)
	if immunity<=0:
		stun = DemoConfig.MISSILE.stun
		immunity = DemoConfig.MISSILE.immunity
		drop_tank()

func fluff():
	EventBus.effect.emit("cotton",global_position+Vector3.UP*29)
