extends ColorRect

const UI=preload("res://scenes/ui/channel.gd")
var game
var primary:Button
var heading:Label
var lines=[]
var stamp
var grade
var subtitle
var tip
var retry
var advance
var leave
var reveal:Tween
var status
var number

func build(owner_game):
	game=owner_game
	var host=UI.canvas(self,1120,926)
	var frame=UI.card(host,Rect2(0,0,1120,926),UI.NAVY,UI.GOLD,24,3)
	status=UI.card(frame,Rect2(60,50,128,43),UI.RED,Color.TRANSPARENT,6,0)
	UI.text(status,Rect2(0,0,128,43),"直播号外",23,UI.PAPER,1)
	subtitle=UI.text(frame,Rect2(211,46,598,48),"",26,UI.MUTED)
	heading=UI.text(frame,Rect2(60,102,790,89),"",58,UI.GOLD)
	number=UI.text(frame,Rect2(62,190,817,65),"",45)
	UI.bar(frame,Rect2(60,276,1000,2),UI.LINE)
	for i in 5:
		var row=UI.rect(frame,Control.new(),Rect2(65,297+i*58,989,55))
		var l=UI.text(row,Rect2(0,0,370,55),["建筑与街景","油罐与连锁爆破","治安车赏金","剩余棉花","本局用时"][i],27,UI.MUTED,0,500)
		var v=UI.text(row,Rect2(325,0,664,55),"",29,UI.PAPER,2)
		lines.append([row,l,v])
	stamp=UI.card(frame,Rect2(860,42,192,192),Color("491720"),UI.GOLD,96,6)
	stamp.pivot_offset=Vector2(96,96)
	stamp.rotation=-.18
	UI.card(stamp,Rect2(12,12,168,168),Color.TRANSPARENT,UI.GOLD,84,2)
	grade=UI.text(stamp,Rect2(0,0,192,192),"",65,UI.GOLD,1)
	tip=UI.text(frame,Rect2(60,597,1000,83),"",25,UI.MINT,1)
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	advance=UI.btn(frame,Rect2(60,692,1000,82),">>  进入第一关   滨海金融港湾",game.next_stage.emit,true)
	retry=UI.btn(self,Rect2(0,0,487,74),"再次挑战",game.restart,false,27)
	retry.name="Retry"
	retry.set_anchors_preset(Control.PRESET_CENTER)
	retry.offset_left=-500
	retry.offset_right=-13
	retry.offset_top=335
	retry.offset_bottom=409
	leave=UI.btn(frame,Rect2(573,798,487,74),"返回选关",game.leave_stage.emit,false,27)

func show_bill(won,score):
	var next=won and game.stage.is_tutorial
	var value=score.current_usd
	var percent=floori(value*100./game.stage.goal)
	heading.text="号外结算   拆城成功！" if won else "被治安队收容了"
	heading.add_theme_color_override("font_color",UI.GOLD if won else Color("ff7f81"))
	subtitle.text=game.stage.title+"    /    城市损失账单"
	number.text="USD  "+UI.money(value)+"     ·     %d%%"%percent
	tip.text="新现场已解锁，下一站滨海金融港湾！" if next else "巨萌拆迁王！" if game.rank=="SSS" else "用时更短、保留更多棉花，可以提高评级。"
	if not won:
		match game.cause:
			"cable": tip.text="被锚车缠住时，轻点 Q / LB 一次崩断全部钢缆！"
			"missile": tip.text="看到红圈后有 1.8 秒预警，立刻走出红圈或用抓钩脱离。"
			_: tip.text="试试先拆红砖商业楼，靠近棉花包可以恢复 300 点生命。"
	advance.visible=next
	retry.text="再次挑战" if won else "立即挣脱重来"
	retry.offset_top=335 if next else 270
	retry.offset_bottom=retry.offset_top+74
	leave.position.y=798 if next else 733
	grade.text=game.rank
	grade.add_theme_font_size_override("font_size",59 if game.rank=="SSS" else 91)
	stamp.visible=won
	primary=advance if next else retry
	UI.cycle([advance,retry,leave] if next else [retry,leave])
	retry.focus_neighbor_right=retry.get_path_to(leave)
	leave.focus_neighbor_left=leave.get_path_to(retry)
	var values=["USD  "+UI.money(value-score.explosion_usd-score.security_scored_usd),"USD  "+UI.money(score.explosion_usd),"USD  "+UI.money(score.security_scored_usd),"%d  /  1000"%ceili(game.final_hp),game.clock_text()]
	cancel_animation()
	reveal=create_tween()
	AudioManager.jingle("success" if won else "fail")
	for i in lines.size():
		lines[i][2].text=values[i]
		var row=lines[i][0]
		row.modulate.a=0
		row.position.x=45
		reveal.tween_property(row,"modulate:a",1.,.10)
		reveal.parallel().tween_property(row,"position:x",65.,.10)
	if won:
		stamp.scale=Vector2.ONE*1.82
		stamp.modulate.a=0.
		reveal.tween_property(stamp,"modulate:a",1.,.14)
		reveal.parallel().tween_property(stamp,"scale",Vector2.ONE,.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		reveal.tween_callback(AudioManager.jingle.bind("stamp"))

func cancel_animation():
	if reveal: reveal.kill()
