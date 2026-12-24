extends RefCounted

const INK = Color("0b182b")
const NAVY = Color("0b182bf2")
const BLUE = Color("192d47")
const LINE = Color("365372")
const GOLD = Color("ffcf55")
const MINT = Color("60f3d4")
const RED = Color("ec394a")
const MUTED = Color("bbcee4")
const PAPER = Color("f6faff")
const DIM = Color("061427cb")
static var faces := {}

static func font(weight:=700):
	if not faces.has(weight):
		var f = SystemFont.new()
		f.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","DengXian","SimHei"])
		f.font_weight=weight
		faces[weight]=f
	return faces[weight]

static func style(bg,edge=Color.TRANSPARENT,border:=0,radius:=10):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(radius)
	s.border_color=edge
	s.set_border_width_all(border)
	return s

static func rect(host,control,box:Rect2):
	host.add_child(control)
	control.position=box.position
	control.size=box.size
	if not control is BaseButton and not control is Slider:
		control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return control

static func full(host,item):
	host.add_child(item)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return item

static func canvas(host,w:=1920.,h:=1080.):
	var c=Control.new()
	host.add_child(c)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left=-w/2
	c.offset_right=w/2
	c.offset_top=-h/2
	c.offset_bottom=h/2
	return c

static func card(host,box:Rect2,bg=NAVY,edge=LINE,radius=14,border=2):
	var c=Panel.new()
	c.add_theme_stylebox_override("panel",style(bg,edge,border,radius))
	return rect(host,c,box)

static func bar(host,box:Rect2,color):
	var c=ColorRect.new()
	c.color=color
	return rect(host,c,box)

static func text(host,box:Rect2,words:String,points:int,color=PAPER,align=0,weight=700):
	var label=Label.new()
	label.text=words
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment=align
	label.add_theme_font_override("font",font(weight))
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",color)
	return rect(host,label,box)

static func btn(host,box:Rect2,title:String,action:Callable=Callable(),primary:=false,points:=30):
	var b=Button.new()
	b.text=title
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_ALL
	b.add_theme_font_override("font",font())
	b.add_theme_font_size_override("font_size",points)
	var normal=style(GOLD if primary else BLUE, Color("ffe399") if primary else LINE,2,10)
	normal.shadow_color=Color("05101c55")
	normal.shadow_size=5
	normal.shadow_offset=Vector2(0,4)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",style(Color("ffdc79") if primary else Color("294561"),GOLD if primary else MINT,2))
	b.add_theme_stylebox_override("pressed",style(Color("f5b930") if primary else Color("375773"),GOLD,3))
	b.add_theme_stylebox_override("disabled",style(Color("182539"),Color("31435a"),1))
	b.add_theme_color_override("font_disabled_color",MUTED)
	var halo=style(Color.TRANSPARENT,MINT if not primary else Color.WHITE,3,13)
	halo.set_expand_margin_all(5)
	b.add_theme_stylebox_override("focus",halo)
	for suffix in ["color","hover_color","focus_color","pressed_color","hover_pressed_color"]:
		b.add_theme_color_override("font_"+suffix,INK if primary else PAPER)
	rect(host,b,box)
	b.pivot_offset=box.size/2
	b.focus_entered.connect(func():
		if b.is_visible_in_tree() and b.is_node_ready() and Engine.get_process_frames()>4:
			AudioManager.jingle("focus",-18.))
	if action.is_valid():
		b.pressed.connect(func():
			AudioManager.jingle("accept",-12.)
			action.call())
	return b

static func cycle(buttons,horizontal:=false):
	for i in buttons.size():
		var b=buttons[i]
		var prev=b.get_path_to(buttons[posmod(i-1,buttons.size())])
		var next=b.get_path_to(buttons[(i+1)%buttons.size()])
		b.focus_previous=prev
		b.focus_next=next
		if horizontal:
			b.focus_neighbor_left=prev
			b.focus_neighbor_right=next
		else:
			b.focus_neighbor_top=prev
			b.focus_neighbor_bottom=next

static func title(host,english,words,width):
	bar(host,Rect2(46,44,9,69),GOLD)
	text(host,Rect2(76,34,width-136,33),english,20,MINT)
	text(host,Rect2(74,63,width-130,60),words,42)
	bar(host,Rect2(46,144,width-92,2),LINE)

static func money(value):
	var digits=str(value)
	for i in range(digits.length()-3,0,-3): digits=digits.insert(i,",")
	return digits
