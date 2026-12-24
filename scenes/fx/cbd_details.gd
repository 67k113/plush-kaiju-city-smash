extends RefCounted

# One batch per roof so hiding a broken facade also removes its equipment.
var parts := []
const Civic=preload('res://scenes/fx/civic_signs.gd')

func box(center: Vector3, size: Vector3, color: String):
	parts.append([Transform3D(Basis.from_scale(size),center),Color(color).srgb_to_linear()])

func flush(parent: Node3D, layer := 1):
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var mesh: PrimitiveMesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.76
	mesh.material = mat
	batch.mesh = mesh
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_transform(i,parts[i][0])
		batch.set_instance_color(i,parts[i][1])
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.layers = layer
	parent.add_child(group)
	parts.clear()

func roof(parent, w: float, h: float):
	var top := Vector3.UP*h
	for side in [-1,1]:
		var edge : float = side*(w/2-.24)
		box(top+Vector3(edge,.42,0),Vector3(.45,.95,w),"9da6ab")
		box(top+Vector3(0,.42,edge),Vector3(w,.95,.45),"9da6ab")
		var unit := top+Vector3(side*w*.24,0,-w*.21)
		box(unit+Vector3.UP*.95,Vector3(3.6,1.9,6),"939ea4")
		for j in 5:
			box(unit+Vector3(side*1.81,.4+j*.26,0),Vector3(.08,.13,5.6),"354554")
		for z in [-1.45,1.45]:
			box(unit+Vector3(0,1.94,z),Vector3(2.5,.1,2.5),"273746")
			for j in 6:
				box(unit+Vector3(j*.4-1,2.02,z),Vector3(.09,.08,2.45),"89969c")
		box(top+Vector3(side*w*.24,.38,w*.14),Vector3(1.15,.76,w*.3),"839198")
	box(top+Vector3(0,.38,w*.29),Vector3(w*.54,.76,1.2),"839198")
	box(top+Vector3(-w*.17,1.7,w*.25),Vector3(4,3.4,4),"647280")
	box(top+Vector3(-w*.17,3.45,w*.25),Vector3(4.4,.24,4.4),"ced1cc")
	var items = parts.duplicate()
	for q in 4:
		parts.clear()
		for part in items:
			var p = part[0].origin
			if int(p.x>=0)+2*int(p.z>=0)==q:
				parts.append(part)
		if parts.size():
			flush(parent.shell)
			parent.roof_nodes.append({node=parent.shell.get_child(-1),index=parent.hp.size()-4+q})

func crown(base: Vector3, w: float, h: float, style: int):
	var top := base+Vector3.UP*h
	var trim: String = ["82949e","b1afa4","465060","92a3b1","beb5aa","516070","948375","697e85"][style]
	var accent: String = ["344958","69605a","5f7785","354450"][style%4]
	for side in [-1,1]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var face: Vector3 = axis*side*w*.5
			var tangent: Vector3 = Vector3.UP.cross(axis).abs()
			for i in range(1,5 if style%2 else 3):
				var x = (i/(5.0 if style%2 else 3.0)-.5)*w
				box(base+face+tangent*x+Vector3.UP*h*.5,Vector3(.83,h,.83),trim)
			if style in [1,4,6]:
				box(base+face+Vector3.UP*h*.5,Vector3(2,h+6,2)+tangent*w*.19,accent)
	box(top,Vector3(w+.6,1.4,w+.6),trim)
	if style in [0,2,5]:
		for j in 4:
			box(top-Vector3.UP*(1.5+j*1.15),Vector3(w+.4,.54,w+.4),accent)
		for j in 3:
			box(top+Vector3((j-1)*w*.26,2,0),Vector3(w*.2,4,w*.44),accent)
	elif style in [3,7]:
		for j in 3:
			var width := w*(.8-.16*j)
			box(top+Vector3.UP*(3+j*6),Vector3(width,6,width),accent)
			box(top+Vector3.UP*(6+j*6),Vector3(width+.4,.45,width+.4),trim)
		box(top+Vector3.UP*28,Vector3(1.2,22,1.2),trim)
		box(top+Vector3.UP*44,Vector3(.46,14,.46),trim)
	else:
		box(top+Vector3(w*.13,5,0),Vector3(w*.44,10,w*.64),accent)
		for j in 3:
			box(top+Vector3(w*.22,12,j*3),Vector3(.37,14,.37),trim)
	if h>130:
		for j in range(1,4):
			box(base+Vector3.UP*h*j*.25,Vector3(w+1,1.6,w+1),accent)

