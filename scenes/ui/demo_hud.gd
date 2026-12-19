extends CanvasLayer

var blind := OS.get_cmdline_user_args().has("blind")
const NAVY = Color("0b182bf2")
const GOLD = Color("ffcf55")
const MINT = Color("60f3d4")
var graphics = preload("res://scenes/ui/broadcast_graphics.gd").new()
var cap: Label
var slider: HSlider
var resume: Button
var watch: Label
var ball_slot: Label
var target_info: Label
var stability: ColorRect
var warning: Label
var marker: Label
var health: Label
var hp_bar: ColorRect
var hp_frame: ColorRect
var stars: Label
var charge: Label
var overlay: ColorRect
var total: Label
var percent: Label
var bar: ColorRect
var hint: Label
var gain: Label
var pause_panel: ColorRect
var tween: Tween

func panel(pos,extent,tint):
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = pos
	rect.size = extent
	rect.color = tint
	add_child(rect)
	return rect

func label_at(pos,words,font_size,tint=Color.WHITE):
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = pos
	label.text = words
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",3)
	label.add_theme_color_override("font_outline_color",Color("101a2b"))
	add_child(label)
	return label

func _ready():
	# Top-left cotton meter, central live feed, wanted level and equipment.
	hp_frame = panel(Vector2(36,32),Vector2(398,102),NAVY)
	health = label_at(Vector2(143,48),"",29)
	panel(Vector2(143,97),Vector2(263,14),Color("425367"))
	hp_bar = panel(Vector2(143,97),Vector2(263,14),MINT)
	panel(Vector2(500,32),Vector2(920,102),NAVY)
	panel(Vector2(524,49),Vector2(119,39),Color("ec394a"))
	label_at(Vector2(566,50),"直播",25)
	label_at(Vector2(662,50),"城市损失",25,GOLD)
	total = label_at(Vector2(806,43),"USD  0",34)
	percent = label_at(Vector2(1258,43),"0%",34,GOLD)
	percent.size.x = 136
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel(Vector2(524,102),Vector2(870,12),Color("425367"))
	bar = panel(Vector2(524,102),Vector2(0,12),GOLD)
	gain = label_at(Vector2(824,142),"",30,GOLD)
	cap = label_at(Vector2(1165,140),"治安车计分已封顶",24,GOLD)
	cap.hide()
	panel(Vector2(1486,32),Vector2(398,102),NAVY)
	label_at(Vector2(1510,49),"通缉等级",23,Color("c3d1df"))
	watch = label_at(Vector2(1510,81),"00:00",25)
	stars = label_at(Vector2(1650,47),"",48,GOLD)
	stars.add_theme_constant_override("spacing_glyph",6)
	if not blind:
		panel(Vector2(36,935),Vector2(626,105),NAVY)
		panel(Vector2(36,935),Vector2(6,105),MINT)
		panel(Vector2(334,951),Vector2(2,72),Color("43576d"))
		for x in [60,360]:
			panel(Vector2(x,962),Vector2(51,49),Color("2e4359"))
		label_at(Vector2(74,964),"Q",30,MINT)
		label_at(Vector2(124,969),"抓钩",23)
		label_at(Vector2(377,964),"E",30,GOLD)
	graphics.blind = blind
	add_child(graphics)
	charge = label_at(Vector2(195,1009),"",18,MINT)
	charge.visible = not blind
	ball_slot = label_at(Vector2(429,969),"",24,GOLD)
	ball_slot.visible = not blind
	target_info = label_at(Vector2(42,144),"",24)
	stability = panel(Vector2(42,182),Vector2(0,7),GOLD)
	warning = label_at(Vector2(0,792),"",35,Color("ff7662"))
	warning.add_theme_constant_override("outline_size",9)
	warning.add_theme_color_override("font_outline_color",Color("360807"))
	warning.size.x = 1920
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker = label_at(Vector2.ZERO,"Q",27,GOLD)
	marker.size = Vector2(44,44)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint = label_at(Vector2(0,862),"",28,GOLD)
	hint.visible = not blind
	hint.size.x = 1920
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EventBus.score_changed.connect(refresh)
	pause_panel = panel(Vector2.ZERO,Vector2(1920,1080),Color("091126cc"))
	pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 2:
		var button := Button.new()
		button.text = ["继续拆城   Esc","重新开始"][i]
		button.position = Vector2(770,430+i*110)
		button.size = Vector2(380,86)
		button.add_theme_font_size_override("font_size",32)
		pause_panel.add_child(button)
		if i:
			button.pressed.connect(get_parent().restart)
		else:
			resume = button
			button.pressed.connect(get_parent().set_pause.bind(false))

	var caption = Label.new()
	caption.text = "震屏强度"
	caption.position = Vector2(775,654)
	caption.add_theme_font_size_override("font_size",26)
	pause_panel.add_child(caption)
	slider = HSlider.new()
	slider.position = Vector2(900,654)
	slider.size = Vector2(250,42)
	slider.value = HitFeedback.intensity*100
	var strength = Label.new()
	strength.position = Vector2(1170,654)
	strength.add_theme_font_size_override("font_size",26)
	strength.text = "%d%%"%slider.value
	pause_panel.add_child(strength)
	slider.value_changed.connect(func(v):
		HitFeedback.intensity = v/100.0
		strength.text = "%d%%"%v
	)
	var keys = Label.new()
	keys.position = Vector2(0,760)
	keys.size.x = 1920
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.add_theme_font_size_override("font_size",25)
	keys.text = "WASD  移动    左键  连拳    空格  跳跃    右键  重击 / 拍地\nF  抓车    左键按住瞄准、松开投车    中键  镜头回正"
	keys.visible = not blind
	pause_panel.add_child(keys)
	pause_panel.add_child(slider)
	overlay = preload("res://scenes/ui/result_overlay.tscn").instantiate()
	add_child(overlay)
	overlay.get_node("Retry").pressed.connect(get_parent().restart)

