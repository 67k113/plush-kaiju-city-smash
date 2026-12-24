extends CharacterBody3D

const GRAVITY = 70.0
var limit := Vector2(140,140)
var slide_limit := Vector2(132,132)
var health_floor := 0.
var last_damage := ""
var coastal := false
var splash_cooldown := 0.

func bounded(p:Vector3) -> Vector3:
	return Vector3(clampf(p.x,-limit.x,limit.x),p.y,clampf(p.z,-limit.y,limit.y))

func guard_shore(delta):
	position = bounded(position)
	if not coastal: return
	splash_cooldown -= delta
	if position.x>185. and position.y<1. and splash_cooldown<=0 and velocity.length()>1.:
		get_parent().get_node("CBD").splash(Vector3(192,0,position.z),false)
		splash_cooldown = .6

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
		hp = clampf(value,health_floor,DemoConfig.MAX_HP)
		dirt_scorch_amount = clampf(1.0-hp/DemoConfig.MAX_HP,0,0.85)
		if fleece:
			fleece.set_shader_parameter("dirt_scorch_amount",dirt_scorch_amount)
		if is_node_ready():
			for mesh in pivot.get_children():
				if mesh is MeshInstance3D and mesh.has_meta("clean"):
					mesh.material_override.albedo_color = mesh.get_meta("clean").darkened(dirt_scorch_amount*0.76)
var ball_range: MeshInstance3D
var punch_range: MeshInstance3D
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
var hook_down := false
var hook_time := 0.
var hook_aim := false

func precision():
	return aiming or hook_aim

var diving := false
var launch_height := 0.
var airtime := 0.0
var cooldown := 0.0
var combo := 0
var chain_time := 0.0
var stride := 0.0
var squash := 0.0
var animator: AnimationPlayer
var gaze
var hook_recoil := 0.
var fleece: ShaderMaterial
var arms := []
var legs := []
var last_punch := -1
const AttackMotion = preload("res://scenes/kaiju/attack_motion.gd")
var pending_style := -1
var windup := 0.
var attack_aim := 0.
var landed_blow := false
var sampled_at := {}
var recovery_after_slam := false
var repeating := false
var grab_pending := false
var release_pending := false
@onready var rig = get_parent().get_node_or_null("Rig")
@onready var pivot = $VisualPivot

func _ready():
	add_child(rope)
	add_child(ball)
	ball_range=preload("res://scenes/fx/signal_ring.gd").make(self,DemoConfig.BALL.radius,Color("63efd4"))
	ball_range.set_process(false)
	ball_range.hide()
	punch_range=preload("res://scenes/fx/signal_ring.gd").make(self,fist.get_child(0).shape.radius,Color("ffd975"))
	punch_range.name="PunchReach"
	punch_range.set_process(false)
	punch_range.position.z=-19.
	punch_range.hide()
	add_child(fist)
	add_child(feet)
	add_child(slam)
	fist.position = Vector3(0,17,-19)
	feet.position.y = 2
	var contact=preload("res://scenes/fx/ground_contact.gd")
	contact.attach(self,45.,42.,.49,Vector3(0,.17,1.))
	for side in [-1,1]:
		contact.attach(self,19.7,22.8,.86,Vector3(9.4*side,.12,-3.4))
	var actor = MeshFactory.model(pivot,"res://assets/models/kaiju/plush_platypus_kaiju.glb",build_plush)

	if actor!=pivot:
		animator = actor.find_children("*","AnimationPlayer",true,false)[0]
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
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
		gaze=preload("res://scenes/kaiju/view_gaze.gd").new()
		gaze.name="ViewGaze"
		gaze.animator=animator
		actor.find_children("*","Skeleton3D",true,false)[0].add_child(gaze)
		AttackMotion.install(animator)
		play_pose("Idle")

# Sample the silhouette synchronously on the gameplay tick. Ordinary
# transitions still blend. Physics never waits for an animation or render.
func event_pose(clip: String, sample: float):
	if not animator: return
	if clip=="Swing" and sample>0.: hook_recoil=.14
	animator.play(clip,0.)
	animator.seek(sample,true)
	sampled_at[clip]=Engine.get_physics_frames()

func play_pose(clip):
	if animator and (animator.assigned_animation!=clip or not animator.is_playing()):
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
	hook_down=false
	hook_aim=false
	hook_time=0.
	repeating = false
	grab_pending = false
	aiming = false
	release_pending = false
	if rig and rig.is_node_ready(): rig.sync_sight()

