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
var tether: Marker3D
var duration: float
var timeout: float
var hook: Node3D
var focus: Marker3D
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
	var best_cost = INF
	var buildings = get_tree().get_nodes_in_group("buildings")
	var alignment = cos(deg_to_rad(CFG.angle))
	for b in buildings:
		var mark = b.get_node("RoofAnchor")
		var offset = mark.global_position-player.global_position
		if not mark.is_visible_in_tree() or mark.global_position.y<CFG.min_y:
			continue
		offset.y = 0
		var dot = offset.normalized().dot(forward)
		if offset.length()>=CFG.near and offset.length()<=CFG.far and dot>=alignment:
			# Compare bearing first, then elevation and distance. Keep a small
			# dead band between adjacent rooftops to prevent flicker.
			var distance=offset.length()
			var pitch=player.rig.rotation.x if player.rig else 0.
			var elevation=atan2(mark.global_position.y-player.global_position.y-31.,distance+56.)
			var cost=acos(clampf(dot,-1.,1.))+.19*absf(elevation-pitch)+distance*.0016
			if is_instance_valid(focus) and mark==focus: cost-=.055
			if cost>=best_cost:
				continue
			# Reject roofs hidden behind a block along the full capsule path.
			var blocked = false
			var origin = player.global_position+Vector3.UP*16
			var end = origin+offset
			for other in buildings:
				if other==b:
					continue
				var w = other.profile.width+2*player.get_node("Capsule").shape.radius
				var bounds = AABB(other.global_position-Vector3(w/2,0,w/2),Vector3(w,other.roof_height,w))
				if bounds.intersects_segment(origin,end)!=null:
					blocked = true
					break
			if blocked:
				continue
			best = mark
			best_cost = cost
	focus=best
	return best

var impact_point: Variant = null
var selected_cell := -1

func valid_hit(hit):
	if hit.is_empty() or not is_instance_valid(hit.collider): return false
	var tower=hit.collider.get_parent()
	if not tower or not tower.is_in_group("buildings") or not hit.collider.has_meta("cell"): return false
	var mark=tower.get_node("RoofAnchor")
	var distance=(hit.position-player.position).slide(Vector3.UP).length()
	return mark.is_visible_in_tree() and mark.global_position.y>=CFG.min_y and distance>=CFG.near and distance<=CFG.far

func fire(forward,hit={}):
	if active or charges<=0:
		return false
	charges -= 1
	EventBus.hook_fired.emit(player.active_harpoons>0)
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
	player.event_pose("Swing",0.)
	elapsed = 0
	start = player.position
	impact_point=null
	selected_cell=-1
	var mark
	if not hit.is_empty() and valid_hit(hit):
		mark=hit.collider.get_parent().get_node("RoofAnchor")
		selected_cell=hit.collider.get_meta("cell")
	else:
		mark=select_anchor(forward)
	sliding = mark==null
	if sliding:
		var edge = Vector3(player.slide_limit.x,0,player.slide_limit.y)
		endpoint = (start+forward*CFG.slide).clamp(-edge,edge)
		duration = maxf(0.01,start.distance_to(endpoint)/CFG.slide)
	else:
		tether = mark
		anchor = hit.position if selected_cell>=0 else mark.global_position
		player.rotation.y=atan2(start.x-anchor.x,start.z-anchor.z)
		endpoint = anchor*Vector3(1,0,1)
		duration = (endpoint-start).slide(Vector3.UP).length()/CFG.speed
		cable.show()
		if hook:
			hook.global_position = anchor-Vector3.UP*4
			hook.show()
	timeout = maxf(CFG.timeout,duration*1.15)
	return true

func move_bounded(motion: Vector3):
	var target = player.bounded(player.position+motion)
	player.move_and_collide(target-player.position)
	player.position = player.bounded(player.position)

func finish():
	tether = null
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
	if not sliding:
		if not is_instance_valid(tether) or not tether.visible or tether.global_position.y<CFG.min_y:
			finish()
			return
		if selected_cell<0: anchor = tether.global_position
		if hook:
			hook.global_position = anchor-Vector3.UP*4
	var query = PhysicsShapeQueryParameters3D.new()
	var hull = player.get_node("Capsule")
	query.shape = hull.shape
	query.collision_mask = 4|32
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
				if selected_cell>=0 and is_instance_valid(tether) and b==tether.get_parent():
					impact_point=anchor
					b.hit_cell(selected_cell,anchor,CFG.damage,-player.basis.z)
				else:
					impact_point=hit.get_position()
					b.hit_cell(collider.get_meta("cell"),hit.get_position(),CFG.damage,-player.basis.z)
				player.event_pose("Swing",7./30.)
				AudioManager.cue("hook")
				HitFeedback.rumble("hook")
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
