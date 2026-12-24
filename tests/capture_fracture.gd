extends SceneTree

# Run with --fixed-fps 24 --resolution 1920x1080 -s tests/capture_fracture.gd
# Input-independent replay for inspecting the Jolt simulation in a fixed view.
const DIR = "res://.verify/rupture"
func _initialize():
	await process_frame
	root.borderless=true
	root.size=Vector2i(1920,1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	game.get_node("HUD").hide()
	game.get_node("Kaiju").hide()
	game.get_node("Rig").process_mode = Node.PROCESS_MODE_DISABLED
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.position = Vector3(2,27,30)
	camera.look_at(Vector3(37,19,-35))
	camera.fov = 48
	var shop
	for b in get_nodes_in_group("buildings"):
		if b.position==Vector3(37,0,-34):
			shop = b
	for i in 14:
		await RenderingServer.frame_post_draw
	for i in 120:
		if i==12:
			shop.punch(Vector3(37,21,-22),260,Vector3(.5,0,-1))
		await RenderingServer.frame_post_draw
		var image = root.get_texture().get_image()
		if i in [18,45,54]:
			image.save_png(DIR+"/shop%d.png"%i)
		var err = image.save_jpg(DIR+"/%03d.jpg"%i,.962)
		if err!=OK:
			quit(1)
			return
	var done := not is_instance_valid(shop) and get_nodes_in_group("upper_towers").is_empty()
	print("PASS recorded 120 frames" if done else "FAIL rubble did not settle")
	game.queue_free()
	await process_frame
	quit(0 if done else 1)

