extends RefCounted

static var materials := {}

static func glass(stories: int):
	if not materials.has(stories):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/glass_facade.gdshader")
		preload("res://scenes/fx/surface_library.gd").attach(mat,["glass","brick","concrete","steel","gravel"])
		if stories!=35:
			mat.set_shader_parameter("bay",Vector2(2,34.0/12.0) if stories==12 else Vector2(1.5,2.4))
			mat.set_shader_parameter("tint",Color("274657"))
		materials[stories] = mat
	return materials[stories]

static func install(mesh,stories):
	if not materials.has("brick"):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/brick.gdshader")
		materials["brick"] = mat
	for i in mesh.mesh.get_surface_count():
		var slot = mesh.get_active_material(i).resource_name
		if slot in ["DarkGlass","Glass","Sky"]:
			mesh.set_surface_override_material(i,glass(stories))
		elif slot=="Steel" and stories==35:
			if not materials.has("frames"):
				var metal = StandardMaterial3D.new()
				metal.albedo_color = Color("51616b")
				metal.metallic = .62
				metal.roughness = .27
				materials["frames"] = metal
			mesh.set_surface_override_material(i,materials["frames"])
		elif slot=="Brick":
			mesh.set_surface_override_material(i,materials["brick"])

static func skyline(style := 0):
	var key = "sky"+str(style)
	if not materials.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/skyline.gdshader")
		for slot in ["concrete_color","gravel_color","steel_color","glass_normal","glass_rough"]:
			mat.set_shader_parameter(slot,preload("res://scenes/fx/surface_library.gd").texture_for(slot))
		mat.set_shader_parameter("style",style)
		mat.set_shader_parameter("tint",Color(["50657c","8c7968","27485e","607e85","6d7381","364056","817569","50778e"][style]))
		materials[key] = mat
	return materials[key]
