extends Node

# Fixed tiers can be reproduced with -- --quality=0..4. Automatic descent
# is restricted to the playable build, not captures or benchmark scripts.
var tier := 0
var auto_tune := false
var requested_gi := false
var elapsed := 0.
var slow := 0.
var filter_name := "fxaa"
@onready var sun: DirectionalLight3D = get_parent().get_node("Sun")
@onready var environment: Environment = get_parent().get_node("World").environment

func _ready():
	auto_tune=OS.has_feature("release") and DisplayServer.get_name()!="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("quality="):
			tier=clampi(arg.get_slice("=",1).to_int(),0,4)
			auto_tune=false
		if arg=="sdfgi": requested_gi=true
		if arg in ["taa","fxaa"]: filter_name=arg
	if DisplayServer.get_name()!="headless":
		var view := get_viewport()
		view.use_taa = filter_name=="taa"
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if filter_name=="fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	SettingsManager.changed.connect(sync_quality)
	sync_quality()

func sync_quality():
	requested_gi = SettingsManager.options.gi or OS.get_cmdline_user_args().has("sdfgi")
	apply_tier(tier)

func apply_tier(value: int):
	tier=clampi(value,0,4)
	refresh_particles()
	sun.directional_shadow_max_distance=260. if tier>=2 else 380.
	environment.sdfgi_enabled=requested_gi and tier<3
	if DisplayServer.get_name()!="headless":
		get_viewport().scaling_3d_scale= minf(.85 if tier>=4 else 1.,SettingsManager.options.scale/100.)
	if tier>=4 or not auto_tune: set_process(false)

func refresh_particles():
	var city=get_parent().get_node_or_null("CBD")
	if not city: return
	for fx in city.find_children("*","GPUParticles3D",true,false):
		if not fx.has_meta("full_count"): fx.set_meta("full_count",fx.amount)
		var amount: int=fx.get_meta("full_count")
		var target:=maxi(1,roundi(amount*(.60 if tier>=1 else 1.)))
		if fx.amount!=target: fx.amount=target

func _process(delta):
	elapsed+=delta
	if elapsed<6. or Engine.time_scale<.95 or delta>.20: return
	if Engine.get_frames_per_second()<60:
		slow+=delta
	else:
		slow=maxf(0.,slow-2.*delta)
	if slow>=2.5:
		var next := tier+1
		if next==3 and not environment.sdfgi_enabled: next=4
		apply_tier(next)
		slow=0.
		print("Adaptive quality ",tier)
