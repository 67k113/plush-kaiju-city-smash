extends Node3D

const COUNTS = {glass=84,paper=35,dust=34,fire=36,cotton=18}
const COLORS = {glass="84daff",paper="fffbed",dust="beab96",fire="ff6414",cotton="fffdf9"}
const LIFE = {glass=1.55,paper=2.4,dust=1.8,fire=0.75,cotton=0.7}
var pools := {}
var next := {}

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

func burst(kind,at):
	var fx = pools[kind][next[kind]]
	next[kind] = (next[kind]+1)%pools[kind].size()
	fx.global_position = at
	fx.restart()
	if kind=="glass":
		burst("paper",at)
	elif kind=="fire":
		burst("dust",at)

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
	motion.gravity = Vector3.DOWN*{glass=65,paper=22,dust=-3,fire=-6,cotton=27}[kind]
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
	if kind in ["glass","paper"]:
		motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		motion.emission_box_extents = Vector3(15,12,15)
		var shard = BoxMesh.new()
		shard.size = Vector3(0.65,2.6,0.14) if kind=="glass" else Vector3(1.3,1.8,0.05)
		fx.draw_pass_1 = shard
		motion.particle_flag_rotate_y = true
	else:
		var sprite = QuadMesh.new()
		sprite.size = Vector2.ONE*{cotton=8,fire=31,dust=24}[kind]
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
		if kind=="fire":
			mat.render_priority = 1
			mask.gradient.colors = PackedColorArray([Color("fff8ba"),Color("ff9d26"),Color(1,0.3,0.04,0)])
			mask.gradient.offsets = PackedFloat32Array([0,0.38,1])
			mat.emission_enabled = true
			mat.emission = Color("ff6e0b")
			mat.emission_energy_multiplier = 3
		elif kind=="dust":
			mat.albedo_color.a = 0.42
	fx.draw_pass_1.material = mat
	return fx
