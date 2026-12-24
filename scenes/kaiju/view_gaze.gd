extends SkeletonModifier3D

# A view input, never a clock or camera shake, changes the look direction.
# Modify the rendered head only. The body yaw and all gameplay rays are untouched.
const YAW_LIMIT := 1.01
const PITCH_LIMIT := .29
var animator: AnimationPlayer
var orbit := Vector2.ZERO
var goal := Vector2.ZERO
var current := Vector2.ZERO
var head := -1

func _ready():
	head=get_skeleton().find_bone("Head")

func center():
	orbit=Vector2.ZERO
	goal=Vector2.ZERO

func orbit_by(delta: Vector2):
	if animator.assigned_animation not in ["Idle","Walk"] or delta.is_zero_approx(): return
	orbit.x=wrapf(orbit.x+delta.x,-PI,PI)
	orbit.y=clampf(orbit.y+delta.y,-1.32,1.32)
	# Follow the orbit over the nearer shoulder. A complete turn crosses
	# the face smoothly, with no discontinuity at ±180 degrees.
	var amount:=.48 if animator.assigned_animation=="Walk" else 1.
	goal=Vector2(-YAW_LIMIT*sin(orbit.x),clampf(-orbit.y*.58,-PITCH_LIMIT,PITCH_LIMIT))*amount

func _process_modification_with_delta(delta: float):
	if head<0 or not is_instance_valid(animator): return
	var calm:=animator.assigned_animation in ["Idle","Walk"]
	if not calm: center()
	current=current.lerp(goal,1.-exp(-minf(maxf(delta,0.),.05)*(14. if calm else 28.)))
	if current.distance_squared_to(goal)<.0000003: current=goal
	if current==Vector2.ZERO: return
	var skeleton:=get_skeleton()
	var original:=skeleton.get_bone_pose_rotation(head)
	var offset:=Quaternion(Vector3.UP,current.x)*Quaternion(Vector3.RIGHT,current.y)
	skeleton.set_bone_pose_rotation(head,(offset*original).normalized())
