extends Node

const LIMITS = {glass=3, rumble=2, siren=2}
const COOLDOWN = {glass=80, rumble=120, siren=100}
var pools := {}
var ready_at := {}

func _ready():
	for kind in LIMITS:
		var clip = synthesize(kind)
		pools[kind] = []
		for i in LIMITS[kind]:
			var voice = AudioStreamPlayer.new()
			voice.bus = &"Master"
			voice.stream = clip
			voice.volume_db = -17 if kind!="rumble" else -13
			add_child(voice)
			pools[kind].append(voice)
	EventBus.effect.connect(on_effect)

func on_effect(kind,_at):
	if kind=="glass":
		cue("glass")
	elif kind in ["dust","fire"]:
		cue("rumble")

func cue(kind):
	var now = Time.get_ticks_msec()
	if now<ready_at.get(kind,0):
		return false
	for voice in pools[kind]:
		if not voice.playing:
			voice.play()
			ready_at[kind] = now+COOLDOWN[kind]
			return true
	return false

func reset():
	ready_at.clear()
	for voices in pools.values():
		for voice in voices:
			voice.stop()

# Short deterministic placeholder layers. No samples or files needed at runtime.
func synthesize(kind):
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var length = {glass=0.55,rumble=1.1,siren=1.35}[kind]
	var count = int(length*wav.mix_rate)
	data.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 413
	var low = 0.0
	var phase = 0.0
	for i in count:
		var t = float(i)/wav.mix_rate
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,0.09)
		var sample = 0.0
		match kind:
			"glass":
				sample = (0.44*noise+0.3*sin(TAU*2837*t)+0.26*sin(TAU*4211*t))*exp(-7*t)
			"rumble":
				sample = (low*1.9+0.48*sin(TAU*(86-33*t)*t))*exp(-2.9*t)
			"siren":
				phase += TAU*(650+175*sin(10*t))/wav.mix_rate
				sample = sin(phase)*0.34*sin(PI*t/length)
		var fade = minf(1,minf(t,length-t)*180)
		data.encode_s16(i*2,int(clampf(sample,-1,1)*fade*32767))
	wav.data = data
	return wav
