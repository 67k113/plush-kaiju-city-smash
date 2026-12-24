extends RefCounted

# Reusable two-sided street blades, enamel route maps and backlit shelter art.
# Share geometry and materials between stops, including all raised lettering.
static var kit: Dictionary = {}
const PRINTS = [preload("res://assets/civic/metro.svg"),preload("res://assets/civic/coast.svg"),preload("res://assets/civic/cafe.svg")]

static func display(parent: Node3D, mesh: Mesh, at: Vector3, normal: Vector3, cutoff:=95.) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=at
	node.rotation.y=atan2(normal.x,normal.z)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=cutoff
	node.visibility_range_end_margin=5.
	parent.add_child(node)
	return node

static func text(parent: Node3D, word: String, ink: String, at: Vector3, normal: Vector3, width: float):
	var key:=word+ink
	if not kit.has(key):
		var letters:=TextMesh.new()
		letters.font_size=64
		letters.pixel_size=.01
		letters.depth=.014
		letters.text=word
		var enamel:=StandardMaterial3D.new()
		enamel.roughness=.44
		enamel.albedo_color=Color(ink)
		enamel.emission_enabled=true
		enamel.emission=Color(ink)
		enamel.emission_energy_multiplier=.31
		letters.material=enamel
		kit[key]=letters
	var sign:=display(parent,kit[key],at,normal)
	sign.scale=Vector3.ONE*minf(width/maxf(.1,sign.mesh.get_aabb().size.x),.91)
	return sign

static func panel(parent: Node3D, at: Vector3, face: Vector3, w: float, print_id: int):
	if not kit.has(print_id):
		var poster:=QuadMesh.new()
		var ink:=StandardMaterial3D.new()
		ink.albedo_texture=PRINTS[print_id]
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		ink.emission_enabled=true
		ink.emission_texture=ink.albedo_texture
		ink.emission_energy_multiplier=.23
		ink.roughness=.31
		poster.material=ink
		kit[print_id]=poster
	var node:=display(parent,kit[print_id],at,face,132.)
	node.name="CityPoster"
	node.scale=Vector3(w,w*5./3.,1.)
	match print_id:
		0: text(parent,"T 04 / 12", "10334c",at+face*.022+Vector3.UP*w*.48,face,w*.52)
		1:
			text(parent,"S O U T H", "173d45",at+face*.022+Vector3.UP*w*.679,face,w*.69)
			text(parent,"COAST   08.16","ffdd98",at+face*.022-Vector3.UP*w*.599,face,w*.68)
		2:
			text(parent,"C A F E","fff7da",at+face*.022+Vector3.UP*w*.61,face,w*.71)
			text(parent,"ROASTERY","f7e1c3",at+face*.022-Vector3.UP*w*.597,face,w*.42)
	return node

static func stop(shelter: Node3D, index: int):
	for side in [-1,1]:
		panel(shelter,Vector3(side*3.429,2.49,0.),Vector3.RIGHT*side,1.52,0 if side<0 else 1+index%2)
	# Route display faces the kerb.
	var board=MeshFactory.box(shelter,Vector3(4.2,.68,.20),Vector3(0.,4.45,1.13),Color("0d3843"))
	board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	text(shelter,["04    PARK AV","12    CENTRAL","04    HARBOUR","12    MARKET"][index],"fff3d8",Vector3(0.,4.45,1.257),Vector3.BACK,3.76)

static func blades(root: Node3D, mount: Vector3, along: Vector3, across: Vector3, index: int, details):
	for j in 2:
		var face: Vector3=along if j==0 else across
		var axis: Vector3=across if j==0 else along
		var name: String="PARK AV" if (index+j)%2==0 else "GRAND ST"
		var p: Vector3=mount+Vector3.UP*(4.28-j*.87)+axis*1.81
		details.box(p,axis.abs()*3.31+Vector3.UP*.74+face.abs()*.132,"e2e3d2")
		details.box(p,axis.abs()*3.24+Vector3.UP*.665+face.abs()*.142,"116654")
		for side in [-1.,1.]:
			text(root,name,"fcffed",p+face*side*.096,face*side,2.79)
		var clip:=mount+Vector3.UP*(4.28-j*.87)+axis*.138
		details.box(clip,Vector3(.25,.45,.25),"4a5556")
