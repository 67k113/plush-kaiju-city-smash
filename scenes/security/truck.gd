extends CharacterBody3D

@export var kind := 0
const HULL := Vector3(9,9,16)
var signals = preload("res://scenes/security/patrol_signals.gd").new()
var hp: int
var beam: MeshInstance3D
var cooldown := 0.0
var dead := false
var beacons := []
var jet_time := 0.0
var steering := Vector3.ZERO
var next_turn := 0.0
@onready var director = get_parent()
@onready var player = director.player

func _ready():
	add_to_group("security")
	hp = [DemoConfig.WATER.hp,DemoConfig.HARPOON.hp,DemoConfig.MISSILE.hp][kind]
	motion_mode = MOTION_MODE_FLOATING
	MeshFactory.solid(self,HULL,Vector3.UP*HULL.y*.5)
	var tint = [Color.CYAN,Color.ORANGE_RED,Color.LIME_GREEN][kind]
	var id = ["water_cannon_truck","harpoon_winch_truck","sam_missile_truck"][kind]
	var model = MeshFactory.asset(self,"vehicles/"+id)
	if model:
		for housing in model.find_children("*","MeshInstance3D",true,false):
			if housing.name.begins_with("Beacon"):
				var lamp = StandardMaterial3D.new()
				lamp.albedo_color = signals.RED if housing.name=="BeaconRed" else signals.BLUE
				lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				lamp.emission_enabled = true
				lamp.emission = lamp.albedo_color
				housing.material_override = lamp
				beacons.append(lamp)
			else:
				for i in housing.mesh.get_surface_count():
					var mat = housing.get_active_material(i)
					if mat.resource_name=="Navy":
						var armor = mat.duplicate()
						armor.albedo_color = Color("17253b")
						housing.set_surface_override_material(i,armor)
	else:
		MeshFactory.box(self,Vector3(5,3,9),Vector3.UP*2,Color("152542"))
		MeshFactory.box(self,Vector3(4.9,2,4),Vector3(0,4,-2),Color("394e73"))
		for s in [-1,1]:
			var light = MeshFactory.box(self,Vector3(2,1,1),Vector3(s,5.5,-2),Color.RED if s==1 else Color.DODGER_BLUE)
			light.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for z in [-3,3]:
				MeshFactory.box(self,Vector3(1.4,2.4,2.4),Vector3(2.4*s,1.2,z),Color("141622"),true)
		var gun = MeshFactory.box(self,Vector3(2,2,7 if kind==2 else 4),Vector3(0,5.5,2),tint)
		gun.rotation.x = 0.85 if kind==2 else 0.35
	signals.name = "PatrolSignals"
	add_child(signals)
	beam = MeshFactory.box(self,Vector3.ONE,Vector3.ZERO,tint)
	beam.top_level = true
	beam.hide()

func blocked(point):
	var ray = PhysicsRayQueryParameters3D.create(position+Vector3.UP*4,point+Vector3.UP*4,4)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func drive(goal,delta):
	next_turn -= delta
	if next_turn<=0:
		next_turn = 0.18
		var waypoint = director.roads.turn_at(position,goal) if blocked(goal) else goal
		steering = position.direction_to(waypoint)
		if blocked(position+steering*15):
			var side = steering.cross(Vector3.UP)
			steering = side if not blocked(position+side*14) else -side
	var push = Vector3.ZERO
	for other in director.get_children():
		if other!=self and other.is_in_group("security"):
			var diff = position-other.position
			if diff.length()<20:
				push += diff.normalized()*(20-diff.length())/9
	velocity = (steering+push).limit_length()*25
	if velocity.length()>0.01:
		rotation.y = atan2(-velocity.x,-velocity.z)
	move_and_slide()
	position.y = 0

var flight := 0.0

func launch(origin,damage):
	var away = (global_position-origin).slide(Vector3.UP).normalized()
	if away.is_zero_approx():
		away = Vector3.RIGHT
	flight = 0.65
	velocity = away*38+Vector3.UP*29
	player.detach(self)
	beam.hide()
	take_damage(damage)

func sunk():
	if not director.stage.coastal or position.x<=194.: return false
	director.get_parent().get_node("CBD").splash(position,true)
	if not dead:
		dead = true
		stop()
		remove_from_group("security")
		director.score.security_kill()
	collision_layer = 0
	hide()
	queue_free()
	return true

func _physics_process(delta):
	if sunk(): return
	if flight>0:
		flight = maxf(0,flight-delta)
		velocity.y -= 90*delta
		if dead:
			position += velocity*delta
			if sunk(): return
			rotation.z += delta*8
			if flight<=0:
				explode()
		else:
			move_and_slide()
			if sunk(): return
			if flight<=0:
				position.y = 0
		return
	if dead:
		return
	cooldown -= delta
	var goal = player.position*Vector3(1,0,1)
	var d = position.distance_to(goal)
	beam.hide()
	if kind==2:
		if d<90 or d>160 or maxf(abs(position.x),abs(position.z))<140:
			drive(director.roads.launch_site(position,goal),delta)
		elif cooldown<=0 and director.next_missile<=0:
			director.next_missile = 5.5
			var missile = preload("res://scenes/security/missile.gd").new()
			missile.locked_ground_pos = goal
			missile.origin = position+Vector3.UP*8
			director.add_child(missile)
			cooldown = 11
		return
	var attached = self in player.harpoons
	if not attached and (d>[45,55][kind] or blocked(goal)):
		drive(goal,delta)
		return
	if kind==0:
		if cooldown>0:
			return
		player.spray(delta)
		jet_time += delta
		if jet_time>=1.6:
			jet_time = 0
			cooldown = 5.4
	elif not attached:
		if cooldown>0 or director.next_anchor>0 or not player.attach(self):
			return
		director.next_anchor = 3.5
	if kind==1 and self not in player.harpoons:
		return
	var start = position+Vector3.UP*8
	var end = player.position+Vector3.UP*24
	beam.global_position = (start+end)/2
	beam.look_at(end)
	var radius = 1.1 if kind==0 else 0.52
	beam.scale = Vector3(radius,radius,start.distance_to(end))
	beam.show()

func stop():
	signals.shutdown()
	player.detach(self)
	beam.hide()
	set_physics_process(false)

func take_damage(amount):
	if dead:
		return
	hp -= amount
	if hp>0:
		return
	dead = true
	stop()
	remove_from_group("security")
	collision_layer = 0
	collision_mask = 0
	director.score.security_kill()
	if flight>0:
		set_physics_process(true)
		return
	explode()

func explode():
	var burst = MeshFactory.box(director,Vector3.ONE,position+Vector3.UP*3,Color.ORANGE,true)
	burst.add_to_group("truck_bursts")
	var t = burst.create_tween()
	t.tween_property(burst,"scale",Vector3.ONE*14,0.13)
	t.tween_property(burst,"scale",Vector3.ONE,0.22)
	t.tween_callback(burst.queue_free)
	queue_free()
