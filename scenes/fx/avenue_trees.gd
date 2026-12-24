extends RefCounted

# Shared crown geometry. Vertex normals follow each twig's leaf cluster.
static var crown: ArrayMesh
static var light_crown: ArrayMesh
static var hedge: ArrayMesh
var rng := RandomNumberGenerator.new()
var instances: Array[Transform3D] = []

func twig(st: SurfaceTool, start: Vector3, end: Vector3, radius: float):
	var up := (end-start).normalized()
	var axis := up.cross(Vector3.FORWARD).normalized()
	st.set_uv(Vector2(-2,-2))
	st.set_color(Color("544033").srgb_to_linear())
	for i in 6:
		var a := axis.rotated(up,TAU*i/6)
		var b := axis.rotated(up,TAU*(i+1)/6)
		st.set_normal((a+b).normalized())
		for v in [start+a*radius,end+a*radius*.52,end+b*radius*.52,
				start+a*radius,end+b*radius*.52,start+b*radius]:
			st.add_vertex(v)

func direction() -> Vector3:
	return Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()

func build_crown(distant: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	twig(st,Vector3.ZERO,Vector3.UP*5,.23)
	for i in 15:
		var angle := i*2.4
		var radial := Vector3(cos(angle),0,sin(angle))
		var root := Vector3.UP*(2.2+i*.15)
		var tip := root+radial*(2.12-i*.086)+Vector3.UP*(2.1+i*.11)
		twig(st,root,tip,.105)
		for j in 6:
			var center := tip+direction()*rng.randf_range(.35,1.09)
			if not distant: twig(st,tip,center,.043)
			var shade := clampf(.36+.125*(center.y-3.),.27,1.)
			for k in 12:
				# Crossed shoots, attached to the branch rather than camera billboards.
				var out := (direction()+radial*.33).normalized()
				var pt := center+out*rng.randf_range(.18,.97)
				var u := out*rng.randf_range(.52,.97)
				var v := u.cross(direction()).normalized()*u.length()*.63
				var normal := (out*.54+Vector3.UP*.68+radial*.41).normalized()
				st.set_normal(normal)
				var hue := rng.randf_range(.204,.282)
				var leaf := Color.from_hsv(hue,.31,rng.randf_range(.75,.99)).srgb_to_linear()
				if distant and k>1: continue
				if distant:
					u*=1.48
					v*=1.68
				st.set_color(Color(leaf.r*shade,leaf.g*shade,leaf.b*shade))
				for uv in [Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
					st.set_uv(Vector2(.58+.41*uv.x,.235+.218*uv.y))
					st.add_vertex(pt+u*uv.x+v*uv.y)
	st.set_material(leaves(distant))
	return st.commit()

static func leaves(distant: bool, hedge_wind:=1.) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/foliage.gdshader")
	mat.set_shader_parameter("turbulence",hedge_wind)
	mat.set_shader_parameter("distant",distant)
	mat.set_shader_parameter("leaf",preload("res://assets/surfaces/leaves_diff.jpg"))
	mat.set_shader_parameter("mask",preload("res://assets/surfaces/leaves_alpha.jpg"))
	mat.set_shader_parameter("bark",preload("res://assets/surfaces/trunk_diff.jpg"))
	mat.set_shader_parameter("grain",preload("res://assets/surfaces/trunk_nor_gl.jpg"))
	return mat

static func planting() -> Mesh:
	if hedge: return hedge
	var gen:=RandomNumberGenerator.new()
	gen.seed=57811
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in 167:
		var x:=gen.randf_range(-.88,.88)
		var theta:=gen.randf_range(0.,TAU)
		var tilt:=gen.randf_range(-.13,1.57)
		var dir:=Vector3(cos(tilt)*sin(theta),sin(tilt),cos(tilt)*cos(theta))
		var center:=Vector3(x,.13+.075*cos(9.*x),0.)+dir*gen.randf_range(.12,.42)
		var u:=dir*gen.randf_range(.24,.39)
		var v:=dir.cross(Vector3.UP).normalized().rotated(dir,gen.randf_range(-1.,1.))*u.length()*.76
		st.set_normal((dir+Vector3.UP*.62).normalized())
		var shade:=gen.randf_range(.45,.85)*(.6+center.y*.73)
		st.set_color(Color(.79*shade,shade,.59*shade))
		for uv in [Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
			st.set_uv(Vector2(.58+.41*uv.x,.235+.218*uv.y))
			st.add_vertex(center+u*uv.x+v*uv.y)
	st.set_material(leaves(false,.18))
	hedge=st.commit()
	return hedge

func plant(pos: Vector3, scale_factor: float):
	var basis := Basis(Vector3.UP,rng.randf_range(0,TAU))
	instances.append(Transform3D(basis.scaled(Vector3.ONE*scale_factor),pos))

func install(parent: Node3D, far_distance:=372.):
	if not crown:
		var state := rng.state
		crown=build_crown(false)
		rng.state=state
		light_crown=build_crown(true)
	var districts := {}
	var heights := PackedFloat32Array()
	for xform in instances:
		var p: Vector3=xform.origin
		var sector:=Vector2i(floori(p.x/78.),floori(p.z/78.))
		if not districts.has(sector): districts[sector]=[]
		var height := clampf(xform.basis.get_scale().y*11.4,10.,14.)
		heights.append(height)
		var ratio := height/crown.get_aabb().size.y
		var spread:=.83+.29*fposmod(p.x*.1273+p.z*.236,1.)
		xform.basis=xform.basis.orthonormalized()*Basis.from_scale(Vector3(spread,1.,1.06-spread*.1)*ratio)
		districts[sector].append(xform)
	parent.set_meta("tree_heights",heights)
	for sector in districts:
		var layout: Array=districts[sector]
		for distant in [true,false]:
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=light_crown if distant else crown
			batch.instance_count=layout.size()
			for i in layout.size(): batch.set_instance_transform(i,layout[i])
			var grove:=MultiMeshInstance3D.new()
			grove.name="StreetTrees_%d_%d_%d"%[sector.x+4,sector.y+4,int(distant)]
			grove.multimesh=batch
			# Only the light crown casts. Keep leafy shadow silhouettes under
			# both detail tiers without rasterising all the near leaves again.
			if distant:
				grove.visibility_range_begin=119.
				grove.visibility_range_end=far_distance
				grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				grove.visibility_range_end=119.
				grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(grove)
			if distant:
				var proxy:=MultiMeshInstance3D.new()
				proxy.multimesh=batch
				proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				proxy.visibility_range_end=224.
				proxy.name=grove.name+"_Shadow"
				parent.add_child(proxy)
