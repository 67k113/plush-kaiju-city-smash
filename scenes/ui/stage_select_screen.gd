extends ColorRect

signal back
signal play(index: int)
const UI=preload("res://scenes/ui/channel.gd")
const TITLES=["中央金融十字街","滨海金融港湾与油库","蓝调商业区与星光巨蛋"]
const CUTS=["新手实训","正式第一关","下期预告"]
const TEASERS=["六步实训，练习拆楼、投车和抓钩脱困。","保留一组储油罐，在围捕中引爆全港。","夜幕降临，巨蛋上空亮起了第一盏灯。"]
var primary:Button
var cards=[]
var buttons=[]
var allow:Button
var cancel:Button
var badge:Label

func _ready():
	var base=UI.canvas(self,1832,1000)
	UI.title(base,"CITY TV    /    DISTRICT FILES","选择灾情现场",1832)
	UI.text(base,Rect2(1010,50,768,60),"方向键  /  摇杆切换焦点       Enter  /  A  出动",24,UI.MINT,2,500)
	for i in 3:
		var tint=[UI.MINT,UI.GOLD,UI.MUTED][i]
		var card=UI.card(base,Rect2(45+i*591,192,560,646),Color("12253d") if i!=2 else Color("101e32"),UI.LINE,15)
		cards.append(card)
		UI.card(card,Rect2(18,18,524,181),Color("213755") if i<2 else Color("1c2a3c"),Color.TRANSPARENT,11,0)
		if i<2:
			var photo=UI.rect(card,TextureRect.new(),Rect2(18,214,524,244))
			photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.texture=load("res://assets/menu/card_%d.png"%i)
		else:
			var night=preload("res://scenes/ui/station_art.gd").new()
			night.icon="night"
			UI.rect(card,night,Rect2(18,214,524,244))
		UI.bar(card,Rect2(18,458,524,4),tint)
		UI.text(card,Rect2(41,33,485,36),"STAGE  0%d     /     %s"%[i,CUTS[i]],22,tint)
		UI.text(card,Rect2(40,75,485,54),TITLES[i],36)
		UI.text(card,Rect2(41,139,485,39),["目标  6,000 万美元     /     约 2 分钟","目标  1.50 亿美元     /     约 4.5 分钟","预计目标  2.40 亿美元"][i],24,UI.GOLD if i<2 else UI.MUTED)
		UI.text(card,Rect2(32,482,500,38),TEASERS[i],22,UI.MUTED,0,500)
		var record=SettingsManager.best(i)
		var label="尚无通关记录" if record.rank=="" else "最佳  %s     USD  %s"%[record.rank,UI.money(record.usd)]
		var b=UI.btn(card,Rect2(26,542,508,76),label if i<2 else "敬请期待",play.emit.bind(i),false,25)
		b.name="Stage%d"%i
		b.disabled=i==2
		if i==2: card.modulate=Color(.7,.79,.89)
		buttons.append(b)
		if i<2:
			b.focus_entered.connect(focus_card.bind(i,true))
			b.focus_exited.connect(focus_card.bind(i,false))
			card.mouse_filter=Control.MOUSE_FILTER_STOP
			card.gui_input.connect(click_card.bind(i))
	cancel=UI.btn(base,Rect2(45,886,310,74),"Esc  /  B    返回主菜单",back.emit,false,24)
	allow=UI.btn(base,Rect2(404,886,617,74),"",toggle,false,25)
	badge=UI.text(base,Rect2(1040,885,738,74),"",23,UI.MUTED,2)
	refresh()
	primary=buttons[1] if SettingsManager.tutorial_cleared() else buttons[0]

func focus_card(i,on):
	var tint=UI.MINT if i==0 else UI.GOLD
	cards[i].add_theme_stylebox_override("panel",UI.style(Color("192f4a") if on else Color("12253d"),UI.LINE if buttons[i].disabled else tint,5 if on else 2,15))

func click_card(e,i):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and not buttons[i].disabled:
		buttons[i].pressed.emit()

func toggle():
	SettingsManager.allow_harbor(not SettingsManager.unlocked())
	refresh()

func refresh():
	var open=SettingsManager.unlocked()
	var cleared=SettingsManager.tutorial_cleared()
	allow.text="实训已完成，第一关已解锁" if cleared else ("[ √ ]  " if open else "[    ]  ")+"允许老玩家直接解锁第一关"
	allow.disabled=cleared
	badge.text="可直接挑战港湾" if open else "通关实训或开启老玩家选项即可解锁第一关"
	buttons[1].disabled=not open
	var record=SettingsManager.best(1)
	if not open: buttons[1].text="完成实训后解锁"
	elif record.rank=="": buttons[1].text="已解锁   /   进入港湾"
	else: buttons[1].text="最佳  %s     USD  %s"%[record.rank,UI.money(record.usd)]
	if not SettingsManager.best(0).rank: buttons[0].text="进入新手实训"
	for i in 2:
		var tint=[UI.MINT,UI.GOLD][i]
		var b=buttons[i]
		b.add_theme_stylebox_override("normal",UI.style(tint,tint,1,10))
		b.add_theme_stylebox_override("hover",UI.style(tint.lightened(.19),UI.PAPER,2,10))
		b.add_theme_stylebox_override("pressed",UI.style(tint.darkened(.08),tint,2,10))
		for suffix in ["color","hover_color","focus_color","pressed_color","hover_pressed_color"]:
			b.add_theme_color_override("font_"+suffix,UI.INK)
		focus_card(i,b.has_focus())
	var tabs=[buttons[0]]
	if open: tabs.append(buttons[1])
	tabs.append(cancel)
	if not cleared: tabs.append(allow)
	UI.cycle(tabs,true)
	for i in 2:
		var lower=cancel if i==0 or cleared else allow
		buttons[i].focus_neighbor_bottom=buttons[i].get_path_to(lower)
		buttons[i].focus_neighbor_top=buttons[i].focus_neighbor_bottom
		var upper=buttons[1] if i==1 and open and not cleared else buttons[0]
		lower.focus_neighbor_top=lower.get_path_to(upper)
		lower.focus_neighbor_bottom=lower.focus_neighbor_top
