extends "res://scenes/fx/cbd_details.gd"

# Local steelwork is baked into one multimesh per disappearing structure.
const WHITE = "f1eee1"
const STEEL = "596572"
const OXIDE = "cb4d30"
const GOLD = "ffaf28"
const CONTAINERS = ["315d77","9e3226","ce6331","306565","313f55","d3cbb8","417a99"]

func beam(a:Vector3,b:Vector3,width:float,color:String):
	var up = Vector3.FORWARD if absf(a.direction_to(b).y)>.98 else Vector3.UP
	var frame = Basis.looking_at(b-a,up)*Basis.from_scale(Vector3(width,width,a.distance_to(b)))
	parts.append([Transform3D(frame,(a+b)*.5),Color(color).srgb_to_linear()])

func drum(owner_node,p:Vector3,r,h,color,top=-1.):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 64 if r>3 else 16
	mesh.rings = 1
	mesh.top_radius = top if top>=0 else r
	mesh.bottom_radius = r
	mesh.height = h
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .62
	mat.metallic = .16
	mesh.material = mat
	var part = MeshInstance3D.new()
	part.position = p
	part.mesh = mesh
	owner_node.add_child(part)
	return part

func lettering_at(host,word,p,yaw,s,color):
	var t=Label3D.new()
	t.position = p
	t.rotation.y = yaw
	t.font_size = 80
	t.text = word
	t.pixel_size = s/80.
	t.modulate = Color(color)
	t.outline_size = 0
	t.shaded = true
	t.double_sided = false
	t.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	t.visibility_range_end = 315.
	host.add_child(t)

func tank(host,code):
	drum(host,Vector3.UP*10.65,12.,20.7,"ede9dd")
	drum(host,Vector3.UP*.5,12.35,1.,"626c75")
	drum(host,Vector3.UP*21.45,12.06,.95,"d3d5d1",5.5)
	drum(host,Vector3.UP*22.,2.3,.42,"787d80")
	drum(host,Vector3.UP*15.64,12.04,1.12,OXIDE)
	drum(host,Vector3.UP*14.68,12.04,.32,OXIDE)
	for y in [1.4,5.,8.6,12.2,18.5,20.98]:
		drum(host,Vector3.UP*y,12.08,.105,"989fa0")
	for i in 40:
		var x = Vector3.RIGHT.rotated(Vector3.UP,TAU*i/40.)*11.79
		var b = x.rotated(Vector3.UP,TAU/40.)
		beam(x+Vector3.UP*21.,x+Vector3.UP*22.22,.094,STEEL)
		for y in [21.6,22.18]:
			beam(x+Vector3.UP*y,b+Vector3.UP*y,.09,STEEL)
		if i%2==0: beam(x+Vector3.UP*21.1,x*.24+Vector3.UP*22.,.055,"999e9d")
	# Stair treads, stringers and a pipe rack following the curved wall.
	for i in 62:
		var yaw = float(i)*.038
		var next = yaw+.038
		var inside = Vector3.RIGHT.rotated(Vector3.UP,yaw)*12.02+Vector3.UP*(.34*i+.26)
		var outside = inside+Vector3.RIGHT.rotated(Vector3.UP,yaw)*1.34
		var tip = Vector3.RIGHT.rotated(Vector3.UP,next)*13.36+Vector3.UP*(.34*i+.60)
		beam(inside,outside,.39,"6a737a")
		beam(outside,tip,.16,STEEL)
		beam(outside+Vector3.UP*1.24,tip+Vector3.UP*1.24,.12,GOLD)
		if i%2==0: beam(outside,outside+Vector3.UP*1.24,.09,STEEL)
	for i in 3:
		var v = Vector3(-10.+i*.55,0,7.9+i*.6)
		beam(v,v+Vector3.UP*21.77,.36,STEEL if i<2 else OXIDE)
		beam(v+Vector3.UP*21.77,v*.7+Vector3.UP*21.77,.36,STEEL)
		beam(v+Vector3.UP*1.6,v*1.27+Vector3.UP*1.6,.52,STEEL)
	for yaw in [-PI/2,0,PI]:
		var normal = Vector3.BACK.rotated(Vector3.UP,yaw)
		lettering_at(host,code,normal*12.09+Vector3.UP*10.9,yaw,3.15,"273946")
		lettering_at(host,"P O R T   O I L",normal*12.09+Vector3.UP*7.8,yaw,.85,"7c3832")
	flush(host)

