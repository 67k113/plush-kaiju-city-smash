extends Node

var deadline := 0
var intensity := 1.0
var trauma := 0.0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS

func hitstop(seconds: float, shake := 0.0):
	deadline = maxi(deadline, Time.get_ticks_usec() + roundi(seconds * 1e6))
	Engine.time_scale = 0.05
	trauma = maxf(trauma, shake)

var last := Time.get_ticks_usec()

func _process(_delta):
	var now = Time.get_ticks_usec()
	var delta = (now-last)/1e6
	last = now
	if deadline and Time.get_ticks_usec() >= deadline:
		deadline = 0
		Engine.time_scale = 1.0
	trauma = move_toward(trauma, 0, delta * 1.8)

func reset():
	deadline = 0
	trauma = 0.0
	Engine.time_scale = 1.0

func _exit_tree():
	reset()
