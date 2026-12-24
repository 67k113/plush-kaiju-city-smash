extends Node3D

var centering := false
@onready var player = get_parent().get_node("Kaiju")

var scope=Camera3D.new()
var pending_mouse := Vector2.ZERO
var sight := {}

func _ready():
	scope.fov=72.
	scope.far=950.
	scope.top_level=true
	scope.name="Sight"
	add_child(scope)
	$Arm/Camera.make_current()
	rotation.x = -0.43
	rotation.y = 0.32
	position = player.position + Vector3.UP*31

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if tracking():
			mouse_travel+=event.screen_relative.length()
			if mouse_travel<20.: return
			return_to_player()
		if player.precision():
			pending_mouse+=event.screen_relative*.0021*SettingsManager.mouse_scale()
		else:
			turn(event.relative*.003*SettingsManager.mouse_scale())
	if tracking() and (event.is_action_pressed("attack_primary") or event.is_action_pressed("attack_heavy")):
		return_to_player()
	if event.is_action_pressed("camera_reset") and not player.precision():
		if tracking(): return_to_player()
		centering = true
		if player.gaze: player.gaze.center()

func turn(amount):
	var previous:=Vector2(rotation.y,rotation.x)
	centering = false
	rotation.y -= amount.x
	if player.precision():
		rotation.x=clampf(rotation.x-amount.y,-1.2,1.28)
	else:
		rotation.x=clampf(rotation.x-amount.y,-PI/4,PI/12)
		if player.gaze and not player.held:
			player.gaze.orbit_by(Vector2(angle_difference(previous.x,rotation.y),rotation.x-previous.y))

var obscuring := []
var veiled := []
var faded := []
var corridor := BoxShape3D.new()
var extra_yaw := 0.0
var auto_tilt := 0.0
var shoulder := 0.0
var chase_distance := 100.
var arm_ready := false
var last_fallback := Vector2.ZERO
var clear_time := 0.
enum View { CHASE, AIM, HOOK, TRUCK, IMPACT, RETURN }
var view_mode=View.CHASE
var elapsed:=0.
var blend_from:=Transform3D.IDENTITY
var subject
var heading:=Vector3.FORWARD
var focus_point:=Vector3.ZERO
var follow_eye:=Vector3.ZERO
var held_at:=Vector3.ZERO
var mouse_travel:=0.
const RETURN_TIME := .59
const TRUCK_EASE_OUT := .15
var return_time := RETURN_TIME
var hook_shot:=false
var opacity:=1.
var start_opacity:=1.
@onready var avatar=player.get_node("VisualPivot").find_children("*","MeshInstance3D",true,false)

func tracking():
	return view_mode in [View.HOOK,View.TRUCK,View.IMPACT]

func show_player(amount: float):
	opacity=amount
	player.pivot.visible=amount>.001
	for mesh in avatar:
		mesh.transparency=1.-amount

func begin(mode):
	if player.gaze and mode in [View.AIM,View.HOOK,View.TRUCK]: player.gaze.center()
	blend_from=scope.global_transform if scope.current else $Arm/Camera.get_camera_transform()
	elapsed=0.
	mouse_travel=0.
	view_mode=mode
	start_opacity=opacity
	if mode==View.CHASE:
		$Arm/Camera.make_current()
		show_player(1.)
		return
	if not scope.current:
		scope.global_transform=blend_from
		scope.make_current()

func return_to_player():
	return_time=RETURN_TIME+TRUCK_EASE_OUT if view_mode in [View.TRUCK,View.IMPACT] and not hook_shot else RETURN_TIME
	subject=null
	begin(View.RETURN)

func sync_sight():
	if player.finished or get_tree().paused:
		if scope.current: begin(View.CHASE)
		if player.held: player.held.visual.show()
		sight={}
		pending_mouse=Vector2.ZERO
		return
	var enabled=player.precision()
	if enabled and view_mode!=View.AIM:
		for mesh in faded:
			if is_instance_valid(mesh): mesh.transparency=0.
		faded.clear()
		restore_sightline()
		centering=false
		subject=null
		begin(View.AIM)
	elif not enabled and view_mode==View.AIM:
		rotation.x=clampf(rotation.x,-PI/4,-.18)
		pending_mouse=Vector2.ZERO
		sight={}
		return_to_player()
	if player.held: player.held.visual.visible=not enabled
	if enabled:
		extra_yaw=0.
		auto_tilt=0.
		last_fallback=Vector2.ZERO
		clear_time=0.
		position=player.position+Vector3.UP*27.6