func _input(event):
	if finished:
		return
	if event.is_action_pressed("interact_grab"):
		grab_pending = true
	if event.is_action_pressed("gadget_rope") and not active_harpoons and stun<=0:
		if not rope.active and rope.charges>0:
			hook_down=true
			hook_time=0.
		return
	if event.is_action_released("gadget_rope") and hook_down:
		hook_down=false
		buffer.push("gadget_rope")
	for action in ActionBuffer.ORDER:
		if event.is_action_pressed(action):
			buffer.push(action)
	if event.is_action_released("attack_primary"):
		repeating = false
		if held and (aiming or buffer.pending.has("attack_primary")):
			release_pending = true

func nearest_tanker():
	var nearest = null
	var best=INF
	var forward=Vector3.FORWARD.rotated(Vector3.UP,rig.rotation.y+rig.extra_yaw) if rig else -basis.z
	for tank in get_tree().get_nodes_in_group("tankers"):
		var offset=tank.global_position-global_position
		if tank.mode!=tank.Mode.PARKED or offset.length()>DemoConfig.TANK.reach: continue
		var cost=offset.length()-forward.dot(offset.normalized())*8.
		if cost<best:
			best=cost
			nearest=tank
	return nearest

# Keep deep penetration recovery horizontal, even during stun or rope travel.
func resolve_floor_overlap():
	var radius: float = $Capsule.shape.radius
	for b in get_tree().get_nodes_in_group("buildings"):
		var half_width: float = b.profile.width*0.5
		var local = Vector2(position.x-b.position.x,position.z-b.position.z)
		if maxf(absf(local.x),absf(local.y))>half_width+radius:
			continue
		var roof = b.roof_height
		if b.nearest_cell(global_position+Vector3.UP*radius,radius)<0:
			continue
		var edge = local.clampf(-half_width,half_width)
		var offset = local-edge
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
	hook_recoil=maxf(0.,hook_recoil-delta)
	wet = maxf(0,wet-delta)
	shield = maxf(0,shield-delta)
	stun = maxf(0,stun-delta)
	immunity = maxf(0,immunity-delta)
	puff_cooldown -= delta
	for car in harpoons.duplicate():
		if not is_instance_valid(car) or position.distance_to(car.position)>DemoConfig.HARPOON.snap:
			detach(car)
	if active_harpoons:
		hurt(active_harpoons*DemoConfig.HARPOON.dps*delta,"cable")
	if hook_down:
		hook_time+=delta
		if hook_time>=DemoConfig.HOOK_HOLD:
			hook_aim=true
			rig.sync_sight()
	buffer.advance(delta)
	if hook_aim and not hook_down and not buffer.pending.has("gadget_rope"):
		hook_aim=false
	if not HitFeedback.deadline and buffer.pending.has("gadget_rope"):
		buffer.consume()
		var forward=Vector3.FORWARD.rotated(Vector3.UP,rig.rotation.y+rig.extra_yaw)
		if hook_aim:
			var hit=rig.trace_center()
			if rope.valid_hit(hit): rope.fire(forward,hit)
			hook_aim=false
			rig.sync_sight()
		else:
			rope.fire(forward)
		if rope.active and not rope.sliding: rig.follow_hook()
	elif not HitFeedback.deadline and buffer.pending.has("gadget_use"):
		buffer.consume()
		ball.activate()
	var swinging = rope.active
	rope.tick(delta)
	if swinging:
		pending_style=-1
		animate(delta,0)
		return
	if stun>0:
		pending_style=-1
		animate(delta,0.)
		velocity = Vector3.DOWN*35
		move_and_slide()
		guard_shore(delta)
		return
	if pending_style>=0:
		windup-=delta
		if windup<=.00001:
			var style=pending_style
			pending_style=-1
			if animator: animator.seek(AttackMotion.CONTACT[style],true)
			sampled_at["Contact"]=Engine.get_physics_frames()
			resolve_punch(style)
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
				rig.centering = false
		grab_pending = false
		var action = buffer.consume()
		if hook_aim: action=""
		elif action=="" and repeating and Input.is_action_pressed("attack_primary") and not held and is_on_floor():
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
					rig.centering=false
					aiming = true
					rig.sync_sight()
					rotation.y = rig.rotation.y
				else:
					repeating = Input.is_action_pressed("attack_primary")
					strike(false)
			"attack_heavy":
				if not held:
					if is_on_floor() or (position.y<=0.11 and velocity.y<=0):
						strike(true)
					else:
						diving = true
						launch_height = position.y
						velocity.y = -105
	if aiming and release_pending and not hook_aim:
		event_pose("Throw",6./30.)
		var truck=held
		held.release(global_position,-basis.z,true,rig.rotation.x,rig.trace_center())
		held = null
		clear_actions()
		rig.follow_truck(truck)
	move_and_slide()
	guard_shore(delta)
	if not is_on_floor():
		airtime += delta
	else:
		if diving:
			diving = false
			event_pose("Belly",9./30.)
			recovery_after_slam=true
			EventBus.effect.emit("dust",global_position+Vector3.UP*.9)
			AudioManager.cue("slam")
			HitFeedback.rumble("slam")
			slam.blast(DemoConfig.dive_damage(launch_height),false,true)
			HitFeedback.hitstop(DemoConfig.SLAM.stop,DemoConfig.SLAM.trauma)
			cooldown = maxf(DemoConfig.SLAM_RECOVERY,DemoConfig.SLAM_CYCLE-airtime)
			last_punch = -1
			squash = 0.36
		elif airtime>.16 and pending_style<0 and not held and (not animator or not animator.is_playing() or animator.assigned_animation!="Throw"):
			event_pose("Land",0.)
			EventBus.effect.emit("dust",global_position+Vector3.UP*.7)
			squash=.13
		airtime = 0.0
		for hit in feet.targets():
			if hit.collider.is_in_group("facilities") and not hit.collider.refinery:
				hit.collider.damage(120)
			if hit.collider.is_in_group("street"):
				hit.collider.crush()
		if dir.length()>0:
			var before = int(stride/PI)
			stride += delta*8
			if int(stride/PI)>before:
				EventBus.footstep.emit(global_transform,before%2)
				HitFeedback.trauma = maxf(0.15,HitFeedback.trauma)
	if aiming and held and not hook_aim: held.predict(-basis.z,rig.rotation.x,rig.trace_center())
	animate(delta,dir.length())

