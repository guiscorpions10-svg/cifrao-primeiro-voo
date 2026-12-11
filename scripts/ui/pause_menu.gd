extends CanvasLayer
## Menu de pausa completo: retomar, mapa, configurações, progresso e sair.
## Esc ou P abre e fecha. O jogo congela de verdade (get_tree().paused) e o
## quadro parado aparece escurecido e desfocado atrás do painel.

const MapScript := preload("res://scripts/ui/map_overlay.gd")

const NAV := ["RETOMAR", "MAPA", "CONFIGURAÇÕES", "PROGRESSO", "SAIR"]
const SECTIONS := ["resume", "map", "settings", "progress", "quit"]

var _root: Control
var _panel: PanelContainer
var _nav: VBoxContainer
var _content: VBoxContainer
var _scroll: ScrollContainer
var _section_title: Label
var _section_sub: Label
var _status: Label
var _bg: TextureRect
var _dim: ColorRect
var _nav_buttons: Array[Button] = []
var _confirm: Control
var _map: Control
var _open := false
var _section := 0
var _prev_mouse := Input.MOUSE_MODE_VISIBLE
var _status_tween: Tween


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


# ------------------------------------------------------------------ montagem

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# fundo: cópia do quadro atual, reduzida e esticada = desfoque suave
	_bg = TextureRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.modulate = Color(0.62, 0.64, 0.68, 1.0)
	_root.add_child(_bg)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.010, 0.016, 0.022, 0.72)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)

	# cabeçalho
	var head := VBoxContainer.new()
	head.position = Vector2(140, 74)
	head.add_theme_constant_override("separation", 2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(head)

	var kicker := UIStyle.label("CAPÍTULO 1  ·  O PRIMEIRO VOO", 13, UIStyle.CYAN)
	head.add_child(kicker)
	var title := UIStyle.label("PAUSA", 46, UIStyle.TEXT)
	head.add_child(title)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(150, 2)
	rule.color = UIStyle.GOLD
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(rule)
	head.add_child(UIStyle.label("SANTA DALVA  ·  " + GameState.clock_text() + "  ·  " + GameState.player_name, 14, UIStyle.MUTED))

	# navegação
	_nav = VBoxContainer.new()
	_nav.position = Vector2(140, 232)
	_nav.custom_minimum_size = Vector2(340, 0)
	_nav.add_theme_constant_override("separation", 9)
	_root.add_child(_nav)

	for i in NAV.size():
		var b := Button.new()
		b.text = NAV[i]
		b.custom_minimum_size = Vector2(340, 52)
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(_on_nav.bind(i))
		b.focus_entered.connect(func() -> void: Audio.play("ui", -24.0, 1.25))
		UIStyle.tab(b, i == 0, 18)
		_nav.add_child(b)
		_nav_buttons.append(b)

	var hint := UIStyle.label("Esc retoma  ·  P retoma  ·  setas navegam", 12, UIStyle.DIM)
	hint.position = Vector2(140, 838)
	_root.add_child(hint)

	# painel de conteúdo
	_panel = PanelContainer.new()
	_panel.position = Vector2(520, 84)
	_panel.custom_minimum_size = Vector2(960, 740)
	_panel.add_theme_stylebox_override("panel", UIStyle.panel(0.94))
	_root.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	outer.add_child(top)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	_section_title = UIStyle.label("RETOMAR", 26, UIStyle.TEXT)
	titles.add_child(_section_title)
	_section_sub = UIStyle.label("", 13, UIStyle.MUTED)
	titles.add_child(_section_sub)
	_status = UIStyle.label("", 12, UIStyle.GREEN)
	_status.modulate.a = 0.0
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_status)

	outer.add_child(UIStyle.rule(UIStyle.CYAN))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	_scroll.add_child(_content)

	_build_confirm()
	_show_section(0)


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.visible = false
	_root.add_child(_confirm)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.012, 0.016, 0.78)
	_confirm.add_child(shade)

	var box := PanelContainer.new()
	box.position = Vector2(560, 330)
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_stylebox_override("panel", UIStyle.panel(0.99, UIStyle.GOLD))
	_confirm.add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	v.add_child(UIStyle.label("SAIR PARA O MENU?", 24, UIStyle.TEXT))
	v.add_child(UIStyle.rule(UIStyle.GOLD))
	v.add_child(UIStyle.label("O progresso vai para o save antes de sair.\nDá para continuar de onde parou pelo menu principal.", 14, UIStyle.MUTED))

	var b_save := UIStyle.small_button("SALVAR E SAIR", 16)
	b_save.custom_minimum_size = Vector2(0, 44)
	b_save.pressed.connect(func() -> void:
		GameState.save_game()
		_close()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	v.add_child(b_save)

	var b_drop := UIStyle.small_button("SAIR SEM SALVAR", 15)
	b_drop.custom_minimum_size = Vector2(0, 40)
	b_drop.pressed.connect(func() -> void:
		_close()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	v.add_child(b_drop)

	var b_cancel := UIStyle.small_button("CANCELAR", 15)
	b_cancel.custom_minimum_size = Vector2(0, 40)
	b_cancel.pressed.connect(_close_confirm)
	v.add_child(b_cancel)
	b_save.name = "ConfirmSave"


# ------------------------------------------------------------------- seções

func _clear_content() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


func _show_section(index: int, focus := true) -> void:
	if index == 4:
		_open_confirm()
		return
	_section = index
	for i in _nav_buttons.size():
		UIStyle.tab(_nav_buttons[i], i == index, 18)
	_clear_content()
	_map = null
	match SECTIONS[index]:
		"resume":
			_build_resume()
		"map":
			_build_map()
		"settings":
			_build_settings()
		"progress":
			_build_progress()
	# o mapa ocupa quase a tela toda: é planta, precisa de espaço
	if SECTIONS[index] == "map":
		_panel.position = Vector2(500, 20)
		_panel.custom_minimum_size = Vector2(1070, 858)
	else:
		_panel.position = Vector2(520, 84)
		_panel.custom_minimum_size = Vector2(960, 740)
	if focus and _nav_buttons.size() > index:
		_nav_buttons[index].grab_focus()


func _on_nav(index: int) -> void:
	Audio.play("ui", -12.0, 1.05)
	if index == 4:
		_open_confirm()
		return
	_show_section(index)


func _headline(title: String, sub: String) -> void:
	_section_title.text = title
	_section_sub.text = sub


func _build_resume() -> void:
	_headline("RETOMAR", "o jogo está congelado até você voltar")

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIStyle.panel(0.45))
	_content.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(UIStyle.label("MISSÃO ATUAL", 12, UIStyle.CYAN))
	var cur := GameState._first_undone()
	if cur == "":
		v.add_child(UIStyle.label("CAPÍTULO 1 CONCLUÍDO", 22, UIStyle.GREEN))
		v.add_child(UIStyle.label("Todas as 10 missões do capítulo foram fechadas.", 14, UIStyle.MUTED))
	else:
		for m in GameState.CHAPTER_MISSIONS:
			if String(m["id"]) == cur:
				v.add_child(UIStyle.label("M%02d — %s" % [int(cur.substr(1)) , String(m["name"])], 22, UIStyle.GOLD))
				v.add_child(UIStyle.label("%s  ·  %s" % [String(m["verb"]), String(m["place"])], 14, UIStyle.MUTED))
				break
	if Mission.is_running():
		v.add_child(UIStyle.rule(UIStyle.CYAN))
		var o := Mission.objective()
		v.add_child(UIStyle.label("OBJETIVO", 12, UIStyle.CYAN))
		v.add_child(UIStyle.label(String(o.get("text", "")), 18, UIStyle.TEXT))
		v.add_child(UIStyle.label(String(o.get("hint", "")), 13, UIStyle.MUTED))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	_content.add_child(stats)
	_stat_box(stats, "CAIXA", "R$ " + _fmt(GameState.money), UIStyle.GREEN)
	_stat_box(stats, "DÍVIDA", "R$ " + _fmt(GameState.debt), Color(0.92, 0.52, 0.42))
	_stat_box(stats, "ARMADURA", String(GameState.style()["nome"]), UIStyle.CYAN_BRIGHT)
	_stat_box(stats, "RELÓGIO", GameState.clock_text(), UIStyle.GOLD)

	_content.add_child(UIStyle.rule(UIStyle.DIM))
	_content.add_child(UIStyle.label("CONTROLES", 12, UIStyle.CYAN))
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 26)
	keys.add_theme_constant_override("v_separation", 3)
	_content.add_child(keys)
	for pair in [["WASD", "andar"], ["Mouse", "olhar"], ["Espaço", "voar"], ["E", "pousar / interagir"], ["Q", "atirar"], ["M", "mapa"], ["Esc / P", "pausa"]]:
		keys.add_child(UIStyle.label(String(pair[0]), 15, UIStyle.TEXT))
		keys.add_child(UIStyle.label(String(pair[1]), 15, UIStyle.MUTED))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	_content.add_child(spacer)
	var resume := UIStyle.small_button("RETOMAR  (Esc)", 19)
	resume.custom_minimum_size = Vector2(0, 50)
	resume.pressed.connect(_close)
	_content.add_child(resume)


