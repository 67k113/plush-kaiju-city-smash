extends RefCounted

# Decals are confined to a render-only ground layer. No extra collision
# geometry, and passing cars never paint tyres or pedestrians with a shadow.
const ROAD := 8
static var ambient: GradientTexture2D

static func attach(parent: Node3D, width: float, length: float, strength:=.81, center:=Vector3.ZERO):
	if DisplayServer.get_name()=="headless": return
	if not ambient:
		ambient=GradientTexture2D.new()
		ambient.fill=GradientTexture2D.FILL_RADIAL
		ambient.fill_from=Vector2(.5,.5)
		ambient.fill_to=Vector2(1.,.5)
		ambient.width=96
		ambient.height=96
		ambient.gradient=Gradient.new()
		ambient.gradient.offsets=PackedFloat32Array([0.,.39,.62,.82,1.])
		ambient.gradient.colors=PackedColorArray([Color.BLACK,Color(0,0,0,.94),Color(0,0,0,.70),Color(0,0,0,.26),Color(0,0,0,0)])
	var shade:=Decal.new()
	shade.texture_albedo=ambient
	shade.size=Vector3(width,2.4,length)
	shade.position=center
	shade.upper_fade=.06
	shade.lower_fade=.06
	shade.cull_mask=ROAD
	shade.albedo_mix=strength
	shade.distance_fade_enabled=true
	shade.distance_fade_begin=198.
	shade.distance_fade_length=37.
	parent.add_child(shade)
