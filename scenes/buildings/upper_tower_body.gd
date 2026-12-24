extends RigidBody3D

enum Phase { YIELDING, FALLING, LANDING }
var phase := Phase.YIELDING
var elapsed := 0.
var age := 0.
var height: float
var width: float
var start: Vector3
var fall: Vector3
var source_id: int
var impacted := {}
var meshes := []
var shop := false
var tower := false
var impact_point: Vector3
var dissolve := 0.
var pivots_on_ground := false
var breakup = preload("res://scenes/buildings/tower_fracture.gd").new()

func setup(building,first: int,stop: int,live: Array,visuals: Array,direction: Vector3,drop: bool):
	name = "UpperTowerRigidBody"
	add_to_group("upper_towers")
	source_id = building.get_instance_id()
	shop = drop and building.profile.stories==12
	tower = drop and building.reinforced
	pivots_on_ground = first==0
	height = (stop-first)*building.rise
	width = building.profile.width
	fall = direction
	start = building.global_position+Vector3.UP*(building.rise*first+height*.5)
	global_position = start
	freeze = true
	collision_layer = 8
	collision_mask = 1|4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = fall*2.5
	mass = height*width
	gravity_scale = 3.8
	for tier in range(first,stop):
		var has_floor := false
		for i in live:
			if i/4==tier:
				has_floor = true
				break
		if has_floor:
			var offset = (tier-first+.5)*building.rise-height*.5
			MeshFactory.solid(self,Vector3(width-.32,building.rise-.21,width-.32),Vector3.UP*offset)
	# The sheared section may rotate past its own stump. Other buildings are solid.
	for cell in building.cells:
		add_collision_exception_with(cell.body)
	for node in visuals:
		node.reparent(self,true)
		if node is GeometryInstance3D:
			meshes.append(node)
		meshes.append_array(node.find_children("*","GeometryInstance3D",true,false))
	breakup.setup(self,building,first,stop,visuals)
	body_entered.connect(contact)
	AudioManager.cue("groan")
	HitFeedback.hitstop(.10,.9)

func contact(other):
	if phase!=Phase.FALLING or not is_instance_valid(other):
		return
	if other.collision_layer & 1:
		if elapsed>.13:
			land.call_deferred()
		return
	if not (other.collision_layer & 4) or not other.has_meta("cell"):
		return
	var b = other.get_parent()
	if not b.is_in_group("buildings") or b.get_instance_id()==source_id or impacted.has(b):
		return
	impacted[b] = true
	breakup.acceleration+=.34
	b.hit_cell.call_deferred(other.get_meta("cell"),global_position,DemoConfig.DOMINO,fall,b.lightweight())

func land():
	if phase!=Phase.FALLING:
		return
	# The heel of a ground-floor collapse can scrape the pavement long
	# before the upper floors fall. Wait for an actual crush, not the scrape.
	if pivots_on_ground and age<3.5 and absf(global_basis.y.y)>.50 and breakup.impacts*2<breakup.pieces.size():
		return
	phase = Phase.LANDING
	elapsed = 0.
	impact_point = global_position.slide(Vector3.UP)
	var length := maxf(width,height*basis.y.slide(Vector3.UP).length())
	EventBus.building_burst.emit(impact_point,fall,length,true)
	HitFeedback.hitstop(.08,1.)
	HitFeedback.shock_time = 1.

func _physics_process(delta):
	elapsed += delta
	age += delta
	match phase:
		Phase.YIELDING:
			breakup.build_batch(self,ceili(breakup.pieces.size()*elapsed/.19))
			global_position = start-Vector3.UP*1.5*smoothstep(0.,.22,elapsed)
			if elapsed>=.22:
				breakup.start()
				phase = Phase.FALLING
				elapsed = 0.
				freeze = false
				# Pivot over the lower edge rather than resting flat on the street.
				var omega := clampf(23./height, .32, .68)
				var arm := width*.5-2.5
				linear_velocity = fall*(height*.36*omega)+Vector3.UP*(arm*omega if start.y<=height*.51 else -2.)
				apply_torque_impulse(Vector3.UP.cross(fall)*mass*(width*width+height*height)*omega/12.)
		Phase.FALLING:
			breakup.advance(self,delta,false)
			if age>=3.5 or (breakup.ground_hits>0 and breakup.released==breakup.pieces.size() and breakup.ground_hits*3>=breakup.pieces.size()):
				land()
			elif elapsed>.13:
				for body in get_colliding_bodies():
					if body.collision_layer & 1 and (linear_velocity.y<=0 or elapsed>.45):
						land()
						break
		Phase.LANDING:
			breakup.advance(self,delta,true)
			if elapsed>=.05 and not freeze:
				freeze = true
				collision_layer = 0
				collision_mask = 0
				contact_monitor = false
				for child in get_children():
					if child is CollisionShape3D:
						child.disabled = true
			if elapsed>=.15:
				global_position.y -= 18.*delta
				dissolve = smoothstep(.15,1.1,elapsed)
				for mesh in meshes:
					if not is_instance_valid(mesh): continue
					if mesh is MeshInstance3D and mesh.material_override is ShaderMaterial:
						mesh.set_instance_shader_parameter("dissolve_amount",dissolve)
					elif dissolve>.37:
						mesh.hide()
			if elapsed>=1.1:
				var p = safe_drop()
				if shop:
					EventBus.shop_ruined.emit(p)
				if tower:
					EventBus.tower_collapsed.emit(p)
				queue_free()

func safe_drop():
	var limit := Vector3(172,0,132) if get_parent().has_method("waterfront") else Vector3(130,0,130)
	var pos := impact_point.clamp(-limit,limit)
	for i in 33:
		var trial = (pos+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*sqrt(i)*9.).clamp(-limit,limit)
		var clear := true
		for b in get_tree().get_nodes_in_group("buildings"):
			if b.nearest_cell(trial,4.)>=0:
				clear = false
				break
		if clear:
			return trial
	return Vector3.ZERO
