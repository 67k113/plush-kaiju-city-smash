extends CanvasLayer

const UI=preload("res://scenes/ui/channel.gd")
var screens=preload("res://scenes/ui/ui_screen_stack.gd").new()
var banner=preload("res://scenes/ui/tutorial_banner.gd").new()
var beacon=preload("res://scenes/ui/objective_beacon.gd").new()
var goal_info:Label
var district:Label
var blind := OS.get_cmdline_user_args().has("blind")
const NAVY = Color("0b182bf2")
const GOLD = Color("ffcf55")
const MINT = Color("60f3d4")
var graphics = preload("res://scenes/ui/broadcast_graphics.gd").new()
var threats = preload("res://scenes/ui/threat_compass.gd").new()
var arrivals: Label
var cap: Label
var slider: HSlider
var resume: Button
var watch: Label
var ball_slot: Label
var hook_key: Label
var ball_key: Label
var target_info: Label
var stability: ColorRect
var warning: Label
var marker: Label
var distance_text: Label
var health: Label
var hp_bar: ColorRect
var hp_frame: Panel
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
	label.add_theme_font_override("font",UI.font())
	label.add_theme_font_size_override("font_size",maxi(20,font_size))
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",3)
	label.add_theme_color_override("font_outline_color",Color("101a2b"))
	add_child(label)
	return label

func _ready():
	# Top-left cotton meter, central live feed, wanted level and equipment.
	hp_frame = UI.card(self,Rect2(36,32,398,102),NAVY,MINT,11)
	health = label_at(Vector2(143,48),"",29)
	panel(Vector2(143,97),Vector2(263,14),Color("425367"))
	hp_bar = panel(Vector2(143,97),Vector2(263,14),MINT)
	UI.card(self,Rect2(500,32,920,102),NAVY,GOLD,11)
	panel(Vector2(524,49),Vector2(119,39),Color("ec394a"))
	label_at(Vector2(566,50),"直播",25)
	goal_info=label_at(Vector2(657,51),"城市损失",23,GOLD)
	total = label_at(Vector2(806,43),"USD  0",34)
	percent = label_at(Vector2(1258,43),"0%",34,GOLD)
	percent.size.x = 136
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel(Vector2(524,102),Vector2(870,12),Color("425367"))
	bar = panel(Vector2(524,102),Vector2(0,12),GOLD)
	gain = label_at(Vector2(824,142),"",30,GOLD)
	cap = label_at(Vector2(1165,142),"治安车计分已封顶",24,GOLD)
	cap.hide()
	UI.card(self,Rect2(1486,32,398,102),NAVY,UI.LINE,11)
	label_at(Vector2(1510,52),"通缉",24,Color("c3d1df"))
	district=label_at(Vector2(1507,91),"",21,UI.MUTED)
	watch = label_at(Vector2(1763,47),"00:00",29,GOLD)
	stars = label_at(Vector2(1580,37),"",41,GOLD)
	stars.add_theme_constant_override("spacing_glyph",6)
	if not blind:
		UI.card(self,Rect2(36,935,626,105),NAVY,MINT,11)
		panel(Vector2(334,951),Vector2(2,72),Color("43576d"))
		for x in [60,360]:
			panel(Vector2(x,962),Vector2(51,49),Color("2e4359"))
		hook_key=label_at(Vector2(60,966),"Q",27,MINT)
		label_at(Vector2(124,969),"抓钩",23)
		ball_key=label_at(Vector2(360,966),"E",27,GOLD)
		for glyph in [hook_key,ball_key]:
			glyph.size=Vector2(51,43)
			glyph.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	graphics.blind = blind
	add_child(graphics)
	arrivals = label_at(Vector2(1480,141),"",25,Color("ffea67"))
	arrivals.size.x=398
	arrivals.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	threats.name = "ThreatCompass"
	add_child(threats)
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
	distance_text=label_at(Vector2.ZERO,"",22)
	distance_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	distance_text.size=Vector2(240,36)
	marker = label_at(Vector2.ZERO,"Q",27,GOLD)
	marker.size = Vector2(44,44)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint = label_at(Vector2(0,862),"",28,GOLD)
	hint.visible = not blind
	hint.size.x = 1920
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EventBus.score_changed.connect(refresh)
	mount_regions()
	add_child(screens)
	if not blind:
		add_child(beacon)
		add_child(banner)
	else:
		beacon.free()
		banner.free()
	pause_panel = preload("res://scenes/ui/pause_modal.tscn").instantiate()
	pause_panel.hide()
	add_child(pause_panel)
	pause_panel.build(get_parent(),screens)
	resume=pause_panel.buttons[0]
	slider=pause_panel.slider
	overlay = preload("res://scenes/ui/result_overlay.tscn").instantiate()
	overlay.hide()
	add_child(overlay)
	overlay.build(get_parent())

