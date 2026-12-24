extends MeshInstance3D

# Shared ballistic grit. The larger detached slabs have their own Jolt bodies.
static var types := {}
var age := 0.0

static func prepare():
	for glass in [true,false]:
		if not types.has(glass):
			types[glass] = fragments(glass)

static func burst(parent: Node, at: Vector3, direction: Vector3, radius: float, glass: bool):
	if types.is_empty():
		prepare()
	var fx = new()
	fx.top_level = true
	fx.mesh = types[glass]
	fx.extra_cull_margin = 90
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fx)
	fx.global_position = at
	fx.set_instance_shader_parameter("push",direction)
	fx.set_instance_shader_parameter("spread",radius)

static func fragments(glass: bool):
	var rng := RandomNumberGenerator.new()
	rng.seed = 651 if glass else 890
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette := ["a4daeb","d0f1ff","6098bb","436488"] if glass else ["63544c","776f66","a69888","b3a99a","454749"]
	for i in (245 if glass else 94):
		var size := rng.randf_range(.095,.72)
		var length := size*rng.randf_range(.72,2.6)
		var thick := .043 if glass else size*.52
		var pts := [Vector3(-size,0,0),Vector3(.58*size,0,-length*.47),Vector3(0,0,length*.57),Vector3(.13,.91*thick,0)]
		var seed_pair := Vector2(rng.randf(),rng.randf())
		st.set_color(Color(palette[rng.randi()%palette.size()]).srgb_to_linear())
		st.set_uv(seed_pair)
		for tri in [[0,1,2],[1,0,3],[0,2,3],[2,1,3]]:
			var n: Vector3 = (pts[tri[1]]-pts[tri[0]]).cross(pts[tri[2]]-pts[tri[0]]).normalized()
			st.set_normal(n)
			for k in tri:
				st.add_vertex(pts[k])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/spall.gdshader")
	mat.set_shader_parameter("glass",glass)
	st.set_material(mat)
	return st.commit()

func _process(delta):
	age += delta
	set_instance_shader_parameter("age",age)
	if age>=3.6:
		queue_free()

