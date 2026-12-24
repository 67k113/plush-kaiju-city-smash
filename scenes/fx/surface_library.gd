extends RefCounted

# Original CC0 maps, matched at import to their diffuse / OpenGL normal /
# roughness companions. See SURFACE_SOURCES.md for credits and hashes.
const MATERIALS := ["asphalt","concrete","brick","glass","steel","gravel"]
static var maps := {}

static func texture_for(slot: String) -> Texture2D:
	if not maps.has(slot):
		maps[slot] = load("res://assets/surfaces/"+slot+".jpg")
	return maps[slot]

static func attach(mat: ShaderMaterial, families: Array):
	for family in families:
		assert(family in MATERIALS)
		for channel in ["color","normal","rough"]:
			var slot: String = family+"_"+channel
			mat.set_shader_parameter(slot,texture_for(slot))
