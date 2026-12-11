extends Node3D
## Oficina da Rua da Vala, 812. Hub: equipar (só aqui), comprar upgrade,
## ver a peça ser montada, e sair para a rua.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BENCH_POS := Vector3(0, 0, -3.4)
const DOOR_POS := Vector3(0, 0, 4.3)

var player: ArmorPlayer
var panel: PanelContainer
var rows_box: VBoxContainer
var hint: Label
var money_label: Label
var status_label: Label
var sparks: CPUParticles3D
var near_bench := false
var near_door := false
var building := false
var plate_material: StandardMaterial3D
var _part_preview: MeshInstance3D
var debt_panel: PanelContainer
var debt_info: Label


func _ready() -> void:
	GameState.equipped = false
	GameState.has_armor = false
	GameState.input_blocked = false
	_build_environment()
	_build_room()
	_build_bench()
	_spawn_player()
	_build_ui()
	_build_debt_panel()
	_build_pause()
	GameState.money_changed.connect(func(_v: int) -> void: _refresh_money())
	_refresh_money()
	Claudio.say("bench", true, true)
	Mission.completed.connect(_on_mission_completed)
	Mission.objective_changed.connect(func(_i: int, _o: Dictionary) -> void: _rebuild_rows())
	call_deferred("_play_intro")
	call_deferred("_maybe_start_m05")


## Cena de abertura na oficina, uma vez por save, antes de vestir a armadura.
func _play_intro() -> void:
	if GameState.seen_intro or not Cinema.is_enabled():
		return
	if Cinema.play("intro"):
		GameState.seen_intro = true
		GameState.save_game()

## M05 começa aqui, quando a M04 já está paga. A bancada é a missão.
func _maybe_start_m05() -> void:
	if Mission.is_running() or GameState.is_mission_done("m05"):
		_rebuild_rows()
		return
	if not Mission.is_unlocked("m05"):
		return
	await get_tree().create_timer(1.2).timeout
	if Mission.is_running():
		return
	Mission.start("m05")
	_rebuild_rows()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.40, 0.34)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.16, 0.14)
	env.fog_density = 0.015
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	GameState.apply_quality(env)
	we.environment = env
	add_child(we)
	GameState.quality_changed.connect(func(_lvl: String) -> void: GameState.apply_quality(env))


func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


