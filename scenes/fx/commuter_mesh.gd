extends RefCounted

# One indexed crowd mesh. UV carries the limb and material region, so the
# same walk cycle can be offset per instance without animators or bodies.
var surface:=SurfaceTool.new()
var sphere: Array

func oval(at: Vector3, axes: Vector3, joint: float, region: float, tilt:=0.):
	var pose:=Basis(Vector3.RIGHT,tilt)
	for i in sphere[Mesh.ARRAY_INDEX]:
		surface.set_normal((pose*(sphere[Mesh.ARRAY_NORMAL][i]/axes)).normalized())
		surface.set_uv(Vector2(joint,region))
		surface.add_vertex(at+pose*(sphere[Mesh.ARRAY_VERTEX][i]*axes))

# A section is height, two radii and an offset towards the back.
func tailor(cx: float, profile: Array, joint: float, region: float):
	var rings: Array=[]
	for point in profile:
		var ring:=PackedVector3Array()
		for j in 10:
			var a:=TAU*j/10.
			ring.append(Vector3(cx+sin(a)*point[1],point[0],cos(a)*point[2]+point[3]))
		rings.append(ring)
	for y in range(1,rings.size()):
		for j in 10:
			for delta in [Vector2i(0,-1),Vector2i(0,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(1,0),Vector2i(1,-1)]:
				var col: int=(j+delta.x)%10
				var row: int=y+delta.y
				var side: Vector3=rings[row][(col+1)%10]-rings[row][(col+9)%10]
				var rise: Vector3=rings[mini(rings.size()-1,row+1)][col]-rings[maxi(0,row-1)][col]
				surface.set_normal(side.cross(rise).normalized())
				surface.set_uv(Vector2(joint,region))
				surface.add_vertex(rings[row][col])

func build() -> ArrayMesh:
	var unit:=SphereMesh.new()
	unit.radial_segments=8
	unit.rings=5
	unit.radius=1.
	unit.height=2.
	sphere=unit.get_mesh_arrays()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color.WHITE)
	tailor(0.,[[.866,.174,.126,.016],[.96,.176,.123,.009],[1.08,.161,.113,0.],[1.27,.194,.132,-.02],[1.39,.21,.101,-.014],[1.435,.17,.081,-.018],[1.46,.072,.066,-.028]],0.,1.)
	oval(Vector3(0,.858,.012),Vector3(.173,.103,.127),0.,-1.)
	oval(Vector3(0,1.465,-.033),Vector3(.066,.104,.07),0.,0.)
	oval(Vector3(0,1.426,-.034),Vector3(.104,.04,.094),0.,-4.)
	# Face, jaw, hairline, temples and a small nose.
	tailor(0.,[[1.482,.037,.045,-.068],[1.526,.073,.091,-.057],[1.609,.095,.111,-.044],[1.69,.093,.102,-.039],[1.728,.064,.076,-.034]],0.,0.)
	oval(Vector3(0,1.695,-.037),Vector3(.105,.094,.121),0.,-2.,.14)
	oval(Vector3(0,1.625,.026),Vector3(.101,.097,.063),0.,-2.)
	oval(Vector3(0,1.581,-.151),Vector3(.019,.026,.019),0.,0.)
	oval(Vector3(0,1.61,.091),Vector3(.082,.084,.08),0.,4.)
	# Satchel, pockets, handles and straps.
	oval(Vector3(0,1.183,.17),Vector3(.162,.226,.094),0.,3.)
	oval(Vector3(0,1.108,.225),Vector3(.138,.103,.058),0.,3.)
	for side in [-1.,1.]:
		var x:float=side*.089
		oval(Vector3(side*.095,1.585,-.027),Vector3(.019,.034,.023),0.,0.)
		oval(Vector3(side*.042,1.617,-.145),Vector3(.014,.009,.008),0.,-2.)
		oval(Vector3(side*.129,1.313,-.075),Vector3(.022,.155,.048),0.,3.,-.21)
		# Hips, knees, cuffs, trainers and sole.
		tailor(x,[[.425,.063,.068,-.027],[.48,.066,.069,-.028],[.736,.082,.095,.006],[.89,.084,.096,.012]],side,-1.)
		oval(Vector3(x,.463,-.026),Vector3(.066,.074,.069),side,-1.)
		tailor(x,[[.10,.057,.061,.015],[.141,.058,.061,.011],[.271,.062,.072,.01],[.459,.065,.067,-.027]],side*3.,-1.)
		oval(Vector3(x,.078,-.034),Vector3(.069,.065,.139),side*3.,-3.)
		oval(Vector3(x,.034,-.034),Vector3(.07,.024,.14),side*3.,2.)
		# Shoulder, sleeve, bent elbow and open hand.
		x=side*.216
		oval(Vector3(x,1.293,-.004),Vector3(.073,.15,.084),side*2.,1.,-.11)
		tailor(x,[[1.08,.055,.057,.017],[1.151,.064,.068,.018],[1.342,.068,.078,-.018]],side*2.,1.)
		tailor(x,[[.907,.05,.051,-.068],[.953,.051,.057,-.057],[1.095,.059,.064,.018],[1.142,.06,.065,.021]],side*4.,1.)
		oval(Vector3(x,.911,-.071),Vector3(.052,.025,.056),side*4.,-4.)
		oval(Vector3(x,.851,-.097),Vector3(.041,.075,.052),side*4.,.32)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/commuters.gdshader")
	surface.set_material(mat)
	surface.index()
	return surface.commit()

static func make() -> ArrayMesh:
	return new().build()
