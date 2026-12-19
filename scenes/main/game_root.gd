extends Node3D

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = PROCESS_MODE_PAUSABLE
	$HUD.process_mode = PROCESS_MODE_ALWAYS
	set_pause(false)

func _input(event):
	if event.is_action_pressed("pause_menu"):
		set_pause(not get_tree().paused)
		get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and DisplayServer.get_name()!="headless":
		set_pause(true)

func set_pause(value):
	get_tree().paused = value
	$Kaiju.clear_actions()
	$HUD.pause_panel.visible = value
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
		if not value:
			DisplayServer.window_set_ime_active(false)

func restart():
	set_pause(false)
	HitFeedback.reset()
	get_tree().reload_current_scene()

func _exit_tree():
	HitFeedback.reset()