func _static_box(size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


func _prop_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi


func _build_room() -> void:
	var concrete := _mat(Color(0.16, 0.155, 0.145), 0.0, 0.92)
	var wall := _mat(Color(0.22, 0.21, 0.19), 0.0, 0.88)
	var metal := _mat(Color(0.24, 0.25, 0.26), 0.75, 0.45)
	plate_material = metal

	_static_box(Vector3(13, 0.3, 10), Vector3(0, -0.15, 0), concrete)      # piso
	_static_box(Vector3(13, 4.2, 0.3), Vector3(0, 2.1, -5), wall)          # fundo
	_static_box(Vector3(0.3, 4.2, 10), Vector3(-6.5, 2.1, 0), wall)        # esquerda
	_static_box(Vector3(0.3, 4.2, 10), Vector3(6.5, 2.1, 0), wall)         # direita
	_static_box(Vector3(13, 0.3, 10), Vector3(0, 4.2, 0), _mat(Color(0.12, 0.12, 0.12), 0.0, 0.95))  # telhado
	_static_box(Vector3(4.2, 3.2, 0.3), Vector3(-4.4, 1.6, 5), wall)       # frente esquerda
	_static_box(Vector3(4.2, 3.2, 0.3), Vector3(4.4, 1.6, 5), wall)        # frente direita
	_static_box(Vector3(4.4, 0.5, 0.3), Vector3(0, 4.0, 5), wall)          # verga do portão

	# portão de enrolar (com colisão: senão a câmera atravessa e fica no escuro)
	_static_box(Vector3(4.2, 3.6, 0.16), Vector3(0, 1.8, 4.75), _mat(Color(0.28, 0.26, 0.22), 0.55, 0.65))

	# lâmpadas
	for p in [Vector3(-2.2, 3.4, -1.2), Vector3(2.4, 3.3, 1.8)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color(1.0, 0.82, 0.60)
		lamp.light_energy = 3.2
		lamp.omni_range = 9.0
		lamp.shadow_enabled = true
		add_child(lamp)
		var bulb := _prop_box(Vector3(0.12, 0.28, 0.12), p + Vector3(0, 0.16, 0), _mat(Color(1.0, 0.95, 0.82), 0.0, 0.4))
		var bm := bulb.mesh as BoxMesh
		if bm:
			bm.size = Vector3(0.1, 0.1, 0.1)

	# prateleiras, pneus, caixas
	var shelf := _mat(Color(0.30, 0.22, 0.16), 0.2, 0.8)
	for i in 3:
		_prop_box(Vector3(0.9, 0.08, 3.2), Vector3(-5.6, 0.9 + i * 0.9, -1.5), shelf)
	_prop_box(Vector3(0.14, 2.8, 0.14), Vector3(-6.0, 1.4, -3.0), shelf)
	_prop_box(Vector3(0.14, 2.8, 0.14), Vector3(-6.0, 1.4, 0.0), shelf)

	for i in 3:
		var tire := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.34
		tm.bottom_radius = 0.34
		tm.height = 0.22
		tire.mesh = tm
		tire.position = Vector3(4.6, 0.34 + i * 0.001, 2.4 - i * 0.8)
		tire.rotation_degrees = Vector3(0, 0, 90)
		tire.material_override = _mat(Color(0.07, 0.07, 0.075), 0.0, 0.95)
		add_child(tire)

	for i in 4:
		_prop_box(Vector3(0.5, 0.5, 0.5), Vector3(3.9 + (i % 2) * 0.52, 0.25 + (i / 2) * 0.52, -3.6), _mat(Color(0.35, 0.28, 0.20), 0.0, 0.9))

	# cavalete da armadura (vazio quando ela está no chão)
	_prop_box(Vector3(0.12, 1.9, 0.12), Vector3(-2.9, 0.95, -3.6), plate_material)
	_prop_box(Vector3(0.12, 1.9, 0.12), Vector3(-2.1, 0.95, -3.6), plate_material)
	_prop_box(Vector3(1.0, 0.1, 0.1), Vector3(-2.5, 1.9, -3.6), plate_material)


func _build_bench() -> void:
	var wood := _mat(Color(0.32, 0.22, 0.13), 0.0, 0.85)
	var metal := _mat(Color(0.30, 0.31, 0.33), 0.8, 0.4)
	_static_box(Vector3(2.6, 0.12, 0.9), BENCH_POS + Vector3(0, 0.95, 0), wood)
	for x in [-1.1, 1.1]:
		_static_box(Vector3(0.12, 0.95, 0.7), BENCH_POS + Vector3(x, 0.47, 0), metal)
	# morsa e ferramentas
	_prop_box(Vector3(0.24, 0.18, 0.24), BENCH_POS + Vector3(0.9, 1.1, 0.1), metal)
	_prop_box(Vector3(0.34, 0.06, 0.16), BENCH_POS + Vector3(-0.6, 1.04, 0.15), _mat(Color(0.55, 0.12, 0.10), 0.4, 0.6))
	# luz fria de preenchimento: sem ela a oficina fica toda laranja e a chapa some
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 2.6, -2.0)
	fill.light_color = Color(0.52, 0.68, 0.92)
	fill.light_energy = 1.7
	fill.omni_range = 11.0
	add_child(fill)

	# luminária de bancada
	var lamp := OmniLight3D.new()
	lamp.position = BENCH_POS + Vector3(0, 2.0, 0)
	lamp.light_color = Color(1.0, 0.88, 0.70)
	lamp.light_energy = 1.8
	lamp.omni_range = 5.0
	add_child(lamp)

	sparks = CPUParticles3D.new()
	sparks.position = BENCH_POS + Vector3(0, 1.1, 0)
	sparks.amount = 36
	sparks.lifetime = 0.55
	sparks.one_shot = false
	sparks.emitting = false
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 55.0
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 4.0
	sparks.gravity = Vector3(0, -9.0, 0)
	sparks.scale_amount_min = 0.02
	sparks.scale_amount_max = 0.05
	sparks.color = Color(1.0, 0.75, 0.25)
	add_child(sparks)

	_part_preview = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.24, 0.12)
	_part_preview.mesh = bm
	_part_preview.position = BENCH_POS + Vector3(0, 1.15, 0)
	_part_preview.material_override = metal
	_part_preview.visible = false
	add_child(_part_preview)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 0.1, 0.6)
	player.rotation_degrees = Vector3.ZERO
	player.camera_collision = true  # a câmera não pode sair da sala
	player.equipped = false
	player.can_fly = false
	player.spawn_point = player.position
	add_child(player)