func station(host):
	box(Vector3.UP*6.25,Vector3(24,1.5,18),"db302a")
	box(Vector3.UP*5.49,Vector3(24.05,.31,18.05),WHITE)
	box(Vector3.UP*7.03,Vector3(23.5,.18,17.5),"e2ded2")
	box(Vector3.UP*7.16,Vector3(7,.15,6),"d12c21")
	box(Vector3.UP*7.28,Vector3(4,.1,1.2),WHITE)
	box(Vector3.UP*7.28,Vector3(1.2,.1,4),WHITE)
	for side in [-1,1]:
		for z in [-4.5,4.5]:
			var pump = Vector3(side*6,0,z)
			box(pump+Vector3.UP*.24,Vector3(2.6,.46,4),"8b9196")
			box(pump+Vector3.UP*1.39,Vector3(1.4,2,1),"d83c24")
			box(pump+Vector3.UP*2.51,Vector3(1.42,1.02,1.09),WHITE)
			box(pump+Vector3.UP*2.57,Vector3(1.46,.48,1.12),"263645")
			for s in [-1,1]:
				var foot = pump+Vector3(0,0,s*1.76)
				box(foot+Vector3.UP*.83,Vector3(.23,1.7,.23),GOLD)
				box(foot+Vector3.UP*1.25,Vector3(.24,.24,.24),STEEL)
			box(pump+Vector3.UP*5.3,Vector3(3.9,.11,.5),WHITE)
		box(Vector3(side*6,2.7,0),Vector3(1.24,5.4,1.36),"bebeb8")
		lettering_at(host,"B A Y   F U E L",Vector3(side*12.03,6.31,0),side*PI/2,1.2,WHITE)
		lettering_at(host,"B A Y   F U E L",Vector3(0,6.31,side*9.03),0 if side==1 else PI,1.2,WHITE)
	flush(host)

func cargo(p:Vector3,i:int):
	var tint = CONTAINERS[absi(i)%CONTAINERS.size()]
	box(p+Vector3.UP*1.33,Vector3(2.52,2.66,11.7),tint)
	for s in [-1,1]:
		box(p+Vector3(0,1.33,s*5.88),Vector3(2.42,2.57,.1),tint)
		for x in [-.78,-.17,.17,.78]:
			box(p+Vector3(x,1.33,s*5.98),Vector3(.06,2.44,.075),"afb0a5")
		for h in [.14,2.59]:
			box(p+Vector3(s*1.26,h,0),Vector3(.12,.12,11.8),tint)
		for j in 16:
			box(p+Vector3(s*1.26,1.34,-5.5+j*.73),Vector3(.063,2.53,.21),tint)

func crane(p:Vector3):
	for s in [-1,1]:
		var end = p+Vector3(0,0,s*7.)
		for side in [-1,1]:
			var leg = end+Vector3.RIGHT*side*7.
			box(leg+Vector3.UP*1.25,Vector3(4,2.5,6),STEEL)
			box(leg+Vector3.UP*2.79,Vector3(4.6,.92,7),OXIDE)
			beam(leg+Vector3.UP*3.,end+Vector3(side*3,28,0),1.82,OXIDE)
			beam(leg+Vector3.UP*7.,end+Vector3(-side*3,25,0),.54,OXIDE)
		box(end+Vector3.UP*28.,Vector3(74,2.2,1.32),OXIDE)
		box(end+Vector3.UP*30.,Vector3(74,.47,.54),WHITE)
		var apex = end+Vector3(-3,53,0)
		beam(apex,end+Vector3(-6,28,0),1.18,OXIDE)
		beam(apex,end+Vector3(6,28,0),1.,OXIDE)
		for x in [-36,-24,22,36]:
			beam(apex,end+Vector3(x,29,0),.21,"41454b")
	for i in 13:
		box(p+Vector3(i*6-36,27,0),Vector3(.88,.75,15),OXIDE)
	box(p+Vector3(-3,53,0),Vector3(1.6,1.36,15.3),OXIDE)
	box(p+Vector3(-27,31,0),Vector3(10,5,13),WHITE)
	box(p+Vector3(14,25,0),Vector3(4,3,4),"273f51")
	box(p+Vector3(14,24,0),Vector3(4.3,1.1,4.3),WHITE)
	for s in [-4,4]:
		beam(p+Vector3(18,27,s),p+Vector3(18,9,s),.13,"272e35")
	box(p+Vector3(18,9,0),Vector3(3,.84,10),GOLD)

