extends Node

const LIMITS = {glass=3, rumble=2, siren=2, groan=2, thud=2, concrete=2,swish=2,punch=2,crush=2,slam=1,hook=1}
const COOLDOWN = {glass=80, rumble=120, siren=100,groan=180,thud=145,concrete=70,swish=90,punch=50,crush=130,slam=190,hook=130}
# Each hand and finisher has its own timbre. A separate, deterministic
# cycle varies the incidental material sounds without touching gameplay RNG.
const TAKES = {
	"punch":[preload("res://assets/foley/jab.wav"),preload("res://assets/foley/cross.wav")],
	"crush":[preload("res://assets/foley/hammer.wav"),preload("res://assets/foley/sweep.wav")],
	"hook":[preload("res://assets/foley/tether.wav")],
	"slam":[preload("res://assets/foley/belly.wav")],
	"swish":[preload("res://assets/foley/whoosh.wav")],
	"groan":[preload("res://assets/foley/strain.wav")],
	"glass":[preload("res://assets/foley/glass_a.wav"),preload("res://assets/foley/glass_b.wav")],
	"concrete":[preload("res://assets/foley/gravel_a.wav"),preload("res://assets/foley/gravel_b.wav")],
}
const LEVEL_DB = {punch=-10.3,crush=-8.8,hook=-10.7,slam=-9.3,swish=-16.8,glass=-21.4,
	concrete=-17.6,groan=-17.5,rumble=-14.0,thud=-16.1,siren=-17.}
var takes := {}
var pools := {}
var ready_at := {}
var last_played := {}

func _ready():
	# Standalone launches load the bus layout at boot. When a release PCK is
	# mounted after audio initialization, install the same exported resource.
	if AudioServer.get_bus_index("SFX")<0 or AudioServer.get_bus_index("Ambience")<0:
		AudioServer.set_bus_layout(preload("res://default_bus_layout.tres"))
	if AudioServer.get_bus_index("SFX")<0 or AudioServer.get_bus_index("Ambience")<0:
		push_error("Audio bus layout unavailable")
	for kind in LIMITS:
		var clip = TAKES[kind][0] if TAKES.has(kind) else synthesize(kind)
		pools[kind] = []
		for i in LIMITS[kind]:
			var voice = AudioStreamPlayer.new()
			voice.bus = &"Master"
			voice.stream = clip
			voice.volume_db = LEVEL_DB[kind]
			add_child(voice)
			pools[kind].append(voice)
	EventBus.effect.connect(on_effect)

func on_effect(kind,_at):
	if kind=="glass":
		cue("glass")
	elif kind in ["dust","fire"]:
		cue("rumble")

func cue(kind,pitch:=1.,hand:=-1):
	var now = Time.get_ticks_msec()
	if now<ready_at.get(kind,0):
		return false
	for voice in pools[kind]:
		if not voice.playing:
			if TAKES.has(kind):
				var cycle:int=takes.get(kind,0)
				var bank:Array=TAKES[kind]
				var pick:int=cycle if hand<0 else hand
				voice.stream=bank[pick%bank.size()]
				pitch*=[1.,.982,1.016,.994][cycle%4]
				takes[kind]=cycle+1
			voice.pitch_scale=pitch
			voice.play()
			last_played[kind]=Engine.get_physics_frames()
			ready_at[kind] = now+COOLDOWN[kind]
			return true
	return false

func reset():
	takes.clear()
	ready_at.clear()
	last_played.clear()
	for voices in pools.values():
		for voice in voices:
			voice.stop()

# Compact mono signals for the sirens and background rumble.
func synthesize(kind):
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var length = {rumble=1.1,siren=1.35,thud=1.4}[kind]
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
			"rumble":
				sample = (low*1.9+0.48*sin(TAU*(86-33*t)*t))*exp(-2.9*t)
			"thud":
				sample = .84*sin(TAU*(44.-11.*t)*t)*exp(-3.1*t)+low*.6*exp(-2.*t)+noise*.19*exp(-2.3*t)
			"siren":
				phase += TAU*(650+175*sin(10*t))/wav.mix_rate
				sample = sin(phase)*0.34*sin(PI*t/length)
		var fade = minf(1,minf(t,length-t)*180)
		data.encode_s16(i*2,int(clampf(sample,-1,1)*fade*32767))
	wav.data = data
	return wav

var music: AudioStreamPlayer
var accents := []

func broadcast(enabled:bool,menu:=false):
	for voices in pools.values():
		for voice in voices: voice.bus=&"SFX" if enabled else &"Master"
	if not enabled:
		if music: music.stop()
		for voice in accents: voice.stop()
		return
	if not music:
		music=AudioStreamPlayer.new()
		music.process_mode=PROCESS_MODE_ALWAYS
		music.bus=&"Ambience"
		var song=load("res://assets/broadcast/bulletin.wav").duplicate()
		song.loop_mode=AudioStreamWAV.LOOP_FORWARD
		song.loop_end=roundi(song.get_length()*song.mix_rate)
		music.stream=song
		add_child(music)
	music.volume_db=-11. if menu else -17.
	if not music.playing: music.play()

func jingle(id:String, volume:=-7.):
	if DisplayServer.get_name()=="headless": return
	var voice
	for v in accents:
		if not v.playing:
			voice=v
			break
	if not voice:
		if accents.size()>=8: return
		voice=AudioStreamPlayer.new()
		voice.process_mode=PROCESS_MODE_ALWAYS
		voice.bus=&"SFX"
		add_child(voice)
		accents.append(voice)
	voice.stream=load("res://assets/broadcast/"+id+".wav")
	voice.volume_db=volume
	voice.play()
