extends Control

const INK = Color("0a1829")
const GOLD = Color("ffd05a")
const ICE = Color("60f3d4")
var charges := 2
var ratio := 0.0
var alert := false
var blind := false
var locked := false
var reticle := Vector2.ZERO

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw():
	var face = Vector2(88,83)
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
	draw_circle(Vector2(548,68),7,Color.WHITE)
	for fraction in [0.2,0.5,0.8]:
		draw_rect(Rect2(524+870*fraction,102,4,12),INK)
	if blind:
		return
	for i in 2:
		var center = Vector2(218+i*62,986)
		var amount = 1.0 if i<charges else ratio if i==charges else 0.0
		draw_circle(center,23,Color("142539"))
		draw_arc(center,22,0,TAU,48,Color("435567"),6,true)
		if amount>0:
			draw_arc(center,22,-PI/2,amount*TAU-PI/2,48,ICE,6,true)
		if amount==1:
			draw_circle(center,8,ICE)
	if locked:
		for i in 4:
			var a = PI*i/2.0
			draw_arc(reticle,31,a+0.12,a+1.45,16,INK,8,true)
			draw_arc(reticle,31,a+0.12,a+1.45,16,GOLD,4,true)
		draw_circle(reticle,22,Color("0b192ecb"))
