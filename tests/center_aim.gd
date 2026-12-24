extends "res://tests/runner.gd"

func _initialize():
	run(["center"])

func key(action,down):
	var e=InputMap.action_get_events(action)[0].duplicate()
	e.device=0
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func center():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var p=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	var hud=game.get_node("HUD")
	await physics_frame
	key("gadget_rope",true)
	for i in 32: await physics_frame
	await process_frame
	check(rig.scope.current and not p.pivot.visible,"clear hook sight")
	rig.rotation=Vector3(1.,0.,0.)
	for i in 3: await physics_frame
	key("gadget_rope",false)
	for i in 40: await physics_frame
	check(not p.rope.active and p.rope.charges==2 and p.pivot.visible,"miss cancels")
	key("interact_grab",true)
	key("interact_grab",false)
	for i in 3: await physics_frame
	key("attack_primary",true)
	for i in 12: await physics_frame
	check(p.aiming and not p.held.visual.visible and not p.pivot.visible,"clear tank sight")
	game.set_pause(true)
	check(not rig.scope.current and p.pivot.visible and p.held.visual.visible,"pause exits sight")
	game.set_pause(false)
	key("attack_primary",false)
	p.drop_tank()
	p.position=Vector3(-37,.1,8)
	rig.rotation=Vector3(.76,.02,0.)
	key("gadget_rope",true)
	for i in 32: await physics_frame
	await process_frame
	await process_frame
	var point=get_root().get_visible_rect().size*.5
	var hit=rig.trace_center()
	check(not hit.is_empty() and p.rope.valid_hit(hit),"high target")
	if hit.is_empty(): return false
	check(hud.graphics.reticle.distance_to(point)<.01,"fixed crosshair")
	check(rig.scope.unproject_position(hit.position).distance_to(point)<.05,"screen ray")
	var tower=hit.collider.get_parent()
	var sector=hit.collider.get_meta("cell")
	var hp=tower.hp[sector]
	key("gadget_rope",false)
	for i in 2: await physics_frame
	check(p.rope.anchor.distance_to(hit.position)<.01 and p.rope.selected_cell==sector,"latched exact wall")
	for i in 55: await physics_frame
	print("TEST wall ",hit.position," sector ",sector," hp ",hp," -> ",tower.hp[sector])
	check(tower.hp[sector]==hp-220,"damage at sight")
	game.free()
	return true
