class_name MeshFactory extends RefCounted

static var fallbacks := 0
static var prefabs := {}

static func asset(parent, id: String):
	return model(parent,"res://assets/models/"+id+".glb",Callable())

static func model(parent, path: String, placeholder: Callable):
	if not prefabs.has(path) and ResourceLoader.exists(path):
		prefabs[path] = load(path)
	if prefabs.has(path):
		var instance = prefabs[path].instantiate()
		parent.add_child(instance)
		return instance
	fallbacks += 1
	return placeholder.call() if placeholder.is_valid() else null

static func box(parent, size: Vector3, pos: Vector3, color: Color, rounded := false):
	var node := MeshInstance3D.new()
	if rounded:
		node.mesh = SphereMesh.new()
		node.scale = size
	else:
		var mesh := BoxMesh.new()
		mesh.size = size
		node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

static func solid(parent, size, pos):
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	shape.position = pos
	parent.add_child(shape)
	return shape
