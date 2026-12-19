extends RefCounted

static var materials := {}

static func glass(stories: int):
	if not materials.has(stories):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/glass_facade.gdshader")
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
		elif slot=="Brick":
			mesh.set_surface_override_material(i,materials["brick"])

static func skyline():
	if not materials.has("sky"):
		var mat = glass(35).duplicate()
		mat.set_shader_parameter("sill",0.0)
		mat.set_shader_parameter("tint",Color("50657c"))
		materials["sky"] = mat
	return materials["sky"]
