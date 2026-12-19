extends Area3D

var kind := 0
var crushed := false

func _ready():
	add_to_group("street")
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	var size = [Vector3(2.8,2,5),Vector3(0.55,9,0.55),Vector3(1,1.8,1)][kind]
	MeshFactory.solid(self,size,size*Vector3.UP/2)
	if kind==0 and MeshFactory.asset(self,"vehicles/taxi" if position.x>0 else "vehicles/sedan"):
		return
	MeshFactory.box(self,size,size*Vector3.UP/2,[Color("efaa23"),Color("27394e"),Color("f54c3a")][kind])
	if kind==0:
		MeshFactory.box(self,Vector3(2.6,1,2.8),Vector3.UP*2,Color("28465c"))
	elif kind==1:
		MeshFactory.box(self,Vector3(3,0.6,1),Vector3(1,9,0),Color("fff6d8"))
	else:
		MeshFactory.box(self,Vector3(1.7,0.4,0.5),Vector3.UP,Color.WHITE)

func crush():
	if crushed:
		return
	crushed = true
	EventBus.damage_scored.emit([150000,100000,50000][kind])
	HitFeedback.trauma = maxf(HitFeedback.trauma,0.15)
	scale.y = 0.1
	collision_layer = 0
	remove_from_group("street")
