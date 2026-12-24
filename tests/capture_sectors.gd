extends SceneTree
# --fixed-fps 24 --resolution 1024x576 --script tests/capture_sectors.gd
# Pass -- stills for selected 1080p frame exports instead.
const OUT = "res://.verify/sectors"
const PICKS = {6:"intact",23:"crack",40:"breach",73:"stable",122:"lean",165:"impact",184:"remnant"}
func _initialize():
	await process_frame
	var stills = OS.get_cmdline_user_args().has("stills")
	root.borderless = true
	root.size = Vector2i(1920,1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	preload("res://tests/movie_clock.gd").attach(self,game,24.)
	game.get_node("HUD").hide()
	game.get_node("Kaiju").hide()
	game.get_node("Rig").process_mode = Node.PROCESS_MODE_DISABLED
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var b
	for item in get_nodes_in_group("buildings"):
		if item.position==Vector3(-37,0,-39):
			b=item
	var near_view := Vector3(9,62,17)
	var wide_view := Vector3(62,78,42)
	var initial := Vector3(-37,49,-39)
	var high := Vector3(-37,64,-35)
	var low := Vector3(-37,28,-13)
	for i in range(-20,192):
		var zoom := smoothstep(47.,72.,i)
		var pan := smoothstep(103.,136.,i)
		camera.position = near_view.lerp(wide_view,zoom)
		camera.fov = lerpf(43.,64.,zoom)
		camera.look_at(initial.lerp(high,zoom).lerp(low,pan))
		if i in [12,31,75,85]:
			b.punch(b.position+Vector3(9 if i<75 else -10,49,18),120 if i in [12,75] else 260,Vector3.FORWARD)
		await RenderingServer.frame_post_draw
		if i<0:
			continue
		var result = OK
		if stills:
			if PICKS.has(i):
				result=root.get_texture().get_image().save_png(OUT+"/"+PICKS[i]+".png")
		else:
			if OS.get_cmdline_user_args().has("movie"): continue
			result=root.get_texture().get_image().save_jpg(OUT+"/%03d.jpg"%i,.9)
		if result!=OK:
			quit(1)
			return
	var success = b.remaining()==6 and b.scored_usd==8447500 and get_nodes_in_group("upper_towers").is_empty()
	print("PASS sheared tower, intact base" if success else "FAIL end state")
	game.free()
	await process_frame
	quit(0 if success else 1)