func _stat_box(parent: HBoxContainer, label_text: String, value: String, color: Color) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.070, 0.080, 0.9)
	sb.border_color = Color(color.r, color.g, color.b, 0.30)
	sb.set_border_width_all(1)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.set_corner_radius_all(2)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	v.add_child(UIStyle.label(label_text, 11, UIStyle.MUTED))
	v.add_child(UIStyle.label(value, 18, color))
	parent.add_child(p)


func _build_map() -> void:
	_headline("MAPA DE SANTA DALVA", "roda ou pinça dá zoom · arraste para andar · as 10 missões do capítulo")
	_map = MapScript.new()
	_map.custom_minimum_size = Vector2(0, 700)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(_map)


func _build_progress() -> void:
	var done := GameState.missions_done_in_chapter()
	var total := GameState.CHAPTER_MISSIONS.size()
	_headline("PROGRESSO", "lido do save real, não de número fixo")

	_content.add_child(UIStyle.label("CAPÍTULO 1 — %d DE %d MISSÕES" % [done, total], 20, UIStyle.TEXT))
	var bar := UIStyle.bar(UIStyle.GOLD)
	bar.max_value = 100.0
	bar.value = GameState.chapter_percent()
	_content.add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	_content.add_child(row)
	_percent_block(row, "CAPÍTULO 1", GameState.chapter_percent(), UIStyle.GOLD)
	_percent_block(row, "TOTAL DO JOGO", GameState.total_percent(), UIStyle.CYAN_BRIGHT, "só o capítulo 1 existe nesta fatia")

	_content.add_child(UIStyle.rule(UIStyle.DIM))
	_content.add_child(UIStyle.label("RESUMO", 12, UIStyle.CYAN))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 4)
	_content.add_child(grid)
	var pairs := [
		["CAIXA", "R$ " + _fmt(GameState.money)],
		["DÍVIDA COM O ESPINELA", "R$ " + _fmt(GameState.debt)],
		["ARMADURA", String(GameState.style()["nome"]) + " — " + String(GameState.style()["tagline"])],
		["RELÓGIO", GameState.clock_text()],
		["MISSÕES FECHADAS", "%d de %d" % [done, total]],
		["MISSÃO ATUAL", (_mission_title(GameState._first_undone()) if GameState._first_undone() != "" else "nenhuma")]
	]
	for p in pairs:
		grid.add_child(UIStyle.label(String(p[0]), 13, UIStyle.MUTED))
		grid.add_child(UIStyle.label(String(p[1]), 15, UIStyle.TEXT))

	_content.add_child(UIStyle.rule(UIStyle.DIM))
	_content.add_child(UIStyle.label("UPGRADES DESBLOQUEADOS", 12, UIStyle.CYAN))
	var any := false
	for id in ["tanque", "casco", "propulsao"]:
		var lvl := GameState.upgrade_level(id)
		if lvl > 0:
			any = true
			var data: Dictionary = GameState.UPGRADES[id]
			_content.add_child(UIStyle.label("▲ %s nível %d  ·  %s" % [String(data["nome"]), lvl, String(data["efeito"])], 15, UIStyle.GREEN))
	if not any:
		_content.add_child(UIStyle.label("Nenhum upgrade comprado. A bancada da oficina tem tanque, casco e propulsão.", 14, UIStyle.MUTED))

	_content.add_child(UIStyle.rule(UIStyle.DIM))
	_content.add_child(UIStyle.label("MISSÕES DO CAPÍTULO", 12, UIStyle.CYAN))
	for m in GameState.CHAPTER_MISSIONS:
		var id := String(m["id"])
		var st := GameState.mission_state(id)
		var prefix := "✔" if st == "done" else ("▶" if st == "current" else "·")
		var col: Color = UIStyle.GREEN if st == "done" else (UIStyle.GOLD if st == "current" else UIStyle.DIM)
		_content.add_child(UIStyle.label("%s  %s — %s" % [prefix, id.to_upper(), String(m["name"])], 15, col))


