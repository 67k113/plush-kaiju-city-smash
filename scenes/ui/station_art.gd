extends Control
const UI=preload("res://scenes/ui/channel.gd")
var icon:=""

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE

func line(a,b,w:=3.):
	draw_line(a,b,Color.WHITE,w,true)

func _draw():
	if icon=="logo":
		draw_set_transform(Vector2(9,3),-.046)
		var f=UI.font(900)
		var pt=142
		var x=0.
		for i in 4:
			var p=Vector2(x,163.-(8 if i%2 else 0))
			var title="巨萌拆城"[i]
			var col=UI.PAPER if i<2 else UI.GOLD
			for depth in [14,10,6,2]:
				draw_string_outline(f,p+Vector2(0,depth),title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,14,UI.INK)
				draw_string(f,p+Vector2(0,depth),title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("b6601c") if i>1 else Color("5083ae"))
			draw_string_outline(f,p,title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,col)
			draw_string(f,p,title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)
			x+=148.
		draw_set_transform(Vector2.ZERO)
		return
	if icon=="night":
		var rng=RandomNumberGenerator.new()
		rng.seed=433
		for i in 74:
			draw_circle(Vector2(rng.randf()*size.x,rng.randf()*size.y),rng.randf_range(.8,2.1),Color("92b8de"),true,-1.,true)
		for i in 27:
			var h=rng.randf_range(52,193)
			draw_rect(Rect2(20*i,size.y-h,22,h),Color("223e66"))
			for j in int(h/14.):
				if rng.randf()>.48: draw_rect(Rect2(20*i+6,size.y-h+14*j,7,4),Color("5e89b4"))
		var center=Vector2(size.x*.5,size.y-20)
		draw_circle(center,141.,Color("111f3d"))
		for i in range(5):
			draw_arc(center,141.-i*7.,PI,TAU,72,Color("658bcc"),3.,true)
		for i in range(1,12):
			line(center,center+Vector2.LEFT.rotated(i*PI/12.)*141,1.)
		draw_rect(Rect2(25,size.y-24,size.x-50,24),Color("1a3152"))
		return
	var p=size*.5
	match icon:
		"play":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-10,-15),p+Vector2(15,0),p+Vector2(-10,15)]),Color.WHITE)
		"map":
			for j in [0,1,2]:
				var a=p+Vector2(j*10-15,-9 if j%2==0 else -14)
				var b=p+Vector2(j*10-5,-14 if j%2==0 else -9)
				line(a,b)
				line(a+Vector2.DOWN*23,b+Vector2.DOWN*23)
				line(a,a+Vector2.DOWN*23)
				line(b,b+Vector2.DOWN*23)
		"gear":
			for j in range(8):
				var off=Vector2.UP.rotated(j*PI/4)
				line(p+off*11,p+off*16,5.)
			draw_arc(p,11,0,TAU,36,Color.WHITE,4.,true)
			draw_arc(p,4,0,TAU,30,Color.WHITE,2.,true)
		"pad":
			draw_style_box(UI.style(Color.TRANSPARENT,Color.WHITE,3,8),Rect2(p-Vector2(18,12),Vector2(36,24)))
			line(p+Vector2(-12,0),p+Vector2(-2,0))
			line(p+Vector2(-7,-5),p+Vector2(-7,5))
			draw_circle(p+Vector2(5,3),2.2,Color.WHITE,true,-1.,true)
			draw_circle(p+Vector2(10,-3),2.2,Color.WHITE,true,-1.,true)
		"power":
			draw_arc(p,13,-1.1,4.24,48,Color.WHITE,3.,true)
			line(p+Vector2.UP*17,p+Vector2.UP*2,3.5)
