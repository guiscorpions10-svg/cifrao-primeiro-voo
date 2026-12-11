extends Control
## Criação: o jogador digita o nome e escolhe o corpo.
## A escolha muda números de verdade — não é cor.

var selected := "furtivo"
var name_edit: LineEdit
var detail: Label
var stat_labels: Dictionary = {}
var card_buttons: Dictionary = {}


func _ready() -> void:
	selected = GameState.style_id
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.05, 0.058)
	add_child(bg)

	var header := Label.new()
	header.position = Vector2(90, 56)
	header.text = "QUEM VESTE A ARMADURA"
	header.add_theme_font_size_override("font_size", 34)
	header.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	add_child(header)

	var sub := Label.new()
	sub.position = Vector2(92, 100)
	sub.text = "O nome aparece no CLÁUDIO, no rádio e no post. O corpo decide como você voa."
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.58, 0.62, 0.64))
	add_child(sub)

	var name_label := Label.new()
	name_label.position = Vector2(92, 152)
	name_label.text = "NOME"
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", Color(0.45, 0.70, 0.82))
	add_child(name_label)

	name_edit = LineEdit.new()
	name_edit.position = Vector2(92, 172)
	name_edit.custom_minimum_size = Vector2(320, 44)
	name_edit.text = "Leo"
	name_edit.max_length = 12
	name_edit.add_theme_font_size_override("font_size", 20)
	add_child(name_edit)

	# três bancadas
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(92, 250)
	hbox.add_theme_constant_override("separation", 18)
	add_child(hbox)

	for id in ["furtivo", "pesado", "agil"]:
		hbox.add_child(_make_card(id))

	detail = Label.new()
	detail.position = Vector2(92, 596)
	detail.custom_minimum_size = Vector2(900, 60)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 16)
	detail.add_theme_color_override("font_color", Color(0.72, 0.74, 0.72))
	add_child(detail)

	var confirm := Button.new()
	confirm.text = "  ENTRAR NA OFICINA  "
	confirm.position = Vector2(92, 690)
	confirm.custom_minimum_size = Vector2(300, 54)
	confirm.add_theme_font_size_override("font_size", 19)
	confirm.pressed.connect(_on_confirm)
	add_child(confirm)

	var back := Button.new()
	back.text = "voltar"
	back.position = Vector2(410, 690)
	back.custom_minimum_size = Vector2(110, 54)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	add_child(back)

	# atalho de teste: vai direto para a rua com a armadura já vestida
	var skip := Button.new()
	skip.text = "atalho de teste: ir para a rua ->"
	skip.position = Vector2(560, 690)
	skip.custom_minimum_size = Vector2(300, 54)
	skip.add_theme_font_size_override("font_size", 14)
	skip.add_theme_color_override("font_color", Color(0.62, 0.70, 0.72))
	skip.pressed.connect(_skip_to_street)
	# só existe com ?dev=1: a versão pública não tem atalho na tela
	skip.visible = GameState.debug_enabled
	add_child(skip)

	_select(selected)


func _make_card(id: String) -> Control:
	var st: Dictionary = GameState.STYLES[id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(292, 320)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.082, 0.09)
	sb.border_color = Color(0.20, 0.22, 0.24)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	var title := Label.new()
	title.text = String(st["nome"]).to_upper()
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", st["acento"])
	v.add_child(title)

	var tag := Label.new()
	tag.text = String(st["tagline"])
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", Color(0.78, 0.80, 0.78))
	v.add_child(tag)

	var sep := HSeparator.new()
	v.add_child(sep)

	var rows := [
		["Voo", "%d km/h" % int(round(float(st["velo_voo"]) * 3.6))],
		["Tanque", "%d s" % int(st["tanque"])],
		["Casco", str(int(st["casco"]))],
		["Dano", str(int(st["dano"]))],
		["Ruído", "zero" if float(st["ruido"]) <= 0.0 else str(int(st["ruido"]))]
	]
	for r in rows:
		var line := Label.new()
		line.text = "%s .................. %s" % [r[0], r[1]]
		line.add_theme_font_size_override("font_size", 14)
		line.add_theme_color_override("font_color", Color(0.66, 0.68, 0.66))
		v.add_child(line)

	var pick := Button.new()
	pick.text = "escolher"
	pick.custom_minimum_size = Vector2(0, 40)
	pick.pressed.connect(func() -> void: _select(id))
	v.add_child(pick)

	card_buttons[id] = panel
	return panel


func _select(id: String) -> void:
	selected = id
	var st: Dictionary = GameState.STYLES[id]
	detail.text = String(st["descricao"])
	for k in card_buttons:
		var panel: PanelContainer = card_buttons[k]
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			if k == id:
				sb.border_color = GameState.STYLES[k]["acento"]
				sb.set_border_width_all(3)
				sb.bg_color = Color(0.10, 0.11, 0.12)
			else:
				sb.border_color = Color(0.18, 0.20, 0.22)
				sb.set_border_width_all(2)
				sb.bg_color = Color(0.07, 0.078, 0.086)
			panel.add_theme_stylebox_override("panel", sb)


func _skip_to_street() -> void:
	var n := name_edit.text.strip_edges()
	GameState.player_name = n if not n.is_empty() else "Leo"
	GameState.select_style(selected)
	GameState.equipped = true
	GameState.has_armor = true
	GameState.goto_scene("res://scenes/street.tscn")


func _on_confirm() -> void:
	var n := name_edit.text.strip_edges()
	if n.is_empty():
		n = "Leo"
	GameState.player_name = n
	GameState.select_style(selected)
	GameState.equipped = false
	GameState.has_armor = false
	GameState.goto_scene("res://scenes/workshop.tscn")
