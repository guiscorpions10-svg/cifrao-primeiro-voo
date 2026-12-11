extends SceneTree
## Checagem headless da M10: a luta com o exoesqueleto do Voss (fases, dano de
## verdade, vitória e derrota) e o fecho do capítulo em 100%.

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
	for m in ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09"]:
		gs.complete_mission(String(m))
	gs.money = 140100
	gs.debt = 0
	gs.debt_choice = "quitada"
	gs.protocol = "4471-B"
	gs.police_radio = true
	gs.m09_lost = "gate"
	await process_frame
	_ok("m10 liberada", mission.is_unlocked("m10"))
	_ok("capítulo em 90%", int(gs.chapter_percent()) == 90)
	_ok("atalhos de teste desligados por padrão", not gs.debug_enabled)

	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	_ok("banco criado", street._arena != null)

	mission.start("m10")
	await process_frame
	_ok("m10 objetivos = 2", mission.mission["objectives"].size() == 2)
	_ok("m10 46 minutos", int(mission.mission["minutes"]) == 46)
	_ok("sem chefe antes de chegar", street._boss == null)

	player.flying = true
	player.global_position = Vector3(-34, 3.0, 12)
	await create_timer(0.8).timeout
	_ok("chegou ao banco (idx 1)", mission.index == 1)
	_ok("chefe apareceu", street._boss != null)
	if street._boss == null:
		print("teste da M10 FALHOU (sem chefe)")
		quit(1)
		return
	var boss: Node3D = street._boss
	_ok("chefe no alto da escadaria", boss.global_position.z > 30.0)
	_ok("chefe com 900 de vida", float(boss.health) == 900.0)
	_ok("chefe na fase 1", int(boss.phase) == 1)

	# dano de verdade: o jogador machuca o chefe e ele troca de fase
	boss.take_damage(400.0)
	await process_frame
	_ok("fase 2 atingida (%d)" % int(boss.phase), int(boss.phase) == 2)
	_ok("vida do chefe desceu (%d)" % int(boss.health), float(boss.health) == 500.0)

	# o machado machuca quem está na frente e baixo
	player.flying = false
	boss.global_position = Vector3(-34, 0.9, 20)
	boss.rotation.y = 0.0
	player.global_position = boss.global_position + Vector3(0, 0.2, -4.0)
	await process_frame
	var hull_before: float = player.hull
	boss._swing()
	_ok("machado tira casco (%.0f -> %.0f)" % [hull_before, player.hull], player.hull < hull_before)

	# o golpe no chão não pega quem está alto: o voo é a defesa
	player.hull = player.max_hull
	player.global_position = boss.global_position + Vector3(0, 8.0, -4.0)
	boss._slam()
	_ok("onda não pega quem voa (casco %.0f)" % player.hull, player.hull >= player.max_hull - 0.5)

	# fase 3 com um terço da vida
	boss.take_damage(240.0)
	await process_frame
	_ok("fase 3 atingida (%d)" % int(boss.phase), int(boss.phase) == 3)

	# derrota: casco zerado falha a missão com motivo na tela
	player.global_position = boss.global_position + Vector3(0, 0.2, -4.0)
	player.take_damage(1000.0)
	await create_timer(0.4).timeout
	_ok("casco zero falha a missão (%d)" % mission.state, mission.state == mission.State.FAILED)
	_ok("motivo escrito", mission.fail_reason == "casco")
	mission.abandon()
	await create_timer(0.4).timeout

	# vitória: recomeça, chega ao banco e derruba o chefe
	player.refuel_full()
	player.global_position = Vector3(-34, 3.0, 12)
	mission.start("m10")
	await create_timer(0.9).timeout
	_ok("chefe voltou no restart", street._boss != null)
	if street._boss:
		street._boss.take_damage(2000.0)
	await create_timer(6.0).timeout
	_ok("chefe derrubado", bool(street._m10_down))
	_ok("m10 concluída", mission.state == mission.State.DONE)
	_ok("m10 no save", gs.is_mission_done("m10"))
	_ok("capítulo 1 em 100%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 100)
	_ok("capítulo marcado no save", gs.chapter1_done)
	_ok("relógio contou 46 min (%d)" % gs.clock_minutes, gs.clock_minutes >= 20 * 60 + 46 and gs.clock_minutes < 20 * 60 + 56)
	_ok("sem dinheiro de recompensa (caixa=%d)" % gs.money, gs.money == 140100)
	_ok("missão atual vazia", gs.mission_current == "")
	await create_timer(1.6).timeout
	_ok("tela de capítulo concluído", street._chapter_panel != null and street._chapter_panel.visible)
	_ok("painel pede o mouse", gs.ui_modal)
	street._close_chapter_panel()
	_ok("jogo livre depois do botão", not street._chapter_panel.visible and not gs.ui_modal)

	var cfg := ConfigFile.new()
	var saved: Array = []
	var done1 := false
	if cfg.load("user://save.cfg") == OK:
		saved = cfg.get_value("world", "missions_done", [])
		done1 = bool(cfg.get_value("world", "chapter1_done", false))
	_ok("save com m10 e o capítulo", saved.has("m10") and done1)

	print("teste da missão 10 %s" % ("ok" if _fail == 0 else "FALHOU (%d)" % _fail))
	quit()