func _build_pause() -> void:
	var pause := CanvasLayer.new()
	pause.set_script(load("res://scripts/ui/pause_menu.gd"))
	pause.name = "PauseMenu"
	add_child(pause)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	layer.add_to_group("hud")
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var title := Label.new()
	title.position = Vector2(26, 20)
	title.text = "OFICINA — RUA DA VALA, 812"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.88, 0.86, 0.80))
	root.add_child(title)

	money_label = Label.new()
	money_label.position = Vector2(26, 44)
	money_label.add_theme_font_size_override("font_size", 15)
	money_label.add_theme_color_override("font_color", Color(0.72, 0.85, 0.58))
	root.add_child(money_label)

	hint = Label.new()
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-300, -70)
	hint.custom_minimum_size = Vector2(600, 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.80, 0.80, 0.76))
	root.add_child(hint)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(-470, -230)
	panel.custom_minimum_size = Vector2(430, 0)
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.06, 0.068, 0.96)
	sb.border_color = Color(0.55, 0.42, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var ptitle := Label.new()
	ptitle.text = "BANCADA"
	ptitle.add_theme_font_size_override("font_size", 22)
	ptitle.add_theme_color_override("font_color", Color(0.93, 0.80, 0.52))
	v.add_child(ptitle)

	status_label = Label.new()
	status_label.text = "Armadura fora do corpo. Monte aqui."
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color(0.60, 0.64, 0.66))
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(380, 0)
	v.add_child(status_label)

	v.add_child(HSeparator.new())

	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 10)
	v.add_child(rows_box)

	_rebuild_rows()


func _rebuild_rows() -> void:
	for c in rows_box.get_children():
		c.queue_free()

	if Mission.is_running() and String(Mission.mission.get("id", "")) == "m05":
		_build_m05_rows()

	if not GameState.equipped:
		var mount := Button.new()
		mount.text = "MONTAR ARMADURA (peça por peça)"
		mount.custom_minimum_size = Vector2(380, 44)
		mount.pressed.connect(_assemble_armor)
		rows_box.add_child(mount)

	for id in GameState.UPGRADES:
		var data: Dictionary = GameState.UPGRADES[id]
		var lvl := GameState.upgrade_level(id)
		var cost := GameState.upgrade_cost(id)
		var box := HBoxContainer.new()
		var label := Label.new()
		var txt := "%s  ·  %s" % [String(data["nome"]), String(data["efeito"])]
		if cost > 0:
			txt += "\nR$ %s   (nível %d)" % [_fmt(cost), lvl + 1]
		else:
			txt += "\nnível máximo"
		label.text = txt
		label.custom_minimum_size = Vector2(250, 0)
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color(0.80, 0.82, 0.80))
		box.add_child(label)

		var buy := Button.new()
		buy.text = "comprar"
		buy.custom_minimum_size = Vector2(110, 44)
		buy.disabled = cost <= 0 or GameState.money < cost
		buy.pressed.connect(_buy_upgrade.bind(String(id)))
		box.add_child(buy)
		rows_box.add_child(box)

	var close := Button.new()
	close.text = "fechar (E)"
	close.custom_minimum_size = Vector2(380, 34)
	close.pressed.connect(func() -> void: panel.visible = false)
	rows_box.add_child(close)


## Lista de passos da M05 na bancada. Só o passo atual fica clicável.
func _build_m05_rows() -> void:
	var head := Label.new()
	head.text = "M05 · BANCADA"
	head.add_theme_font_size_override("font_size", 15)
	head.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42))
	rows_box.add_child(head)
	var objs: Array = Mission.mission["objectives"]
	for i in objs.size():
		var o: Dictionary = objs[i]
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, String(o["text"])]
		b.custom_minimum_size = Vector2(380, 38)
		b.disabled = i != Mission.index
		b.pressed.connect(_m05_step.bind(String(o.get("action", ""))))
		rows_box.add_child(b)
	rows_box.add_child(HSeparator.new())


