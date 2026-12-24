extends Node

# Ownership stays with the caller. Stack entries remember the focus that the
# next modal covered, including the previously selected stage or slider.
var pages: Array[Control] = []
var focused: Array[Control] = []

func _ready():
	process_mode=PROCESS_MODE_ALWAYS

func top():
	return pages.back() if pages.size() else null

func block(page:Control,blocked:bool):
	page.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED if blocked else Control.FOCUS_BEHAVIOR_ENABLED
	page.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED if blocked else Control.MOUSE_BEHAVIOR_ENABLED

func push_screen(page:Control,primary:Control):
	if page==top(): return
	if top():
		focused[-1]=get_viewport().gui_get_focus_owner()
		block(top(),true)
	# A pause button sits at local z=1 above its panel. Reserve that second
	# layer per screen, so a nested modal covers both the panel and its buttons.
	page.z_index=pages.size()*2
	pages.push_back(page)
	focused.push_back(primary)
	page.process_mode=PROCESS_MODE_ALWAYS
	page.show()
	block(page,false)
	primary.grab_focus()

func pop_screen():
	if not top(): return
	var outgoing=pages.pop_back()
	focused.pop_back()
	block(outgoing,true)
	outgoing.hide()
	if top():
		block(top(),false)
		if is_instance_valid(focused[-1]) and focused[-1].is_visible_in_tree():
			focused[-1].grab_focus()

func clear():
	while top(): pop_screen()

func dialog(host,id):
	var page=load("res://scenes/ui/"+id+"_modal.tscn").instantiate()
	page.back.connect(dismiss)
	host.add_child(page)
	push_screen(page,page.primary)

func dismiss():
	var page=top()
	if page:
		pop_screen()
		page.queue_free()