func _percent_block(parent: HBoxContainer, title: String, value: float, color: Color, note := "") -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	v.add_child(UIStyle.label(title, 12, UIStyle.MUTED))
	v.add_child(UIStyle.label("%d%%" % int(round(value)), 34, color))
	var b := UIStyle.bar(color)
	b.value = value
	v.add_child(b)
	if note != "":
		v.add_child(UIStyle.label(note, 11, UIStyle.DIM))


func _build_settings() -> void:
	_headline("CONFIGURAÇÕES", "salvas em user://settings.cfg · valem na hora e na próxima sessão")

	_settings_slider("VOLUME DA MÚSICA", 0, 100, 1, GameState.music_volume * 100.0, "%d%%", func(v: float) -> void:
		GameState.music_volume = v / 100.0
		GameState.save_settings()
		GameState.apply_settings())

	_settings_slider("VOLUME DOS EFEITOS", 0, 100, 1, GameState.sfx_volume * 100.0, "%d%%", func(v: float) -> void:
		GameState.sfx_volume = v / 100.0
		GameState.save_settings()
		GameState.apply_settings())

	_settings_slider("SENSIBILIDADE DO MOUSE", 20, 250, 5, GameState.sensitivity * 100.0, "%.2fx", func(v: float) -> void:
		GameState.sensitivity = v / 100.0
		GameState.save_settings())

	_settings_slider("SENSIBILIDADE DO ANALÓGICO", 20, 250, 5, GameState.pad_sensitivity * 100.0, "%.2fx", func(v: float) -> void:
		GameState.pad_sensitivity = v / 100.0
		GameState.save_settings())

	_settings_slider("SUAVIDADE DA CÂMERA", 0, 100, 1, GameState.camera_smoothing * 100.0, "%d%%", func(v: float) -> void:
		GameState.camera_smoothing = v / 100.0
		GameState.save_settings())

	_settings_toggle("INVERTER EIXO Y", GameState.invert_y, func(on: bool) -> void:
		GameState.invert_y = on
		GameState.save_settings())

	_settings_toggle("VOZ", GameState.voice_enabled, func(on: bool) -> void:
		GameState.voice_enabled = on
		GameState.save_settings()
		GameState.apply_settings())

	_settings_toggle("CENAS CINEMATOGRÁFICAS", GameState.cinematics_enabled, func(on: bool) -> void:
		GameState.cinematics_enabled = on
		GameState.save_settings())

	_settings_toggle("TELA CHEIA", GameState.fullscreen, func(on: bool) -> void:
		GameState.fullscreen = on
		GameState.save_settings()
		GameState.apply_display())

	var qrow := _settings_row("QUALIDADE GRÁFICA")
	var q := OptionButton.new()
	q.custom_minimum_size = Vector2(230, 40)
	q.add_item("Baixa")
	q.add_item("Média")
	q.add_item("Alta")
	var idx := GameState.QUALITY_LEVELS.find(GameState.quality)
	q.selected = idx if idx >= 0 else 2
	q.item_selected.connect(func(i: int) -> void:
		GameState.set_quality(String(GameState.QUALITY_LEVELS[i]))
		Audio.play("ui", -10.0)
		_flash("qualidade aplicada: " + String(GameState.QUALITY_LEVELS[i])))
	qrow.add_child(q)

	_content.add_child(UIStyle.rule(UIStyle.DIM))
	_content.add_child(UIStyle.label("Qualidade baixa desliga sombras extras, MSAA e encurta a distância de visão e de sombra. Alta liga os três.", 13, UIStyle.MUTED))


