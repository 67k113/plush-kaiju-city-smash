extends RefCounted

const Debris = preload("res://scenes/fx/building_vfx_spawner.gd")
static var rooms: ShaderMaterial
static var layouts := {}

static func reveal(building, index: int, contact: Vector3, radius: float):
	var owner: Node3D=building.cells[index].root
	var r: float=building.profile.width*.5
	var tier := index/4
	if not rooms:
		rooms=ShaderMaterial.new()
		rooms.shader=preload("res://shaders/office_return.gdshader")
	if not layouts.has(r):
		var panel:=QuadMesh.new()
		panel.size=Vector2(r-.53,building.rise-.18)
		layouts[r]=panel
	if not owner.has_node("DeepOffice0"):
		var center: Vector3=building.cell_centres[index]
		for side in 2:
			var card:=MeshInstance3D.new()
			card.mesh=layouts[r]
			card.material_override=rooms
			card.name="DeepOffice%d"%side
			card.position=center
			var axis := 0 if side==0 else 2
			var across:=signf(center[axis])
			card.position[axis]=across*(r*.23+.225)
			card.rotation.y=across*PI*.5 if side==0 else (PI if across<0 else 0.)
			card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			owner.add_child(card)
			var seed: float=building.position.x*.5+building.position.z*16.+float(side)+tier*6.
			card.set_instance_shader_parameter("room_params",Vector3(4 if r>11 else 3,9 if r>14 else (6 if r>11 else 3),seed))
	# The decal is attached to this bay, so it disappears with it. Keep
	# projection shallow to avoid painting the opposing wall or the ground.
	var axis := 0 if absf(contact.x)>absf(contact.z) else 2
	var normal:=Vector3.ZERO
	normal[axis]=signf(contact[axis])
	if normal.is_zero_approx(): return
	var scorch=owner.get_node_or_null("Soot")
	if not scorch:
		Debris.build_maps()
		scorch=Decal.new()
		scorch.name="Soot"
		scorch.texture_albedo=Debris.soot
		scorch.modulate=Color(.47,.34,.26,.85)
		scorch.normal_fade=.63
		scorch.cull_mask=1
		owner.add_child(scorch)
	scorch.size=Vector3(radius*4.5,2.65,radius*4.8)
	scorch.transform=Transform3D(Basis(Vector3.UP.cross(normal),normal,Vector3.DOWN),contact)