func follow_hook():
	hook_shot=true
	subject=player.rope
	heading=-player.basis.z
	begin(View.HOOK)

func follow_truck(truck):
	hook_shot=false
	subject=truck
	heading=-truck.global_basis.z
	truck.detonated_at.connect(on_explosion.bind(truck),CONNECT_ONE_SHOT)
	begin(View.TRUCK)

func on_explosion(point,truck):
	if view_mode==View.TRUCK and truck==subject:
		hold_impact(point)

func hold_impact(point):
	subject=null
	held_at=point
	begin(View.IMPACT)

# Keep the camera on the approach side of the wall. Test the line back
# from the moving subject so a building behind it cannot fill the frame.
func update_follow():
	var side=heading.cross(Vector3.UP)
	var center: Vector3
	if view_mode==View.HOOK:
		if not subject.active:
			if subject.impact_point==null:
				return_to_player()
				return
			hold_impact(subject.impact_point)
		else:
			center=player.global_position+Vector3.UP*32.
			focus_point=center.lerp(subject.anchor,.48)
			follow_eye=center-heading*37.+side*46.+Vector3.UP*13.
	elif view_mode==View.TRUCK:
		if not is_instance_valid(subject) or subject.mode!=subject.Mode.MOVING or elapsed>4.5:
			return_to_player()
			return
		center=subject.global_position+Vector3.UP*subject.MID
		focus_point=center+heading*5.
		follow_eye=center-heading*27.+side*11.+Vector3.UP*9.
	if view_mode==View.IMPACT:
		focus_point=held_at
		center=held_at-heading*3.
		if hook_shot:
			follow_eye=center-heading*43.+side*22.+Vector3.UP*9.
		else:
			follow_eye=center-heading*53.+side*17.+Vector3.UP*15.
		if elapsed>(1.05 if hook_shot else 1.55):
			return_to_player()
			return
	if tracking():
		var query=PhysicsRayQueryParameters3D.create(center,follow_eye,4)
		var wall=get_world_3d().direct_space_state.intersect_ray(query)
		if not wall.is_empty():
			follow_eye=wall.position.move_toward(center,2.)

func update_shot(dt):
	# A hit can change time_scale between physics and rendering. Never let
	# that one frame consume the impact hold or the return blend.
	dt=minf(dt,.05)
	elapsed+=dt
	if view_mode==View.AIM:
		var weight=smoothstep(0.,.32,elapsed)
		var eye=blend_from.origin.lerp(global_position,weight)
		var target=sight.get("position",global_position-global_basis.z*120.)
		var facing=global_basis
		if weight<1. and eye.distance_to(target)>1.:
			facing=Basis.looking_at(target-eye,Vector3.UP).slerp(global_basis,weight)
		scope.global_transform=Transform3D(blend_from.basis.slerp(facing,weight),eye)
		show_player(start_opacity*(1.-smoothstep(0.,.105,elapsed)))
	elif tracking():
		# Damp the chase, then frame the actual point of contact even if the
		# projectile has already been removed from the tree.
		var ease=1.-exp(-dt*9.)
		var eye=scope.global_position.lerp(follow_eye,ease)
		var facing=scope.global_basis
		if eye.distance_to(focus_point)>.5:
			facing=facing.slerp(Basis.looking_at(focus_point-eye,Vector3.UP),1.-exp(-dt*12.))
		scope.global_transform=Transform3D(facing,eye)
		var clearance=eye.distance_to(player.global_position+Vector3.UP*32.)
		var visibility=smoothstep(34.,55.,clearance) if hook_shot else 0.
		if view_mode==View.IMPACT:
			visibility*=1.-smoothstep(0.,.09,elapsed)
		show_player(lerpf(start_opacity,visibility,smoothstep(0.,.11,elapsed)))
	elif view_mode==View.RETURN:
		var chase=$Arm/Camera.get_camera_transform()
		var t=smoothstep(0.,return_time,elapsed)
		scope.global_transform=blend_from.interpolate_with(chase,t)
		var clearance=scope.global_position.distance_to(player.global_position+Vector3.UP*32.)
		var reveal=maxf(smoothstep(.86,1.,t),smoothstep(.52,.85,t)*smoothstep(31.,58.,clearance))
		show_player(lerpf(start_opacity,1.,reveal))
		if t>=1.: begin(View.CHASE)

