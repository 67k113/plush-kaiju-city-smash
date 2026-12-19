extends CanvasLayer

var blind := OS.get_cmdline_user_args().has("blind")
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
	rect.position = pos
	rect.size = extent
	rect.color = tint
	add_child(rect)
	return rect

func label_at(pos,words,font_size,tint=Color.WHITE):
	var label := Label.new()
	label.position = pos
	label.text = words
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_outline_color",Color("101a2b"))
	add_child(label)
	return label

func _ready():
	var navy = Color("101c30ee")
	var gold = Color("ffcd52")
	panel(Vector2(574,30),Vector2(772,96),navy)
	panel(Vector2(574,30),Vector2(8,96),gold)
	label_at(Vector2(608,48),"城市损失",26,gold)
	total = label_at(Vector2(756,42),"USD  0",34)
	percent = label_at(Vector2(1200,42),"0%",34,gold)
	panel(Vector2(608,99),Vector2(704,10),Color("465166"))
	bar = panel(Vector2(608,99),Vector2(0,10),gold)
	gain = label_at(Vector2(840,140),"",30,gold)
	panel(Vector2(1352,30),Vector2(125,96),navy)
	watch = label_at(Vector2(1365,52),"00:00",30)
	target_info = label_at(Vector2(36,139),"",24)
	stability = panel(Vector2(38,180),Vector2(0,7),gold)
	warning = label_at(Vector2(0,788),"",32,Color("ff6352"))
	warning.size.x = 1920
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker = label_at(Vector2.ZERO,"◇ Q",27,gold)
	if not blind:
		panel(Vector2(36,956),Vector2(752,88),navy)
		label_at(Vector2(58,968),"WASD  移动     按住左键  连拳     空格  跳跃     空中右键  肚皮拍",24)
		label_at(Vector2(58,1005),"F  抓油罐车     中键  镜头回正     Esc  暂停 / 重开",22,gold)
	hint = label_at(Vector2(0,845),"",30,gold)
	hint.visible = not blind
	hint.size.x = 1920
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EventBus.score_changed.connect(refresh)
	hp_frame = panel(Vector2(36,30),Vector2(362,96),navy)
	health = label_at(Vector2(58,44),"",30)
	hp_bar = panel(Vector2(58,96),Vector2(318,12),Color("46e4bf"))
	panel(Vector2(1490,30),Vector2(394,92),navy)
	stars = label_at(Vector2(1515,51),"",30,gold)
	panel(Vector2(36,878),Vector2(490,65),navy)
	charge = label_at(Vector2(58,893),"",25,gold)
	charge.visible = not blind
	panel(Vector2(537,878),Vector2(251,65),navy).visible = not blind
	ball_slot = label_at(Vector2(555,893),"",25,gold)
	ball_slot.visible = not blind
	pause_panel = panel(Vector2.ZERO,Vector2(1920,1080),Color("091126cc"))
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
			button.pressed.connect(get_parent().set_pause.bind(false))

	var caption = Label.new()
	caption.text = "震屏强度"
	caption.position = Vector2(775,654)
	caption.add_theme_font_size_override("font_size",26)
	pause_panel.add_child(caption)
	var slider = HSlider.new()
	slider.position = Vector2(900,654)
	slider.size = Vector2(250,42)
	slider.value = HitFeedback.intensity*100
	slider.value_changed.connect(func(v): HitFeedback.intensity = v/100.0)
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
	bar.size.x = 704*fraction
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
	stars.text = "通缉   "+"★".repeat(star)+"☆".repeat(3-star)
	if get_parent().get_node("Score").security_scored_usd>=DemoConfig.POLICE.cap:
		stars.text += "  已封顶"
	health.text = "棉花   %d / 1000"%ceili(player.hp)
	hp_bar.size.x = 318*player.hp/1000
	hp_frame.color = Color("bc293a") if player.hp<300 and Time.get_ticks_msec()%600<300 else Color("101c30ee")
	ball_slot.text = "E  拆迁铁球" if player.ball.stocked else "E  拾取 50 t 铁球"
	if player.ball.remaining>0:
		ball_slot.text = "铁球  %.1f s"%player.ball.remaining+("  +1" if player.ball.stocked else "")
	charge.text = "Q  抓钩   "+"●".repeat(player.rope.charges)+"○".repeat(2-player.rope.charges)
	if player.rope.charges<2:
		charge.text += "   %.1f 秒恢复"%(7-player.rope.refill)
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
	if player.finished:
		return
	var closest = 46.0
	var target = null
	for b in get_tree().get_nodes_in_group("buildings"):
		var d = (b.position-player.position).slide(Vector3.UP).length()
		if d<closest:
			closest = d
			target = b
	if target and target.lightweight() and not blind:
		target_info.text = "易拆楼    一击即倒"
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
			marker.position = Vector2(clampf(point.x-26,20,1810),clampf(point.y-42,184,780))
			var head = camera.unproject_position(player.position+Vector3.UP*49)
			if head.distance_to(point)<105:
				marker.position.y = maxf(182,head.y-165)
			marker.show()
