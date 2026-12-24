extends "res://tests/runner.gd"

var app
var rendered=false
var settings
var ui
var prefix

func _initialize():
	rendered=DisplayServer.get_name()!="headless"
	run(["launch","navigate","gameplay","victory","harbor","persistence"])

func press(key,pad=false):
	var e
	if pad:
		e=InputEventJoypadButton.new()
		e.button_index=key
	else:
		e=InputEventKey.new()
		e.keycode=key
		e.physical_keycode=key
	for down in [true,false]:
		e.pressed=down
		Input.parse_input_event(e.duplicate())
		Input.flush_buffered_events()

func stick(axis,value):
	var event=InputEventJoypadMotion.new()
	event.axis=axis
	event.axis_value=value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(3)
	event=event.duplicate()
	event.axis_value=0.
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(3)

func frames(n=3):
	for i in n: await process_frame

func capture(id,wait=3):
	if not rendered or OS.has_feature("release"): return
	await frames(wait)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.verify/"+prefix+id+".png")

func focus(page,name):
	check(root.gui_get_focus_owner()!=null and page.is_ancestor_of(root.gui_get_focus_owner()),"focus "+name)
	print("TEST ",name," ",root.gui_get_focus_owner().name if root.gui_get_focus_owner() else "none")

func launch():
	settings=root.get_node("SettingsManager")
	settings.settings_path="user://qa_ui_"+str(Time.get_ticks_usec())+".cfg"
	settings.progress_path=settings.settings_path+".progress"
	settings.load_files()
	if rendered:
		root.borderless=true
		var r=OS.get_cmdline_user_args()
		if r.size()>=2 and r[0].is_valid_int(): root.size=Vector2i(int(r[0]),int(r[1]))
	prefix="ui_"+str(root.size.x)+"_"
	app=load("res://scenes/main/app_shell.tscn").instantiate()
	root.add_child(app)
	await frames()
	check(app.game==null and app.stack.pages.size()==1,"title first")
	focus(app.stack.top(),"Title")
	await capture("title",31)
	return true

func navigate():
	var title=app.stack.top()
	await stick(JOY_AXIS_LEFT_Y,1.)
	check(title.buttons[1].has_focus(),"left stick navigates title")
	title.primary.grab_focus()
	press(KEY_DOWN)
	await frames()
	check(title.buttons[1].has_focus(),"keyboard navigates title")
	press(KEY_ENTER)
	await frames()
	var map=app.stack.top()
	focus(map,"StageSelect")
	check(map.buttons[1].disabled and map.buttons[2].disabled,"locked stages")
	check(title.primary.get_focus_mode_with_override()==Control.FOCUS_NONE,"underlying focus locked")
	check(title.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED,"underlying pointer locked")
	await capture("select")
	press(JOY_BUTTON_DPAD_DOWN,true)
	await frames()
	press(JOY_BUTTON_DPAD_RIGHT,true)
	await frames()
	check(map.allow.has_focus(),"controller reaches veteran switch")
	press(JOY_BUTTON_A,true)
	await frames()
	check(settings.unlocked() and not settings.tutorial_cleared() and not map.buttons[1].disabled,"veteran override")
	map.allow.pressed.emit()
	press(JOY_BUTTON_B,true)
	await frames()
	check(title.buttons[1].has_focus(),"gamepad back restores focus")
	press(JOY_BUTTON_DPAD_DOWN,true)
	await frames()
	press(JOY_BUTTON_A,true)
	await frames()
	var modal=app.stack.top()
	focus(modal,"Settings")
	check(modal.fields.size()==10,"ten live preferences")
	await capture("settings")
	for field in modal.controls.slice(1):
		press(JOY_BUTTON_DPAD_DOWN,true)
		await frames(2)
		check(field.has_focus(),"controller focuses "+field.name)
	modal.fields.master.value=38
	modal.fields.shake.value=0
	modal.fields.sfx.value=0
	modal.fields.ambience.value=12
	modal.fields.sensitivity.value=.31
	modal.fields.reduce_flash.pressed.emit()
	modal.fields.vibration.pressed.emit()
	modal.fields.scale.pressed.emit()
	settings.load_files()
	check(settings.options.scale==75 and settings.options.reduce_flash and not settings.options.vibration,"graphics and haptics persisted")
	check(root.get_node("HitFeedback").intensity==0 and is_equal_approx(settings.options.sensitivity,.31),"camera preferences persisted")
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(0))-.38)<.002 and AudioServer.get_bus_effect_count(0)>0,"master and limiter")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")) and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))< -12,"bus mix")
	modal.reset()
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")) and settings.options.master==90,"reset sound")
	press(KEY_ESCAPE)
	await frames()
	check(title.buttons[2].has_focus(),"return to settings button")
	press(KEY_DOWN)
	press(KEY_ENTER)
	await frames()
	focus(app.stack.top(),"Controls")
	await capture("guide")
	press(KEY_ESCAPE)
	await frames()
	title.primary.grab_focus()
	press(KEY_ENTER)
	await frames(5)
	return true

