extends SceneTree
# --fixed-fps 24 --resolution 1920x1080 --script tests/capture_cascade.gd
# PNG key frames and a 24 fps sequence share the same render.
var OUT = "res://.verify/cascade"
const PICKS = {6:"intact",22:"crack",39:"breach",55:"edge",73:"stable",114:"lean",128:"split",138:"cascade",149:"crush",164:"impact",186:"remnant"}
func _initialize():
	await process_frame
	var tight = OS.get_cmdline_user_args().has("wall")
	if tight:
		OUT="res://.verify/wall12"
	var falling := 0
	var impacts := 0
	var base := 0
	var street := 0
	var wall := 0
	var progressive := false
	root.borderless = true
	root.size = Vector2i(1920,1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var game = load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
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
	if tight:
		# Close-spaced test fixture. Keep the playable city layout unchanged.
		var neighbour=load("res://scenes/buildings/destructible_building.tscn").instantiate()
		neighbour.position=b.position+Vector3(0,0,46)
		game.get_node("CBD").add_child(neighbour)
	var near_view := Vector3(9,62,17)
	var wide_view := Vector3(56,76,46)
	var initial := Vector3(-37,49,-39)
	var high := Vector3(-37,70,-32)
	var low := Vector3(-37,26,-14)
	for i in range(-20,192):
		var zoom := smoothstep(56.,73.,i)
		var pan := smoothstep(107.,141.,i)
		camera.position = near_view.lerp(wide_view,zoom)
		camera.fov = lerpf(43.,64.,zoom)
		camera.look_at(initial.lerp(high,zoom).lerp(low,pan))
		if tight:
			camera.position=Vector3(44,84,-12)
			camera.fov=56.
			camera.look_at(Vector3(-37,76,-16).lerp(Vector3(-37,35,-16),pan))
		if i in [12,31,75,85]:
			b.punch(b.position+Vector3(9 if i<75 else -10,49,18),120 if i in [12,75] else 260,Vector3.FORWARD)
		await RenderingServer.frame_post_draw
		var a = get_first_node_in_group("upper_towers")
		if a:
			falling = maxi(falling,a.breakup.released)
			base=a.breakup.base_hits
			wall=a.breakup.wall_hits
			street=a.breakup.ground_hits
			impacts = maxi(impacts,a.breakup.impacts)
			if falling>0 and falling<a.breakup.pieces.size():
				progressive=true
		if i<0:
			continue
		var image=root.get_texture().get_image()
		if PICKS.has(i):
			print("TEST ",PICKS[i]," frame ",i," released ",falling," secondary_breaks ",impacts)
			if image.save_png(OUT+"/"+PICKS[i]+".png")!=OK:
				quit(1)
				return
		if image.save_jpg(OUT+"/%03d.jpg"%i,.963)!=OK:
			quit(1)
			return
	var success = b.remaining()==6 and b.scored_usd==8447500 and get_nodes_in_group("upper_towers").is_empty()
	success = success and progressive and falling==180 and impacts>0 and get_nodes_in_group("falling_slabs").is_empty()
	if tight: success=success and wall>0
	print("TEST base ",base," wall ",wall," street ",street)
	print("PASS progressive tower breakup, intact base" if success else "FAIL end state")
	game.free()
	await process_frame
	quit(0 if success else 1)
