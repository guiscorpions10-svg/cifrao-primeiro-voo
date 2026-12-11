extends Node
## Áudio provisório: sons sintetizados em tools/gen_audio.py.
## Sem voz gravada. Bus SFX separado do Master (e um bus Music reservado).

const SFX := {
	"shot": "res://audio/shot.wav",
	"impact": "res://audio/impact.wav",
	"spark": "res://audio/spark.wav",
	"step": "res://audio/step.wav",
	"land": "res://audio/land.wav",
	"thruster_start": "res://audio/thruster_start.wav",
	"ui": "res://audio/ui.wav",
	"short": "res://audio/short.wav",
	"phone": "res://audio/phone.wav",
	"carpass": "res://audio/carpass.wav",
	"siren": "res://audio/siren.wav",
	"dog": "res://audio/dog.wav",
	"servo": "res://audio/servo.wav",
	"whoosh": "res://audio/whoosh.wav",
	"wind": "res://audio/wind.wav"
}

const THRUSTER_LOOP := "res://audio/thruster_loop.wav"

## Ambiência da noite. Níveis em dB no bus SFX (0 dB = nominal, master direto):
##   hum (poste)  -22  ·  vento -24  ·  carro passando -18
##   sirene distante -26  ·  latido ao longe -20
## One-shots sorteados: carro a cada 18–34 s, sirene 45–80 s, cão 24–44 s.
const AMBIENCE := {
	"hum": "res://audio/hum.wav",
	"wind": "res://audio/wind.wav",
	"carpass": "res://audio/carpass.wav",
	"siren": "res://audio/siren.wav",
	"dog": "res://audio/dog.wav"
}
const LVL_HUM := -22.0
const LVL_WIND := -24.0
const LVL_CAR := -18.0
const LVL_SIREN := -26.0
const LVL_DOG := -20.0

var _hum: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _amb_t := 6.0
var _next_car := 16.0
var _next_siren := 52.0
var _next_dog := 30.0

## Música da cidade: pad sintetizado, no bus Music. Abaixa na pausa.
const MUSIC := "res://audio/night_pad.wav"
const MUSIC_DB := -17.0
const MUSIC_DUCK_DB := -13.0

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var thruster: AudioStreamPlayer
var _thruster_level := -60.0
var music: AudioStreamPlayer
var _music_target := MUSIC_DB
const CUE_DB := -12.0
var cue: AudioStreamPlayer
var _cue_target := -80.0
var _cue_base := CUE_DB


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)

	thruster = AudioStreamPlayer.new()
	thruster.bus = "SFX"
	thruster.volume_db = -60.0
	add_child(thruster)
	if ResourceLoader.exists(THRUSTER_LOOP):
		var stream: AudioStream = load(THRUSTER_LOOP)
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * 22050.0)
		thruster.stream = stream
		thruster.play()

	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.volume_db = -60.0
	add_child(music)

	cue = AudioStreamPlayer.new()
	cue.bus = "Music"
	cue.volume_db = -60.0
	add_child(cue)


func _loop(name: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = db
	if ResourceLoader.exists(AMBIENCE[name]):
		var st: AudioStream = load(AMBIENCE[name])
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * 22050.0)
		p.stream = st
	add_child(p)
	p.play()
	return p


func start_ambience() -> void:
	if _hum != null:
		return
	_hum = _loop("hum", LVL_HUM)
	_wind = _loop("wind", LVL_WIND)
	start_music()


func start_music() -> void:
	if music == null or music.playing:
		return
	if not ResourceLoader.exists(MUSIC):
		return
	var st: AudioStream = load(MUSIC)
	if st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * 22050.0)
	music.stream = st
	_music_target = MUSIC_DB
	music.volume_db = -60.0
	music.play()


## A pausa abaixa a música; retomar devolve o nível.
func set_paused(paused: bool) -> void:
	_music_target = MUSIC_DB + (MUSIC_DUCK_DB if paused else 0.0)


## Trilha da cutscene: entra e sai com fade no bus Music.
func play_cutscene(name: String) -> void:
	var path := "res://audio/cine_%s.wav" % name
	if not ResourceLoader.exists(path):
		return
	var st: AudioStream = load(path)
	if st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * 22050.0)
	cue.stream = st
	_cue_base = CUE_DB
	_cue_target = _cue_base
	if not cue.playing:
		cue.volume_db = -60.0
		cue.play()
	_music_target = MUSIC_DB + MUSIC_DUCK_DB


func stop_cutscene() -> void:
	_cue_target = -60.0
	_music_target = MUSIC_DB


func _ambience_tick(delta: float) -> void:
	if _hum == null:
		return
	_amb_t += delta
	_next_car -= delta
	_next_siren -= delta
	_next_dog -= delta
	if _next_car <= 0.0:
		_next_car = randf_range(18.0, 34.0)
		play("carpass", LVL_CAR, randf_range(0.9, 1.1))
	if _next_siren <= 0.0:
		_next_siren = randf_range(45.0, 80.0)
		play("siren", LVL_SIREN, randf_range(0.95, 1.05))
	if _next_dog <= 0.0:
		_next_dog = randf_range(24.0, 44.0)
		play("dog", LVL_DOG, randf_range(0.95, 1.08))


func _process(delta: float) -> void:
	_ambience_tick(delta)
	if music != null and music.playing:
		music.volume_db = lerpf(music.volume_db, _music_target, clampf(delta * 6.0, 0.0, 1.0))
	if cue != null:
		cue.volume_db = lerpf(cue.volume_db, _cue_target, clampf(delta * 2.2, 0.0, 1.0))
		if _cue_target <= -59.0 and cue.volume_db <= -58.0 and cue.playing:
			cue.stop()


func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not SFX.has(sound):
		return
	var path: String = SFX[sound]
	if not ResourceLoader.exists(path):
		return
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = load(path)
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch, 0.4, 2.5)
	player.play()


## Chamado todo frame pelo player: liga/desliga e modula o loop do propulsor.
func set_thruster(on: bool, intensity: float = 0.0) -> void:
	if thruster == null or thruster.stream == null:
		return
	var target := -34.0 + clampf(intensity, 0.0, 1.0) * 22.0 if on else -60.0
	_thruster_level = lerpf(_thruster_level, target, 0.12)
	thruster.volume_db = _thruster_level
	thruster.pitch_scale = lerpf(0.85, 1.45, clampf(intensity, 0.0, 1.0))
