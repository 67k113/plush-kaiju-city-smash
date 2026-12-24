extends Node3D

# Visual traffic is confined to two outer lanes. No vehicle, pedestrian or
# pedestrian signal here participates in gameplay queries or destruction USD.
const CRUISE := 12.7
const TURN := 27.
const PAINT := ["226582","f0b54d","51485d","588581","c15545","dfdabf","14344e","9f7343"]
const SIGNAL_TIME := 17.
var seconds := 0.
var cars: Array[Node3D] = []
var traffic: Array[Dictionary] = []
var sensor_delay := 0.
var lights: Array[StandardMaterial3D] = []
var walkers := MultiMesh.new()
static var person: ArrayMesh
var routes: Array[Dictionary] = []
var last_phase := -1
var avatar: Node3D

func _ready():
	name="Boulevard"
	add_to_group("street_life")
	create_flow()
	create_crossings()
	create_walkers()
	_process(0.)

func create_flow():
	for i in 10:
		var taxi := i in [1,4,8]
		var item=MeshFactory.asset(self,"vehicles/taxi" if taxi else "vehicles/sedan")
		item.name="RingCar_%02d"%i
		item.add_to_group("ring_traffic")
		var mesh: MeshInstance3D=item.get_node("Body")
		if not taxi:
			for index in mesh.mesh.get_surface_count():
				var original=mesh.get_active_material(index)
				if original.resource_name=="White":
					var mat=original.duplicate()
					mat.albedo_color=Color(PAINT[(3*i+1)%PAINT.size()])
					mesh.set_surface_override_material(index,mat)
		preload("res://scenes/fx/ground_contact.gd").attach(item,6.3,10.2)
		cars.append(item)
		var r:=175. if i<5 else 156.
		var length:=4.*(2.*(r-TURN)+PI*.5*TURN)
		var pace:=CRUISE+float(i/5)*1.7
		var station:=length*(i%5)*.2+50.*(i/5)+35.
		traffic.append({radius=r,station=station,progress=station,pace=pace,speed=pace,
			target=pace,pass_on=0.,offset=0.,yaw=0.})
		item.transform=lane(r,station,i>=5)

static func lane(radius: float, meters: float, reverse: bool) -> Transform3D:
	var straight := 2.*(radius-TURN)
	var span := straight+PI*.5*TURN
	var distance := fposmod(-meters if reverse else meters,span*4.)
	var sector := floori(distance/span)
	var s := fposmod(distance,span)
	var t := maxf(0.,(s-straight)/TURN)
	var corner := radius-TURN
	var p := Vector3(-corner+minf(s,straight)+sin(t)*TURN,.14,-corner-cos(t)*TURN)
	var axis := Basis(Vector3.UP,-sector*PI*.5)
	return Transform3D(axis*Basis(Vector3.UP,-PI*.5-t+(PI if reverse else 0.)),axis*p)

func create_crossings():
	var sphere := SphereMesh.new()
	sphere.radial_segments=10
	sphere.rings=5
	sphere.radius=.201
	sphere.height=.402
	for bank in 2:
		for bulb in 3:
			var mat:=StandardMaterial3D.new()
			mat.emission_enabled=true
			mat.roughness=.21
			lights.append(mat)
	for i in 4:
		var along:=Vector3.BACK.rotated(Vector3.UP,i*PI*.5).round()
		var across:=along.rotated(Vector3.UP,PI*.5).round()
		var corner:=along*15.55+across*13.6
		for offset in [3.55,7.55,10.75]:
			var bulbs: Vector3 = corner+Vector3.UP*6.28-across*offset+along*.318
			for j in 3:
				var lamp:=MeshInstance3D.new()
				lamp.mesh=sphere
				lamp.position=bulbs+Vector3.UP*(.56-.56*j)
				lamp.material_override=lights[(i%2)*3+j]
				lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lamp.visibility_range_end=174.
				add_child(lamp)
		var cross:=along*19.
		for j in 4:
			var from := 1. if j%2==0 else -1.
			var mid:=cross+along*(-1.78+j*1.1)
			routes.append({a=mid+across*13.45*from,b=mid-across*13.45*from,bank=i%2,offset=.06*(j%3)})
		for side in [-1.,1.]:
			for row in 3:
				var curb: Vector3=across*side*(12.87+.65*(row%2))+Vector3.UP*.16
				var end:=curb+along*(56.+row*1.22)
				if row==2:
					routes.append({a=curb+along*88.,b=curb+along*132.,bank=-1,offset=i*.24+side*.3})
				else:
					routes.append({a=curb+along*(21.+row*.67),b=end,bank=-1,offset=i*.46+side*.19+row*.43})

func create_walkers():
	if not person: person=preload('res://scenes/fx/commuter_mesh.gd').make()
	walkers.transform_format=MultiMesh.TRANSFORM_3D
	walkers.use_colors=true
	walkers.use_custom_data=true
	walkers.mesh=person
	walkers.instance_count=routes.size()
	for i in routes.size():
		walkers.set_instance_color(i,Color(PAINT[(i*7)%PAINT.size()]).srgb_to_linear())
	var people:=MultiMeshInstance3D.new()
	people.name="Commuters"
	people.multimesh=walkers
	add_child(people)