func vessel(host,at:Vector3,variant:int):
	var ship = Node3D.new()
	ship.position=at
	host.add_child(ship)
	box(Vector3(0,-1.2,0),Vector3(21,3.5,111),OXIDE)
	box(Vector3(0,2,0),Vector3(21.4,4.7,112),"213446")
	for i in 5: box(Vector3(0,2,-57-2*i),Vector3(20-3.2*i,4.6,2.2),"213446")
	box(Vector3(0,4.7,0),Vector3(20.6,.77,111),STEEL)
	for i in 6:
		for j in 6:
			for k in range(2+(i+j*2+variant)%3):
				cargo(Vector3(i*2.9-7.25,5+k*2.66,j*12.62-46),variant*5+i*3+j*7+k)
	for i in 5:
		box(Vector3(0,6.5+i*2.98,41),Vector3(16.,3.,13.),WHITE)
		box(Vector3(0,7.+i*2.98,41),Vector3(16.14,.98,13.14),"2e434b")
	box(Vector3(0,21,41),Vector3(21,.85,16),WHITE)
	box(Vector3(0,18,51),Vector3(4,12,4),OXIDE)
	box(Vector3(0,24,51),Vector3(4.14,2,4.14),STEEL)
	box(Vector3(0,25,41),Vector3(.52,9,.52),WHITE)
	box(Vector3(0,28,41),Vector3(5,.48,.48),WHITE)
	flush(ship,2)
	return ship

# Low service bays on the two waterfront markets. Their roofs follow the
# same four structural quadrants as the original frontage when it breaks.
func warehouse(building):
	var ridge=building.profile.height
	var half=building.profile.width*.5
	var blue=building.position.z<0
	var wall="547e92" if blue else "9b5340"
	var roof_tint="728fa3" if blue else "a36147"
	for q in 4:
		var sx=1. if q%2 else -1.
		var sz=1. if q>1 else -1.
		var pitch=-.24*sx
		var span=half/cos(pitch)
		var middle=Vector3(sx*half*.5,ridge+.15+half*.12,sz*half*.5)
		var axes=Basis(Vector3.BACK,pitch)
		parts.append([Transform3D(axes.scaled_local(Vector3(span+.23,.19,half+.29)),middle),Color(roof_tint).srgb_to_linear()])
		for i in 13:
			var pos=middle+axes*Vector3((i-6.)*span/13.,.15,0.)
			box(pos,Vector3(.09,.13,half+.28),"92a1aa" if blue else "ba8161")
			var x=sx*half*(i+.5)/13.
			var h=(half-absf(x))*.24+.24
			box(Vector3(x,ridge+h*.5,sz*(half-.03)),Vector3(half/13.+.02,h,.15),wall)
		box(middle+Vector3(-sx*half*.5,half*.12+.1,0),Vector3(.41,.31,half+.21),STEEL)
		flush(building.shell)
		building.roof_nodes.append({node=building.shell.get_child(-1),index=building.hp.size()-4+q})
		var foot=Vector3(sx*half*.5,.26,sz*(half+.1))
		box(foot+Vector3.UP*2.91,Vector3(half,5.82,.21),wall)
		box(foot+Vector3.UP*2.42+Vector3.BACK*sz*.17,Vector3(6.,4.84,.24),"475062")
		for j in 15:
			box(foot+Vector3(0,j*.303+.28,sz*.31),Vector3(5.89,.091,.065),"8594a3")
		for side in [-1,1]:
			box(foot+Vector3(side*3.27,.57,sz*.78),Vector3(.26,1.13,.24),GOLD)
			box(foot+Vector3(side*3.27,.68,sz*.78),Vector3(.28,.18,.26),"22252d")
		box(foot+Vector3(0,5.55,sz*.6),Vector3(half,.22,1.64),STEEL)
		flush(building.shell)
		building.label_nodes.append({node=building.shell.get_child(-1),a=q,b=q})

