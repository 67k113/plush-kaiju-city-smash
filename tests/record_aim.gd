extends SceneTree

func _initialize():
	await process_frame
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	for i in 196:
		if i<45: rig.rotation.y=lerpf(.32,1.31,smoothstep(4.,41.,i))
		if i==46: p.grab_pending=true
		if i==49: p.buffer.push("attack_primary")
		if i>=50 and i<130:
			rig.rotation.y=1.31
			rig.rotation.x=lerpf(-.34,.09,smoothstep(63.,108.,i))
		if i==130: p.release_pending=true
		await RenderingServer.frame_post_draw
	print("TEST released ",not p.held," score ",game.get_node("Score").current_usd)
	game.free()
	await process_frame
	quit()
