extends Control
## Opções: qualidade gráfica, volume de música e efeitos, sensibilidade.
## Navegável por teclado (setas + Enter) e por mouse.

signal closed

var _quality: OptionButton
var _music: HSlider
var _sfx: HSlider
var _voice: CheckButton
var _sens: HSlider
var _music_value: Label
var _sfx_value: Label
var _sens_value: Label
var _back: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1600, 900)
	_build()
	refresh()


func _build() -> void:
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(1600, 900)
	dim.color = Color(0.015, 0.020, 0.026, 0.86)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(460, 215)
	panel.size = Vector2(680, 528)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.065, 0.97)
	sb.border_color = Color(0.28, 0.55, 0.66, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "OPÇÕES"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.93, 0.91, 0.85))
	vbox.add_child(title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.30, 0.52, 0.60, 0.5)
	vbox.add_child(rule)

	# qualidade
	var qrow := _row(vbox, "QUALIDADE GRÁFICA")
	_quality = OptionButton.new()
	_quality.custom_minimum_size = Vector2(220, 38)
	_quality.add_item("Baixo")
	_quality.add_item("Médio")
	_quality.add_item("Alto")
	_quality.item_selected.connect(_on_quality)
	qrow.add_child(_quality)

	# volumes
	_music_value = Label.new()
	var mrow := _row(vbox, "MÚSICA")
	_music = _slider(mrow, _music_value, 0, 100, 1)
	_music.value_changed.connect(_on_music)

	_sfx_value = Label.new()
	var srow := _row(vbox, "EFEITOS")
	_sfx = _slider(srow, _sfx_value, 0, 100, 1)
	_sfx.value_changed.connect(_on_sfx)

	# voz das falas: desligada, fica só a legenda
	var vrow := _row(vbox, "VOZ")
	_voice = CheckButton.new()
	_voice.text = "FALAS FALADAS"
	_voice.custom_minimum_size = Vector2(220, 38)
	_voice.toggled.connect(_on_voice)
	vrow.add_child(_voice)

	_sens_value = Label.new()
	var arow := _row(vbox, "SENSIBILIDADE")
	_sens = _slider(arow, _sens_value, 30, 220, 5)
	_sens.value_changed.connect(_on_sens)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(gap)

	_back = Button.new()
	_back.text = "VOLTAR"
	_back.custom_minimum_size = Vector2(180, 44)
	_back.add_theme_font_size_override("font_size", 17)
	_back.pressed.connect(func() -> void:
		GameState.save_settings()
		closed.emit())
	vbox.add_child(_back)

	var hint := Label.new()
	hint.text = "Setas para navegar  ·  Enter para escolher  ·  Esc para voltar"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.50, 0.54, 0.56))
	vbox.add_child(hint)


func _row(parent: VBoxContainer, label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, 42)
	parent.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(230, 0)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.66, 0.70, 0.72))
	row.add_child(l)
	return row


func _slider(row: HBoxContainer, value_label: Label, lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(250, 26)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 14)
	value_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.90))
	row.add_child(value_label)
	return s


func refresh() -> void:
	var idx := GameState.QUALITY_LEVELS.find(GameState.quality)
	_quality.selected = idx if idx >= 0 else 2
	_music.value = GameState.music_volume * 100.0
	_sfx.value = GameState.sfx_volume * 100.0
	_voice.button_pressed = GameState.voice_enabled
	_sens.value = GameState.sensitivity * 100.0
	_update_labels()


func _update_labels() -> void:
	_music_value.text = "%d%%" % int(_music.value)
	_sfx_value.text = "%d%%" % int(_sfx.value)
	_sens_value.text = "%.2fx" % (float(_sens.value) / 100.0)


func _on_quality(index: int) -> void:
	GameState.set_quality(String(GameState.QUALITY_LEVELS[index]))
	Audio.play("ui", -10.0)


func _on_music(v: float) -> void:
	GameState.music_volume = v / 100.0
	GameState.apply_settings()
	_update_labels()


func _on_sfx(v: float) -> void:
	GameState.sfx_volume = v / 100.0
	GameState.apply_settings()
	_update_labels()


func _on_voice(on: bool) -> void:
	GameState.voice_enabled = on
	GameState.apply_settings()
	GameState.save_settings()


func _on_sens(v: float) -> void:
	GameState.sensitivity = v / 100.0
	_update_labels()


func focus_first() -> void:
	_back.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		GameState.save_settings()
		closed.emit()
		get_viewport().set_input_as_handled()
