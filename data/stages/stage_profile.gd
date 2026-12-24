class_name StageProfile extends Resource

@export var id := -1
@export var title := "自由拆城"
@export var arena_scene: PackedScene
@export var spawn := Vector3(37,0.1,3)
@export var facing := 0.0
@export var goal := 90_000_000
@export var police_cap := 15_000_000
@export var thresholds := PackedInt32Array([0,20,50,80])
@export var intervals := PackedFloat32Array([0,8,8,7])
@export var quotas := PackedVector3Array([Vector3.ZERO,Vector3(3,0,0),Vector3(3,3,0),Vector3(3,3,2)])
@export var limit := Vector2(140,140)
@export var slide := Vector2(132,132)
@export var pickup := Vector2(122,122)
@export var is_tutorial := false
@export var coastal := false
@export var standard_seconds := 150
@export var fast_seconds := 110
@export var cotton_chance := 0.40
@export var pity_below := 400

func grade(usd: int, ms: int, hp: float) -> String:
	if usd<goal: return ""
	if ms<=fast_seconds*1000 and hp>=500:
		return "SSS" if usd*10>=goal*11 else "S"
	if ms<=standard_seconds*1000 and hp>=300: return "A"
	return "B"

func drop_point(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x,-pickup.x,pickup.x),0,clampf(p.z,-pickup.y,pickup.y))
