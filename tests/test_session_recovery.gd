extends "res://tests/test_ui_stack.gd"

# Exercise transitions that can interrupt deferred calls or an active explosion.
# Launch uses a disposable profile and the same keyboard helpers as test_ui_stack.
func _initialize():
	run(["launch","cancel_blast","training_retry","records"])

func ticks(n):
	for i in n: await physics_frame

func cancel_blast():
	app.choose("select")
	var page=app.stack.top()
	page.allow.pressed.emit()
	settings.load_files()
	check(settings.unlocked() and not settings.tutorial_cleared(),"shortcut persists without passing training")
	page.buttons[1].pressed.emit()
	page.buttons[1].pressed.emit()
	await frames(4)
	var g=app.game
	var hud=g.get_node("HUD")
	var score=g.get_node("Score")
	check(g.stage.id==1 and get_nodes_in_group("buildings").size()==20,"double activation loads one harbor")
	score.add(127500000)
	await ticks(2)
	var tank=get_nodes_in_group("refineries")[0]
	tank.damage(260)
	await ticks(4)
	var left=tank.fuse
	press(KEY_ESCAPE)
	check(paused and hud.banner.visible and hud.banner.alert>0,"pause during final surge")
	var at=g.elapsed_ms()
	await ticks(35)
	check(is_instance_valid(tank) and tank.fuse==left and g.elapsed_ms()==at,"pause freezes fuse and stopwatch")
	press(KEY_DOWN)
	press(KEY_ENTER)
	g.restart()
	await frames(5)
	await ticks(38)
	check(not paused and not hud.screens.top() and not hud.banner.visible,"restart closes panels and alert")
	check(score.current_usd==0 and score.explosion_usd==0 and not score.locked,"no delayed credit from old round")
	check(get_nodes_in_group("refineries").size()==6 and not is_instance_valid(tank),"all fuses replaced")
	check(get_nodes_in_group("security").is_empty() and not g.get_node("Security").finale_sent,"no retained surge")
	check(get_nodes_in_group("buildings").size()==20,"one harbor after double restart")
	press(KEY_ESCAPE)
	hud.pause_panel.buttons[4].pressed.emit()
	await frames(4)
	check(not paused and not app.game and get_nodes_in_group("refineries").is_empty(),"return to selection clears harbor")
	page=app.stack.top()
	page.allow.pressed.emit()
	settings.load_files()
	check(not settings.unlocked() and page.buttons[1].disabled,"relock after a veteran visit")
	return true

func training_retry():
	app.stack.top().buttons[0].pressed.emit()
	await frames(4)
	var g=app.game
	var hud=g.get_node("HUD")
	var score=g.get_node("Score")
	check(g.tutorial.step==1 and get_nodes_in_group("buildings").size()==16,"training after harbor")
	score.add(g.stage.goal)
	await ticks(3)
	check(g.state==g.State.PLAYING and not settings.tutorial_cleared(),"threshold alone cannot skip training")
	press(KEY_ESCAPE)
	press(KEY_TAB)
	check(paused and not g.tutorial.skipped,"tab in pause does not skip")
	press(KEY_ESCAPE)
	press(KEY_TAB)
	await ticks(4)
	check(g.state==g.State.STAGE_CLEARED and settings.tutorial_cleared(),"skip permits a previously earned win")
	g.ending=.01
	await ticks(3)
	await frames()
	check(hud.overlay.advance.has_focus(),"graduation focuses harbor")
	press(KEY_DOWN)
	press(KEY_ENTER)
	await frames(6)
	check(g.state==g.State.PLAYING and g.rank=="" and score.current_usd==0 and not score.locked,"retry during animated bill")
	check(g.tutorial.step==1 and g.tutorial.p.health_floor==250 and hud.banner.visible,"training protection restored")
	check(get_nodes_in_group("tankers").size()==8 and get_nodes_in_group("ball_pickups").size()==1,"original props after retry")
	return true

func records():
	settings.record(1,"S",151000000)
	settings.record(1,"B",159000000)
	settings.record(1,"A",150000000)
	settings.record(-1,"SSS",999999999)
	settings.load_files()
	check(settings.best(1).rank=="S" and settings.best(1).usd==159000000,"best score and rank kept independently")
	check(settings.best(-1).rank=="" and settings.best(-1).usd==0,"legacy free play never writes campaign results")
	check(settings.unlocked() and settings.tutorial_cleared(),"legitimate unlock survives reload")
	app.free()
	for path in [settings.settings_path,settings.progress_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