func check_pause_layers(label):
	var page=ui.screens.top()
	var front=ui.pause_panel.z_index
	for button in ui.pause_panel.buttons:
		front=maxi(front,ui.pause_panel.z_index+button.z_index)
	check(page.z_index>front,"dialog covers all pause buttons "+label)
	check(ui.resume.get_mouse_filter_with_override()==Control.MOUSE_FILTER_IGNORE,"mouse stays in "+label)
	await capture("pause_"+label)

func gameplay():
	var g=app.game
	ui=g.get_node("HUD")
	check(g.stage.id==0 and g.tutorial.step==1,"first run enters classroom")
	if paused: g.set_pause(false)
	await capture("intro",20)
	press(JOY_BUTTON_DPAD_LEFT,true)
	await frames()
	check(ui.hook_key.text=="LB" and ui.ball_key.text=="RB" and ui.banner.key.text.contains("X"),"switch to pad prompts")
	press(KEY_SHIFT)
	await frames()
	check(ui.hook_key.text=="Q" and ui.banner.key.text.contains("WASD"),"keyboard prompts restored")
	press(KEY_ESCAPE)
	await frames()
	check(paused and ui.resume.has_focus(),"pause focus")
	var t=g.elapsed_ms()
	await capture("pause")
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_ENTER)
	await frames()
	focus(ui.screens.top(),"Pause settings")
	await check_pause_layers("settings")
	check(paused and g.elapsed_ms()==t and ui.screens.pages.size()==2,"world frozen")
	check(ui.resume.get_focus_mode_with_override()==Control.FOCUS_NONE,"no focus escape")
	press(KEY_ESCAPE)
	await frames()
	check(ui.pause_panel.buttons[2].has_focus() and paused,"nested back")
	press(KEY_DOWN)
	press(KEY_ENTER)
	await frames()
	focus(ui.screens.top(),"Pause guide")
	await check_pause_layers("guide")
	press(JOY_BUTTON_B,true)
	await frames()
	check(ui.pause_panel.buttons[3].has_focus() and paused,"controller back while paused")
	press(KEY_ESCAPE)
	await frames()
	check(not paused and not ui.screens.top(),"pause closed")
	return true

func victory():
	var g=app.game
	var t=g.stage
	check(t.grade(t.goal,150000,300)=="A" and t.grade(t.goal,150001,300)=="B","A boundary")
	check(t.grade(t.goal,110000,500)=="S" and t.grade(65999999,109900,500)=="S","S boundary")
	check(t.grade(66000000,110000,500)=="SSS" and t.grade(66000000,110000,499)=="A","SSS boundary")
	g.tutorial.skip()
	g.get_node("Score").credit_explosion(3000000)
	g.get_node("Score").security_kill()
	g.get_node("Score").add(62200000)
	g.resolve()
	g.ending=.01
	await physics_frame
	await physics_frame
	await frames()
	focus(ui.overlay,"Victory")
	check(settings.tutorial_cleared() and settings.best(0).rank=="SSS" and settings.best(0).usd==66000000,"clear saves stats")
	check(ui.overlay.advance.has_focus(),"next stage focused")
	await capture("win",63)
	press(KEY_ENTER)
	await frames(5)
	check(app.game.stage.id==1,"advance to harbor")
	return true

func harbor():
	var g=app.game
	var h=g.get_node("HUD")
	if paused:g.set_pause(false)
	check(g.stage.grade(150000000,240000,500)=="S" and g.stage.grade(165000000,240000,500)=="SSS","harbor ranks")
	await capture("port",19)
	g.get_node("Score").add(127500000)
	await physics_frame
	await physics_frame
	await capture("alarm")
	g.get_node("Kaiju").hp=92
	g.get_node("Kaiju").missile_hit()
	g.resolve()
	g.ending=.01
	await physics_frame
	await physics_frame
	await frames()
	focus(h.overlay,"Captured")
	check(h.overlay.retry.has_focus() and h.overlay.tip.text.contains("1.8"),"smart failure hint")
	await capture("captured",38)
	press(KEY_ENTER)
	await frames()
	check(not h.screens.top() and g.get_node("Score").current_usd==0 and not h.banner.visible,"fresh harbor")
	g.set_pause(true)
	h.pause_panel.buttons[4].pressed.emit()
	await frames()
	check(not paused and not app.game and app.stack.pages.size()==2,"pause to map")
	focus(app.stack.top(),"Cleared stages")
	await capture("unlocked")
	return true

func persistence():
	settings.load_files()
	check(settings.best(0).rank=="SSS" and settings.unlocked(),"reload progress")
	press(KEY_ESCAPE)
	await frames()
	press(KEY_ENTER)
	await frames(4)
	check(app.game!=null and app.game.stage.id==1,"continue starts latest district")
	app.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.progress_path))
	return true
