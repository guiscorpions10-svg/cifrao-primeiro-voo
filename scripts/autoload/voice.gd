extends Node
## Voz do capítulo 1: falas em pt-BR geradas offline pelo Piper 1.3
## (tools/gen_voice.py). O mapa data/voice.json liga "QUEM|texto" ao .ogg.
## Tocar é opcional: GameState.voice_enabled (configurações → VOZ).

const MAP_PATH := "res://data/voice.json"

var _map: Dictionary = {}
var _player: AudioStreamPlayer
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "VoicePlayer"
	_player.bus = "SFX"
	_player.volume_db = -3.0
	add_child(_player)
	if not FileAccess.file_exists(MAP_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_map = parsed


## Nome do personagem normalizado: "Cláudio" e "CLÁUDIO" caem na mesma chave.
func normalize_who(who: String) -> String:
	return who.strip_edges().to_upper()


func key_for(who: String, text: String) -> String:
	return "%s|%s" % [normalize_who(who), text.strip_edges()]


func has_voice(who: String, text: String) -> bool:
	return _map.has(key_for(who, text))


## Toca a fala e devolve a duração em segundos (0 = sem áudio).
## Sem áudio para o texto, sem voz ligada ou mapa ausente: silêncio
## e a legenda continua, que é o comportamento antigo.
func play(who: String, text: String) -> float:
	if not GameState.voice_enabled:
		return 0.0
	var entry: Variant = _map.get(key_for(who, text))
	if typeof(entry) != TYPE_DICTIONARY:
		return 0.0
	var path := "res://" + String((entry as Dictionary).get("file", ""))
	if path == "res://":
		return 0.0
	var stream: AudioStream = _cache.get(path)
	if stream == null:
		if not ResourceLoader.exists(path):
			return 0.0
		stream = load(path)
		if stream == null:
			return 0.0
		_cache[path] = stream
	_player.stream = stream
	_player.play()
	return float(stream.get_length())


func stop() -> void:
	if _player:
		_player.stop()


func is_speaking() -> bool:
	return _player != null and _player.playing


func line_count() -> int:
	return _map.size()
