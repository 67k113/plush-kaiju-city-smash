extends Node3D

const COUNTS = {grit=14,glass=84,paper=35,dust=34,fire=18,soot=16,ember=92,cotton=18}
const COLORS = {grit="af9b85",glass="84daff",paper="fffbed",dust="beab96",fire="ff6414",soot="4b4641",ember="ffb656",cotton="fffdf9"}
const LIFE = {grit=.56,glass=1.55,paper=2.4,dust=1.8,fire=.69,soot=1.87,ember=1.12,cotton=0.7}
var pools := {}
var hot_materials := []
var next := {}
static var eddies: ImageTexture

func _ready():
	add_to_group("effects")
	for kind in COUNTS:
		var source = emitter(kind)
		pools[kind] = []
		next[kind] = 0
		for i in 4:
			var fx = source if i==0 else source.duplicate()
			add_child(fx)
			pools[kind].append(fx)
	EventBus.effect.connect(burst)
	SettingsManager.changed.connect(refresh_flash)

func burst(kind,at):
	var fx = pools[kind][next[kind]]
	next[kind] = (next[kind]+1)%pools[kind].size()
	fx.global_position = at
	fx.amount_ratio = 1.
	fx.restart()
	if kind=="glass":
		burst("paper",at)
	elif kind=="fire":
		burst("soot",at+Vector3.UP*.7)
		burst("ember",at)

func emitter(kind):
	var fx = GPUParticles3D.new()
	fx.emitting = false
	fx.one_shot = true
	fx.amount = COUNTS[kind]
	fx.lifetime = LIFE[kind]
	fx.explosiveness = 0.92
	fx.visibility_aabb = AABB(Vector3.ONE*-108,Vector3.ONE*216)
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion = ParticleProcessMaterial.new()
	fx.process_material = motion
	motion.direction = Vector3.UP
	motion.spread = 88
	motion.initial_velocity_min = 9
	motion.initial_velocity_max = 33
	motion.angular_velocity_min = -320
	motion.angular_velocity_max = 320
	motion.gravity = Vector3.DOWN*{grit=19,glass=65,paper=22,dust=-3,fire=-11,soot=-5,ember=53,cotton=27}[kind]
	motion.scale_min = 0.45
	motion.scale_max = 1.15
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(COLORS[kind])
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fade = GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	fade.gradient.offsets = PackedFloat32Array([0,0.4,1])
	motion.color_ramp = fade
	if kind in ["fire","soot"]:
		fuel_plume(fx,motion,kind=="soot")
		return fx
	if kind=="ember":
		var spark=BoxMesh.new()
		spark.size=Vector3(.115,1.57,.115)
		fx.draw_pass_1=spark
		motion.particle_flag_align_y=true
		motion.initial_velocity_min=18.
		motion.initial_velocity_max=57.
		motion.damping_min=4.
		motion.damping_max=17.
		motion.angular_velocity_min=0.
		motion.angular_velocity_max=0.
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled=true
		mat.emission=Color("ff8332")
		mat.emission_energy_multiplier=4.5
		mat.render_priority=2
	elif kind in ["glass","paper"]:
		motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		motion.emission_box_extents = Vector3(15,12,15)
		var shard = BoxMesh.new()
		shard.size = Vector3(.26,.78,.044) if kind=="glass" else Vector3(.41,.52,.023)
		fx.draw_pass_1 = shard
		motion.particle_flag_rotate_y = true
	else:
		var sprite = QuadMesh.new()
		sprite.size = Vector2.ONE*{grit=4,cotton=8,dust=24}[kind]
		fx.draw_pass_1 = sprite
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 2.5
		var mask = GradientTexture2D.new()
		mask.fill = GradientTexture2D.FILL_RADIAL
		mask.fill_from = Vector2(0.5,0.5)
		mask.fill_to = Vector2(1,0.5)
		mask.gradient = Gradient.new()
		mask.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		mat.albedo_texture = mask
		if kind=="grit":
			motion.initial_velocity_min = 3
			motion.initial_velocity_max = 13
			mat.albedo_color.a = .32
		elif kind=="dust":
			mat.albedo_color.a = .225
			motion.initial_velocity_min = 4
			motion.initial_velocity_max = 19
			motion.spread = 86
			motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			motion.emission_box_extents = Vector3(6,2,6)
			mask.gradient.colors = PackedColorArray([Color("d5cfbf"),Color(.79,.73,.68,.5),Color(.74,.73,.68,0)])
			mask.gradient.offsets = PackedFloat32Array([0,.39,1])
	fx.draw_pass_1.material = mat
	return fx

func fuel_plume(fx: GPUParticles3D, motion: ParticleProcessMaterial, smoke: bool):
	if not eddies and DisplayServer.get_name()!="headless":
		var noise:=FastNoiseLite.new()
		noise.seed=842
		noise.frequency=.071
		noise.fractal_octaves=5
		noise.fractal_gain=.58
		var image:=noise.get_seamless_image(192,192,false,false,.26)
		image.generate_mipmaps()
		eddies=ImageTexture.create_from_image(image)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/fuel_burst.gdshader")
	mat.set_shader_parameter("eddies",eddies)
	mat.set_shader_parameter("soot",smoke)
	if not smoke:
		mat.set_shader_parameter("reduced",SettingsManager.options.reduce_flash)
		hot_materials.append(mat)
	mat.render_priority=0 if smoke else 1
	var quad:=QuadMesh.new()
	quad.size=Vector2(21.,23.) if smoke else Vector2(15.,16.5)
	quad.material=mat
	fx.draw_pass_1=quad
	fx.fixed_fps=60
	fx.explosiveness=.75 if smoke else .93
	fx.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius=4.3 if smoke else 3.45
	motion.initial_velocity_min=6. if smoke else 9.
	motion.initial_velocity_max=13. if smoke else 25.
	motion.damping_min=1.1 if smoke else 8.
	motion.damping_max=2.7 if smoke else 13.
	motion.gravity=Vector3(1.64,5.,-.71) if smoke else Vector3.UP*11.
	motion.angle_min=-164.
	motion.angle_max=164.
	motion.angular_velocity_min=-53.
	motion.angular_velocity_max=53.
	motion.scale_min=.54
	motion.scale_max=1.25

func refresh_flash():
	for material in hot_materials: material.set_shader_parameter("reduced",SettingsManager.options.reduce_flash)
