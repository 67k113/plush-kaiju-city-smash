extends Node3D

# Emergency lighting, localised siren and road dust follow the chassis.
# Only two pulse shapes are used so the pattern survives monochrome playback.
const RED := Color("ff2540")
const BLUE := Color("28adff")
static var mask: GradientTexture2D
static var plume: QuadMesh
var pools: Array[Decal] = []
var siren := AudioStreamPlayer3D.new()
var trail: GPUParticles3D
var age := 0.
var next_call := 0.
var previous_position: Vector3
@onready var car = get_parent()

static func radial() -> GradientTexture2D:
	if not mask:
		mask = GradientTexture2D.new()
		mask.width = 128
		mask.height = 128
		mask.gradient = Gradient.new()
		mask.gradient.offsets = PackedFloat32Array([0.,.37,.69,1.])
		mask.gradient.colors = PackedColorArray([Color.WHITE,Color(.73,.73,.73,.8),Color(.21,.21,.21,.26),Color(0,0,0,0)])
		mask.fill = GradientTexture2D.FILL_RADIAL
		mask.fill_from = Vector2(.5,.5)
		mask.fill_to = Vector2(1.,.5)
	return mask

static func dust_quad() -> QuadMesh:
	if plume: return plume
	plume = QuadMesh.new()
	plume.size = Vector2(3.5,2.1)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = radial()
	mat.albedo_color = Color(.78,.68,.51,.26)
	mat.vertex_color_use_as_albedo = true
	plume.material = mat
	return plume

func _ready():
	previous_position = global_position
	var lane: int = car.get_index()
	siren.name = "DirectionalSiren"
	siren.bus = &"SFX"
	siren.stream = AudioManager.pools.siren[0].stream
	siren.unit_size = 96.
	siren.max_distance = 300.
	siren.volume_db = -14.
	siren.max_db = -9.
	siren.pitch_scale = [1.,.93,.86][car.kind]
	siren.panning_strength = 1.7
	siren.position.y = 7.
	add_child(siren)
	next_call = (lane%4)*.33
	if DisplayServer.get_name()=="headless": return
	preload("res://scenes/fx/ground_contact.gd").attach(self,13.4,22.8,.9)
	for i in 2:
		var light := Decal.new()
		light.name = "LightPool%d"%i
		light.texture_albedo = radial()
		light.texture_emission = radial()
		light.modulate = RED if i==0 else BLUE
		light.albedo_mix = .35
		light.size = Vector3(16,1.6,23)
		light.position = Vector3(-4. if i==0 else 4.,.22,-1.4)
		light.cull_mask = preload("res://scenes/fx/ground_contact.gd").ROAD
		light.upper_fade = .02
		light.lower_fade = .02
		add_child(light)
		pools.append(light)
	var dust := ParticleProcessMaterial.new()
	dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.6,.15,.15)
	dust.direction = Vector3(0,.35,1)
	dust.initial_velocity_min = 1.
	dust.initial_velocity_max = 3.
	dust.gravity = Vector3(0,2,0)
	dust.scale_min = .68
	dust.scale_max = 1.52
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	dust.color_ramp = fade
	trail = GPUParticles3D.new()
	trail.name = "TyreDust"
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.position = Vector3(0,.55,6.7)
	trail.local_coords = false
	trail.visibility_aabb = AABB(Vector3(-26,-4,-26),Vector3(52,14,52))
	trail.fixed_fps = 24
	trail.lifetime = .68
	trail.amount = 30
	trail.draw_pass_1 = dust_quad()
	trail.process_material = dust
	trail.emitting = false
	add_child(trail)

static func pulses(t: float) -> Vector2:
	var x := fposmod(t,1.20)
	# Long single red, paired blue. Dark gaps separate the signals.
	return Vector2(1. if x<.43 else .02,1. if (x>.52 and x<.70) or (x>.81 and x<.99) else .02)

func _process(delta: float):
	age += delta
	if age>=next_call:
		if age<2. or car.position.distance_to(car.player.position)<140.:
			siren.play()
		next_call = age+7.5+car.get_index()*.47
	var phase := pulses(age+(car.get_index()%3)*.09)
	for i in car.beacons.size():
		var lamp = car.beacons[i]
		var power := phase[0 if lamp.emission.r>.9 else 1]
		lamp.emission_energy_multiplier = (1.1 if SettingsManager.options.reduce_flash else 5.6)*power
		lamp.albedo_color = lamp.emission*(.26+.74*power)
	for i in pools.size():
		pools[i].emission_energy = .12+phase[i]*1.15
		pools[i].visible = car.flight<=0
	if trail:
		var rolling := previous_position.distance_squared_to(global_position)>delta*delta*4.
		trail.emitting = rolling and car.flight<=0
	previous_position=global_position

func shutdown():
	siren.stop()
	if trail: trail.emitting = false
	for light in pools: light.hide()
	for lamp in car.beacons: lamp.emission_energy_multiplier = 0.
	set_process(false)
