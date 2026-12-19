extends CanvasLayer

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
	panel(Vector2(36,956),Vector2(752,88),navy)
	label_at(Vector2(58,968),"WASD  移动     左键  连拳     空格  跳跃     空中右键  肚皮拍",24)
	label_at(Vector2(58,1005),"F  抓油罐车     中键  镜头回正     Esc  暂停 / 重开",22,gold)
	hint = label_at(Vector2(0,845),"",30,gold)
	hint.size.x = 1920
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	EventBus.score_changed.connect(refresh)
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
	if player.held:
		hint.text = "松开左键  ·  滚射" if player.aiming else "按住左键  ·  瞄准"
	else:
		hint.text = "F  ·  抓起油罐车" if player.nearest_tanker() else ""

func money(value):
	var digits = str(value)
	for i in range(digits.length()-3,0,-3):
		digits = digits.insert(i,",")
	return digits
