extends "res://tests/runner.gd"

const Motion=preload("res://scenes/kaiju/attack_motion.gd")

func _initialize():
	run(["weight"])

func foot(clip,leg,time):
	var body=Basis(clip.rotation_track_interpolate(0,time))
	return clip.position_track_interpolate(1,time)+body*clip.position_track_interpolate(leg*2+1,time)

func weight():
	var game=load("res://scenes/main/game_root.tscn").instantiate()
	root.add_child(game)
	var animator=game.get_node("Kaiju").animator
	var feedback=root.get_node("HitFeedback")
	for style in 4:
		var lead=4 if style==1 else 5
		var t=Motion.CONTACT[style]
		var duration=DemoConfig.SWEEP_RECOVERY if style==3 else DemoConfig.PUNCH_RECOVERY[style]
		Motion.play(animator,style,duration,.25,true)
		var clip=animator.get_animation(animator.assigned_animation)
		var base=foot(clip,lead,0.)
		var plant=foot(clip,lead,t)
		check(foot(clip,lead,t*.45).y>base.y+3.,"foot raised")
		check(abs(plant.y-base.y)<.01 and plant.z<base.z-3.,"forward plant")
		check(foot(clip,9-lead,t).y>base.y+1.,"rear heel")
		check(foot(clip,lead,clip.length).distance_to(base)<.01,"restored stance")
		if style<2:
			check(foot(clip,lead,duration).z<base.z-1.,"guard at combo boundary")
		Motion.play(animator,style,duration,.25,false)
		check(foot(clip,lead,t).distance_to(base)<.01,"no air stride")
		feedback.punch_kick(style)
		check(feedback.punch_offset().length()>.1,"directional recoil")
		feedback.intensity=0.
		check(feedback.punch_offset()==Vector2.ZERO,"shake slider")
		feedback.intensity=1.
	game.free()
	return true
