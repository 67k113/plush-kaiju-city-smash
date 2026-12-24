extends SceneTree

func key(action,down):
	var event=InputMap.action_get_events(action)[0].duplicate()
	event.device=0
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _initialize():
	await process_frame
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var scene=load("res://scenes/main/game_root.tscn")
	for mode in ["hook","truck"]:
		var game=scene.instantiate()
		root.add_child(game)
		preload('res://tests/movie_clock.gd').attach(self,game,30.)
		var p=game.get_node("Kaiju")
		var rig=game.get_node("Rig")
		var hook=mode=="hook"
		if hook: p.position=Vector3(-37,.1,26)
		rig.rotation=Vector3(-.25,.21 if hook else .64,0)
		var action="gadget_rope" if hook else "attack_primary"
		var previous=Vector2.ZERO
		var max_error=0.
		for i in 212:
			if not hook and i==10:
				key("interact_grab",true)
				key("interact_grab",false)
			if i==21: key(action,true)
			if i>=36 and i<=90:
				var u=smoothstep(36.,90.,float(i))
				var offset=Vector2((.25 if hook else -.40)*u+.12*sin(u*TAU),(-.83 if hook else -.48)*u)
				var e=InputEventMouseMotion.new()
				e.screen_relative=(offset-previous)/.0021
				e.relative=e.screen_relative
				Input.parse_input_event(e)
				Input.flush_buffered_events()
				previous=offset
			if i==108:
				print("TEST ",mode," rotation ",rig.rotation," sight ",rig.sight.get("position")," error ",max_error)
				key(action,false)
			await RenderingServer.frame_post_draw
			if i>=37 and i<108:
				max_error=maxf(max_error,game.get_node("HUD").graphics.reticle.distance_to(root.get_visible_rect().size*.5))
				if not rig.scope.current or p.pivot.visible or not game.get_node("HUD").graphics.locked or max_error>.01:
					print("FAIL view")
					quit(1)
					return
			if (i<20 or i>110) and game.get_node("HUD").graphics.locked:
				print("FAIL passive reticle")
				quit(1)
				return
			if i in [110,121,132,147,165,190]:
				print("SHOT ",mode," ",i," mode ",rig.view_mode," eye ",rig.scope.global_position)
			if i in [119,134,148,162]:
				root.get_texture().get_image().save_jpg("res://.verify/"+mode+str(i)+".jpg",.96)
			if i==97: root.get_texture().get_image().save_jpg("res://.verify/"+mode+"17.jpg",.96)
			if (i==120 and not rig.tracking()) or (i==141 and rig.view_mode!=rig.View.IMPACT) or (i==209 and rig.scope.current):
				print("FAIL shot phase ",i," ",rig.view_mode)
				quit(1)
				return
		print("TEST ",mode," score ",game.get_node("Score").current_usd)
		game.free()
		await process_frame
	print("PASS hook and tanker centre ray")
	quit()