func strike(sweep):
	var n = 2 if sweep else combo
	pending_style=3 if sweep else n
	windup=AttackMotion.CONTACT[pending_style]
	landed_blow=false
	last_punch = n
	cooldown = DemoConfig.SWEEP_RECOVERY if sweep else DemoConfig.PUNCH_RECOVERY[n]
	chain_time = cooldown+0.65
	combo = (n+1)%3
	attack_aim = smoothstep(-.32,.24,rig.rotation.x if rig else -.43)
	if animator: AttackMotion.play(animator,pending_style,cooldown,attack_aim,is_on_floor())
	AudioManager.cue("swish",clampf(.117/windup,.43,1.))

func resolve_punch(style: int):
	var n=mini(style,2)
	var sweep=style==3
	# The overlaps only nominate buildings. Resolve the nearest living sector
	# from the fist centre instead of using the physics server's hit order.
	var touched = {}
	# Keep the normal low strike. Looking up raises the contact point within
	# the kaiju's reach, including on a jumping punch.
	fist.position.y = lerpf(17.,63.,attack_aim)
	var targets = fist.targets()
	targets.sort_custom(func(a,b): return a.collider.global_position.distance_squared_to(fist.global_position)<b.collider.global_position.distance_squared_to(fist.global_position))
	for hit in targets:
		if hit.collider.is_in_group("facilities"):
			hit.collider.damage(DemoConfig.PUNCH[n])
			touched[hit.collider] = true
			if not sweep: break
			continue
		if hit.collider.is_in_group("security"):
			if n==2 and coastal: hit.collider.launch(global_position,DemoConfig.PUNCH[n])
			else: hit.collider.take_damage(DemoConfig.PUNCH[n])
			touched[hit.collider] = true
			continue
		var b = hit.collider.get_parent()
		if b.is_in_group("buildings") and not touched.has(b):
			b.punch(fist.global_position,DemoConfig.PUNCH[n],-basis.z)
			touched[b] = true
			if not sweep:
				break
	if not touched.is_empty():
		landed_blow=true
		sampled_at["Strike"]=Engine.get_physics_frames()
		squash=[.045,.057,.08][n]
		HitFeedback.punch_kick(style)
		AudioManager.cue("crush" if n==2 else "punch",1.,style%2)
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
		if stun>0.:
			return
		if rope.active:
			play_pose("Swing")
		elif hook_recoil>0. and animator.assigned_animation=="Swing":
			return
		elif diving:
			play_pose("Belly")
		elif held:
			play_pose("Grab")
		elif recovery_after_slam:
			if not HitFeedback.deadline:
				recovery_after_slam=false
				play_pose("Land")
		elif not animator.is_playing() or animator.assigned_animation not in ["Punch1","Punch2","Punch3","Sweep","Throw","Land","Flinch"]:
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

func hurt(amount,source:="water"):
	if shield>0 or finished:
		return
	last_damage = source
	hp -= amount
	if puff_cooldown<=0:
		puff_cooldown = 0.5
		fluff()

func missile_hit():
	if shield>0 or finished:
		return
	hurt(DemoConfig.MISSILE.damage,"missile")
	if immunity<=0:
		event_pose("Flinch",0.)
		stun = DemoConfig.MISSILE.stun
		immunity = DemoConfig.MISSILE.immunity
		drop_tank()

func fluff():
	EventBus.effect.emit("cotton",global_position+Vector3.UP*29)
