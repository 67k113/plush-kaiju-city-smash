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

func blast(damage: int, ignite_tankers := false, slam := false):
	var radius: float = get_child(0).shape.radius
	var touched := {}
	for hit in targets():
		var part = hit.collider
		var b = part.get_parent()
		if b.is_in_group("buildings"):
			if touched.has(b):
				continue
			touched[b] = true
			var before = b.scored_usd
			var strength = b.hp.duplicate() if slam else []
			b.wave(global_position,damage,radius,true)
			if slam and (strength!=b.hp or b.scored_usd>before):
				EventBus.slam_connected.emit()
		elif part.is_in_group("facilities"):
			part.damage(damage)
		elif ignite_tankers and part.is_in_group("tankers"):
			if global_position.distance_to(part.global_position)<=radius and part.can_ignite():
				part.detonate(false) # Only a primary detonation can ignite its neighbours.
		elif part.is_in_group("street"):
			part.crush()
		elif part.is_in_group("security") and not touched.has(part):
			touched[part] = true
			if slam and part.director.stage.coastal: part.launch(global_position,damage)
			else: part.take_damage(damage)