func result(won,score):
	overlay.get_node("Heading").text = "拆城成功！" if won else "被治安队成功收容！"
	overlay.get_node("Bill").text = "城市损失   USD  %s\n其中治安车   USD  %s\n剩余棉花   %d / 1,000"%[money(score.current_usd),money(score.security_scored_usd),ceili(get_parent().get_node("Kaiju").hp)]
	overlay.get_node("Bill").text += "    用时 "+get_parent().clock_text()
	overlay.show()
	overlay.get_node("Retry").grab_focus()

func reset():
	overlay.hide()
	refresh(0,0)
	gain.text = ""

func refresh(value,amount):
	total.text = "USD  "+money(value)
	var fraction = minf(1,float(value)/DemoConfig.GOAL)
	percent.text = "%d%%"%floori(fraction*100)
	bar.size.x = 870*fraction
	gain.text = "+ $"+money(amount)
	if tween:
		tween.kill()
	gain.modulate.a = 1
	tween = create_tween()
	tween.tween_property(gain,"modulate:a",0,0.8)

func _process(_delta):
	var player = get_parent().get_node("Kaiju")
	watch.text = get_parent().clock_text()
	update_targets(player)
	var star = get_parent().get_node("Security").wanted_star
	stars.text = "★".repeat(star)+"☆".repeat(3-star)
	cap.visible = get_parent().get_node("Score").security_scored_usd>=DemoConfig.POLICE.cap
	health.text = "棉花  %d / 1000"%ceili(player.hp)
	hp_bar.size.x = 263*player.hp/1000
	graphics.alert = player.hp<300 and Time.get_ticks_msec()%800<400
	hp_frame.color = Color("a41f35") if graphics.alert else NAVY
	hp_bar.color = Color("ff615e") if player.hp<300 else MINT
	ball_slot.text = "拆迁铁球  就绪" if player.ball.stocked else "铁球  ·  空槽"
	if player.ball.remaining>0:
		ball_slot.text = "铁球  %.1f 秒"%player.ball.remaining+("  +1" if player.ball.stocked else "")
	graphics.charges = player.rope.charges
	graphics.ratio = clampf(player.rope.refill/DemoConfig.ROPE.refill,0,1)
	graphics.locked = marker.visible
	graphics.reticle = marker.position+marker.size/2
	graphics.queue_redraw()
	charge.text = "%.1f 秒恢复"%(DemoConfig.ROPE.refill-player.rope.refill) if player.rope.charges<2 else ""
	if player.finished:
		hint.text = ""
	elif player.active_harpoons:
		hint.text = "被锚车钩住 ×%d    Q 脱困  /  连按空格挣脱"%player.active_harpoons
	elif player.wet>0:
		hint.text = "水炮减速 20%"
	elif player.held:
		hint.text = "松开左键  ·  滚射" if player.aiming else "按住左键  ·  瞄准"
	else:
		hint.text = "F  ·  抓起油罐车" if player.nearest_tanker() else ""

func money(value):
	var digits = str(value)
	for i in range(digits.length()-3,0,-3):
		digits = digits.insert(i,",")
	return digits


func update_targets(player):
	target_info.text = ""
	stability.size.x = 0
	warning.text = ""
	marker.hide()
	player.rope.target_ring.hide()
	if player.finished or get_tree().paused:
		return
	var closest = 46.0
	var target = null
	for b in get_tree().get_nodes_in_group("buildings"):
		var d = (b.position-player.position).slide(Vector3.UP).length()
		if d<closest:
			closest = d
			target = b
	if target and target.lightweight() and not blind:
		target_info.text = "易拆楼   左键一击即倒"
	elif target and target.state!=target.State.INTACT:
		if target.protected_floors():
			var remaining = target.floor_hp.reduce(func(a,b): return a+b)
			var sections = 4-target.floor_hp.count(0)
			target_info.text = "加固楼层   %d / 4"%sections
			stability.size.x = 320.0*remaining/(4*target.floor_strength)
		else:
			target_info.text = "已断柱   %d / %d"%[target.hp.count(0),target.hp.size()/2]
	for rocket in get_tree().get_nodes_in_group("missiles"):
		if (rocket.locked_ground_pos-player.position).slide(Vector3.UP).length()<=9:
			warning.text = "导弹锁定   立即离开红圈"
			break
	if not blind and player.rope.charges and not player.rope.active:
		var rig = player.rig
		var anchor = player.rope.select_anchor(Vector3.FORWARD.rotated(Vector3.UP,rig.rotation.y+rig.extra_yaw))
		var camera = rig.get_node("Arm/Camera")
		if anchor and not camera.is_position_behind(anchor.global_position):
			var point = camera.unproject_position(anchor.global_position)
			marker.position = Vector2(clampf(point.x-22,20,1810),clampf(point.y-22,184,780))
			var head = camera.unproject_position(player.position+Vector3.UP*49)
			if absf(head.x-point.x)<158 and point.y>head.y-145 and point.y<head.y+220:
				marker.position.x = clampf(head.x+201 if head.x<1460 else head.x-245,42,1810)
			marker.show()
			player.rope.target_ring.global_position = anchor.global_position+Vector3.UP*1.2
			player.rope.target_ring.show()