func mount_regions():
	var safe=MarginContainer.new()
	safe.name="SafeArea"
	safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for side in ["left","right","top","bottom"]:
		safe.add_theme_constant_override("margin_"+side,36)
	UI.full(self,safe)
	var bounds=Control.new()
	bounds.mouse_filter=Control.MOUSE_FILTER_IGNORE
	safe.add_child(bounds)
	for c in get_children():
		if not (c is Label or c is ColorRect or c is Panel) or c==marker or c==distance_text: continue
		var local=c.position
		var anchor=Control.PRESET_TOP_LEFT
		var reference=Vector2(36,32)
		if local.y>640:
			anchor=Control.PRESET_CENTER_BOTTOM if c==hint or c==warning else Control.PRESET_BOTTOM_LEFT
			reference=Vector2(960 if anchor==Control.PRESET_CENTER_BOTTOM else 36,1044)
		elif local.x>=1480:
			anchor=Control.PRESET_TOP_RIGHT
			reference.x=1884
		elif local.x>=500:
			anchor=Control.PRESET_CENTER_TOP
			reference.x=960
		c.reparent(bounds,false)
		c.set_anchors_preset(anchor)
		c.position=local-reference+Vector2(c.anchor_left*bounds.size.x,c.anchor_top*bounds.size.y)
	safe.move_to_front()
	graphics.move_to_front()
	marker.move_to_front()
	distance_text.move_to_front()

func result(won,score):
	overlay.show_bill(won,score)
	screens.push_screen(overlay,overlay.primary)

func reset():
	overlay.cancel_animation()
	screens.clear()
	refresh(0,0)
	gain.text = ""

