extends ColorRect

const UI=preload("res://scenes/ui/channel.gd")
var buttons=[]
var slider:HSlider
var heading
var details
var frame
var game
var stack

func build(owner_game,screens):
	game=owner_game
	stack=screens
	# Keep the first two direct children addressable for free-demo replays.
	for i in 5:
		var titles=["继续拆城    (Esc)","重新开始本关","游戏设置","操作图鉴","返回关卡选择"]
		var b=UI.btn(self,Rect2(0,0,510,76),titles[i],choose.bind(i),i==0,30)
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.offset_left=-255
		b.offset_right=255
		b.offset_top=-154+i*96
		b.offset_bottom=b.offset_top+76
		b.z_index=1
		if i==0:
			b.add_theme_stylebox_override("normal",UI.style(UI.MINT,Color("b7fff1"),2,10))
			b.add_theme_stylebox_override("hover",UI.style(Color("89ffe4"),UI.PAPER,2,10))
		buttons.append(b)
	UI.cycle(buttons)
	frame=UI.card(UI.canvas(self,640,790),Rect2(0,0,640,790),UI.NAVY,UI.LINE,24,2)
	heading=UI.text(frame,Rect2(50,44,540,54),"直播暂停",45,UI.PAPER,1)
	details=UI.text(frame,Rect2(24,115,592,45),"",25,UI.MINT,1)
	UI.bar(frame,Rect2(62,191,516,2),UI.LINE)
	slider=UI.rect(frame,HSlider.new(),Rect2(222,710,349,35))
	slider.value=HitFeedback.intensity*100
	slider.value_changed.connect(func(value): HitFeedback.intensity=value/100.)
	if game.stage.id<0:
		UI.text(frame,Rect2(69,704,151,45),"震屏强度",24,UI.MUTED)
	else:
		slider.hide()
		UI.text(frame,Rect2(60,706,520,46),"Esc  /  Start   继续拆城",22,UI.MUTED,1,500)

func open():
	details.text=game.stage.title+"    /    "+game.clock_text()
	stack.push_screen(self,buttons[0])

func choose(i):
	match i:
		0: game.set_pause(false)
		1: game.restart()
		2: stack.dialog(get_parent(),"settings")
		3: stack.dialog(get_parent(),"controls")
		4: game.leave_stage.emit()
