extends Node
## Estado global da fatia. Nome, estilo, dinheiro, upgrades, relógio.
## Nada aqui depende de cena: sobrevive à troca de oficina -> rua.

signal style_changed(style_id: String)
signal money_changed(amount: int)
signal stats_changed()
signal quality_changed(level: String)
signal settings_changed()
signal progress_changed()

const START_MONEY := 8000
const DEBT := 61400
const CLOCK_START := 20 * 60  # 20h00 em minutos

## Os três corpos do roteiro (docs/roteiro/04-armaduras-e-upgrades.md).
## Velocidades em m/s (km/h dividido por 3,6).
const STYLES := {
	"furtivo": {
		"nome": "Furtivo",
		"tagline": "Ninguém te ouve.",
		"descricao": "Cabos pretos foscos, propulsor elétrico, painel de micro-ondas no ombro. Frágil, silencioso, sem míssil.",
		"cor": Color(0.13, 0.14, 0.16),
		"acento": Color(0.22, 0.86, 1.0),
		"metal": 0.30,
		"rugosidade": 0.80,
		"silhueta": "fino",
		"velo_voo": 17.2,
		"velo_solo": 5.2,
		"tanque": 100.0,
		"casco": 60.0,
		"dano": 40.0,
		"ruido": 0.0
	},
	"pesado": {
		"nome": "Pesado",
		"tagline": "Ninguém te move.",
		"descricao": "Chapa de porta de cofre, pistão de prensa. Lento, aguenta dois mísseis, aterrissa rachando o asfalto.",
		"cor": Color(0.42, 0.43, 0.45),
		"acento": Color(1.0, 0.62, 0.18),
		"metal": 0.85,
		"rugosidade": 0.42,
		"silhueta": "grosso",
		"velo_voo": 13.3,
		"velo_solo": 3.6,
		"tanque": 90.0,
		"casco": 160.0,
		"dano": 100.0,
		"ruido": 3.0
	},
	"agil": {
		"nome": "Ágil",
		"tagline": "Ninguém te alcança.",
		"descricao": "Dois motores de cortador de grama com a carcaça laranja aparecendo. O mais rápido e o que tem menos tanque.",
		"cor": Color(0.30, 0.32, 0.35),
		"acento": Color(1.0, 0.45, 0.10),
		"metal": 0.55,
		"rugosidade": 0.55,
		"silhueta": "leve",
		"velo_voo": 26.4,
		"velo_solo": 6.4,
		"tanque": 55.0,
		"casco": 75.0,
		"dano": 65.0,
		"ruido": 1.5
	}
}

## Upgrades da fatia. Custo em R$. Nível máximo 2.
const UPGRADES := {
	"tanque": {
		"nome": "Tanque",
		"efeito": "+25 s de voo",
		"custos": [4200, 8400],
		"max": 2
	},
	"casco": {
		"nome": "Casco",
		"efeito": "+30 de casco",
		"custos": [5000, 9000],
		"max": 2
	},
	"propulsao": {
		"nome": "Propulsão",
		"efeito": "+2,2 m/s de voo",
		"custos": [3800, 7500],
		"max": 2
	}
}

var player_name: String = "Leo"
var style_id: String = "furtivo"
var money: int = START_MONEY
var debt: int = DEBT
var equipped: bool = false
var clock_minutes: int = CLOCK_START
var upgrades: Dictionary = {"tanque": 0, "casco": 0, "propulsao": 0}
var has_armor: bool = false
var input_blocked: bool = false  # true durante animação de montagem/construção
var ui_modal: bool = false       # true quando um painel está aberto (mouse livre)

# ------------------------------------------------------------------- opções
## Gravadas em user://settings.cfg.
var sensitivity := 1.0          # mouse
var pad_sensitivity := 1.0     # analógico
var invert_y := false
var quality := "alto"           # "baixo" | "medio" | "alto"
var fullscreen := false
var cinematics_enabled := true
var camera_smoothing := 0.35   # 0 = seco, 1 = cinematográfico
var music_volume := 0.75
var sfx_volume := 0.95
## Voz gravada nas falas. Desligada, fica só a legenda.
var voice_enabled := true
var pending_scene := ""

