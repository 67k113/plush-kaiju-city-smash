extends ColorRect

signal back
const UI=preload("res://scenes/ui/channel.gd")
const VALUES={
	"master":["主音量",0,100,1],
	"sfx":["破坏音效",0,100,1],
	"ambience":["环境与配乐",0,100,1],
	"shake":["镜头震屏",0,100,1],
	"sensitivity":["鼠标灵敏度",.05,.4,.01],
	"vibration":["手柄震动","开","关"],
	"fullscreen":["显示模式","全屏","窗口"],
	"scale":["渲染比例","100%","75%"],
	"gi":["间接光照 SDFGI","开","关"],
	"reduce_flash":["减弱强闪光","开","关"]}
var primary:Button
var fields := {}
var display := {}
var controls := []

func _ready():
	var sheet=UI.card(UI.canvas(self,1380,910),Rect2(0,0,1380,910),UI.NAVY,UI.LINE,24)
	UI.title(sheet,"BROADCAST    /    PREFERENCES","游戏设置",1380)
	primary=UI.btn(sheet,Rect2(1104,45,220,72),"返回",back.emit,true,28)
	UI.text(sheet,Rect2(608,47,462,68),"更改自动保存",22,UI.MUTED,2,500)
	group(sheet,Rect2(49,180,618,294),"01    音频",["master","sfx","ambience"])
	group(sheet,Rect2(49,502,618,294),"02    操控与手感",["shake","sensitivity","vibration"])
	group(sheet,Rect2(699,180,630,374),"03    画面与护眼",["fullscreen","scale","gi","reduce_flash"])
	UI.text(sheet,Rect2(728,576,585,89),"渲染比例只影响 3D 场景。\n帧率持续偏低时，系统会降低特效和光照。",23,UI.MUTED,0,500)
	var defaults=UI.btn(sheet,Rect2(724,711,578,78),"恢复默认设置",reset,false,26)
	UI.text(sheet,Rect2(52,817,1260,54),"上 / 下 选择设置      左 / 右 调整数值      Enter / A 切换      Esc / B 返回",22,UI.MUTED,1,500)
	controls.push_front(primary)
	controls.append(defaults)
	UI.cycle(controls)
	for i in 5:
		var left=controls[1+i]
		var right=controls[7+i]
		if left is Button: left.focus_neighbor_right=left.get_path_to(right)
		right.focus_neighbor_left=right.get_path_to(left)
	sync()

func group(host,box,title,keys):
	var card=UI.card(host,box,Color("132741"),UI.LINE,13,1)
	UI.text(card,Rect2(27,14,540,46),title,25,UI.MINT)
	for i in keys.size():
		var key=keys[i]
		var schema=VALUES[key]
		var y=72+i*72
		UI.text(card,Rect2(27,y,242,57),schema[0],24)
		var field
		if schema.size()==4:
			field=UI.rect(card,HSlider.new(),Rect2(218,y,270,58))
			field.min_value=schema[1]
			field.max_value=schema[2]
			field.step=schema[3]
			field.focus_mode=FOCUS_ALL
			field.add_theme_stylebox_override("slider",UI.style(UI.LINE,UI.LINE,4,4))
			field.add_theme_stylebox_override("grabber_area",UI.style(UI.MINT,UI.MINT,4,4))
			field.add_theme_stylebox_override("grabber_area_highlight",UI.style(UI.GOLD,UI.GOLD,4,4))
			var focus=UI.style(Color.TRANSPARENT,UI.MINT,2,7)
			focus.set_expand_margin_all(6)
			field.add_theme_stylebox_override("focus",focus)
			field.value_changed.connect(change.bind(key))
			display[key]=UI.text(card,Rect2(499,y,89,58),"",24,UI.GOLD,2)
		else:
			field=UI.btn(card,Rect2(335,y,249,56),"",toggle.bind(key),false,24)
		field.name=key
		fields[key]=field
		controls.append(field)

func change(value,key):
	SettingsManager.change(key,value)
	sync()

func toggle(key):
	var value=SettingsManager.options[key]
	if key=="scale": change(100 if value==75 else 75,key)
	else: change(not value,key)

func reset():
	SettingsManager.restore()
	sync()

func sync():
	for key in fields:
		var value=SettingsManager.options[key]
		if display.has(key):
			fields[key].set_value_no_signal(value)
			display[key].text="%.2f"%value if key=="sensitivity" else "%d%%"%value
		else:
			var active=value==100 if key=="scale" else value
			fields[key].text=VALUES[key][1 if active else 2]
			fields[key].add_theme_color_override("font_color",UI.MINT if active else UI.MUTED)
