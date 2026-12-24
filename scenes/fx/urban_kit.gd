extends RefCounted

# Collect placements first. The imported template and its PBR materials are
# retained once, independent of the number of seats, bins or frontage bays.
static var library := {}
var batches := {}
var counts := [0,0,0,0]
var inventory := {}

static func fetch(id: String) -> Mesh:
	if library.has(id): return library[id]
	if id=="hedge": return preload('res://scenes/fx/avenue_trees.gd').planting()
	if id.begins_with("parked_"):
		var source:=preload("res://assets/models/vehicles/sedan.glb").instantiate()
		var shell: Mesh=source.get_node("Body").mesh.duplicate()
		for surface in shell.get_surface_count():
			var paint=shell.surface_get_material(surface)
			if paint and paint.resource_name=="White":
				var finish=paint.duplicate()
				finish.albedo_color=Color(id.trim_prefix("parked_"))
				finish.metallic=.33
				finish.roughness=.27
				shell.surface_set_material(surface,finish)
		library[id]=shell
		source.free()
		return shell
	var file := "historic" if id.begins_with("historic_") else id
	var template=load("res://assets/models/street/"+file+".glb").instantiate()
	for part in template.find_children("*","MeshInstance3D",true,false):
		var key: String=String(part.name) if file=="historic" else id
		library[key]=part.mesh
	template.free()
	return library[id]

func put(id: String, at: Vector3, facing: Vector3, size:=Vector3.ONE):
	var frame := Basis(Vector3.UP,atan2(facing.x,facing.z))*Basis.from_scale(size)
	if not batches.has(id): batches[id]=[]
	batches[id].append(Transform3D(frame,at))
	if not id.begins_with("historic_"):
		counts[int(at.x>0)+2*int(at.z>0)]+=1
	inventory[id]=inventory.get(id,0)+1

func commit(parent: Node3D, mask:=1, distance:=178.):
	for key in batches:
		var data=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=fetch(key)
		data.instance_count=batches[key].size()
		for i in batches[key].size():
			data.set_instance_transform(i,batches[key][i])
		var cluster=MultiMeshInstance3D.new()
		cluster.name="Batch_"+key
		cluster.multimesh=data
		cluster.layers=mask
		if key.begins_with("historic_") or key=="hedge":
			cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cluster.visibility_range_end=distance if key!="hedge" else 142.
		if key.begins_with("parked_"): cluster.visibility_range_end=290.
		cluster.visibility_range_end_margin=8.
		parent.add_child(cluster)
	batches.clear()

func streets(parent: Node3D, details):
	for sx in [-1,1]:
		for sz in [-1,1]:
			var sign_vec:=Vector3(sx,1,sz)
			for direction in [Vector3.RIGHT,Vector3.BACK]:
				var along: Vector3=direction*sign_vec
				var outside: Vector3=(Vector3(1,0,1)-direction)*sign_vec
				var curb: Vector3=outside*14.27+Vector3.UP*.146
				for offset in [23.,48.1,60.7,84.6,95.,109.,125.1]:
					var p: Vector3=curb+along*offset
					put("bench",p,-outside,Vector3.ONE*1.15)
					put("bin",p+along*1.72,-outside,Vector3.ONE*1.21)
					put("planter",p-along*1.98,-outside,Vector3.ONE*1.3)
					put("hedge",p-along*1.98+Vector3.UP*.53,-outside,Vector3(.79,.85,.73))
				if along.rotated(Vector3.UP,PI*.5).dot(outside)>.9:
					put("bin",curb+along*31.64,-outside,Vector3.ONE*1.36)
				# Reflective guard posts flanking each crossing.
				for span in [26.,61.9,82.3,96.,119.,136.]:
					var post: Vector3=along*span+outside*12.31
					details.box(post+Vector3.UP*.58,Vector3(.155,1.13,.155),"313942")
					details.box(post+Vector3.UP*.95,Vector3(.173,.112,.173),"eeeee1")
				# Ring road promenade, outside the last playable lots.
				for t in [32,60,89,112,138]:
					var p: Vector3=outside*191.4+along*t+Vector3.UP*.07
					put("bench",p,-outside,Vector3.ONE*1.22)
					put("bin",p+along*2.,-outside)
					put("lamp",p-along*3.4,-outside.rotated(Vector3.UP,-PI*.5))
				# Parallel parking stays outside the playable square and the
				# two moving lanes. Each paint finish shares one imported mesh.
				var sector:=int(sx>0)*2+int(sz>0)+4*int(direction==Vector3.RIGHT)
				var facing:=outside.rotated(Vector3.UP,-PI*.5).round()
				var bays: Array=[[2,4,8,9],[3,4,9,11],[2,5,8,11],[3,5,9,10]][sector%4]
				for j in bays.size():
					var paint: String=["f4f0df","425065","ad3931","7c959a"][(j*3+sector)%4]
					var pos: Vector3=outside*(186.86+.13*((sector+j)%3))+along*(11.*bays[j]+5.5)+Vector3.UP*.071
					put("parked_"+paint,pos,-facing)
					preload("res://scenes/fx/ground_contact.gd").attach(parent,
						6.34 if direction==Vector3.BACK else 10.52,10.52 if direction==Vector3.BACK else 6.34,.83,pos)
				for t in [18.,43.,74.,98.,125.,151.,177.]:
					var base: Vector3=outside*193.2+along*t
					for sign_dir in [-1.,1.]:
						put("hedge",base+Vector3.UP*.27+along*sign_dir*1.06,-outside,Vector3(.78,1.,1.13))
				# Curbs and pedestrian ramps terminate before the junctions.
				for span in [Vector2(16.,61.),Vector2(83.,140.)]:
					var width: float=span.y-span.x
					var walk: Vector3=along*(span.x+span.y)*.5+outside*12.
					details.box(walk+Vector3.UP*.075,along.abs()*width+outside.abs()*.26+Vector3.UP*.17,"b3b1a4")
				details.box(outside*194.25+along*95.7+Vector3.DOWN*.08,along.abs()*191.45+outside.abs()*9.+Vector3.UP*.30,"767776")
				for i in 28:
					var tile: Vector3=outside*194.2+along*(i*6.82+3.41)+Vector3.UP*.084
					details.box(tile,along.abs()*6.76+outside.abs()*8.75+Vector3.UP*.042,["817e77","918f89","8a8784"][i%3])
			commit(parent,1,216.)
	details.flush(parent)
	parent.set_meta("street_counts",counts)
	parent.set_meta("street_types",inventory)