func trace_center():
	var eye=player.global_position+Vector3.UP*27.6
	var ray=PhysicsRayQueryParameters3D.create(eye,eye-global_basis.z*420.,4|32)
	ray.collide_with_areas=true
	sight=get_world_3d().direct_space_state.intersect_ray(ray)
	return sight

func _physics_process(delta):
	sync_sight()
	if view_mode==View.AIM:
		if player.hook_aim: trace_center()
		return
	if tracking(): update_follow()
	var space = get_world_3d().direct_space_state
	var focus = player.global_position+Vector3.UP*31
	# The safety angles are targets, not camera cuts. Probe a few shallower
	# pitches before resorting to a full yaw change beside a tall wall.
	var goal:=Vector2.ZERO
	var real_delta:=minf(.05,delta/maxf(.01,Engine.time_scale))
	for candidate in [Vector2(0,rotation.x),Vector2(0,minf(-.42,rotation.x-.15)),
			Vector2(0,minf(-.69,rotation.x-.31)),Vector2(0,-.86),Vector2(0,-1.15),
			Vector2(1.25,-0.55),Vector2(-1.25,-0.55),Vector2(1.57,-0.55),
			Vector2(-1.57,-0.55),Vector2(0,-1.56)]:
		goal=Vector2(candidate.x,candidate.y-rotation.x)
		var back = Basis(Vector3.UP,rotation.y+candidate.x).z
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
	# Hysteresis prevents flutter at narrow gaps between window bays.
	if goal==Vector2.ZERO:
		clear_time+=real_delta
		if clear_time<.084: goal=last_fallback
	else:
		clear_time=0.
		last_fallback=goal
	var correction:=Vector2(extra_yaw,auto_tilt)
	if arm_ready:
		var speed:=12. if goal.length_squared()>correction.length_squared() else 7.6
		correction=correction.move_toward(correction.lerp(goal,1.-exp(-speed*real_delta)),4.5*real_delta)
		if correction.distance_squared_to(goal)<.000004: correction=goal
	else:
		correction=goal
	extra_yaw=correction.x
	auto_tilt=correction.y
	var pitch:=clampf(rotation.x+auto_tilt,-1.56,.27)
	$Arm.global_basis = Basis(Vector3.UP,rotation.y+extra_yaw)*Basis(Vector3.RIGHT,pitch)
	# SpringArm sweeps the centre line only. Check the actual shoulder view too.
	var target_shoulder:=minf(21,$Arm.get_hit_length()*.21)*clampf(1.0+1.5*auto_tilt-absf(extra_yaw),0,1)
	var eye = focus+$Arm.global_basis.z*$Arm.get_hit_length()
	while target_shoulder>0:
		var shifted = eye+$Arm.global_basis.x*target_shoulder
		var scan = PhysicsRayQueryParameters3D.create(focus,shifted,4)
		scan.hit_from_inside = true
		if space.intersect_ray(scan).is_empty():
			break
		target_shoulder=maxf(0.,target_shoulder-4.2)
	shoulder=move_toward(shoulder,target_shoulder,115.*real_delta) if arm_ready else target_shoulder
	arm_ready=true
	if not tracking(): fade_blockers(space,focus)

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
	var seen := {}
	for hit in space.intersect_shape(query,144):
		var part = hit.collider
		var key = part.get_parent() if part.collision_layer==4 else part
		if seen.has(key): continue
		seen[key]=true
		var meshes = []
		if part.is_in_group("upper_towers") and part.breakup.started:
			for slab in part.breakup.pieces:
				if is_instance_valid(slab.mesh) and slab.ground<=0.:
					meshes.append(slab.mesh)
		elif part.collision_layer==8:
			meshes=part.find_children("*","MeshInstance3D",true,false)
		if part.collision_layer==4:
			var tower = part.get_parent()
			if not tower.is_in_group("buildings") or player.position.distance_to(tower.position)>45:
				continue
			meshes = part.find_children("*","MeshInstance3D",true,false)
			meshes += tower.shell.find_children("*","MeshInstance3D",true,false)
		for mesh in meshes:
			if mesh is MeshInstance3D and mesh.is_visible_in_tree():
				mesh.transparency = 0.96 if part.collision_layer==8 else 0.82
				faded.append(mesh)