# Sample the road at 10 Hz and drive the render-only traffic independently
# from the combat simulation. Leave the patrol path and collision layers alone.
func check_traffic():
	var blocked := []
	for group in ["security","tankers"]:
		for item in get_tree().get_nodes_in_group(group):
			if item.global_position.y>6. or not item.visible: continue
			var p: Vector3=item.global_position
			if maxf(absf(p.x),absf(p.z))<132.: continue
			blocked.append(Vector4(p.x,p.z,10.5,14.))
	if avatar and avatar.global_position.y<9. and avatar.visible:
		blocked.append(Vector4(avatar.position.x,avatar.position.z,16.,20.))
	for i in cars.size():
		var state:=traffic[i]
		var pose:=lane(state.radius,state.progress,i>=5)
		var left: float=INF
		var main: float=INF
		var right: float=INF
		# Check both lanes and the car in front. Never hop across a queue.
		var lead:=i-i%5+(i+1)%5
		var ahead:=cars[lead].position
		blocked.append(Vector4(ahead.x,ahead.z,4.4,9.))
		for obstacle in blocked:
			var p := Vector3(obstacle.x,0.,obstacle.y)
			var local:=pose.basis.transposed()*(p-pose.origin)
			var limit: float=obstacle.w
			if local.z>limit+3. or local.z< -57.: continue
			var gap: float=-local.z-limit
			if absf(local.x)<obstacle.z: main=minf(main,gap)
			if absf(local.x-7.0)<obstacle.z: right=minf(right,gap)
			if absf(local.x+7.0)<obstacle.z: left=minf(left,gap)
		blocked.pop_back()
		var clearance:=main
		state.pass_on=0.
		if main<36. and maxf(left,right)>main+7.:
			state.pass_on=7.0 if right>left else -7.0
			clearance=maxf(left,right)
		state.target=minf(state.pace,sqrt(2.*8.*maxf(0.,clearance-1.4)))

func update_traffic(delta: float):
	sensor_delay-=delta
	if sensor_delay<=0.:
		sensor_delay=.1
		check_traffic()
	for i in cars.size():
		var state:=traffic[i]
		state.speed=move_toward(state.speed,state.target,(3.8 if state.speed<state.target else 10.)*delta)
		state.progress+=state.speed*delta
		var pose:=lane(state.radius,state.progress,i>=5)
		var lateral:=clampf((state.pass_on-state.offset)*1.8,-4.9,4.9)
		state.yaw=lerp_angle(state.yaw,-atan2(lateral,maxf(7.,state.speed)),1.-exp(-6.8*delta))
		state.offset=move_toward(state.offset,state.pass_on,absf(lateral)*delta)
		pose.origin+=pose.basis.x*state.offset
		pose.basis=pose.basis*Basis(Vector3.UP,state.yaw)
		cars[i].transform=pose

func _process(delta: float):
	seconds+=delta
	if not is_instance_valid(avatar):
		avatar=get_parent().get_parent().get_node_or_null("Kaiju")
	update_traffic(delta)
	var phase:=fposmod(seconds+3.,4.*SIGNAL_TIME)
	var crossing := floori(phase/SIGNAL_TIME)%2
	var warning:=fposmod(phase,SIGNAL_TIME)>SIGNAL_TIME-1.3
	var lighting := crossing*2+int(warning)
	if last_phase!=lighting:
		last_phase=lighting
		for index in 6:
			var lit := index%3==(0 if index/3==crossing else (1 if warning else 2))
			var tint:=Color(["ff3219","ffb103","2affad"][index%3]) if lit else Color("29312e")
			lights[index].albedo_color=tint
			lights[index].emission=tint
			lights[index].emission_energy_multiplier=2.25 if lit else 0.
	for i in routes.size():
		update_walker(i,phase)

func update_walker(i: int, phase: float) -> Transform3D:
	var route=routes[i]
	var across: bool=route.bank>=0
	var cycle:=fposmod(phase/SIGNAL_TIME-float(route.bank),4.) if across else fposmod(seconds*.041+route.offset,2.)
	var returning:=cycle>= (2. if across else 1.)
	var progress:=clampf((fposmod(cycle,2.)-float(route.offset))/.8,0.,1.) if across else fposmod(cycle,1.)
	var walking := not across or (progress>.001 and progress<.999)
	var a: Vector3=route.b if returning else route.a
	var b: Vector3=route.a if returning else route.b
	var p:=a.lerp(b,progress)
	if across:
		p.y=.163*smoothstep(11.8,12.3,minf(absf(p.x),absf(p.z)))
	else:
		# Stay inside the clear path beside tree pits and shelter posts.
		var forward:=maxf(absf(p.x),absf(p.z))
		var close_to_bus:=1.-smoothstep(4.36,5.95,absf(forward-36.3))
		var lane_width:=minf(13.03,minf(absf(p.x),absf(p.z)))-close_to_bus*.37
		if absf(p.x)>absf(p.z): p.z=signf(p.z)*lane_width
		else: p.x=signf(p.x)*lane_width
	var stature:=.94+float((i*7)%8)*.026
	# Move passersby out of the way of the player in the immediate vicinity.
	if avatar and p.distance_squared_to(avatar.global_position)<18.*18.:
		var away: Vector3=(p-avatar.global_position).slide(Vector3.UP)
		p+=away.normalized()*maxf(0.,16.-away.length())
	var transform_body:=Transform3D(Basis.looking_at(b-a).scaled(Vector3.ONE*stature),p)
	walkers.set_instance_transform(i,transform_body)
	walkers.set_instance_custom_data(i,Color(seconds*((7.9 if across else 5.74)+(i%5)*.21)+i*1.7,float(walking),float(i%11),float(i%6)))
	return transform_body
