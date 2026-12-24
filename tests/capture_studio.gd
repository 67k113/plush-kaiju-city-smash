extends SceneTree
func _initialize():
	await process_frame
	var studio=load("res://scenes/ui/studio_backdrop.gd").new()
	root.add_child(studio)
	var title=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	var stack=load("res://scenes/ui/ui_screen_stack.gd").new()
	root.add_child(stack)
	stack.push_screen(title,title.primary)
	for i in 48: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.verify/studio.png")
	title.free()
	studio.free()
	quit()