func oil_yard(s):
	var at=Vector3(152,0,101*s)
	for side in [-1,1]:
		box(at+Vector3(0,.41,side*31.8),Vector3(64.7,.75,.61),"8e938f")
		for delta in [-1,1]:
			box(at+Vector3(side*32.1,.41,delta*19.),Vector3(.57,.75,26.),"939995")
			for k in 4:
				box(at+Vector3(side*32.1,.797,delta*(6.5+k*.92)),Vector3(.62,.07,.47),GOLD)
	# Paired return mains and clipped supports along the landward perimeter.
	for i in 4:
		var left=Vector3(123+i*.62,1.15+i*.11,106*s)
		var elbow=Vector3(left.x,left.y,(129-i*.6)*s)
		var end=Vector3(176,left.y,elbow.z)
		var paint=OXIDE if i==0 else "71808f"
		beam(left,elbow,.39,paint)
		beam(elbow,end,.43,paint)
		beam(end,end+Vector3.DOWN*1.32,.45,paint)
	for i in 13:
		var pad=Vector3(125+i*4,.55,128*s)
		box(pad,Vector3(.48,.97,3.61),STEEL)
		box(pad+Vector3.UP*.64,Vector3(.19,.17,3.7),GOLD)
	for i in 3:
		var base=Vector3(158+3.14*i,0,74*s)
		box(base+Vector3.UP*.49,Vector3(2.97,.84,3.93),"a7aba9")
		box(base+Vector3.UP*1.74,Vector3(2.42,1.87,3.21),"396c7b")
		for j in 4: box(base+Vector3(0,1.33+j*.32,-1.62*s),Vector3(1.73,.14,.14),"20343f")

# Small fittings for the quay. No additional physics bodies or scoring props.
func quay(s):
	for i in 20:
		var p=Vector3(191,0,(9+i*14)*s)
		box(p+Vector3(.94,-1.03,0.),Vector3(1.23,2.84,1.84),"25282c")
		box(p+Vector3(-1.1,.3,0.),Vector3(1.23,.46,1.73),STEEL)
		box(p+Vector3(-1.13,.88,0.),Vector3(.56,1.07,.56),GOLD)
		box(p+Vector3(-1.13,1.37,0.),Vector3(1.29,.28,.77),GOLD)
		if i%3: continue
		for k in 2:
			box(p+Vector3(1.71,-.95,3.1+k*1.42),Vector3(.11,3.94,.11),GOLD)
		for k in 8: box(p+Vector3(1.71,.72-.46*k,3.81),Vector3(.098,.098,1.46),GOLD)
	for lane in 2:
		box(Vector3(177+14.*lane,.055,138*s),Vector3(.19,.11,254),STEEL)
	for i in 3:
		var base=Vector3(208,0,(257+125*i)*s)
		box(base+Vector3(-16,-2,0),Vector3(62,4,70),"7b8186")
		for x in 5:
			for z in 4:
				var pos=base+Vector3(-31+x*6,0,-18+z*12)
				for level in range(1+posmod(x*5+z+2*i,4)):
					box(pos+Vector3.UP*(1.33+2.7*level),Vector3(5.94,2.67,11.72),CONTAINERS[posmod(x+z+i*3+level,7)])
