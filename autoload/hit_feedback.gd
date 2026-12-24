extends Node

# Offline rendering may run slower than playback. Use an unscaled clock.
var clock: Callable = Time.get_ticks_usec
var deadline := 0
var intensity := 1.0
var shock_time := 0.0
var trauma := 0.0

# Weak motor, strong motor, real-time duration. A roof shearing in the same
# frame as a slam wins the mix, instead of cutting the longer pulse short.
const RUMBLE = {"hook":Vector3(.32,.23,.105),"slam":Vector3(.57,.67,.18),"collapse":Vector3(.74,.94,.32)}
var vibration := true
var rumble_until := 0
var rumble_level := 0.

func rumble(action: String):
	if not vibration: return
	var motors: Vector3 = RUMBLE[action]
	var now := Time.get_ticks_msec()
	if now<rumble_until and motors.y<=rumble_level: return
	rumble_until=now+roundi(motors.z*1000.)
	rumble_level=motors.y
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad,motors.x*intensity,motors.y*intensity,motors.z)

var kick := Vector2.ZERO
var kick_start := 0

func punch_kick(style: int):
	kick=[Vector2(.32,.23),Vector2(-.47,.32),Vector2(.06,1.13),Vector2(.94,.38)][style]
	kick_start=clock.call()

func punch_offset() -> Vector2:
	var kick_age=maxf(0.,(clock.call()-kick_start)/1e6)
	return kick*intensity*exp(-12.*kick_age)*cos(31.*kick_age)

func _ready():
	process_mode = PROCESS_MODE_ALWAYS

func hitstop(seconds: float, shake := 0.0):
	deadline = maxi(deadline, clock.call() + roundi(seconds * 1e6))
	Engine.time_scale = 0.05
	trauma = maxf(trauma, shake)

var last := Time.get_ticks_usec()

func _process(_delta):
	var now: int = clock.call()
	var delta = (now-last)/1e6
	last = now
	if deadline and now >= deadline:
		deadline = 0
		Engine.time_scale = 1.0
	shock_time = maxf(0.,shock_time-delta)
	trauma = maxf(shock_time,move_toward(trauma, 0, delta * 1.8))

func reset():
	rumble_until=0
	for pad in Input.get_connected_joypads(): Input.stop_joy_vibration(pad)
	kick=Vector2.ZERO
	shock_time = 0.
	deadline = 0
	trauma = 0.0
	Engine.time_scale = 1.0

func _exit_tree():
	reset()
