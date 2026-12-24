extends Node

signal changed
const DEFAULTS = {master=90, sfx=95, ambience=65, shake=100, sensitivity=0.14,
	vibration=true, fullscreen=false, scale=100, gi=false, reduce_flash=false}
const RANKS = ["","B","A","S","SSS"]
var options := DEFAULTS.duplicate()
var pad_in_use := false
var progress := ConfigFile.new()
var settings_path = "user://settings.cfg"
var progress_path = "user://progress.cfg"

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for action in ["ui_accept","ui_cancel"]:
		var pad=InputEventJoypadButton.new()
		pad.device=-1
		pad.button_index=JOY_BUTTON_A if action=="ui_accept" else JOY_BUTTON_B
		if not InputMap.action_has_event(action,pad): InputMap.action_add_event(action,pad)
	load_files()

func _input(event):
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.4):
		pad_in_use=true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad_in_use=false

func load_files():
	progress.clear()
	if FileAccess.file_exists(progress_path) and progress.load(progress_path)!=OK:
		progress.clear()
	var saved := ConfigFile.new()
	options = DEFAULTS.duplicate()
	if FileAccess.file_exists(settings_path) and saved.load(settings_path)==OK:
		for key in DEFAULTS:
			var value = saved.get_value("options",key,DEFAULTS[key])
			if typeof(value)==typeof(DEFAULTS[key]):
				options[key] = valid(key,value)
	apply(true)

func valid(key,value):
	match key:
		"scale": return 75 if value==75 else 100
		"sensitivity": return clampf(value,0.05,0.40)
		"master","sfx","ambience","shake": return clampi(value,0,100)
	return bool(value)

func change(key,value):
	if not DEFAULTS.has(key): return
	options[key] = valid(key,value)
	save_settings(key=="fullscreen")

func restore():
	options = DEFAULTS.duplicate()
	save_settings(true)

func save_settings(display):
	apply(display)
	var file = ConfigFile.new()
	for key in options:
		file.set_value("options",key,options[key])
	if file.save(settings_path)!=OK: push_warning("无法保存设置")

func mouse_scale():
	return options.sensitivity/0.14

func apply(display):
	HitFeedback.intensity = options.shake/100.
	HitFeedback.vibration = options.vibration
	if not options.vibration:
		for device in Input.get_connected_joypads(): Input.stop_joy_vibration(device)
	for bus in ["Master","SFX","Ambience"]:
		var id = AudioServer.get_bus_index(bus)
		var volume = options[bus.to_lower()]
		if id>=0:
			AudioServer.set_bus_mute(id,volume==0)
			AudioServer.set_bus_volume_db(id,linear_to_db(maxf(0.0001,volume/100.)))
	if DisplayServer.get_name()!="headless":
		if display:
			var mode = Window.MODE_FULLSCREEN if options.fullscreen else Window.MODE_WINDOWED
			if get_window().mode!=mode: get_window().mode = mode
		get_viewport().scaling_3d_scale=options.scale/100.
	changed.emit()

func tutorial_cleared():
	return bool(progress.get_value("stages","tutorial_cleared",false))

func unlocked():
	return tutorial_cleared() or bool(progress.get_value("stages","override",false))

func allow_harbor(value):
	progress.set_value("stages","override",value)
	save_progress()

func best(id):
	var section = "stage_%d"%id
	var grade = progress.get_value(section,"rank","")
	return {rank=grade if grade in RANKS else "",usd=int(progress.get_value(section,"usd",0))}

func record(id:int, rank:String, usd:int):
	if id<0 or rank.is_empty(): return
	if id==0: progress.set_value("stages","tutorial_cleared",true)
	var before = best(id)
	var section = "stage_%d"%id
	if RANKS.find(rank)>RANKS.find(before.rank):
		progress.set_value(section,"rank",rank)
	progress.set_value(section,"usd",maxi(before.usd,usd))
	save_progress()

func save_progress():
	if progress.save(progress_path)!=OK: push_warning("无法保存关卡进度")