## Progresso do capítulo 1 (10 missões do roteiro). A lista é a fonte única do
## mapa e do painel de progresso.
const CHAPTER_MISSIONS := [
	{"id": "m01", "name": "PRIMEIRO VOO", "verb": "VOAR", "place": "Viaduto do Zinco"},
	{"id": "m02", "name": "O COFRE DO 74º", "verb": "ASSALTAR", "place": "Torre Sovereign"},
	{"id": "m03", "name": "VENTILAÇÃO", "verb": "ESPIAR", "place": "Torre Sovereign"},
	{"id": "m04", "name": "CURTO-CIRCUITO", "verb": "DESMANCHAR", "place": "Baixada dos Trilhos"},
	{"id": "m05", "name": "BANCADA", "verb": "MONTAR", "place": "Oficina da Rua da Vala"},
	{"id": "m06", "name": "A FOTO", "verb": "PROVAR", "place": "Morro do Sinal"},
	{"id": "m07", "name": "RESPOSTA", "verb": "DERRIBAR", "place": "Doca Seca"},
	{"id": "m08", "name": "DELEGACIA", "verb": "ENTREGAR", "place": "4º DP"},
	{"id": "m09", "name": "MEIA-NOITE", "verb": "ESCOLHER", "place": "Vila Esperança"},
	{"id": "m10", "name": "SOBRECARGA", "verb": "CORTAR", "place": "Torre Sovereign"}
]

## Só o capítulo 1 está escrito e jogável nesta fatia.
var missions_done: Array = []
var mission_current := "m01"
var seen_intro := false
## M05: o limitador de voz saiu (o CLÁUDIO pode discordar).
var claudio_voice := false
## M05: como a dívida foi resolvida — "quitada", "parcela", "recusada".
var debt_choice := ""
var torno_lost := false
## M08: protocolo da delegacia e a rádio da polícia ligada no HUD.
var protocol := ""
var police_radio := false
## M09: frentes salvas e a frente perdida.
var m09_saved: Array = []
var m09_lost := ""
## M10: o capítulo 1 fechou (o gancho do capítulo 2 fica no save).
var chapter1_done := false

## Ferramentas de desenvolvimento (F9 = ir ao objetivo atual, ?done=...).
## No build publicado ficam atrás de `debug_enabled`, que só vira true com
## ?dev=1 na URL. Sem isso o F9 não faz nada e a URL não pula missão: o jogo
## começa normal no menu.
const DEBUG_TOOLS := true
var debug_enabled := false

const SETTINGS_PATH := "user://settings.cfg"
const SAVE_PATH := "user://save.cfg"
const QUALITY_LEVELS := ["baixo", "medio", "alto"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	randomize()
	load_settings()
	_auto_quality()
	apply_settings()
	_read_dev_flag()


## ?dev=1 na URL liga as ferramentas de teste nesta sessão. Sem isso, o build
## publicado começa no menu e não tem atalho nenhum.
func _read_dev_flag() -> void:
	debug_enabled = false
	if not OS.has_feature("web"):
		return
	var q: Variant = JavaScriptBridge.eval("location.search", true)
	if typeof(q) == TYPE_STRING and String(q).find("dev=1") >= 0:
		debug_enabled = true


## Celular: começa em "medio" para o link web abrir sem engasgo. Só rebaixa
## se o jogador nunca escolheu qualidade no menu (não tem settings.cfg).
func _auto_quality() -> void:
	if quality != "alto":
		return
	if not OS.has_feature("web"):
		return
	if not DisplayServer.is_touchscreen_available():
		return
	if FileAccess.file_exists(SETTINGS_PATH):
		return
	quality = "medio"


func apply_settings() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	if not voice_enabled:
		var v := get_node_or_null("/root/Voice")
		if v != null:
			v.call("stop")
	apply_display()
	settings_changed.emit()


## Tela cheia de verdade. No headless do teste não há janela: ignora.
func apply_display() -> void:
	if DisplayServer.get_name() == "headless" or DisplayServer.get_name() == "dummy":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func _set_bus_volume(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


## Ajusta o ambiente conforme a qualidade escolhida (sem reiniciar o jogo).
func apply_quality(env: Environment) -> void:
	if env == null:
		return
	_global_quality()
	var low := quality == "baixo"
	var mid := quality == "medio"
	# caro → barato: "baixo" desliga SSAO, SSIL, glow, volumétrico e reduz a sombra
	env.ssao_enabled = not low
	env.ssao_intensity = 1.7 if not low else 0.0
	env.ssil_enabled = quality == "alto"
	env.glow_enabled = not low
	env.volumetric_fog_enabled = quality == "alto"
	env.fog_enabled = true
	if low:
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	elif mid:
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	else:
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
	if low:
		env.tonemap_exposure = 1.02
	elif mid:
		env.tonemap_exposure = 1.04
	else:
		env.tonemap_exposure = 1.05


## Ajustes que não vivem no Environment: MSAA, MSAA do viewport, distância de
## visão da câmera e alcance da sombra direcional.
func _global_quality() -> void:
	var vp := get_viewport()
	if vp:
		if quality == "alto":
			vp.msaa_3d = Viewport.MSAA_4X
		elif quality == "medio":
			vp.msaa_3d = Viewport.MSAA_2X
		else:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		var cam := vp.get_camera_3d()
		if cam:
			cam.far = 220.0 if quality == "alto" else (160.0 if quality == "medio" else 110.0)
	var far := 70.0 if quality == "alto" else (52.0 if quality == "medio" else 38.0)
	for n in get_tree().get_nodes_in_group("sun_light"):
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).directional_shadow_max_distance = far
	if get_tree().current_scene:
		for d in get_tree().current_scene.find_children("*", "DirectionalLight3D", true, false):
			(d as DirectionalLight3D).directional_shadow_max_distance = far


func set_quality(level: String) -> void:
	if not QUALITY_LEVELS.has(level):
		return
	quality = level
	_global_quality()
	save_settings()
	quality_changed.emit(quality)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "camera_smoothing", camera_smoothing)
	cfg.set_value("video", "cinematics", cinematics_enabled)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "voice", voice_enabled)
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("input", "pad_sensitivity", pad_sensitivity)
	cfg.set_value("input", "invert_y", invert_y)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	quality = String(cfg.get_value("video", "quality", quality))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	camera_smoothing = float(cfg.get_value("video", "camera_smoothing", camera_smoothing))
	cinematics_enabled = bool(cfg.get_value("video", "cinematics", cinematics_enabled))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	voice_enabled = bool(cfg.get_value("audio", "voice", voice_enabled))
	sensitivity = float(cfg.get_value("input", "sensitivity", sensitivity))
	pad_sensitivity = float(cfg.get_value("input", "pad_sensitivity", pad_sensitivity))
	invert_y = bool(cfg.get_value("input", "invert_y", invert_y))


