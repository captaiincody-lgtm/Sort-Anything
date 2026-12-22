extends Node
## Room beds stay independent of records and the music toggle.
const LEVEL := {"bedroom":-16., "hallway":-21., "porch":-16., "halloween":-17., "parlour":-18.,
	"potion_pantry":-16., "aquarium":-15., "deep":-12., "garage":-17.}
var room := ""
var underwater := false
var _voices := {}
var _low_pass := AudioEffectLowPassFilter.new()
var _music_bus := -1
var _cut := 0.
var _depth := 0.
var _silent := false

func _ready() -> void:
	_music_bus = AudioServer.get_bus_index("Music")
	_low_pass.cutoff_hz = 20000.
	_low_pass.resonance = .12
	AudioServer.add_bus_effect(_music_bus,_low_pass)
	AudioServer.set_bus_effect_enabled(_music_bus,0,false)

func enter(key: String) -> void:
	room = key
	underwater = false
	_depth = 0.
	_silent = false
	_start(key)
	if key=="aquarium": _start("deep")

func _start(key: String) -> void:
	if _voices.has(key): return
	var player := AudioStreamPlayer.new()
	player.bus = "Ambience"
	var loop := load("res://assets/audio/air_"+key+".ogg") as AudioStreamOggVorbis
	loop.loop = true
	player.stream = loop
	player.volume_db = -80.
	add_child(player)
	_voices[key] = player
	player.play()

func dive(submerged: bool, depth: float) -> void:
	underwater = submerged and room=="aquarium"
	_depth = clampf(depth,0.,1.) if underwater else 0.

func hush(value: bool) -> void:
	_silent = value
	if value:
		for voice in _voices.values(): voice.volume_db = -80.

func _process(delta: float) -> void:
	var wanted := (1.+_depth) if underwater else 0.
	if _cut!=wanted:
		_cut = move_toward(_cut,wanted,delta*2.8)
		_low_pass.cutoff_hz = 20000.*pow(.12,minf(_cut,1.))*pow(.47,maxf(0.,_cut-1.))
		AudioServer.set_bus_effect_enabled(_music_bus,0,_cut>0.)
	var active := "deep" if underwater else room
	for key in _voices.keys():
		var voice: AudioStreamPlayer = _voices[key]
		var target := db_to_linear(float(LEVEL[key])) if key==active and not _silent else 0.
		var gain := lerpf(voice.volume_linear,target,1.-exp(-delta*4.4))
		voice.volume_linear = maxf(.0001,gain)
		if key!=room and not (key=="deep" and room=="aquarium") and gain<.0002:
			voice.queue_free()
			_voices.erase(key)
