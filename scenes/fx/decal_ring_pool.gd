extends Node3D

const LIMIT = 30
var cursor := 0
static var stamp: ImageTexture

func _ready():
	add_to_group("footprints")
	if stamp==null:
		var img = Image.create(96,96,false,Image.FORMAT_RGBA8)
		for x in 96:
			for y in 96:
				var point = Vector2(x,y)
				var d = ((point-Vector2(48,57))/Vector2(34,30)).length()
				for i in [-1,0,1]:
					d = minf(d,((point-Vector2(48+i*24,15+abs(i)*6))/Vector2(10,13)).length())
				img.set_pixel(x,y,Color(0.08,0.055,0.045,0.49*(1-smoothstep(0.82,1.0,d))))
		stamp = ImageTexture.create_from_image(img)
	for i in LIMIT:
		var mark = Decal.new()
		mark.texture_albedo = stamp
		mark.cull_mask = preload("res://scenes/fx/ground_contact.gd").ROAD
		mark.size = Vector3(12,1.6,17)
		mark.hide()
		add_child(mark)
	EventBus.footstep.connect(step)

func step(pose,side):
	var mark = get_child(cursor)
	cursor = (cursor+1)%LIMIT
	mark.global_transform = pose.translated_local(Vector3(-8 if side==0 else 8,0,-3))
	mark.show()
