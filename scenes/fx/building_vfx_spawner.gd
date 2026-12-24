extends Node3D

const COUNTS = [[250,80,40,24],[900,320,80,65]]
var pools := [[],[]]
var cursors := [0,0]
var marks := []
var mark_index := 0
static var warmed_up := false
var flash := OmniLight3D.new()
static var smoke_mask: ImageTexture
static var smoke_normal: ImageTexture
static var soot: ImageTexture

static func build_maps():
	if soot:
		return
	var noise := FastNoiseLite.new()
	noise.seed=1827
	noise.frequency=.046
	noise.fractal_octaves=5
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var alpha = Image.create(96,96,false,Image.FORMAT_RGBA8)
	var normal = Image.create(96,96,false,Image.FORMAT_RGBA8)
	var imprint = Image.create(96,96,false,Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 476
	for x in 96:
		for y in 96:
			var p := (Vector2(x,y)-Vector2(48,48))/48.
			var z := sqrt(maxf(0.,1.-p.length_squared()))
			var n := .077*sin(p.x*15.+sin(p.y*9.))+.058*sin(p.y*16.+cos(p.x*17.))
			var plume := noise.get_noise_2d(x,y)
			n+=plume*.22
			var density := (1.-smoothstep(.03,1.,p.length()+n))*clampf(.78+.66*plume,.08,1.)
			normal.set_pixel(x,y,Color(.5+.43*p.x,.5-.43*p.y,.5+z*.5))
			alpha.set_pixel(x,y,Color(.83+n,.81+n,.76+n,density))
			var c := .11+rng.randf()*.15
			if rng.randf()<.037:
				c = .68
			imprint.set_pixel(x,y,Color(c,c,c+.012,density*.86))
	smoke_mask = ImageTexture.create_from_image(alpha)
	smoke_normal = ImageTexture.create_from_image(normal)
	soot = ImageTexture.create_from_image(imprint)

func _ready():
	build_maps()
	add_to_group("building_effects")
	var plane := GPUParticlesCollisionBox3D.new()
	plane.size = Vector3(500,2,500)
	plane.position.y = -1
	add_child(plane)
	for group in 2:
		for i in (4 if group else 10):
			var row := []
			for kind in 4:
				var emitter = build(kind,group)
				add_child(emitter)
				row.append(emitter)
			pools[group].append(row)
	for i in 20:
		var decal := Decal.new()
		decal.texture_albedo = soot
		decal.hide()
		add_child(decal)
		marks.append(decal)
	flash.shadow_enabled = false
	flash.omni_range = 65
	flash.light_color = Color("ff8d46")
	flash.light_energy = 0
	add_child(flash)
	SettingsManager.changed.connect(func():
		flash.visible=not SettingsManager.options.reduce_flash)
	EventBus.building_burst.connect(burst)
	EventBus.effect.connect(fire)
	if not warmed_up and DisplayServer.get_name()!="headless":
		warmed_up=true
		prime_destruction()

func prime_destruction():
	# Compile each particle variant before the first visible hit. With zero
	# emission this uses the existing pool, without sound, dust or scoring.
	for group in pools:
		for emitter in group[0]:
			emitter.amount_ratio=0.
			emitter.restart()
	# The ballistic shader is normally instantiated on the first breach.
	# At age 4 the grit has zero size, so this first draw is invisible.
	var spall = preload("res://scenes/fx/spall.gd")
	spall.prepare()
	var grit := MeshInstance3D.new()
	grit.mesh=spall.types[false]
	grit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grit.extra_cull_margin=90.
	add_child(grit)
	grit.set_instance_shader_parameter("age",4.)
	RenderingServer.frame_post_draw.connect(grit.queue_free,CONNECT_ONE_SHOT)

func fire(kind,at):
	if kind=="fire" and not SettingsManager.options.reduce_flash:
		flash.global_position = at
		flash.light_energy = 14.
		create_tween().set_ignore_time_scale(true).tween_property(flash,"light_energy",0.,.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func build(kind,group):
	var fx := GPUParticles3D.new()
	fx.emitting = false
	fx.one_shot = true
	fx.amount = COUNTS[group][kind]
	fx.lifetime = [1.85,2.1,3.8,2.85][kind]
	fx.explosiveness = .91
	fx.visibility_aabb = AABB(Vector3.ONE*-160,Vector3.ONE*320)
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	fx.process_material = p
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.direction = Vector3.UP
	p.spread = 87.
	p.initial_velocity_min = [5,7,4,4][kind]
	p.initial_velocity_max = [32,24,22,14][kind]
	p.gravity = Vector3.DOWN*[31.,39.,1.8,-2.][kind]
	p.angular_velocity_min = 360 if kind==0 else -160
	p.angular_velocity_max = 900 if kind==0 else 160
	p.particle_flag_rotate_y = true
	p.scale_min = .36
	p.scale_max = 1.42
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(["badeeb","746857","fffcee","c2bcb1"][kind])
	var mesh: PrimitiveMesh
	if kind==1:
		p.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
		p.collision_bounce = .35
		p.collision_friction = .70
		mesh = BoxMesh.new()
		mesh.size = Vector3(.43,.29,.54)
	else:
		mesh = QuadMesh.new()
		if kind==0:
			mesh.size = Vector2(.32,.77)
			m.roughness = .04
			m.metallic = .25
		elif kind==2:
			mesh.size = Vector2(.36,.53)
			p.damping_min = 6.
			p.damping_max = 6.
			p.turbulence_enabled = true
		else:
			mesh.size = Vector2.ONE*(43 if group else 14)
			p.turbulence_enabled=true
			p.turbulence_noise_strength=1.85
			p.turbulence_noise_scale=5.
			p.gravity=Vector3(.64,1.28,-.32)
			p.damping_min=2.3
			p.damping_max=4.1
			var growth=CurveTexture.new()
			growth.curve=Curve.new()
			growth.curve.add_point(Vector2(0.,.45))
			growth.curve.add_point(Vector2(.24,.76))
			growth.curve.add_point(Vector2(1.,1.))
			p.scale_curve=growth
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_texture = smoke_mask
			m.normal_enabled = true
			m.normal_texture = smoke_normal
			m.proximity_fade_enabled = true
			m.proximity_fade_distance = 2.
			m.backlight_enabled = true
			m.backlight = Color("ffd699")*.57
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
			m.vertex_color_use_as_albedo = true
			p.particle_flag_rotate_y = false
			var ramp = GradientTexture1D.new()
			ramp.gradient = Gradient.new()
			var opacity = .94 if group else .44
			ramp.gradient.colors = PackedColorArray([Color(.49,.45,.41,.18),Color(.73,.69,.64,opacity),Color(1.,.96,.89,opacity*.69),Color(1,1,1,0)])
			ramp.gradient.offsets = PackedFloat32Array([0,.075,.41,1])
			p.color_ramp = ramp
	mesh.material = m
	fx.draw_pass_1 = mesh
	return fx

func burst(at: Vector3, direction: Vector3, extent: float, landing: bool):
	var group := int(landing)
	var row = pools[group][cursors[group]]
	cursors[group] = (cursors[group]+1)%pools[group].size()
	var angle := atan2(direction.x,direction.z)
	for kind in 4:
		if extent<=0 and kind>0:
			break
		var fx = row[kind]
		fx.global_position = at+Vector3.UP*((6. if kind==3 else 1.65) if landing else 0.)
		fx.rotation.y = angle
		var p = fx.process_material
		p.emission_box_extents = Vector3(25 if kind==3 else 20,4.6 if kind==3 else .96,extent*.54) if landing else Vector3.ONE*maxf(.5,extent*.54)
		if not landing:
			p.direction = (direction+Vector3.UP*.29).normalized()
		fx.amount_ratio = .09 if extent<=0 else 1.
		fx.restart()
	AudioManager.cue("glass")
	if landing:
		AudioManager.cue("thud")
		var mark = marks[mark_index]
		mark_index = (mark_index+1)%marks.size()
		mark.global_position = at
		mark.size = Vector3(27.,1.4,extent+11.)
		mark.rotation.y = angle
		mark.show()
	elif extent>0:
		AudioManager.cue("concrete")
