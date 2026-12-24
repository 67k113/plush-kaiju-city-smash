extends Node3D

const Ring=preload("res://scenes/fx/signal_ring.gd")
var geysers := []
var plumes := []
var sprays := []
var spray_cursor := 0
var fire_cursor := 0
var last_geyser := Vector3.ZERO

func _ready():
	var pool = get_parent().effects
	for i in 4:
		var components=[]
		for kind in ["fire","soot"]:
			var column = pool.emitter(kind)
			var smoke = kind=="soot"
			column.amount=14 if smoke else 18
			column.lifetime=3.86 if smoke else 1.32
			column.draw_pass_1.size=Vector2(34.,36.) if smoke else Vector2(24.,26.)
			var motion=column.process_material
			motion.spread=27. if smoke else 26.
			if smoke:
				column.explosiveness=.92
				motion.scale_min=.97
				motion.scale_max=1.54
				column.draw_pass_1.material.set_shader_parameter("refinery_smoke",true)
			motion.emission_sphere_radius=9.5
			motion.initial_velocity_min=20. if smoke else 19.
			motion.initial_velocity_max=29. if smoke else 33.
			motion.gravity=Vector3(4,1,-.6) if smoke else Vector3.UP*4.
			add_child(column)
			components.append(column)
		var flash=OmniLight3D.new()
		flash.light_color=Color("ff8938")
		flash.shadow_enabled=false
		flash.light_energy=0
		flash.omni_range=92
		add_child(flash)
		components.append(flash)
		plumes.append(components)
		geysers.append(geyser())
		sprays.append(mist())
	SettingsManager.changed.connect(refresh_flash)
	if DisplayServer.get_name()!="headless":
		# Create the particle variants invisibly during the harbor load.
		# Subsequent bursts reuse them, including on a first visit.
		var warm=[geysers[0],sprays[0],plumes[0][0],plumes[0][1]]
		for kind in ["fire","soot","ember","grit","glass","paper","dust"]:
			warm.append(pool.pools[kind][0])
		for fx in warm:
			fx.amount_ratio=0.
			fx.restart()

func refresh_flash():
	for burst_group in plumes: burst_group[2].visible=not SettingsManager.options.reduce_flash

func geyser():
	var water=GPUParticles3D.new()
	water.emitting=false
	water.amount=340
	water.one_shot=true
	water.lifetime=1.72
	water.explosiveness=.89
	water.visibility_aabb=AABB(Vector3(-42,-10,-42),Vector3(84,55,84))
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.local_coords=true
	var motion=ParticleProcessMaterial.new()
	motion.direction=Vector3.UP
	motion.spread=27
	motion.initial_velocity_min=23
	motion.initial_velocity_max=76
	motion.gravity=Vector3.DOWN*91.
	motion.scale_min=.34
	motion.scale_max=1.35
	motion.particle_flag_align_y=true
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius=3
	var fade=GradientTexture1D.new()
	fade.gradient=Gradient.new()
	fade.gradient.colors=PackedColorArray([Color("b5eeffdd"),Color("ecffffff"),Color("cbeeff00")])
	fade.gradient.offsets=PackedFloat32Array([0,.36,1])
	motion.color_ramp=fade
	var droplets=SphereMesh.new()
	droplets.radius=.18
	droplets.height=1.54
	droplets.rings=3
	droplets.radial_segments=6
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	droplets.material=mat
	water.draw_pass_1=droplets
	water.process_material=motion
	add_child(water)
	return water

func mist():
	var mist_cloud=GPUParticles3D.new()
	mist_cloud.emitting=false
	mist_cloud.amount=54
	mist_cloud.lifetime=1.8
	mist_cloud.fixed_fps=60
	mist_cloud.one_shot=true
	mist_cloud.explosiveness=.77
	mist_cloud.visibility_aabb=AABB(Vector3(-35,-10,-35),Vector3(70,53,70))
	mist_cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist_cloud.local_coords=true
	var motion=ParticleProcessMaterial.new()
	motion.direction=Vector3.UP
	motion.spread=16
	motion.initial_velocity_min=12.
	motion.initial_velocity_max=58.
	motion.gravity=Vector3.DOWN*61.
	motion.angle_min=-21.
	motion.angle_max=21.
	motion.scale_min=.46
	motion.scale_max=1.36
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius=3.6
	mist_cloud.process_material=motion
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/bay_spray.gdshader")
	mat.set_shader_parameter("texture_noise",preload("res://scenes/fx/effect_pool.gd").eddies)
	var sprite=QuadMesh.new()
	sprite.size=Vector2(8.,15.)
	sprite.material=mat
	mist_cloud.draw_pass_1=sprite
	add_child(mist_cloud)
	return mist_cloud

func splash(point:Vector3,large:bool):
	var water=geysers[spray_cursor]
	var spray=sprays[spray_cursor]
	spray_cursor=(spray_cursor+1)%geysers.size()
	water.position=Vector3(maxf(194.,point.x),-2.,point.z)
	water.scale=Vector3.ONE*(1. if large else .34)
	if large: last_geyser=water.position
	water.amount_ratio=1.
	water.restart()
	spray.position=water.position
	spray.scale=water.scale
	spray.amount_ratio=1.
	spray.restart()
	var foam=Ring.make(self,5.,Color("c6eff4"))
	foam.set_process(false)
	foam.position=water.position
	foam.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var t=foam.create_tween()
	t.tween_property(foam,"scale",Vector3(4,.5,4) if large else Vector3(2,.3,2),.87)
	t.parallel().tween_property(foam.material_override,"albedo_color:a",0.,.88)
	t.tween_callback(foam.queue_free)
	AudioManager.jingle("splash",-5. if large else -15.)

func burst(point,large):
	var effect = plumes[fire_cursor]
	fire_cursor=(fire_cursor+1)%plumes.size()
	EventBus.effect.emit("fire",point+Vector3.UP*4.)
	if large:
		for i in 2:
			effect[i].position=point+Vector3.UP*(13.+13.*i)
			effect[i].amount_ratio=1.
			effect[i].restart()
		AudioManager.jingle("blast")
	var flash=effect[2]
	flash.position=point+Vector3.UP*(14. if large else 7.)
	flash.light_energy=0. if SettingsManager.options.reduce_flash else (22. if large else 8.)
	var t=flash.create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(flash,"light_energy",0.,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var mark=MeshFactory.box(self,Vector3(26 if large else 19,.065,26 if large else 15),point+Vector3.UP*.08,Color("363331"),true)
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
