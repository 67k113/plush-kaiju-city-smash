extends Control

# Keep one marker per active truck, including vehicles hidden by smoke or a building.
# Screen coordinates are in the viewport's logical pixels, as for the reticle.
const RANGE := 140.
const INK := Color("091b30")
const COLORS := [Color("55e3ff"),Color("ffc953"),Color("ff6d66")]
var markers: Array[Dictionary] = []

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_priority = 60

func _process(_delta):
	var game = get_parent().get_parent()
	var player = game.get_node_or_null("Kaiju")
	var camera := get_viewport().get_camera_3d()
	markers.clear()
	if camera and player and not player.finished and not get_tree().paused:
		project(camera,player)
	queue_redraw()

func project(camera: Camera3D, player: Node3D):
	var view := get_viewport_rect().size
	var center := view*.5
	# Reserve space above for the programme banner and below for actions.
	var limits := center-Vector2(47.,184.)*view.y/1080.
	var transform_cam := camera.get_camera_transform()
	var inverse := transform_cam.affine_inverse()
	var avatar := player.global_position+Vector3.UP*32.
	var hero_center := camera.unproject_position(avatar) if not camera.is_position_behind(avatar) else center
	var half_width := camera.unproject_position(avatar+transform_cam.basis.x*20.).distance_to(hero_center)
	var avoid_avatar: bool = not player.precision() and player.pivot.visible and half_width<view.x*.25
	for car in get_tree().get_nodes_in_group("security"):
		if car.dead or not car.is_physics_processing(): continue
		var range_m: float = player.global_position.distance_to(car.global_position)
		if range_m>RANGE and car.signals.age>3.: continue
		var at: Vector3 = car.global_position+Vector3.UP*12.
		var local := inverse*at
		var behind := local.z>=-.01
		var axis := Vector2(local.x,-local.y)
		if behind:
			# Projection across the near plane would swap left and right.
			axis.y = maxf(axis.y,local.z*.5)
		else:
			axis = camera.unproject_position(at)-center
		var border := axis.abs()/limits
		var edge := behind or maxf(border.x,border.y)>1.
		if edge:
			if axis.is_zero_approx(): axis = Vector2.DOWN
			border=axis.abs()/limits
			axis/=maxf(border.x,border.y)
		var point := center+axis
		var anchor := point
		if avoid_avatar and not edge and -local.z>transform_cam.origin.distance_to(avatar):
			var gap := point-hero_center
			if absf(gap.x)<half_width and absf(gap.y)<half_width*1.6:
				point.x=hero_center.x+(half_width+20.)*(-1. if gap.x<0 else 1.)
				point=point.clamp(center-limits,center+limits)
		if player.precision() and not edge and axis.length()<102.:
			point.y = center.y-108.
		var along := Vector2.RIGHT if absf(axis.y/limits.y)>absf(axis.x/limits.x) else Vector2.DOWN
		var slot := clear_slot(point,along,center-limits,center+limits)
		markers.append({id=car.get_instance_id(),kind=car.kind,at=slot,base=anchor,
			angle=axis.angle() if edge else PI*.5,edge=edge,born=car.signals.age,
			distance=range_m})

func clear_slot(origin: Vector2, along: Vector2, low: Vector2, high: Vector2) -> Vector2:
	for n in range(17):
		var step := 48.*ceili(n*.5)*(1. if n%2 else -1.)
		var pos := origin+along*step
		if pos!=pos.clamp(low,high): continue
		var available := true
		for m in markers:
			if m.at.distance_squared_to(pos)<46.*46.:
				available=false
				break
		if available: return pos
	return origin

func _draw():
	for m in markers:
		var pos: Vector2 = m.at
		var ink: Color = COLORS[m.kind]
		var scale_by := 1. if m.edge else .84
		var r := 17.*scale_by
		var axis := Vector2.from_angle(m.angle)
		if not m.edge and m.at.distance_to(m.base)>3.:
			var end: Vector2 = pos.move_toward(m.base,55.)
			draw_line(pos,end,INK,3.,true)
			draw_line(pos,end,ink,1.,true)
		if m.born<2.6:
			var phase := fposmod(m.born*1.35,1.)
			draw_arc(pos,r+phase*16.,0.,TAU,36,Color(ink,1.-phase),2.8,true)
		var wing := axis.orthogonal()*(10. if m.edge else 7.)
		var tip := pos+axis*(r+(13. if m.edge else 9.))
		var tail := pos+axis*(r-4.)
		draw_colored_polygon(PackedVector2Array([tail+wing,tail-wing,tip]),INK)
		draw_colored_polygon(PackedVector2Array([tail+wing*.72,tail-wing*.72,tip-axis*3.]),ink)
		draw_circle(pos,r+2.,INK,true,-1.,true)
		draw_arc(pos,r-1.,0.,TAU,36,ink,2.5,true)
		draw_set_transform(pos,0.,Vector2.ONE*scale_by)
		match m.kind:
			0: # Water drop
				draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(-6,2),Vector2(6,2)]),ink)
				draw_circle(Vector2(0,3),6.1,ink,true,-1.,true)
				draw_arc(Vector2(0,2),3.4,1.6,2.9,8,INK,1.5,true)
			1: # Tether hook
				draw_line(Vector2(3,-8),Vector2(3,4),ink,3.3,true)
				draw_arc(Vector2(-1,4),4.,0.,PI,12,ink,3.3,true)
				draw_line(Vector2(-5,5),Vector2(-5,0),ink,3.,true)
				draw_circle(Vector2(3,-7),3.4,ink)
			2: # Missile warning
				draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(-10,8),Vector2(10,8)]),ink)
				draw_line(Vector2(0,-4),Vector2(0,2),INK,2.8)
				draw_circle(Vector2(0,5),1.4,INK)
		draw_set_transform(Vector2.ZERO)
