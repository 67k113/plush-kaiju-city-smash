class_name Impact extends Area3D

func _init(radius: float = 1):
	collision_layer = 64
	collision_mask = 4|16|32
	monitoring = false
	monitorable = false
	var hit := CollisionShape3D.new()
	hit.shape = SphereShape3D.new()
	hit.shape.radius = radius
	add_child(hit)

func targets():
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = get_child(0).shape
	query.transform = global_transform
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_shape(query,512)

func blast(damage: int):
	var touched := {}
	for hit in targets():
		var part = hit.collider
		var b = part.get_parent()
		if b.is_in_group("buildings"):
			if touched.has(b):
				continue
			b.shatter()
			if b.protected_floors():
				touched[b] = true
				b.absorb(damage)
				continue
			if part in b.pillars and global_position.distance_to(part.global_position)<=get_child(0).shape.radius:
				b.hit_pillar(b.pillars.find(part),damage,b.global_position-global_position)
		elif part.is_in_group("street"):
			part.crush()
		elif part.is_in_group("security") and not touched.has(part):
			touched[part] = true
			part.take_damage(damage)