# --------------------------------------------------------------- progresso

func is_mission_done(id: String) -> bool:
	return missions_done.has(id)


## "done" | "current" | "locked" — calculado só do save real.
func mission_state(id: String) -> String:
	if is_mission_done(id):
		return "done"
	var next := _first_undone()
	return "current" if id == next else "locked"


func _first_undone() -> String:
	if not is_mission_done(mission_current) and mission_current != "":
		return mission_current
	for m in CHAPTER_MISSIONS:
		if not is_mission_done(String(m["id"])):
			return String(m["id"])
	return ""


func complete_mission(id: String) -> void:
	if id == "" or is_mission_done(id):
		return
	missions_done.append(id)
	var idx := 0
	for i in CHAPTER_MISSIONS.size():
		if String(CHAPTER_MISSIONS[i]["id"]) == id:
			idx = i
			break
	mission_current = String(CHAPTER_MISSIONS[idx + 1]["id"]) if idx + 1 < CHAPTER_MISSIONS.size() else ""
	progress_changed.emit()
	save_game()


func missions_done_in_chapter() -> int:
	var n := 0
	for m in CHAPTER_MISSIONS:
		if is_mission_done(String(m["id"])):
			n += 1
	return n


func chapter_percent() -> float:
	return float(missions_done_in_chapter()) / float(CHAPTER_MISSIONS.size()) * 100.0


## Porcentagem total do jogo. Só o capítulo 1 existe nesta fatia, então a
## conta é a mesma — mas fica separada para quando os outros capítulos entrarem.
func total_percent() -> float:
	return chapter_percent()


# --------------------------------------------------------------------- save

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "style", style_id)
	cfg.set_value("player", "money", money)
	cfg.set_value("player", "debt", debt)
	cfg.set_value("player", "has_armor", has_armor)
	cfg.set_value("player", "equipped", equipped)
	cfg.set_value("world", "clock", clock_minutes)
	cfg.set_value("world", "upgrades", upgrades)
	cfg.set_value("world", "missions_done", missions_done)
	cfg.set_value("world", "mission_current", mission_current)
	cfg.set_value("world", "seen_intro", seen_intro)
	# chave "telo_voice" é legado (saves antigos); o campo agora é claudio_voice
	cfg.set_value("world", "telo_voice", claudio_voice)
	cfg.set_value("world", "debt_choice", debt_choice)
	cfg.set_value("world", "torno_lost", torno_lost)
	cfg.set_value("world", "protocol", protocol)
	cfg.set_value("world", "police_radio", police_radio)
	cfg.set_value("world", "m09_saved", m09_saved)
	cfg.set_value("world", "m09_lost", m09_lost)
	cfg.set_value("world", "chapter1_done", chapter1_done)
	cfg.save(SAVE_PATH)


