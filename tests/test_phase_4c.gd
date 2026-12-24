extends "res://tests/runner.gd"

func _initialize():
	run(["city"])

func city():
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await process_frame
	var p = game.get_node("Kaiju")
	var ui = game.get_node("HUD")
	var env = game.get_node("World").environment
	var sun = game.get_node("Sun")
	var probe = game.get_node("CityReflection")
	check(env.sky.sky_material is PanoramaSkyMaterial and env.sky.sky_material.panorama!=null and env.fog_enabled and env.fog_height_density>0 and env.ssao_enabled and not env.sdfgi_enabled,"HDRI, contact occlusion and height fog")
	check(get_nodes_in_group("reflection_grid").size()==9 and get_nodes_in_group("reflection_grid").all(func(probe):return probe.update_mode==ReflectionProbe.UPDATE_ONCE and probe.cull_mask==2),"3x3 static probes")
	check(sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and sun.directional_shadow_max_distance==380,"PSSM")
	check(probe.update_mode==ReflectionProbe.UPDATE_ONCE and probe.cull_mask==2,"static skyline probe")
	for b in get_nodes_in_group("buildings"):
		var shell = b.cells[0].skin
		var found = false
		for i in shell.mesh.get_surface_count():
			var mat = shell.material_override
			if mat is ShaderMaterial and mat.shader==load("res://shaders/glass_facade.gdshader"):
				found = true
		check(found,"window shader "+str(b.position))
	check(p.fleece.shader==load("res://shaders/plush_rim_fuzz.gdshader"),"fleece")
	p.hurt(751)
	await process_frame
	check(is_equal_approx(p.fleece.get_shader_parameter("dirt_scorch_amount"),0.751),"PV-07 smoke")
	check(ui.hp_bar.color==Color("ff615e"),"PV-07 red warning")
	p.hp = 1000
	check(p.fleece.get_shader_parameter("dirt_scorch_amount")==0.0,"clean on heal")
	game.set_pause(true)
	check(ui.resume.has_focus(),"pause focus")
	ui.slider.value = 0
	game.set_pause(false)
	var feedback = root.get_node("HitFeedback")
	feedback.trauma = 1
	var rig = game.get_node("Rig")
	rig._process(0)
	var cam = rig.get_node("Arm/Camera")
	var actual = cam.global_transform
	var blocker
	for b in get_nodes_in_group("buildings"):
		if b.position==Vector3(37,0,-34):
			blocker = b
	cam.global_position = Vector3(37,38,-66)
	cam.h_offset = 0
	rig.clear_sightline()
	var facade = blocker.cells[0].skin
	check(facade.transparency>0.85 and blocker.cells[0].body.visible and blocker.cells[0].body.collision_layer==4,"PV-06 foreground faded without physics change")
	cam.global_transform = actual
	rig._process(0)
	check(facade.layers==1 and facade.transparency<0.91,"PV-06 foreground restored")
	p.position = Vector3(37,0,-12)
	p.diving = true
	p.animate(0.25,0)
	var head = p.pivot.to_global(Vector3.UP*51)
	check(head.z>=-22,"PV-06 flip head remains outside facade")
	p.position = Vector3(37,0,3)
	p.diving = false
	var steady = cam.h_offset
	for i in 5:
		rig._process(0)
		check(cam.h_offset==steady and cam.v_offset==0,"PV-09 zero shake")
	feedback.hitstop(0.05,1)
	game.get_node("Score").add(50000)
	check(ui.gain.text.contains("50,000") and feedback.deadline>0,"PV-09 feedback retained")
	ui.slider.value = 100
	for i in 3:
		var truck = game.get_node("Security").spawn(i,Vector3(50+i*12,0,80))
		check(truck.beacons.size()==2,"PV-06 warning lights")
	for i in 19:
		game.get_node("Score").security_kill()
	await process_frame
	check(ui.cap.visible,"PV-09 police cap")
	check(load("res://scripts/core/mesh_factory.gd").fallbacks==0,"SC-05 no fallback")
	await create_timer(0.18,true,false,true).timeout
	game.free()
	return true
