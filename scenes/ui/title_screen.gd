extends Control

signal selected(action:String)
const UI=preload("res://scenes/ui/channel.gd")
const Art=preload("res://scenes/ui/station_art.gd")
var primary:Button
var ticker:Label
var hero_title
var buttons=[]
var dot:Panel
var elapsed:=0.

func _ready():
	var gradient=GradientTexture2D.new()
	gradient.width=512
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("061529ff"),Color("08172cf6"),Color("091931d6"),Color("0d172f33"),Color("14273a00")])
	gradient.gradient.offsets=PackedFloat32Array([0,.15,.31,.5,.64])
	var shade=UI.full(self,TextureRect.new())
	shade.texture=gradient
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	var plate=UI.canvas(self)
	var banner=UI.bar(self,Rect2(0,0,1920,69),UI.NAVY)
	banner.anchor_right=1.
	banner.offset_right=0
	UI.bar(banner,Rect2(0,0,240,69),UI.RED)
	dot=UI.card(banner,Rect2(38,26,17,17),Color.WHITE,Color.TRANSPARENT,12,0)
	UI.text(banner,Rect2(71,0,154,68),"突发直播",30)
	var strip=UI.rect(banner,Control.new(),Rect2(260,0,1410,69))
	strip.anchor_right=1.
	strip.offset_right=-276
	strip.clip_contents=true
	ticker=UI.text(strip,Rect2(0,0,2500,69),"紧急插播　　65 米微笑毛绒鸭嘴兽登陆港湾，请沿途油罐车注意避让！　　　◆　　　中央金融十字街出现巨型棉花包，治安队正在赶往现场。　　　◆　　　港区最新消息　　南北码头油库进入警戒状态。",25,UI.GOLD,0,500)
	var channel=UI.text(banner,Rect2(0,0,224,69),"CITY TV    /    01",24,UI.MINT,1)
	channel.anchor_left=1.
	channel.anchor_right=1.
	channel.offset_left=-246
	channel.offset_right=-22
	hero_title=Art.new()
	hero_title.icon="logo"
	UI.rect(plate,hero_title,Rect2(126,152,656,218))
	UI.bar(plate,Rect2(139,360,52,6),UI.GOLD)
	UI.text(plate,Rect2(206,336,580,48),"PLUSH KAIJU  ·  METROPOLIS RAMPAGE",25,UI.GOLD)
	var column=UI.rect(plate,VBoxContainer.new(),Rect2(140,443,544,484))
	column.add_theme_constant_override("separation",17)
	var rows=[
		["start","开始拆城","play"],["select","关卡选择","map"],["settings","游戏设置","gear"],
		["controls","操作图鉴","pad"],["quit","退出游戏","power"]]
	for i in rows.size():
		var row=rows[i]
		var b=UI.btn(column,Rect2(0,0,544,83),"",selected.emit.bind(row[0]),i==0)
		b.name=row[0]
		b.custom_minimum_size=Vector2(544,83)
		var ink=UI.INK if i==0 else UI.MUTED if i==4 else UI.PAPER
		var icon=Art.new()
		icon.icon=row[2]
		icon.modulate=ink if i==0 or i==4 else UI.MINT
		UI.rect(b,icon,Rect2(21,17,50,50))
		UI.text(b,Rect2(92,0,202,83),row[1],33,ink)
		if i==0:
			primary=b
			UI.text(b,Rect2(363,0,145,83),"港湾  01" if SettingsManager.tutorial_cleared() else "实训  00",23,ink,2)
		else:
			UI.text(b,Rect2(274,0,234,83),["","STAGE 00  /  01","音量   震屏   画质","键鼠与手柄","返回桌面"][i],21,UI.MUTED,2,500)
		buttons.append(b)
	UI.cycle(buttons)
	UI.text(plate,Rect2(142,964,670,50),"方向键选择     Enter 确认      /      手柄  A 确认",22,UI.MUTED,0,500)
	var frame=UI.card(plate,Rect2(914,116,946,919),Color.TRANSPARENT,Color("60f3d4cf"),19,2)
	frame.mouse_filter=MOUSE_FILTER_IGNORE
	var tag=UI.card(plate,Rect2(1548,936,286,76),UI.NAVY,UI.LINE,8,1)
	UI.bar(tag,Rect2(0,0,6,76),UI.MINT)
	UI.text(tag,Rect2(23,0,144,76),"港湾现场",24)
	UI.text(tag,Rect2(142,0,122,76),"CAM  01",21,UI.MINT,2)
	plate.modulate.a=0.
	var enter=create_tween()
	enter.tween_property(plate,"modulate:a",1.,.23)

func _process(delta):
	if not is_visible_in_tree(): return
	elapsed+=delta
	if elapsed>1.4: ticker.position.x-=delta*87.
	if ticker.position.x < -ticker.size.x: ticker.position.x=ticker.get_parent().size.x
	dot.modulate.a=.75+.25*cos(elapsed*4.)
