extends Control
## Tela de carregamento entre oficina e rua: título, dica e barra de progresso
## alimentada pelo carregamento em thread da cena de destino.

var _status: Label
var _bar: ProgressBar
var _hint: Label
var _elapsed := 0.0
var _loaded := false

const HINTS := [
	"O propulsor esquenta. O tanque não perdoa.",
	"Segure ESPAÇO para subir; E corta o motor e desce.",
	"O repulsor recarrega sozinho — não atire no vazio.",
	"Q atira. A mira abre sozinha se você estiver perto do alvo.",
	"Esc pausa. Ninguém julga quem pausa no meio do voo."
]


func _ready() -> void:
	GameState.input_blocked = false
	GameState.ui_modal = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_build()
	if GameState.pending_scene == "":
		GameState.pending_scene = "res://scenes/workshop.tscn"
	ResourceLoader.load_threaded_request(GameState.pending_scene)


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.030, 0.038)
	add_child(bg)

	var glow := ColorRect.new()
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.color = Color(0.06, 0.10, 0.13, 0.35)
	add_child(glow)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-300, -70)
	vbox.custom_minimum_size = Vector2(600, 0)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var k := Label.new()
	k.text = "PROJETO CIFRÃO"
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", 13)
	k.add_theme_color_override("font_color", Color(0.36, 0.68, 0.80))
	vbox.add_child(k)

	var title := Label.new()
	title.text = GameState.clock_text() + "  ·  VILA ZINCO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.93, 0.91, 0.85))
	vbox.add_child(title)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(gap)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(600, 4)
	_bar.show_percentage = false
	_bar.max_value = 100.0
	_bar.value = 0.0
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.10, 0.12, 0.14, 0.9)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.55, 0.85, 0.95)
	_bar.add_theme_stylebox_override("background", bg_style)
	_bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(_bar)

	_status = Label.new()
	_status.text = "carregando…"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", Color(0.55, 0.58, 0.60))
	vbox.add_child(_status)

	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position = Vector2(-380, -120)
	_hint.custom_minimum_size = Vector2(760, 0)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.text = "CLÁUDIO: " + String(HINTS[randi() % HINTS.size()])
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.45, 0.62, 0.70))
	add_child(_hint)


func _process(delta: float) -> void:
	_elapsed += delta
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(GameState.pending_scene, progress)
	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var pct := float(progress[0]) * 100.0 if progress.size() > 0 else 0.0
			_bar.value = lerpf(_bar.value, maxf(pct, 8.0), 0.25)
			_status.text = "carregando… %d%%" % int(_bar.value)
		ResourceLoader.THREAD_LOAD_LOADED:
			_bar.value = 100.0
			_status.text = "pronto"
			if not _loaded and _elapsed > 1.1:
				_loaded = true
				_finish()
		_:
			_status.text = "falha ao carregar — voltando à oficina"
			GameState.pending_scene = "res://scenes/workshop.tscn"
			_loaded = true
			ResourceLoader.load_threaded_request(GameState.pending_scene)


func _finish() -> void:
	var packed: PackedScene = ResourceLoader.load_threaded_get(GameState.pending_scene)
	if packed == null:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	await get_tree().create_timer(0.35).timeout
	get_tree().change_scene_to_packed(packed)
