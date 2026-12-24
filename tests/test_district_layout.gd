extends "res://tests/runner.gd"

# Hand-transcribed from the optimized CBD lots and the Stage 01 plan.
# Each Vector3 carries the two ground coordinates and the story count.
const CBD = [
	Vector3(-97,35,-107), Vector3(-37,5,-107), Vector3(37,5,-107), Vector3(97,12,-107),
	Vector3(-104,12,-39), Vector3(-37,35,-39), Vector3(37,12,-34), Vector3(104,35,-39),
	Vector3(-104,12,39), Vector3(-37,5,52), Vector3(37,5,52), Vector3(104,12,39),
	Vector3(-104,12,105), Vector3(-37,35,111), Vector3(37,35,111), Vector3(104,35,105)]
const PORT = [
	Vector3(-150,35,-112), Vector3(-95,35,-112), Vector3(-150,35,-48), Vector3(-58,35,-52),
	Vector3(-150,35,112), Vector3(-95,35,112), Vector3(-150,35,48), Vector3(-58,35,52),
	Vector3(-98,12,-48), Vector3(-98,12,48), Vector3(42,12,-108), Vector3(42,12,108),
	Vector3(42,12,-46), Vector3(42,12,46), Vector3(80,5,-110), Vector3(80,5,110),
	Vector3(80,5,-48), Vector3(80,5,48), Vector3(132,5,-36), Vector3(132,5,36)]
const TANKS=[Vector2(136,-116),Vector2(168,-116),Vector2(152,-84),Vector2(136,116),Vector2(168,116),Vector2(152,84)]
const STATIONS=[Vector2(36,-18),Vector2(36,18)]
const BALLS=[Vector2(-32,0),Vector2(102,0)]
const TRUCKS=[Vector2(-10,-120),Vector2(-10,-65),Vector2(-10,65),Vector2(-10,120),Vector2(-115,0),Vector2(62,0),Vector2(102,-80),Vector2(102,80),Vector2(2,-25),Vector2(2,25)]

func _initialize():
	run(["lots"])

func match_group(group,expected):
	var items=get_nodes_in_group(group)
	check(items.size()==expected.size(),group+" count")
	var remaining=expected.duplicate()
	for item in items:
		var pos=item.global_position
		var entry=Vector3(pos.x,item.profile.stories,pos.z) if group=="buildings" else Vector2(pos.x,pos.z)
		check(entry in remaining,group+" lot "+str(entry))
		remaining.erase(entry)
	check(remaining.is_empty(),"no missing "+group)

func lots():
	for scene in ["free_demo","stage_00_tutorial","stage_01_harbor"]:
		var game=load("res://scenes/main/game_root.tscn").instantiate()
		game.configure(load("res://data/stages/"+scene+".tres"))
		root.add_child(game)
		for phase in 2:
			if phase==1:
				game.restart()
				await process_frame
				await process_frame
			match_group("buildings",PORT if game.stage.coastal else CBD)
			if game.stage.coastal:
				match_group("refineries",TANKS)
				match_group("stations",STATIONS)
				match_group("ball_pickups",BALLS)
				match_group("tankers",TRUCKS)
		print("TEST ",scene," buildings ",get_nodes_in_group("buildings").size()," including retry")
		game.free()
	return true