func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	player_name = String(cfg.get_value("player", "name", player_name))
	style_id = String(cfg.get_value("player", "style", style_id))
	money = int(cfg.get_value("player", "money", money))
	debt = int(cfg.get_value("player", "debt", debt))
	has_armor = bool(cfg.get_value("player", "has_armor", has_armor))
	equipped = bool(cfg.get_value("player", "equipped", equipped))
	clock_minutes = int(cfg.get_value("world", "clock", clock_minutes))
	var up = cfg.get_value("world", "upgrades", upgrades)
	if up is Dictionary:
		upgrades = up
	var md = cfg.get_value("world", "missions_done", missions_done)
	if md is Array:
		missions_done = md
	mission_current = String(cfg.get_value("world", "mission_current", mission_current))
	seen_intro = bool(cfg.get_value("world", "seen_intro", seen_intro))
	claudio_voice = bool(cfg.get_value("world", "telo_voice", claudio_voice))
	debt_choice = String(cfg.get_value("world", "debt_choice", debt_choice))
	torno_lost = bool(cfg.get_value("world", "torno_lost", torno_lost))
	protocol = String(cfg.get_value("world", "protocol", protocol))
	police_radio = bool(cfg.get_value("world", "police_radio", police_radio))
	var ms = cfg.get_value("world", "m09_saved", m09_saved)
	if ms is Array:
		m09_saved = ms
	m09_lost = String(cfg.get_value("world", "m09_lost", m09_lost))
	chapter1_done = bool(cfg.get_value("world", "chapter1_done", chapter1_done))
	progress_changed.emit()
	money_changed.emit(money)
	stats_changed.emit()
	style_changed.emit(style_id)
	return true


## Troca de cena com tela de carregamento (oficina <-> rua).
func goto_scene(path: String) -> void:
	pending_scene = path
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/loading.tscn")


func _setup_input() -> void:
	# Ações criadas em código: sem depender da serialização do project.godot.
	_add_action("move_forward", [KEY_W, KEY_UP])
	_add_action("move_back", [KEY_S, KEY_DOWN])
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("sprint", [KEY_SHIFT])
	_add_action("thruster", [KEY_SPACE])
	_add_action("interact", [KEY_E])
	_add_action("toggle_map", [KEY_M, KEY_TAB])
	_add_action("menu", [KEY_ESCAPE, KEY_P])
	_add_action("attack", [KEY_Q])
	_add_action("debug_teleport", [KEY_F9])
	_add_action("debug_short", [KEY_F10])
	_add_action("debug_cine", [KEY_F7])
	_add_action("cine_skip", [KEY_ESCAPE, KEY_B])
	var skip_btn := InputEventJoypadButton.new()
	skip_btn.button_index = JOY_BUTTON_B
	InputMap.action_add_event("cine_skip", skip_btn)
	if not InputMap.has_action("attack"):
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)


func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func select_style(id: String) -> void:
	if not STYLES.has(id):
		return
	style_id = id
	style_changed.emit(style_id)


func style() -> Dictionary:
	var s: Dictionary = STYLES[style_id].duplicate()
	s["id"] = style_id
	return s


func stats() -> Dictionary:
	var s: Dictionary = STYLES[style_id].duplicate()
	s["id"] = style_id
	s["tanque"] = float(s["tanque"]) + 25.0 * float(upgrades["tanque"])
	s["casco"] = float(s["casco"]) + 30.0 * float(upgrades["casco"])
	s["velo_voo"] = float(s["velo_voo"]) + 2.2 * float(upgrades["propulsao"])
	return s


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_cost(id: String) -> int:
	var data: Dictionary = UPGRADES[id]
	var lvl := upgrade_level(id)
	var custos: Array = data["custos"]
	if lvl >= int(data["max"]):
		return -1
	return int(custos[lvl])


func can_buy(id: String) -> bool:
	var c := upgrade_cost(id)
	return c > 0 and money >= c


func buy_upgrade(id: String) -> bool:
	if not can_buy(id):
		return false
	var c := upgrade_cost(id)
	money -= c
	upgrades[id] = upgrade_level(id) + 1
	money_changed.emit(money)
	stats_changed.emit()
	return true


func spend(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true


func earn(amount: int) -> void:
	money += amount
	money_changed.emit(money)


## Pagamento de missão: entra no caixa e abate a dívida com o Espinela.
func award_mission(amount: int) -> void:
	money += amount
	debt = maxi(0, debt - amount)
	money_changed.emit(money)
	stats_changed.emit()


func advance(minutes: int) -> void:
	clock_minutes += minutes
	Claudio.check_clock(clock_minutes)


func clock_text() -> String:
	var h := (clock_minutes / 60) % 24
	var m := clock_minutes % 60
	return "%02dh%02d" % [h, m]


func reset() -> void:
	player_name = "Leo"
	style_id = "furtivo"
	money = START_MONEY
	debt = DEBT
	equipped = false
	has_armor = false
	clock_minutes = CLOCK_START
	upgrades = {"tanque": 0, "casco": 0, "propulsao": 0}
	missions_done = []
	mission_current = "m01"
	seen_intro = false
	claudio_voice = false
	debt_choice = ""
	torno_lost = false
	protocol = ""
	police_radio = false
	m09_saved = []
	m09_lost = ""
	chapter1_done = false
	progress_changed.emit()