func outer_blocks(parent: Node3D, details):
	# Low-rise heritage podiums break up the repeated office silhouette.
	for face in 4:
		var outside := Vector3.BACK.rotated(Vector3.UP,PI*.5*face).round()
		var tangent := outside.rotated(Vector3.UP,PI*.5).round()
		for n in 6:
			var center: Vector3=outside*198.5+tangent*[-157.,-105.,-49.,48.,102.,158.][n]
			var bays := 6+(n+face)%4
			var floors := 3+(n*7+face)%4
			var h := floors*3.4
			var width := 3.6*bays
			var core=MeshFactory.box(parent,tangent.abs()*width+Vector3.UP*h+outside.abs()*13.1,center+outside*6.9+Vector3.UP*(h*.5-.05),Color.WHITE)
			core.layers=2
			if not library.has("podium_mat"):
				var shader:=ShaderMaterial.new()
				shader.shader=preload("res://shaders/podium.gdshader")
				library["podium_mat"]=shader
			core.material_override=library["podium_mat"]
			core.set_instance_shader_parameter("tint",Color(["946c5b","9c8f7e","805749","90877a"][(n+face)%4]))
			for i in bays:
				var p: Vector3 = center+tangent*(i-.5*(bays-1))*3.6
				for j in floors:
					var id := "historic_door" if j==0 and i%4==1 else ("historic_window" if n%2==0 else "historic_double")
					put(id,p+Vector3.UP*(j*3.4),-outside,Vector3(1.20,3.4/3.,1.))
				put("historic_cap",p+Vector3.UP*h,-outside,Vector3(1.2,1,1))
			details.box(center+Vector3.UP*h+outside*6.6,tangent.abs()*(width+.28)+Vector3.UP*.42+outside.abs()*13.5,"635e55")
			# Return the modular facade around both street corners, ending at
			# a recessed service strip rather than a blank, exposed side.
			for side in [-1.,1.]:
				for bay in 4:
					var end: Vector3=center+tangent*(width*.5+.31)*side+outside*(1.72+bay*3.47)
					for j in floors:
						put("historic_window",end+Vector3.UP*(j*3.4),tangent*side,Vector3(1.16,3.4/3.,1.))
					put("historic_cap",end+Vector3.UP*h,tangent*side,Vector3(1.16,1.,1.))
					if bay==0:
						details.box(end-outside*1.68-tangent*.12*side+Vector3.UP*h*.5,Vector3(.68,h,.68),"b2aa98")
			commit(parent,2,158.)
	details.flush(parent,2)

static func work_zone(parent: Node3D, spot: Vector3):
	if not library.has("cone"):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profile:=[Vector2(1.02,0.),Vector2(1.02,.142),Vector2(.78,.25),Vector2(.66,.25),Vector2(.45,1.16),Vector2(.364,1.54),Vector2(.292,1.86),Vector2(.213,2.21),Vector2(.132,2.57),Vector2(.077,2.57),Vector2(.072,2.03)]
		var paints:=["212533","323136","262931","e4510e","ece4cf","e45313","fff9e8","d94909","c84a11","542e1a"]
		for tier in paints.size():
			st.set_color(Color(paints[tier]).srgb_to_linear())
			var a: Vector2=profile[tier]
			var b: Vector2=profile[tier+1]
			for k in 20:
				var axis:=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/20.)
				var next:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(k+1)/20.)
				st.set_normal(((axis+next)*(b.y-a.y)*.5+Vector3.UP*(a.x-b.x)).normalized())
				var va:=axis*a.x+Vector3.UP*a.y
				var vb:=axis*b.x+Vector3.UP*b.y
				var vc:=next*b.x+Vector3.UP*b.y
				var vd:=next*a.x+Vector3.UP*a.y
				for v in [va,vb,vc,va,vc,vd]: st.add_vertex(v)
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.48
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		library["cone"]=st.commit()
	var traffic_cones:=MultiMesh.new()
	traffic_cones.transform_format=MultiMesh.TRANSFORM_3D
	traffic_cones.mesh=library["cone"]
	traffic_cones.instance_count=4
	for k in 4:
		var location:=spot+Vector3(7.46,.016,7.46).rotated(Vector3.UP,k*PI*.5)
		traffic_cones.set_instance_transform(k,Transform3D(Basis.IDENTITY,location))
		preload("res://scenes/fx/ground_contact.gd").attach(parent,2.87,2.87,.84,location)
	var node:=MultiMeshInstance3D.new()
	node.multimesh=traffic_cones
	parent.add_child(node)
