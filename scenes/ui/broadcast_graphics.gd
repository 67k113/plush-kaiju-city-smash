extends Control

const INK = Color("0a1829")
const GOLD = Color("ffd05a")
const ICE = Color("60f3d4")
var thresholds=PackedInt32Array([0,20,50,80])
var charges := 2
var ratio := 0.0
var alert := false
var blind := false
var locked := false
var charge_hold := 0.
var world_point: Variant = null
var strike_age := -1.
var tint := GOLD
var reticle := Vector2.ZERO

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw():
	var face = Vector2(88,87)
	draw_circle(face,36,Color("30455c"))
	draw_arc(face,37,0,TAU,64,Color("ff3446") if alert else ICE,4,true)
	draw_circle(face+Vector2.UP*2,27,Color("f9e2c3"))
	for sign_x in [-1,1]:
		var eye = face+Vector2(11*sign_x,-6)
		draw_circle(eye,4.4,INK)
		draw_circle(eye+Vector2(-1,-1),1.5,Color.WHITE)
	draw_set_transform(face+Vector2.DOWN*10,0,Vector2(1.0,0.53))
	draw_circle(Vector2.ZERO,18,Color("efa448"))
	draw_circle(Vector2.UP*5,18,Color("ffda77"))
	draw_arc(Vector2.UP*18,20,0.84,2.3,22,Color("7e482d"),2.5,true)
	draw_set_transform(Vector2.ZERO)
	# Broadcast status dot and milestone ticks.
	draw_set_transform(Vector2((size.x-1920.)*.5,4.))
	draw_circle(Vector2(548,68),7,Color.WHITE)
	for i in range(1,4):
		var fraction=thresholds[i]/100.
		draw_rect(Rect2(524+870*fraction,102,4,12),INK)
	if blind:
		return
	draw_set_transform(Vector2(0,size.y-1080.))
	for i in 2:
		var center = Vector2(218+i*62,986)
		var amount = 1.0 if i<charges else ratio if i==charges else 0.0
		draw_circle(center,23,Color("142539"))
		draw_arc(center,22,0,TAU,48,Color("435567"),6,true)
		if amount>0:
			draw_arc(center,22,-PI/2,amount*TAU-PI/2,48,ICE,6,true)
		if amount==1:
			draw_circle(center,8,ICE)
	if charge_hold>0.:
		var key := Vector2(85.5,986.5)
		var done := charge_hold>=1.
		draw_arc(key,33.,0,TAU,40,INK,8.,true)
		draw_arc(key,33.,-PI*.5,TAU*charge_hold-PI*.5,40,ICE if done else GOLD,5.,true)
	draw_set_transform(Vector2.ZERO)
	if world_point!=null:
		var camera := get_viewport().get_camera_3d()
		if camera and not camera.is_position_behind(world_point):
			var center := camera.unproject_position(world_point)
			var color := tint
			var radius := 29.
			if strike_age>=0.:
				var f := clampf(strike_age/.42,0.,1.)
				radius=lerpf(26.,60.,1.-(1.-f)*(1.-f))
				color=Color("ff3839")
				color.a=1.-smoothstep(.20,1.,f)
			for i in 4:
				var a := PI*.5*i
				draw_arc(center,radius,a+.20,a+1.37,12,Color(INK,.72*color.a),6.,true)
				draw_arc(center,radius,a+.20,a+1.37,12,color,3.,true)
	if locked:
		if world_point==null:
			# Empty sky or an ineligible surface: keep a neutral, broken ring
			# around the reticle without inventing a contact point.
			for i in 4:
				var start:=i*PI*.5+.32
				draw_arc(reticle,29.,start,start+.94,12,Color(INK,.65),4.,true)
				draw_arc(reticle,29.,start,start+.94,12,Color(1.,1.,1.,.70),2.,true)
		for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(reticle+axis*9.,reticle+axis*23.,INK,7,true)
			draw_line(reticle+axis*10.,reticle+axis*22.,tint,3,true)
		draw_circle(reticle,4.,INK)
		draw_circle(reticle,2.3,Color.WHITE)
		draw_rect(Rect2(reticle+Vector2(-107,35),Vector2(214,34)),Color("0b192edb"))
