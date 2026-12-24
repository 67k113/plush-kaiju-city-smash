extends "res://scenes/main/cbd_arena.gd"

var camera=Camera3D.new()
var hero
var sun=DirectionalLight3D.new()
var world=WorldEnvironment.new()
var elapsed:=0.
var eye:=Vector3(96,40,0)

func _ready():
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ShaderMaterial.new()
	sky.shader=preload("res://shaders/sunset.gdshader")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe3d0")
	env.ambient_light_energy=.76
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.glow_enabled=true
	env.glow_intensity=.34
	env.fog_enabled=true
	env.fog_density=.00135
	env.fog_light_color=Color("efa983")
	env.fog_light_energy=.73
	env.fog_sky_affect=.0
	env.ssao_enabled=true
	env.ssao_radius=3
	env.ssao_intensity=2.1
	world.environment=env
	add_child(world)
	sun.rotation=Vector3(-.42,-.80,0)
	sun.light_color=Color("ffd8a7")
	sun.light_energy=2.65
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=245.
	add_child(sun)
	var soft=DirectionalLight3D.new()
	soft.rotation=Vector3(-.5,1.12,0)
	soft.light_energy=.72
	soft.light_color=Color("fff4e4")
	add_child(soft)
	var details=preload("res://scenes/fx/cbd_details.gd").new()
	var street=MeshFactory.box(self,Vector3(950,1,950),Vector3.DOWN*.52,Color.WHITE)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/street.gdshader")
	preload("res://scenes/fx/surface_library.gd").attach(mat,["asphalt","concrete"])
	mat.set_shader_parameter("asphalt",Color("464c56"))
	street.material_override=mat
	street.layers|=8
	for i in range(-6,7):
		for j in 3:
			var height=29.+posmod(i*33+j*15,81)+j*24
			if i>=-4 and i<=-1: height*=.42
			var base=Vector3(-124.-j*86,0,i*37.+(j%2)*22)
			skyline_block(base,23.+posmod(i*17+31*j,12),height,details)
	for side in [-1,1]:
		for i in 7:
			var at=Vector3(45-i*42,0,side*(77+(i%2)*23))
			skyline_block(at,27+i,34.+posmod(43*i,63),details)
	details.flush(self,2)
	details.street_life(self)
	var trees=preload("res://scenes/fx/avenue_trees.gd").new()
	for i in 16: trees.plant(Vector3(-30-i*6.,0,-15 if i%2 else 15),1.)
	trees.install(self)
	hero=preload("res://scenes/kaiju/plush_kaiju.tscn").instantiate()
	hero.position=Vector3(0,0,-30)
	hero.rotation.y=-2.27
	add_child(hero)
	hero.set_physics_process(false)
	hero.set_process_input(false)
	hero.finished=true
	hero.collision_layer=0
	hero.collision_mask=0
	camera.fov=51.
	camera.far=1200.
	add_child(camera)
	camera.make_current()
	_process(0.)

func _process(delta):
	elapsed+=delta
	# The 1920-wide menu plate stays centered on wider monitors.
	hero.position.z=-31.
	hero.rotation.y=-2.27+.062*sin(elapsed*1.12)
	hero.pivot.rotation.z=.024*sin(elapsed*2.618)
	camera.position=eye+Vector3(sin(elapsed*.46)*1.75,cos(elapsed*.44)*.95,sin(elapsed*.33)*2.4)
	camera.look_at(Vector3(0,35.,1.))
