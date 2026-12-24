extends Control

const UI=preload("res://scenes/ui/channel.gd")
const Ring=preload("res://scenes/fx/signal_ring.gd")
var game
var marks=[]
var tick:=0.
var elapsed:=0.
var sites=[]

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func rebuild(context):
	game=context
	sites.clear()
	marks.clear()
	for i in (2 if game.stage.coastal else 1):
		var beam=Node3D.new()
		beam.name="ObjectiveBeacon%d"%i
		game.get_node("CBD").add_child(beam)
		var column=MeshFactory.box(beam,Vector3(.72,25,.72),Vector3.UP*12.5,UI.GOLD)
		column.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		column.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		column.material_override.albedo_color=Color(UI.GOLD,.62)
		column.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ring=Ring.make(beam,8.,UI.GOLD)
		ring.set_process(false)
		beam.hide()
		sites.append(beam)
	tick=0.

func _process(delta):
	if not game: return
	marks.clear()
	queue_redraw()
	var p=game.get_node("Kaiju")
	var training=game.tutorial
	if p.finished or get_tree().paused or p.precision() or (training and training.skipped):
		for site in sites: site.hide()
		return
	elapsed+=delta
	tick-=delta
	if tick<=0:
		tick=.14
		if training:
			var label=["","红砖楼","写字楼","油罐车","抓钩","拆迁铁球","拆楼冲刺"][training.step]
			if training.step==3 and p.held: label="投掷目标"
			if training.step==5 and p.ball.stocked: label="棉花包"
			target(0,training.objective(),label)
		elif game.stage.coastal:
			for i in 2:
				var nearest
				var distance=INF
				for tank in get_tree().get_nodes_in_group("refineries"):
					if (tank.position.z<0)!=(i==0): continue
					var d=tank.position.distance_squared_to(p.position)
					if d<distance:
						nearest=tank
						distance=d
				target(i,nearest,"北油库" if i==0 else "南油库")
	var camera=get_viewport().get_camera_3d()
	if not camera: return
	var center=size*.5
	for site in sites:
		if not site.has_meta("spot"): continue
		var goal=site.get_meta("spot")
		var d=(goal-p.position).slide(Vector3.UP).length()
		site.visible=d>16
		var world=goal+Vector3.UP*(7.+sin(elapsed*3.)*1.7)
		var local=camera.to_local(world)
		var delta2=Vector2(local.x,-local.y)
		if local.z<-.1: delta2=camera.unproject_position(world)-center
		var limits=center-Vector2(124,285 if training else 238)
		var edge=local.z>=-.1 or absf(delta2.x)>limits.x or absf(delta2.y)>limits.y
		if edge:
			if local.z>=-.1:
				delta2.y=absf(local.z)*.49
			delta2/=maxf(.001,maxf(absf(delta2.x)/limits.x,absf(delta2.y)/limits.y))
		var point=center+delta2
		if marks.size() and absf(point.x-marks[0].point.x)<170 and absf(point.y-marks[0].point.y)<88:
			point.y+=-102 if point.y>center.y else 102
		marks.append({point=point,dir=delta2.normalized(),edge=edge,caption=site.get_meta("label")+"  %d m"%roundi(d)})
	queue_redraw()

func target(index,node,label):
	var site=sites[index]
	if not is_instance_valid(node):
		site.hide()
		if site.has_meta("spot"): site.remove_meta("spot")
		return
	var spot=node.global_position
	var h=12.
	if node.is_in_group("buildings"):
		h=node.anchor.position.y
		if game.tutorial and game.tutorial.step==1 and node.profile.stories==5: label="集市"
		if game.tutorial and game.tutorial.step==4: label="LB  抓钩" if SettingsManager.pad_in_use else "Q  抓钩"
	elif node.is_in_group("refineries"): h=25.
	elif node.is_in_group("ball_pickups"): h=23.
	elif node.is_in_group("tankers") and game.tutorial.step==6: label="油罐车"
	site.position=spot+Vector3.UP*maxf(0,h-18.)
	site.set_meta("spot",spot+Vector3.UP*h)
	site.set_meta("label",label)

func _draw():
	for m in marks:
		var pos=m.point
		var arrow=PackedVector2Array()
		if m.edge:
			var dir=m.dir
			for point in [Vector2(24,0),Vector2(-14,19),Vector2(-7,0),Vector2(-14,-19)]:
				arrow.append(pos+point.rotated(dir.angle()))
		else:
			for i in 4: arrow.append(pos+Vector2.UP.rotated(i*PI/2)*20.)
		draw_colored_polygon(arrow,UI.GOLD)
		arrow.append(arrow[0])
		draw_polyline(arrow,UI.INK,4.,true)
		if not m.edge: draw_circle(pos,6.,UI.INK)
		var label=Rect2(pos+Vector2(-94,24),Vector2(188,35))
		draw_style_box(UI.style(UI.NAVY,UI.GOLD,1,6),label)
		draw_string(UI.font(),label.position+Vector2(0,25),m.caption,HORIZONTAL_ALIGNMENT_CENTER,188,21,UI.GOLD)