func _settings_row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 48)
	_content.add_child(row)
	var l := UIStyle.label(text, 14, Color(0.72, 0.78, 0.80))
	l.custom_minimum_size = Vector2(330, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return row


func _settings_slider(text: String, lo: float, hi: float, step: float, value: float, fmt: String, cb: Callable) -> void:
	var row := _settings_row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(300, 26)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var out := UIStyle.label(fmt % value, 14, UIStyle.TEXT)
	out.custom_minimum_size = Vector2(80, 0)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(out)
	s.value_changed.connect(func(v: float) -> void:
		out.text = fmt % v
		cb.call(v)
		_flash("salvo"))


func _settings_toggle(text: String, value: bool, cb: Callable) -> void:
	var row := _settings_row(text)
	var c := CheckButton.new()
	c.button_pressed = value
	c.focus_mode = Control.FOCUS_ALL
	row.add_child(c)
	var on := UIStyle.label("LIGADO" if value else "DESLIGADO", 13, UIStyle.MUTED)
	on.custom_minimum_size = Vector2(90, 0)
	on.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(on)
	c.toggled.connect(func(pressed: bool) -> void:
		on.text = "LIGADO" if pressed else "DESLIGADO"
		cb.call(pressed)
		Audio.play("ui", -12.0)
		_flash("salvo"))


func _flash(text: String) -> void:
	_status.text = text
	_status.modulate.a = 1.0
	if _status_tween and _status_tween.is_valid():
		_status_tween.kill()
	_status_tween = create_tween()
	_status_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_status_tween.tween_interval(1.1)
	_status_tween.tween_property(_status, "modulate:a", 0.0, 0.5)


# ------------------------------------------------------------------- abrir/fechar

func toggle() -> void:
	if _open:
		_close()
	else:
		_open_menu()


func _open_menu() -> void:
	_open = true
	visible = true
	_prev_mouse = Input.mouse_mode
	_capture_background()
	_show_section(0, false)
	get_tree().paused = true
	Audio.set_paused(true)
	GameState.ui_modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_nav_buttons[0].grab_focus()
	Audio.play("ui", -10.0)
	# entrada suave: painel sobe 18 px e clareia
	_root.modulate.a = 0.0
	_panel.position.y = 108
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_root, "modulate:a", 1.0, 0.16)
	tw.tween_property(_panel, "position:y", 84.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _close() -> void:
	if _confirm.visible:
		_close_confirm()
	_open = false
	visible = false
	get_tree().paused = false
	Audio.set_paused(false)
	GameState.ui_modal = false
	Input.mouse_mode = _prev_mouse
	Audio.play("ui", -14.0, 0.92)


func _capture_background() -> void:
	if DisplayServer.get_name() == "headless" or DisplayServer.get_name() == "dummy":
		_bg.texture = null
		return
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	_bg.texture = ImageTexture.create_from_image(img)


func _open_confirm() -> void:
	_confirm.visible = true
	var b := _confirm.find_child("ConfirmSave", true, false) as Button
	if b:
		b.grab_focus()
	Audio.play("ui", -12.0, 0.85)


func _close_confirm() -> void:
	_confirm.visible = false
	_nav_buttons[_section].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if Cinema.playing:
		return
	if not _open:
		if event.is_action_pressed("menu"):
			toggle()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu"):
		if _confirm.visible:
			_close_confirm()
		elif _section != 0:
			_show_section(0)
			Audio.play("ui", -14.0, 0.92)
		else:
			_close()
		get_viewport().set_input_as_handled()


func _mission_title(id: String) -> String:
	for m in GameState.CHAPTER_MISSIONS:
		if String(m["id"]) == id:
			return "M" + id.substr(1) + " — " + String(m["name"])
	return "nenhuma"


func _fmt(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("-" if v < 0 else "") + out