func refresh(value,amount):
	total.text = "USD  "+money(value)
	var fraction = minf(1,float(value)/get_parent().stage.goal)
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
	var pad=SettingsManager.pad_in_use
	if not blind:
		hook_key.text="LB" if pad else "Q"
		ball_key.text="RB" if pad else "E"
	var t=get_parent().tutorial
	district.visible=not blind and (not t or t.skipped)
	watch.text = get_parent().clock_text()
	arrivals.hide()
	if not blind and not player.finished and not get_tree().paused:
		var cars = get_tree().get_nodes_in_group("security")
		if cars.any(func(c): return c.signals.age<3.):
			arrivals.text = "治安队出动   × %d"%cars.size()
			arrivals.show()
	update_targets(player)
	var star = get_parent().get_node("Security").wanted_star
	stars.text = "★".repeat(star)+"☆".repeat(3-star)
	var raised = not blind and banner.visible
	gain.offset_top = 240 if raised else 146
	cap.offset_top = 240 if raised else 146
	cap.visible = get_parent().get_node("Score").security_scored_usd>=get_parent().stage.police_cap
	health.text = "棉花  %d / 1000"%ceili(player.hp)
	hp_bar.size.x = 263*player.hp/1000
	graphics.alert = player.hp<300 and Time.get_ticks_msec()%800<400
	hp_frame.get_theme_stylebox("panel").bg_color = Color("a41f35") if graphics.alert else NAVY
	hp_bar.color = Color("ff615e") if player.hp<300 else MINT
	ball_slot.text = "铁球  ·  %d m"%DemoConfig.BALL.radius if player.ball.stocked else "铁球  ·  空槽"
	if player.ball.remaining>0:
		ball_slot.text = "铁球  %.1f 秒"%player.ball.remaining+("  +1" if player.ball.stocked else "")
	graphics.charges = player.rope.charges
	graphics.ratio = clampf(player.rope.refill/DemoConfig.ROPE.refill,0,1)
	graphics.charge_hold=clampf(player.hook_time/DemoConfig.HOOK_HOLD,0.,1.) if player.hook_down and not player.finished and not get_tree().paused else 0.
	graphics.locked = marker.visible
	graphics.reticle = marker.position+marker.size/2
	graphics.queue_redraw()
	charge.text = "%.1f 秒恢复"%(DemoConfig.ROPE.refill-player.rope.refill) if player.rope.charges<2 else ""
	if player.finished:
		hint.text = ""
	elif player.active_harpoons:
		hint.text = "被锚车钩住 ×%d    %s 脱困  /  连按%s挣脱"%[player.active_harpoons,"LB" if pad else "Q"," A " if pad else "空格"]
	elif player.hook_aim:
		hint.text="松开 %s 发射    未锁定时松开取消"%("LB" if pad else "Q")
	elif player.rig.tracking():
		hint.text=""
	elif player.wet>0:
		hint.text = "水炮减速 20%"
	elif player.held:
		var button=" X " if pad else "左键"
		hint.text = "对准目标    松开%s投掷"%button if player.aiming else "按住%s  ·  瞄准"%button
	else:
		hint.text = "%s  ·  抓起油罐车"%("RT" if pad else "F") if player.nearest_tanker() and (not get_parent().tutorial or get_parent().tutorial.skipped or get_parent().tutorial.step>=3) else ""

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
	distance_text.hide()
	player.rope.target_ring.hide()
	graphics.world_point=null
	graphics.strike_age=-1.
	player.punch_range.visible=not blind and player.pending_style>=0 and not player.precision() and player.is_on_floor() and not player.finished and not get_tree().paused
	player.ball_range.visible=not blind and not player.finished and not player.held and player.ball.stocked and player.ball.remaining<=0 and not player.rope.active and player.is_on_floor()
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
		target_info.text = "易拆楼   正面一击即倒" if target.easy_front else "轻型楼   连拳破墙  ·  右键重击"
	elif target and target.state!=target.State.INTACT:
		var count = target.remaining()
		target_info.text = "\u627f\u91cd\u533a\u5757   %d / %d" % [count,target.hp.size()]
		stability.size.x = 320.0*count/target.hp.size()
	for rocket in get_tree().get_nodes_in_group("missiles"):
		if (rocket.locked_ground_pos-player.position).slide(Vector3.UP).length()<=9:
			warning.text = "导弹锁定   立即离开红圈"
			break
	if blind or player.rope.active: return
	var rig=player.rig
	var hit=rig.sight
	if rig.view_mode==rig.View.IMPACT and rig.elapsed<.42 and not player.precision():
		graphics.world_point=rig.held_at
		graphics.strike_age=rig.elapsed
	if player.precision() or rig.tracking():
		target_info.text=""
		stability.size.x=0
	if player.hook_aim:
		var ready=player.rope.valid_hit(hit)
		show_target(hook_key.text+("  已锁定" if ready else "  无目标"),GOLD if ready else Color.WHITE,player,hit.position if ready else null)
	elif player.aiming and player.held:
		var tank=player.held
		var action="滚至边界"
		var color=MINT
		var point=tank.contact
		if tank.will_hit and tank.route.size()>0:
			point=tank.route[-1]
			action="预计碰撞"
			color=Color("ff9566")
			if not hit.is_empty():
				if point.distance_to(hit.position)<7.:
					action="预计命中"
					color=MINT
					point=hit.position
				else:
					action="路径受阻"
		show_target(action,color,player,point)

func show_target(action,color,player,world_point):
	var center=get_viewport().get_visible_rect().size*.5
	graphics.tint=color
	graphics.world_point=world_point
	marker.text=""
	marker.position=center-marker.size*.5
	marker.show()
	distance_text.text=action
	if world_point!=null:
		distance_text.text+="  %.0f m"%(world_point-player.global_position).slide(Vector3.UP).length()
	distance_text.position=center+Vector2(-120,35)
	distance_text.show()

func prepare_stage():
	var game=get_parent()
	graphics.thresholds=game.stage.thresholds
	if not blind:
		banner.reset(game.tutorial)
		if game.stage.id>=0: beacon.rebuild(game)
	district.text=("STAGE  0%d    "%game.stage.id if game.stage.id>=0 else "")+game.stage.title
	goal_info.text=["目标 6000万","目标 1.5亿"][game.stage.id] if game.stage.id>=0 else "城市损失"
	refresh(0,0)
	gain.text=""

func pause_screen(value):
	if value:
		if not screens.top(): pause_panel.open()
	else:
		while go_back(): pass
		screens.clear()

func go_back():
	if screens.pages.size()>1:
		screens.dismiss()
		return true
	return false
