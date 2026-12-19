extends "res://tests/runner.gd"

func _initialize():
	run(["scene", "bindings"])

func scene():
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	await process_frame
	var cameras = game.find_children("*","Camera3D",true,false)
	check(cameras.filter(func(c): return c.current).size()==1,"camera")
	check(game.find_children("*","DirectionalLight3D",true,false).size()==1,"sun")
	var env = game.find_children("*","WorldEnvironment",true,false)
	check(env.size()==1 and env[0].environment.tonemap_mode==Environment.TONE_MAPPER_AGX,"AgX")
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="forward_plus","renderer")
	check(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics","Jolt")
	var floor_shape = game.get_node("CBD/Ground/Shape").shape
	check(floor_shape is BoxShape3D and floor_shape.size==Vector3(500,2,500),"ground")
	for c in game.find_children("*","CollisionShape3D",true,false):
		check(not c.shape is WorldBoundaryShape3D,"finite")
	game.free()
	return true

func bindings():
	var seen = {}
	for a in InputMap.get_actions():
		if not ProjectSettings.has_setting("input/"+a) or a.begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				check(e.keycode==0 and e.physical_keycode not in [0,KEY_SHIFT],a)
			var key = e.as_text()
			check(not seen.has(key),key)
			seen[key] = a
	check(seen.size()>=28,"input count")
	return true
