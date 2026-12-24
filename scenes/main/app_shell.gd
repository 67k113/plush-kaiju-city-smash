extends Node

const GAME = preload("res://scenes/main/game_root.tscn")
const INTRO = preload("res://data/stages/stage_00_tutorial.tres")
const HARBOR = preload("res://data/stages/stage_01_harbor.tres")
const FREE = preload("res://data/stages/free_demo.tres")
const TITLE = preload("res://scenes/ui/title_screen.tscn")
const MAP = preload("res://scenes/ui/stage_select_screen.tscn")
var stack=preload("res://scenes/ui/ui_screen_stack.gd").new()
var studio
var layer: CanvasLayer
var game
var changing := false

func _ready():
	process_mode=PROCESS_MODE_ALWAYS
	stack.name="UIScreenStack"
	add_child(stack)
	var flags=OS.get_cmdline_user_args()
	if "--free-demo" in flags or "free-demo" in flags or "--free-demo" in OS.get_cmdline_args() or "blind" in flags or "trial" in flags:
		run_stage(FREE)
	else:
		menu()

func _input(event):
	if game or changing: return
	if event.is_action_pressed("ui_cancel") and stack.pages.size()>1:
		close()
		get_viewport().set_input_as_handled()

func menu(select=false):
	get_tree().paused=false
	if game:
		game.free()
		game=null
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	AudioManager.broadcast(true,true)
	studio=preload("res://scenes/ui/studio_backdrop.gd").new()
	studio.name="Studio"
	add_child(studio)
	layer=CanvasLayer.new()
	add_child(layer)
	var title=TITLE.instantiate()
	title.selected.connect(choose)
	layer.add_child(title)
	stack.push_screen(title,title.primary)
	changing=false
	if select: choose("select")

func choose(id):
	if changing: return
	match id:
		"start": open_stage(HARBOR if SettingsManager.tutorial_cleared() else INTRO)
		"select":
			var page=MAP.instantiate()
			page.back.connect(close)
			page.play.connect(func(index): open_stage(HARBOR if index==1 else INTRO))
			layer.add_child(page)
			stack.push_screen(page,page.primary)
		"controls","settings": stack.dialog(layer,id)
		"quit": get_tree().quit()

func close():
	stack.dismiss()

func open_stage(profile):
	if changing: return
	changing=true
	run_stage.call_deferred(profile)

func select_again():
	if changing: return
	changing=true
	menu.call_deferred(true)

func run_stage(profile):
	get_tree().paused=false
	if game:
		game.free()
		game=null
	stack.clear()
	if is_instance_valid(layer): layer.free()
	if is_instance_valid(studio): studio.free()
	AudioManager.broadcast(profile.id>=0,false)
	game=GAME.instantiate()
	game.configure(profile)
	game.leave_stage.connect(select_again)
	game.next_stage.connect(open_stage.bind(HARBOR))
	add_child(game)
	changing=false

func _exit_tree():
	AudioManager.broadcast(false)
