extends Panel

const UI=preload("res://scenes/ui/channel.gd")
var step_label
var key
var caption
var counter
var director
var checking:=0.
var skip
var alert:=0.

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_TOP)
	offset_left=-460
	offset_right=460
	offset_top=146
	offset_bottom=230
	add_theme_stylebox_override("panel",UI.style(UI.NAVY,UI.MINT,2,11))
	step_label=UI.text(self,Rect2(8,4,162,73),"",21,UI.MINT,1)
	UI.card(self,Rect2(174,17,187,50),Color("22445a"),UI.LINE,9,1)
	key=UI.text(self,Rect2(174,17,187,50),"",23,UI.MINT,1)
	caption=UI.text(self,Rect2(374,5,458,74),"",22,UI.PAPER,1)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	counter=UI.text(self,Rect2(832,7,77,70),"0/1",24,UI.GOLD,1)
	skip=UI.text(self,Rect2(0,0,270,38),"Tab  跳过教学",21,UI.MUTED,0)
	skip.add_theme_color_override("font_outline_color",UI.INK)
	skip.add_theme_constant_override("outline_size",7)
	resized.connect(lay_out)
	get_viewport().size_changed.connect(lay_out)
	lay_out()
	hide()
	EventBus.mobilization.connect(alarm)

func lay_out():
	skip.position=Vector2(460+get_viewport().get_visible_rect().size.x*.5-419,-55)

func reset(t):
	checking=0
	alert=0
	director=t
	modulate=Color.WHITE
	visible=t!=null
	skip.visible=visible
	if t: t.advanced.connect(advance)

func advance(step):
	if step==0:
		hide()
		return
	checking=.44
	counter.text="✓"
	modulate=Color("83ffbd")
	AudioManager.jingle("step",-10.)

func alarm():
	alert=5.
	show()
	step_label.text="紧急快讯"
	step_label.add_theme_color_override("font_color",Color("ff7e74"))
	add_theme_stylebox_override("panel",UI.style(Color("411727f5"),UI.RED,3,11))
	key.text="港口总动员"
	caption.text="导弹车与锚车增援！引爆油库冲刺通关"
	counter.text="85%"
	AudioManager.jingle("alarm")

func _process(delta):
	if not visible: return
	if get_parent().get_parent().state!=0:
		hide()
		return
	if get_tree().paused: return
	if alert>0:
		alert-=delta
		if alert<=0: hide()
		return
	if not director: return
	checking-=delta
	if checking>0: return
	modulate=Color.WHITE
	var pad=SettingsManager.pad_in_use
	var prompt=director.instruction(pad)
	step_label.text="实训 STEP %d/6"%director.step
	key.text=prompt[0]
	caption.text=prompt[1]
	counter.text="0/1" if director.step<6 else "%d%%"%mini(100,int(director.score.current_usd/600000))
	skip.text="Back  跳过教学" if pad else "Tab  跳过教学"