func _m05_step(action: String) -> void:
	if not Mission.is_running() or building:
		return
	if String(Mission.objective().get("action", "")) != action:
		return
	match action:
		"sell":
			Claudio.say("m05_step1", true, true)
			status_label.text = "Plasma vendido. O dinheiro entra quando a bancada fechar."
			GameState.advance(6)
			Mission.notify_action(action)
		"repair":
			building = true
			GameState.input_blocked = true
			status_label.text = "PROPULSOR... VISOR... CHAPA DO PEITO..."
			sparks.emitting = true
			await get_tree().create_timer(2.6).timeout
			sparks.emitting = false
			building = false
			GameState.input_blocked = false
			player.refuel_full()
			Claudio.say("m05_step2", true, true)
			GameState.advance(18)
			Mission.notify_action(action)
		"claudio":
			building = true
			GameState.input_blocked = true
			status_label.text = "TRÊS PARAFUSOS E O LIMITADOR SAI."
			# a cena roda por cima; o passo fecha na hora para o painel não travar
			var played := Cinema.play("claudio_voice")
			GameState.claudio_voice = true
			GameState.advance(6)
			building = false
			GameState.input_blocked = false
			Mission.notify_action(action)
			if played:
				await Cinema.finished
				_rebuild_rows()
		"pay":
			_open_debt_panel()
			return
		"listen":
			Claudio.say("m05_step5", true, true)
			status_label.text = "Sessenta hertz. A âncora é elétrica e a hora é meia-noite."
			GameState.advance(10)
			Mission.notify_action(action)
	_rebuild_rows()


func _build_debt_panel() -> void:
	debt_panel = PanelContainer.new()
	debt_panel.set_anchors_preset(Control.PRESET_CENTER)
	debt_panel.position = Vector2(-260, -170)
	debt_panel.custom_minimum_size = Vector2(520, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.06, 0.068, 0.97)
	sb.border_color = Color(0.80, 0.62, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	debt_panel.add_theme_stylebox_override("panel", sb)
	debt_panel.visible = false
	add_child(debt_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	debt_panel.add_child(v)

	var title := Label.new()
	title.text = "ESPINELA · CADERNO ABERTO"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.80, 0.50))
	v.add_child(title)

	debt_info = Label.new()
	debt_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debt_info.custom_minimum_size = Vector2(470, 0)
	debt_info.add_theme_font_size_override("font_size", 14)
	debt_info.add_theme_color_override("font_color", Color(0.86, 0.85, 0.80))
	v.add_child(debt_info)

	var opts := [
		["PAGAR TUDO", "all"],
		["PAGAR A PARCELA (R$ 2.900)", "parcel"],
		["NÃO PAGAR", "none"]
	]
	for o in opts:
		var b := Button.new()
		b.text = String(o[0])
		b.custom_minimum_size = Vector2(470, 42)
		b.pressed.connect(_choose_debt.bind(String(o[1])))
		v.add_child(b)


func _open_debt_panel() -> void:
	if debt_panel == null:
		return
	# o Espinela cobra a taxa de espera da semana (a mesma do recado da M01)
	if GameState.debt <= 0:
		GameState.debt = 2900
		GameState.save_game()
		Claudio.say("m05_step4", true, true)
		status_label.text = "Taxa de espera: R$ 2.900. O caderno voltou para a mesa."
	debt_info.text = "Dívida em aberto: R$ %s. Caixa: R$ %s.\nPagar tudo quita e libera fiado. A parcela mantém o risco. Não pagar leva o torno." % [_fmt(GameState.debt), _fmt(GameState.money)]
	debt_panel.visible = true
	GameState.ui_modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _choose_debt(kind: String) -> void:
	debt_panel.visible = false
	# a bancada continua aberta atrás: o mouse tem que continuar livre
	GameState.ui_modal = panel.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if panel.visible else Input.MOUSE_MODE_CAPTURED
	match kind:
		"all":
			var pay := mini(GameState.money, GameState.debt)
			GameState.money -= pay
			GameState.debt -= pay
			GameState.debt_choice = "quitada" if GameState.debt == 0 else "parcial"
			GameState.money_changed.emit(GameState.money)
			Claudio.say("m05_step4", true, true)
			# a fala do Espinela na porta (voz cadu, ritmo corrido)
			Voice.play("ESPINELA", "Pagou adiantado. Anotado. Isso te dá crédito, garoto — e crédito é a única coisa que eu vendo.")
			status_label.text = "Pagou adiantado. O Espinela anotou: crédito."
		"parcel":
			var part := mini(1200, GameState.money)
			GameState.money -= part
			GameState.debt = maxi(0, GameState.debt - part)
			GameState.debt_choice = "parcela"
			GameState.money_changed.emit(GameState.money)
			status_label.text = "Parcela paga. A dívida continua e o risco também."
		_:
			GameState.debt_choice = "recusada"
			GameState.torno_lost = true
			status_label.text = "O cobrador levou o torno. Os upgrades nível dois ficam riscados."
	_refresh_money()
	GameState.save_game()
	Mission.notify_action("pay")
	_rebuild_rows()