# Test the rendered camera after SpringArm, character and shoulder motion.
# Leave node visibility and all collision shapes under the destruction system.
func restore_sightline():
	for mesh in obscuring:
		if is_instance_valid(mesh):
			mesh.layers = 1
	obscuring.clear()
	for mesh in veiled:
		if is_instance_valid(mesh) and mesh not in faded:
			mesh.transparency = 0
	veiled.clear()

func clear_sightline():
	restore_sightline()
	var view = $Arm/Camera.get_camera_transform()
	var eye = view.origin
	var center = player.global_position+Vector3.UP*32
	var across = view.basis.x*11
	var samples = [center,center+Vector3.UP*21,center+across,center-across]
	for b in get_tree().get_nodes_in_group("buildings"):
		var w = b.profile.width+1.2
		var height = b.roof_height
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
			for mesh in b.shell.find_children("*","GeometryInstance3D",true,false):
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

func smooth_distance(dt: float):
	# A passing corner used to push the entire 100 m spring arm into the
	# mascot for one frame. Veil that corner while the arm glides into place.
	var arm: SpringArm3D=$Arm
	var back:=arm.global_basis.z
	var start:=arm.global_position+arm.global_basis.x*shoulder
	var limit:=arm.spring_length
	# The non-playable skyline has no physics. Keep the eye on the road side
	# of its shop fronts when looking into the city from the outer lanes.
	for axis in [0,2]:
		if absf(back[axis])>.001:
			var boundary=196.
			if player.coastal:
				boundary=235. if axis==0 else 205.
				if axis==0 and back[axis]>0: boundary=345.
			limit=minf(limit,maxf(42.,(boundary*signf(back[axis])-start[axis])/back[axis]))
	var target:=minf(limit,maxf(50.,arm.get_hit_length()))
	var fast:=target<chase_distance
	var next:=lerpf(chase_distance,target,1.-exp(-(15. if fast else 8.5)*dt))
	chase_distance=move_toward(chase_distance,next,(222. if fast else 159.)*dt)
	if absf(chase_distance-target)<.01: chase_distance=target
	$Arm/Camera.position.z=minf(chase_distance,limit)

func _process(delta):
	var stick = Input.get_vector("look_left","look_right","look_up","look_down")
	if player.finished:
		rotation.y = lerp_angle(rotation.y,player.rotation.y+PI,1-exp(-delta*3))
		rotation.x = lerpf(rotation.x,-0.18,1-exp(-delta*4))
		$Arm.spring_length = lerpf($Arm.spring_length,76,1-exp(-delta*5))
		centering = false
	elif stick.length()>0:
		if tracking(): return_to_player()
		turn(stick.normalized()*pow(stick.length(),1.35)*delta*3)
	sync_sight()
	if view_mode==View.AIM:
		# Integrate all mouse motion once per rendered frame, even during hitstop.
		var dt=delta/maxf(Engine.time_scale,.01)
		var step=pending_mouse*(1.-exp(-72.*dt))
		pending_mouse-=step
		turn(step)
		update_shot(dt)
		return
	if centering:
		rotation.y = lerp_angle(rotation.y,player.rotation.y,1-exp(-delta*9))
		rotation.x = lerp_angle(rotation.x,-0.34,1-exp(-delta*9))
		centering = absf(angle_difference(rotation.y,player.rotation.y))>0.01 or absf(rotation.x+0.34)>0.01
	position = player.position+Vector3.UP*31
	if arm_ready: smooth_distance(minf(.05,delta/maxf(Engine.time_scale,.01)))
	var shake = HitFeedback.trauma**2*HitFeedback.intensity
	var kick=HitFeedback.punch_offset()
	$Arm/Camera.h_offset = shoulder + kick.x + randf_range(-2,2)*shake
	$Arm/Camera.v_offset = kick.y + randf_range(-2,2)*shake
	$Arm/Camera.fov = lerpf($Arm/Camera.fov,72,1-exp(-delta*9))

	if scope.current: update_shot(delta/maxf(Engine.time_scale,.01))
	if not tracking(): clear_sightline()
