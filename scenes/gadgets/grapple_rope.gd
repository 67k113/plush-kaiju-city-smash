extends Node3D

const CFG = DemoConfig.ROPE
var charges := 2
var refill := 0.0
var active := false
var sliding := false
var elapsed := 0.0
var start: Vector3
var endpoint: Vector3
var anchor: Vector3
var duration: float
var timeout: float
var hook: Node3D
var target_ring: MeshInstance3D
var cable: MeshInstance3D
@onready var player = get_parent()

func _ready():
	target_ring = preload("res://scenes/fx/signal_ring.gd").make(self,6.5,Color("ffac19"))
	target_ring.top_level = true
	target_ring.hide()
	cable = MeshFactory.box(self,Vector3.ONE,Vector3.ZERO,Color.GOLD)
	hook = MeshFactory.asset(self,"gadgets/grapple_claw")
	if hook:
		hook.top_level = true
		hook.hide()
	cable.top_level = true
	cable.hide()

func select_anchor(forward):
	var best = null
	var nearest = INF
	var buildings = get_tree().get_nodes_in_group("buildings")
	var alignment = cos(deg_to_rad(CFG.angle))
	for b in buildings:
		var mark = b.get_node("RoofAnchor")
		var offset = mark.global_position-player.global_position
		if mark.global_position.y<CFG.min_y:
			continue
		offset.y = 0
		var dot = offset.normalized().dot(forward)
		if offset.length()>=CFG.near and offset.length()<=CFG.far and dot>=alignment:
			if offset.length()>=nearest:
				continue
			# Reject roofs hidden behind a block along the full capsule path.
			var blocked = false
			var origin = player.global_position+Vector3.UP*16
			var end = origin+offset
			for other in buildings:
				if other==b:
					continue
				var w = other.profile.width+2*player.get_node("Capsule").shape.radius
				var bounds = AABB(other.global_position-Vector3(w/2,0,w/2),Vector3(w,other.profile.height,w))
				if bounds.intersects_segment(origin,end)!=null:
					blocked = true
					break
			if blocked:
				continue
			best = mark
			nearest = offset.length()
	return best

func fire(forward):
	if active or charges<=0:
		return false
	charges -= 1
	player.drop_tank()
	if player.active_harpoons:
		EventBus.trial_event.emit("q_escape")
	player.clear_all_harpoons()
	player.shield = CFG.shield
	player.stun = 0
	player.diving = false
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-forward.x,-forward.z)
	active = true
	elapsed = 0
	start = player.position
	var mark = select_anchor(forward)
	sliding = mark==null
	if sliding:
		var limit = CFG.limit
		endpoint = (start+forward*CFG.slide).clamp(Vector3(-limit,0,-limit),Vector3(limit,0,limit))
		duration = maxf(0.01,start.distance_to(endpoint)/CFG.slide)
	else:
		anchor = mark.global_position
		endpoint = anchor*Vector3(1,0,1)
		duration = (endpoint-start).slide(Vector3.UP).length()/CFG.speed
		cable.show()
		if hook:
			hook.global_position = anchor-Vector3.UP*4
			hook.show()
	timeout = maxf(CFG.timeout,duration*1.15)
	return true

func move_bounded(motion: Vector3):
	var target = player.position+motion
	target.x = clampf(target.x,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	target.z = clampf(target.z,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	player.move_and_collide(target-player.position)
	var pos = player.position
	# Jolt recovery can add a displacement even when the motion is bounded.
	pos.x = clampf(pos.x,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	pos.z = clampf(pos.z,-DemoConfig.LIMIT,DemoConfig.LIMIT)
	player.position = pos

func finish():
	active = false
	cable.hide()
	if hook:
		hook.hide()
	player.velocity = Vector3.DOWN*45

func tick(delta):
	if charges<CFG.charges:
		refill += delta
		if refill>=CFG.refill:
			charges += 1
			refill -= CFG.refill
			if charges==CFG.charges:
				refill = 0
	if not active:
		return
	var query = PhysicsShapeQueryParameters3D.new()
	var hull = player.get_node("Capsule")
	query.shape = hull.shape
	query.collision_mask = 4|8|32
	var space = player.get_world_3d().direct_space_state
	for i in 3:
		elapsed = minf(timeout,elapsed+delta/3)
		var t = minf(1,elapsed/duration)
		var next = start.lerp(endpoint,t)
		if not sliding:
			next.y += 4*CFG.arch*t*(1-t)
		query.transform = hull.global_transform
		query.motion = next-player.position
		var fraction = space.cast_motion(query)[0]
		var hit = player.move_and_collide(query.motion,true)
		if hit or fraction<1:
			var collider = hit.get_collider() if hit else null
			if collider and collider.get_parent().is_in_group("buildings"):
				var b = collider.get_parent()
				b.shatter()
				var index = b.nearest_support(player.position)
				if b.protected_floors():
					b.absorb(CFG.damage)
				elif index>=0:
					b.hit_pillar(index,CFG.damage,-player.basis.z)
				HitFeedback.hitstop(0.06,0.45)
			move_bounded(player.basis.z*3)
			finish()
			return
		move_bounded(query.motion)
		if elapsed>=timeout or t>=1 or (not sliding and player.position.distance_to(endpoint)<CFG.tolerance):
			finish()
			return
	if not sliding:
		var hand = player.global_position+Vector3.UP*34
		cable.global_position = (hand+anchor)/2
		cable.look_at(anchor)
		cable.scale = Vector3(0.9,0.9,hand.distance_to(anchor))
