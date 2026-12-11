extends Control
## Menu inicial: título, CONTINUAR (se houver save), NOVO JOGO, OPÇÕES, SAIR.
## Navegável por teclado (setas + Enter) e por mouse.

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")

var _options: Control
var _first: Button


func _ready() -> void:
	GameState.input_blocked = false
	GameState.ui_modal = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	if _first:
		_first.grab_focus()


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.028, 0.034, 0.042)
	add_child(bg)

	# brilho de sódio da rua entrando pela direita, em degradê suave
	var glow := TextureRect.new()
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.texture = _glow_texture()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	# linha de horizonte
	var horizon := ColorRect.new()
	horizon.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	horizon.offset_top = -210
	horizon.offset_bottom = -209
	horizon.color = Color(0.32, 0.42, 0.46, 0.30)
	add_child(horizon)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	vbox.position = Vector2(140, -190)
	vbox.custom_minimum_size = Vector2(760, 0)
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var k := Label.new()
	k.text = "CAPÍTULO 1  ·  O PRIMEIRO VOO"
	k.add_theme_font_size_override("font_size", 13)
	k.add_theme_color_override("font_color", Color(0.38, 0.70, 0.82))
	vbox.add_child(k)

	var title := Label.new()
	title.text = "PROJETO CIFRÃO"
	title.add_theme_font_size_override("font_size", 78)
	title.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	vbox.add_child(title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(340, 2)
	rule.color = Color(0.83, 0.55, 0.24)
	vbox.add_child(rule)

	var sub := Label.new()
	sub.text = "O Primeiro Voo"
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(0.84, 0.63, 0.31))
	vbox.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 34)
	vbox.add_child(gap)

	if GameState.has_save():
		_first = _menu_button(vbox, "CONTINUAR", _on_continue, true)
		_menu_button(vbox, "NOVO JOGO", _on_new_game, false)
	else:
		_first = _menu_button(vbox, "NOVO JOGO", _on_new_game, true)

	_menu_button(vbox, "OPÇÕES", _on_options, false)
	_menu_button(vbox, "SAIR", _on_quit, false)

	var footer := Label.new()
	footer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	footer.position = Vector2(140, -58)
	footer.text = "Godot 4.7  ·  fatia 1: oficina, primeiro voo, Vila Zinco  ·  teclado e mouse"
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.40, 0.44, 0.46))
	add_child(footer)


func _glow_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.45, 0.20, 0.06, 0.30),
		Color(0.95, 0.55, 0.22, 0.42),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 8
	return tex


func _menu_button(parent: VBoxContainer, text: String, cb: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 48 if primary else 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19 if primary else 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.13, 0.15, 0.55) if primary else Color(0.06, 0.07, 0.08, 0.35)
	normal.border_color = Color(0.35, 0.62, 0.72, 0.35)
	normal.set_border_width_all(1)
	normal.content_margin_left = 18
	normal.set_corner_radius_all(3)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.24, 0.28, 0.85)
	hover.border_color = Color(0.55, 0.85, 0.95, 0.85)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(0.95, 0.72, 0.35, 0.95)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: Audio.play("ui", -22.0, 1.2))
	parent.add_child(b)
	return b


func _on_continue() -> void:
	if GameState.load_game():
		GameState.goto_scene("res://scenes/workshop.tscn")


func _on_new_game() -> void:
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/character_creation.tscn")


func _on_options() -> void:
	_options = OptionsMenu.new()
	add_child(_options)
	_options.closed.connect(func() -> void:
		_options.queue_free()
		_options = null
		if _first:
			_first.grab_focus())
	_options.focus_first()


func _on_quit() -> void:
	get_tree().quit()
