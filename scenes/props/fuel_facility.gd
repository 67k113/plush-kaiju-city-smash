extends StaticBody3D

@export var refinery := true
var code = "01"
var hp: int
var usd: int
var radius: float
var fuse := -1.
var spent := false
var credited := false
var shock: Impact
var shell = Node3D.new()

func _ready():
	add_to_group("facilities")
	add_to_group("refineries" if refinery else "stations")
	collision_layer = 4
	collision_mask = 0
	hp = 260 if refinery else 120
	usd = 6500000 if refinery else 2600000
	radius = 12.
	add_child(shell)
	var model = preload("res://scenes/props/port_models.gd").new()
	if refinery:
		var shape = CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius=radius
		shape.shape.height=22.
		shape.position.y=11.
		add_child(shape)
		model.tank(shell,code)
	else:
		MeshFactory.solid(self,Vector3(24,7,18),Vector3.UP*3.5)
		model.station(shell)
	shock = Impact.new(55 if refinery else 38)
	shock.position.y = 6.
	add_child(shock)
	set_physics_process(false)

func damage(amount:int):
	if spent or fuse>=0 or amount<=0: return
	hp = maxi(0,hp-amount)
	if hp==0:
		arm(.25 if refinery else .15)
		# Reserve every fuse at the first hit. A single wide slam can hit
		# all three colliders before any of their blasts arrive.
		if refinery:
			var delay = .375
			for neighbor in get_tree().get_nodes_in_group("refineries"):
				if neighbor!=self and position.distance_to(neighbor.position)<=55.:
					neighbor.arm(delay)
					delay+=.125
	else:
		EventBus.effect.emit("ember",position+Vector3.UP*12.)

func arm(seconds:float):
	# Let an earlier fuse win if two shock fronts reach the same tank.
	if spent: return
	fuse=seconds if fuse<0 else minf(fuse,seconds)
	hp=0
	set_physics_process(true)

func _physics_process(_delta):
	# Hit stop slows down the character. The ignition sequence uses real
	# physics ticks so it retains the same rhythm even during a long freeze.
	fuse-=1./Engine.physics_ticks_per_second
	if fuse<=.00001: detonate()

func detonate():
	if spent: return
	spent=true
	set_physics_process(false)
	collision_layer=0
	shell.hide()
	remove_from_group("facilities")
	remove_from_group("refineries" if refinery else "stations")
	credit()
	shock.blast(600 if refinery else 380)
	HitFeedback.hitstop(.12 if refinery else .075,.95 if refinery else .72)
	var harbor=get_parent()
	harbor.burst(position,refinery)
	queue_free()

func credit():
	if not credited and (fuse>=0. or spent):
		credited=true
		EventBus.explosion_scored.emit(usd)
