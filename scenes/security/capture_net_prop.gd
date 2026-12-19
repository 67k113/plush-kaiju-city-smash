extends Node3D

func _ready():
	if not MeshFactory.asset(self,"gadgets/capture_net"):
		var color = Color("34caff")
		for i in 16:
			var angle = TAU*i/16
			var wire = MeshFactory.box(self,Vector3(0.8,44,0.8),Vector3(23*cos(angle),21,23*sin(angle)),color)
			wire.rotation = Vector3(0,-angle,0.09)
		for i in 7:
			var ring = MeshInstance3D.new()
			ring.mesh = TorusMesh.new()
			ring.mesh.outer_radius = 25-i*0.55
			ring.mesh.inner_radius = ring.mesh.outer_radius-0.85
			ring.position.y = 2+i*6.6
			ring.material_override = StandardMaterial3D.new()
			ring.material_override.albedo_color = color
			add_child(ring)
		for i in 9:
			var offset = (i-4)*4.5
			var span = 2*sqrt(22*22-offset*offset)
			MeshFactory.box(self,Vector3(span,0.65,0.65),Vector3(0,42,offset),color)
			MeshFactory.box(self,Vector3(0.65,0.65,span),Vector3(offset,42,0),color)
	position.y = 115
	scale = Vector3.ONE*0.4
	var t = create_tween().set_parallel()
	t.tween_property(self,"position:y",0,1.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(self,"scale",Vector3.ONE*1.12,1.15)