func landscape(parent):
	var trees = preload("res://scenes/fx/avenue_trees.gd").new()
	trees.rng.seed = 915
	var rng := RandomNumberGenerator.new()
	rng.seed = 508
	for sx in [-1,1]:
		for sz in [-1,1]:
			for x in [25,47,92,114]:
				for z in [64,84,132]:
					if sz==1 and z==84 and x<60:
						continue
					var p := Vector3(sx*x,0,sz*z)
					box(p+Vector3.UP*.52,Vector3(9,1,3.6),"a8a698")
					box(p+Vector3.UP*1.05,Vector3(8.5,.15,3.1),"485438")
					trees.plant(p+Vector3.UP*1.1,rng.randf_range(.9,1.28))
			for t in [18,43,74,98,125,151,177]:
				for axis in [Vector3.RIGHT,Vector3.BACK]:
					var sidewalk: Vector3=(axis*t+(Vector3.ONE-Vector3.UP-axis)*193.2)*Vector3(sx,1,sz)
					box(sidewalk+Vector3.UP*.125,Vector3(2.4,.3,2.4)+axis*1.5,"69706a")
					box(sidewalk+Vector3.UP*.29,Vector3(2.1,.06,2.1)+axis*1.5,"465443")
					trees.plant(sidewalk+Vector3.UP*.28,rng.randf_range(.92,1.2))
			for distance in [28,43,56,88,101,118,133]:
				for axis in [Vector3.RIGHT,Vector3.BACK]:
					var at: Vector3 = (axis*distance+(Vector3.ONE-Vector3.UP-axis)*14.4)*Vector3(sx,1,sz)
					box(at+Vector3.UP*.20,Vector3(2.2,.26,2.2),"655b49")
					trees.plant(at,rng.randf_range(.89,1.19))
	flush(parent)
	trees.install(parent)

static var lettering := {}

func store(building):
	var w: int = building.profile.width
	var shell: Node3D = building.shell
	var names = {36:["A T R I U M","UNION BANK","S U M M I T","CENTRAL  36"],
		24:["C O F F E E","B R E A D","TEA HOUSE","BOOKS"],
		18:["FRESH MART","FRUIT","DELI","MARKET"]}[w]
	for face in 4:
		var word: String = names[(face+int(absf(building.position.z))+int(building.position.x>0))%4]
		if not lettering.has(word):
			var letters := TextMesh.new()
			letters.text = word
			letters.font_size = 64
			letters.pixel_size = .017
			letters.depth = .055
			var lit := StandardMaterial3D.new()
			lit.emission_enabled = true
			lit.emission = Color("ffe7b3")
			letters.material = lit
			lettering[word] = letters
		var signboard := MeshInstance3D.new()
		signboard.mesh = lettering[word]
		signboard.rotation.y = face*PI/2
		signboard.position = signboard.basis.z*(w*.5+.421)+Vector3.UP*5.784
		signboard.visibility_range_end = 174
		signboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(signboard)
		var corners = [[2,3],[1,3],[0,1],[0,2]][face]
		building.label_nodes.append({node=signboard,a=corners[0],b=corners[1]})
		for side in [-1,1]:
			var green:=MeshInstance3D.new()
			green.mesh=preload("res://scenes/fx/avenue_trees.gd").planting()
			green.position=signboard.basis*Vector3(side*3.64,1.091,w*.5+1.16)
			green.rotation.y=face*PI/2.
			green.visibility_range_end=78.
			green.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shell.add_child(green)
			var part_index:=int(green.position.x>=0)+2*int(green.position.z>=0)
			building.label_nodes.append({node=green,a=part_index,b=part_index})
	if w==24:
		var terrace = MeshFactory.asset(shell,"street/terrace")
		var q = 2 if building.position.z<0 else 0
		building.label_nodes.append({node=terrace,a=q,b=q+1})
		terrace.position = Vector3(0,.26,-signf(building.position.z)*15.07)

func street_life(parent):
	for i in 4:
		var along := Vector3.BACK.rotated(Vector3.UP,PI*.5*i).round()
		var across := along.rotated(Vector3.UP,PI*.5).round()
		var corner := along*15.55+across*13.6
		Civic.blades(parent,corner,along,across,i,self)
		box(corner+Vector3.UP*3.64,Vector3(.24,7.28,.24),"354451")
		box(corner+Vector3.UP*.55,Vector3(.56,1.1,.56),"263442")
		box(corner+Vector3.UP*7.21-across*5.46,across.abs()*11.1+Vector3.ONE*.18,"45555b")
		for lane in [3.55,7.55,10.75]:
			var light: Vector3 = corner+Vector3.UP*6.28-across*lane
			box(light,Vector3(.6,1.91,.6),"151f27")
			box(light-along*.317,across.abs()*.46+along.abs()*.066+Vector3.UP*1.72,"35424a")
			for k in [-1,1]:
				box(light-along*.375+Vector3.UP*k*.51,across.abs()*.58+along.abs()*.073+Vector3.UP*.085,"667277")
			box(light+Vector3.UP*.859,Vector3(.68,.087,.68),"34414b")
			for j in 3:
				var bulb: Vector3 = light+Vector3.UP*(.56-.56*j)+along*.355
				box(bulb+Vector3.UP*.232,Vector3(.58,.07,.58),"24323a")
		# Short bollards and kerbside bins. Keep the crosswalk open.
		for j in 4:
			var post := along*(18+j*2.22)+across*12.54
			box(post+Vector3.UP*.65,Vector3(.18,1.3,.18),"32414d")
			box(post+Vector3.UP*1.15,Vector3(.19,.136,.19),"ffcb72")
		var shelter = MeshFactory.asset(parent,"street/shelter")
		shelter.position = along*36.34+across*14.49+Vector3.UP*.125
		shelter.rotation.y = atan2((-across).x,(-across).z)
		Civic.stop(shelter,i)
	flush(parent)

