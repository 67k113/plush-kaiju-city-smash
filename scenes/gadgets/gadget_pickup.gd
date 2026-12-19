extends Area3D

const ITEM = preload("res://data/gadgets/cotton_bale.tres")
var spent := false

static func drops(hp,rng):
	var c = DemoConfig.COTTON
	return rng.randf() < (c.pity if hp<c.threshold else c.chance)

func _ready():
	add_to_group("cotton")
	collision_layer = 0
	collision_mask = 2
	preload("res://scenes/fx/signal_ring.gd").make(self,10,Color("13ff84"))
	MeshFactory.solid(self,Vector3(13,16,13),Vector3.UP*8)
	if MeshFactory.asset(self,"gadgets/cotton_bale"):
		body_entered.connect(collect)
		return
	for i in 5:
		MeshFactory.box(self,Vector3.ONE*10,Vector3(3*cos(i*1.26),10,3*sin(i*1.26)),Color.WHITE,true)
	for size in [Vector3(3,10,17),Vector3(10,3,17)]:
		MeshFactory.box(self,size,Vector3.UP*10,Color("06bf8b"))
	body_entered.connect(collect)

func collect(player):
	if spent or player.finished:
		return
	spent = true
	player.hp = minf(DemoConfig.MAX_HP,player.hp+ITEM.get_meta("heal"))
	player.fluff()
	EventBus.trial_event.emit("cotton")
	queue_free()
