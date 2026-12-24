extends "res://tests/runner.gd"

var pose:=Quaternion.IDENTITY
var samples:=0

func _initialize():
	run(["manual_view"])

func sample(skeleton: Skeleton3D,head: int):
	pose=skeleton.get_bone_pose_rotation(head)
	samples+=1

func manual_view():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var player=game.get_node("Kaiju")
	var rig=game.get_node("Rig")
	var gaze=player.gaze
	var skeleton: Skeleton3D=gaze.get_skeleton()
	var head:=skeleton.find_bone("Head")
	var torso:=skeleton.find_bone("Body")
	check(head>=0 and torso>=0,"head and body tracks")
	gaze.modification_processed.connect(sample.bind(skeleton,head))
	var still:=0.
	var chest:=0.
	var tail:=0.
	for i in 216:
		player.animator.seek(i/30.,true)
		still=maxf(still,Quaternion.IDENTITY.angle_to(skeleton.get_bone_pose_rotation(head)))
		chest=maxf(chest,Quaternion.IDENTITY.angle_to(skeleton.get_bone_pose_rotation(torso)))
		tail=maxf(tail,Quaternion.IDENTITY.angle_to(skeleton.get_bone_pose_rotation(skeleton.find_bone("Tail"))))
	check(still<.0001 and chest<.0001,"idle has no head or shoulder rotation")
	check(tail>.1,"tail secondary motion retained")
	var yaw:float=player.rotation.y
	var gaze_rest:=0.
	for i in 22:
		await physics_frame
		gaze_rest=maxf(gaze_rest,gaze.current.length())
	check(gaze_rest==0.,"idle at startup")
	for i in 14:
		rig.turn(Vector2(.075,-.016))
		await physics_frame
	var first:float=gaze.current.x
	await create_timer(.59).timeout
	var turned=pose
	print("TEST gaze samples ",samples," idle head ",still," body ",chest," max tail ",tail," look ",gaze.current," rendered head ",pose)
	check(samples>0 and turned.angle_to(Quaternion.IDENTITY)>.65,"head follows intentional view input")
	check(first>.08 and first<gaze.current.x and gaze.current.x<=gaze.YAW_LIMIT,"turn eases and respects limits")
	check(gaze.current.y<-.06 and player.rotation.y==yaw,"pitch visible without rotating hit geometry")
	await create_timer(.51).timeout
	check(turned.angle_to(pose)<.003,"no idle drift after settling")
	for i in 14:
		rig.turn(Vector2(-.075,.016))
		await physics_frame
	await create_timer(.62).timeout
	check(gaze.current.length()<.001 and pose.angle_to(Quaternion.IDENTITY)<.003,"reverse orbit restores neutral")
	rig.turn(Vector2(-1.4,.27))
	await create_timer(.31).timeout
	check(gaze.current.x<-.70,"opposite direction")
	var reset=InputMap.action_get_events("camera_reset")[0].duplicate()
	reset.pressed=true
	rig._unhandled_input(reset)
	await create_timer(.63).timeout
	check(gaze.current.length()<.001 and player.rotation.y==yaw,"manual reset keeps player facing")
	root.get_node("HitFeedback").trauma=.87
	await create_timer(.24).timeout
	check(gaze.goal==Vector2.ZERO and gaze.current==Vector2.ZERO,"impact shake cannot trigger a glance")
	print("TEST camera orbit leaves yaw ",yaw," -> ",player.rotation.y)
	game.free()
	return true
