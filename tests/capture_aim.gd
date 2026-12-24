extends "res://tests/runner.gd"

func _initialize():
	run(["preview"])

func shot(title):
	for i in 16: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.verify/"+title+".jpg",.95)

func preview():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	var hud=game.get_node("HUD")
	await shot("hook15")
	p.ball.stocked=true
	await shot("ball15")
	p.ball.stocked=false
	check(not hud.marker.visible and not hud.distance_text.visible,"no passive reticle")
	p.grab_pending=true
	await physics_frame
	await physics_frame
	p.buffer.push("attack_primary")
	await shot("tank15")
	var tank=p.held
	check(tank and p.aiming and tank.will_hit,"starter prediction")
	print("TEST initial ",tank.contact," ",tank.route.size())
	rig.rotation.y=1.31
	rig.rotation.x=-.18
	await shot("arc15")
	var low=tank.route[1].y
	rig.rotation.x=.09
	await shot("high15")
	print("TEST long ",tank.contact," surface ",tank.route[-1])
	check(tank.route[1].y>low,"pitch")
	rig.rotation.y=0.
	rig.rotation.x=-.34
	await shot("impact15")
	var target=tank.contact
	var result=[]
	var bus=root.get_node("EventBus")
	bus.effect.connect(func(kind,pos):
		if kind=="fire": result.append(pos-Vector3.UP*6))
	p.release_pending=true
	for i in 35: await physics_frame
	print("TEST prediction ",target," actual ",result)
	check(result.size()>0 and result[0].distance_to(target)<.3,"predicted impact")
	game.free()
	return true
