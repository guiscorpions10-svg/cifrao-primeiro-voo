extends SceneTree
## Checagem headless das missões 8 e 9: a delegacia (provas, protocolo, rádio)
## e a meia-noite (três frentes, escolha de duas, frente perdida).

var _fail := 0


func _ok(label: String, cond: bool) -> void:
	print(("OK  " if cond else "FALHA  ") + label)
	if not cond:
		_fail += 1


func _initialize() -> void:
	await process_frame
	await process_frame
	var gs: Node = root.get_node("/root/GameState")
	var mission: Node = root.get_node("/root/Mission")
	gs.reset()
	gs.cinematics_enabled = false
	for m in ["m01", "m02", "m03", "m04", "m05", "m06", "m07"]:
		gs.complete_mission(String(m))
	gs.money = 140100
	gs.debt = 0
	gs.debt_choice = "quitada"
	await process_frame
	_ok("m08 liberada", mission.is_unlocked("m08"))
	_ok("m09 bloqueada antes da m08", not mission.is_unlocked("m09"))
	_ok("capítulo em 70%", int(gs.chapter_percent()) == 70)

	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	_ok("delegacia criada", street._police != null)
	_ok("frentes criadas", street._fronts != null)

	# ------------------------------------------------------------ M08
	gs.style_id = "furtivo"
	mission.start("m08")
	await process_frame
	_ok("m08 objetivos = 4", mission.mission["objectives"].size() == 4)
	_ok("m08 minutos do Furtivo = 15", int(mission.mission["minutes"]) == 15)
	player.flying = true
	player.global_position = Vector3(-44, 6.5, -40)
	await create_timer(0.6).timeout
	_ok("m08 chega ao DP (idx 1)", mission.index == 1)
	player.flying = false
	player.global_position = Vector3(-44, 0.3, -43)
	await create_timer(0.4).timeout
	street._do_action("reception")
	await create_timer(0.4).timeout
	_ok("m08 painel de provas aberto", street._evidence_panel.visible)
	street._show_evidence("photo")
	await create_timer(0.3).timeout
	street._show_evidence("map")
	await create_timer(0.3).timeout
	_ok("m08 foto + mapa não convencem (idx ainda 1)", mission.index == 1)
	street._show_evidence("plate")
	await create_timer(6.0).timeout
	_ok("m08 placa convence (idx 2)", mission.index == 2)
	_ok("m08 painel fechou", not street._evidence_panel.visible)
	street._do_action("protocol")
	await create_timer(0.3).timeout
	_ok("m08 protocolo pego (idx 3)", mission.index == 3)
	_ok("protocolo 4471-B (%s)" % gs.protocol, gs.protocol == "4471-B")
	_ok("rádio da polícia ligada", gs.police_radio)
	player.flying = false
	player.global_position = Vector3(0, 0.3, 12)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m08 concluída", mission.state == mission.State.DONE)
	_ok("m08 no save", gs.is_mission_done("m08"))
	_ok("m08 sem dinheiro (caixa=%d)" % gs.money, gs.money == 140100)
	_ok("relógio contou 15 min (%d)" % gs.clock_minutes, gs.clock_minutes >= 20 * 60 + 15 and gs.clock_minutes < 20 * 60 + 22)
	_ok("capítulo em 80%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 80)

	# ------------------------------------------------------------ M09
	mission.start("m09")
	await process_frame
	# longe de casa: senão o objetivo de volta fecha a missão na hora
	player.flying = true
	player.global_position = Vector3(-18, 12, 4)
	await process_frame
	_ok("m09 objetivos = 2", mission.mission["objectives"].size() == 2)
	_ok("m09 três frentes", street._m09.size() == 3)
	# meia-noite cai durante a missão
	gs.clock_minutes = 24 * 60
	street._update_fronts(0.05)
	await create_timer(0.3).timeout
	_ok("m09 meia-noite disparada", street._midnight_played)
	# duas frentes cobertas
	street._hit_front(street._m09[0])
	street._hit_front(street._m09[0])
	_ok("escola coberta (%s)" % String(street._m09[0]["state"]), String(street._m09[0]["state"]) == "saved")
	_ok("porta do ginásio abriu", street._fronts.school_clear)
	for i in 3:
		street._hit_front(street._m09[1])
	_ok("subestação coberta (%s)" % String(street._m09[1]["state"]), String(street._m09[1]["state"]) == "saved")
	# a doca fica sem o Leo e perde por tempo
	street._m09[2]["time"] = 0.2
	street._update_fronts(0.5)
	await create_timer(0.3).timeout
	_ok("doca perdida (%s)" % String(street._m09[2]["state"]), String(street._m09[2]["state"]) == "lost")
	_ok("frente perdida no save (%s)" % gs.m09_lost, gs.m09_lost == "gate")
	street._update_fronts(0.05)
	await create_timer(0.4).timeout
	_ok("m09 avança para a volta (idx %d, estado %d)" % [mission.index, mission.state], mission.index == 1)
	_ok("duas frentes no save", gs.m09_saved.size() == 2)
	player.flying = false
	player.global_position = Vector3(0, 0.3, 12)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m09 concluída", mission.state == mission.State.DONE)
	_ok("capítulo em 90%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 90)
	_ok("missão atual m10 (%s)" % gs.mission_current, gs.mission_current == "m10")

	var cfg := ConfigFile.new()
	var saved: Array = []
	var radio := false
	var prot := ""
	if cfg.load("user://save.cfg") == OK:
		saved = cfg.get_value("world", "missions_done", [])
		radio = bool(cfg.get_value("world", "police_radio", false))
		prot = String(cfg.get_value("world", "protocol", ""))
	_ok("save com m08/m09", saved.has("m08") and saved.has("m09"))
	_ok("save com rádio e protocolo", radio and prot == "4471-B")

	print("teste de missões 8-9 %s" % ("ok" if _fail == 0 else "FALHOU (%d)" % _fail))
	quit()
