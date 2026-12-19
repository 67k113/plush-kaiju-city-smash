extends MeshInstance3D

static func make(host,radius,tint):
	var ring = new()
	var shape = TorusMesh.new()
	shape.inner_radius = radius-0.68
	shape.outer_radius = radius
	shape.rings = 48
	shape.ring_segments = 6
	ring.mesh = shape
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	ring.material_override = mat
	host.add_child(ring)
	ring.position.y = 0.85
	return ring

func _process(_delta):
	var wave = 0.5+0.5*sin(Time.get_ticks_msec()*0.0045)
	material_override.emission_energy_multiplier = 0.3+wave*1.5
	scale = Vector3.ONE*(0.93+0.07*wave)
