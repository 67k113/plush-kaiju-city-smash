extends SceneTree

# Only the external test harness lives in this PCK. Mount the shipped PCK unchanged.
const MOUNT = """extends Node
func _init():
	var path = OS.get_executable_path().get_base_dir()+"/Release.pck"
	if not OS.has_feature("release") or not ProjectSettings.load_resource_pack(path,false):
		printerr("FAIL release mount")
		get_tree().quit(1)
	print("TEST mounted release ",path)
"""
var pack = PCKPacker.new()
var directory = "res://.verify/"

func add(path,source):
	var temp = directory+path.get_file()+".tmp"
	var f = FileAccess.open(temp,FileAccess.WRITE)
	f.store_string(source)
	f.close()
	assert(pack.add_file("res://"+path,temp)==OK)

func _initialize():
	var mode = OS.get_cmdline_user_args()[0]
	assert(mode in ["stress_phase5","play_round","test_ui_stack","play_campaign","stress_harbor"])
	assert(pack.pck_start(directory+mode+".pck")==OK)
	var project = FileAccess.get_file_as_string("res://project.godot")
	project = project.replace("[autoload]",'[autoload]\nMount="*res://mount.gd"')
	project = project.replace('[display]', 'Probe="*res://probe.gd"\n[display]')
	project = project.replace("res://scenes/main/app_shell.tscn","res://empty.tscn")
	add("project.godot",project)
	add("mount.gd",MOUNT)
	add("empty.tscn",'[gd_scene format=3]\n[node name="Empty" type="Node"]\n')
	add(".godot/global_script_class_cache.cfg",FileAccess.get_file_as_string("res://.godot/global_script_class_cache.cfg"))
	# Run SceneTree scripts as an autoload using the exported engine's main loop.
	var source = FileAccess.get_file_as_string("res://tests/"+mode+".gd")
	if source.contains('extends "res://tests/runner.gd"'):
		source = source.replace('extends "res://tests/runner.gd"',FileAccess.get_file_as_string("res://tests/runner.gd"))
	source = source.replace("extends SceneTree","extends Node")
	source = source.replace("func _initialize():","func _ready():\n\tprocess_mode = PROCESS_MODE_ALWAYS")
	var api = RegEx.create_from_string(r"(?<![.\w])(root|physics_frame|process_frame|paused|create_timer|quit|get_nodes_in_group|get_first_node_in_group)\b")
	add("probe.gd",api.sub(source,"get_tree().$1",true))
	assert(pack.flush()==OK)
	quit()
