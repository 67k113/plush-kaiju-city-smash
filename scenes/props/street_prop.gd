extends Area3D

const SCALE = [1.4,1.2,1.3]
var kind := 0
var crushed := false
var prop := Node3D.new()

func _ready():
	add_to_group("street")
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	var size = [Vector3(2.8,2,5),Vector3(0.55,9,0.55),Vector3(1,1.8,1)][kind]*SCALE[kind]
	MeshFactory.solid(self,size,size*Vector3.UP/2)
	var cross_street = absf(position.x)>absf(position.z)
	var id = ["vehicles/taxi" if position.x>0 else "vehicles/sedan","street/lamp","street/hydrant"][kind]
	prop.name="CrushPivot"
	add_child(prop)
	var item = MeshFactory.asset(prop,id)
	if item:
		if kind==0:
			preload("res://scenes/fx/ground_contact.gd").attach(self,6.3,10.2)
			rotation.y = -signf(position.z)*PI/2 if cross_street else (PI if position.x<0 else 0.0)
			if position.x<0:
				tint_paint(item.get_node("Body"))
		elif kind==1:
			item.rotation.y = signf(position.z)*PI/2 if cross_street else (PI if position.x>0 else 0.0)
		return
	MeshFactory.box(prop,size,size*Vector3.UP/2,[Color("efaa23"),Color("27394e"),Color("f54c3a")][kind])
	if kind==0:
		MeshFactory.box(prop,Vector3(2.6,1,2.8),Vector3.UP*2,Color("28465c"))
	elif kind==1:
		MeshFactory.box(prop,Vector3(3,0.6,1),Vector3(1,9,0),Color("fff6d8"))
	else:
		MeshFactory.box(prop,Vector3(1.7,0.4,0.5),Vector3.UP,Color.WHITE)

func tint_paint(body):
	var paints = ["d5d8d7","385066","964037","71848e","e1e0dd"]
	for i in body.mesh.get_surface_count():
		var mat = body.get_active_material(i)
		if mat.resource_name=="White":
			var paint = mat.duplicate()
			paint.albedo_color = Color(paints[int(absf(position.x+position.z))%paints.size()])
			body.set_surface_override_material(i,paint)

func crush():
	if crushed:
		return
	crushed = true
	EventBus.damage_scored.emit([150000,100000,50000][kind])
	HitFeedback.trauma = maxf(HitFeedback.trauma,0.15)
	collision_layer = 0
	remove_from_group("street")
	# The prop deforms, never its collider or the imported asset node.
	var sign_x := -1. if position.x<0. else 1.
	var t := create_tween().set_trans(Tween.TRANS_QUAD)
	if kind==1:
		t.tween_property(prop,"rotation:z",sign_x*1.61,.24).set_ease(Tween.EASE_IN)
		t.tween_property(prop,"rotation:z",sign_x*1.51,.095).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(prop,"scale",Vector3(1.14,.105,1.1),.085).set_ease(Tween.EASE_IN)
		t.tween_property(prop,"scale",Vector3(1.11,.18,1.07),.10).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(prop,"rotation:z",.045*sign_x,.08)
	AudioManager.cue("concrete" if kind==2 else "thud")
	EventBus.effect.emit("grit",global_position+Vector3.UP*.6)
