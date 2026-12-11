extends SceneTree
## Checagem headless das missões 5 a 7: bancada (oficina), a foto (Doca Seca)
## e a interceptação dos três mísseis. Confere objetivo, caixa, relógio,
## porcentagem do capítulo e save.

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
	for m in ["m01", "m02", "m03", "m04"]:
		gs.complete_mission(String(m))
	# caixa e dívida como ficam depois de quatro missões pagas
	gs.money = 94300
	gs.debt = 0
	await process_frame
	_ok("m05 liberada", mission.is_unlocked("m05"))
	_ok("m06 bloqueada antes da m05", not mission.is_unlocked("m06"))
	_ok("capítulo em 40%", int(gs.chapter_percent()) == 40)

	# ------------------------------------------------------------ M05 (oficina)
	var workshop: Node = (load("res://scenes/workshop.tscn") as PackedScene).instantiate()
	root.add_child(workshop)
	await create_timer(2.4).timeout
	_ok("m05 começou na bancada", mission.state == mission.State.RUNNING and String(mission.mission.get("id", "")) == "m05")
	_ok("m05 objetivos = 5", mission.mission["objectives"].size() == 5)
	workshop._m05_step("sell")
	await create_timer(0.2).timeout
	_ok("m05 plasma vendido (idx 1)", mission.index == 1)
	workshop._m05_step("repair")
	await create_timer(3.2).timeout
	_ok("m05 peças consertadas (idx 2)", mission.index == 2)
	workshop._m05_step("claudio")
	await create_timer(0.4).timeout
	_ok("m05 voz plena (idx 3)", mission.index == 3)
	_ok("claudio_voice marcado", gs.claudio_voice)
	workshop._m05_step("pay")
	await create_timer(0.2).timeout
	_ok("m05 dívida aberta no painel", workshop.debt_panel.visible)
	workshop._choose_debt("all")
	await create_timer(0.3).timeout
	_ok("m05 dívida resolvida (idx 4)", mission.index == 4)
	_ok("dívida quitada (%s / R$ %d)" % [gs.debt_choice, gs.debt], gs.debt == 0)
	workshop._m05_step("listen")
	await create_timer(0.8).timeout
	_ok("m05 concluída", mission.state == mission.State.DONE)
	_ok("m05 no save", gs.is_mission_done("m05"))
	_ok("m05 pagou 38.000 (caixa=%d)" % gs.money, gs.money == 8000 + 46500 + 1800 + 38000 + 38000 - 2900)
	_ok("capítulo em 50%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 50)
	root.remove_child(workshop)
	workshop.queue_free()
	await process_frame

	# ------------------------------------------------------------ M06 (Doca Seca)
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	_ok("doca seca criada", street._doca != null)
	mission.start("m06")
	await process_frame
	player.flying = true
	player.global_position = Vector3(46, 8.5, -50)
	await create_timer(0.6).timeout
	_ok("m06 chega na doca (idx 1)", mission.index == 1)
	player.global_position = Vector3(52, 2.0, -52)
	await create_timer(0.4).timeout
	street._do_action("breaker")
	await create_timer(0.3).timeout
	_ok("m06 disjuntor aberto (idx 2)", mission.index == 2)
	_ok("holograma caiu", street._doca.hologram_off > 0.0)
	# seis segundos pairando na marca (o teste chama o contador direto)
	player.flying = true
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(40, 9.6, -64)
	for i in 7:
		street._update_photo(1.0)
	await create_timer(0.3).timeout
	_ok("m06 foto travada (idx 3)", mission.index == 3)
	street._do_action("post")
	await create_timer(0.4).timeout
	_ok("m06 postada (idx 4)", mission.index == 4)
	player.flying = false
	player.global_position = Vector3(0, 0.3, 12)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m06 concluída", mission.state == mission.State.DONE)
	_ok("m06 pagou 4.500 (caixa=%d)" % gs.money, gs.money == 8000 + 46500 + 1800 + 38000 + 38000 - 2900 + 4500)
	_ok("capítulo em 60%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 60)

	# ------------------------------------------------------------ M07 (mísseis)
	mission.start("m07")
	await process_frame
	_ok("m07 objetivos = 3", mission.mission["objectives"].size() == 3)
	player.flying = true
	player.global_position = Vector3(46, 8.5, -50)
	await create_timer(0.6).timeout
	_ok("m07 chega na doca (idx 1)", mission.index == 1)
	street._update_missiles(0.0)
	await create_timer(0.4).timeout
	_ok("m07 três mísseis no ar", street._missiles.size() == 3)
	_ok("m07 objetivos de mísseis", String(mission.objective().get("type", "")) == "missiles")
	_ok("hud de mísseis visível", street.hud.missile_panel.visible)
	# dois abatidos, um chega ao alvo: a vila é salva
	var list: Array = street._missiles.duplicate()
	list[0].take_damage(999.0)
	list[1].take_damage(999.0)
	list[2].time_left = 0.0
	list[2]._impact()
	await create_timer(0.6).timeout
	_ok("m07 dois abatidos (%d)" % street._m07_down, street._m07_down == 2)
	_ok("m07 resolvidos (%d)" % street._m07_resolved, street._m07_resolved == 3)
	street._update_missiles(0.0)
	await create_timer(0.4).timeout
	_ok("m07 avança para a volta (idx 2)", mission.index == 2)
	player.flying = false
	player.global_position = Vector3(0, 0.3, 12)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m07 concluída", mission.state == mission.State.DONE)
	_ok("m07 pagou 6.200 (caixa=%d)" % gs.money, gs.money == 8000 + 46500 + 1800 + 38000 + 38000 - 2900 + 4500 + 6200)
	_ok("capítulo em 70%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 70)
	_ok("missão atual m08 (%s)" % gs.mission_current, gs.mission_current == "m08")

	var cfg := ConfigFile.new()
	var saved: Array = []
	var voice := false
	if cfg.load("user://save.cfg") == OK:
		saved = cfg.get_value("world", "missions_done", [])
		voice = bool(cfg.get_value("world", "telo_voice", false))
	_ok("save com m05/m06/m07", saved.has("m05") and saved.has("m06") and saved.has("m07"))
	_ok("save com a voz plena", voice)

	print("teste de missões 5-7 %s" % ("ok" if _fail == 0 else "FALHOU (%d)" % _fail))
	quit()