func _on_mission_completed(mission: Dictionary) -> void:
	if String(mission.get("id", "")) != "m05":
		return
	status_label.text = "BANCADA CONCLUÍDA · +R$ 38.000"
	Claudio.say("m05_done", true, true)
	_refresh_money()
	_rebuild_rows()


func _refresh_money() -> void:
	if money_label:
		money_label.text = "Caixa: R$ %s   ·   dívida: R$ %s" % [_fmt(GameState.money), _fmt(GameState.debt)]


func _fmt(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _process(_delta: float) -> void:
	if player == null:
		return
	near_bench = player.global_position.distance_to(BENCH_POS + Vector3(0, 0.9, 1.1)) < 2.6
	near_door = player.global_position.distance_to(DOOR_POS) < 3.4
	if building:
		hint.text = "montando..."
	elif near_bench:
		hint.text = "E — bancada" if not panel.visible else "E — fechar"
	elif near_door:
		hint.text = "E — sair para a rua"
	else:
		hint.text = "WASD para andar   ·   clique para olhar"


func _unhandled_input(event: InputEvent) -> void:
	if building:
		return
	if event.is_action_pressed("interact"):
		if near_bench or panel.visible:
			_set_panel(not panel.visible)
		elif near_door:
			_go_street()
	elif event.is_action_pressed("menu") and panel.visible:
		_set_panel(false)


func _set_panel(open: bool) -> void:
	panel.visible = open
	GameState.ui_modal = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		_rebuild_rows()


func _assemble_armor() -> void:
	if GameState.equipped or building:
		return
	building = true
	GameState.input_blocked = true
	_set_panel(false)
	status_label.text = "montando peça por peça..."
	# cena da montagem com closes no metal; se estiver desligada, cai no fluxo antigo
	if Cinema.play("montage"):
		await Cinema.finished
		if not GameState.equipped:
			GameState.equipped = true
			GameState.has_armor = true
			player.set_equipped(true)
		building = false
		GameState.input_blocked = false
		status_label.text = "Armadura equipada. Só se veste aqui."
		Claudio.say("assembled", true, true)
		_rebuild_rows()
		return
	player.assemble_armor()
	GameState.equipped = true
	GameState.has_armor = true
	sparks.emitting = true
	await get_tree().create_timer(1.9).timeout
	sparks.emitting = false
	building = false
	GameState.input_blocked = false
	status_label.text = "Armadura equipada. Só se veste aqui."
	Claudio.say("assembled", true, true)
	_rebuild_rows()


func _buy_upgrade(id: String) -> void:
	if building:
		return
	if not GameState.buy_upgrade(id):
		Claudio.say("too_broke", true, true)
		return
	building = true
	GameState.input_blocked = true
	var data: Dictionary = GameState.UPGRADES[id]
	status_label.text = "MONTANDO: %s" % String(data["nome"]).to_upper()
	sparks.emitting = true
	_part_preview.visible = true
	_part_preview.scale = Vector3(0.25, 0.25, 0.25)
	var tw := create_tween()
	tw.tween_property(_part_preview, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(2.0).timeout
	sparks.emitting = false
	_part_preview.visible = false
	player.refresh_stats(true)
	building = false
	GameState.input_blocked = false
	status_label.text = "%s melhorado. Teste aprovado." % String(data["nome"])
	Claudio.say("upgraded", true, true)
	_rebuild_rows()
	_refresh_money()


func _go_street() -> void:
	GameState.advance(3)
	GameState.save_game()
	GameState.goto_scene("res://scenes/street.tscn")
