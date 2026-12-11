extends SceneTree
## Checagem headless das missões 2 a 4: cada objetivo avança, a recompensa entra
## no caixa, o save guarda a missão e a porcentagem do capítulo sobe.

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
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	_ok("torre criada", street._tower != null)
	var player: CharacterBody3D = get_first_node_in_group("player")

	# M01 já paga: libera a M02
	gs.complete_mission("m01")
	await process_frame
	_ok("m02 liberada", mission.is_unlocked("m02"))
	_ok("m03 bloqueada antes da m02", not mission.is_unlocked("m03"))

	# ------------------------------------------------------------------ M02
	mission.start("m02")
	await process_frame
	_ok("m02 objetivos = 5", mission.mission["objectives"].size() == 5)
	player.flying = true
	player.global_position = Vector3(0, 1.6, -30.0)
	await create_timer(0.5).timeout
	_ok("m02 chega na torre (idx 1)", mission.index == 1)
	player.flying = false
	player.global_position = Vector3(0, 0.4, -37.0)
	await create_timer(0.4).timeout
	street._do_action("gate")
	await process_frame
	_ok("m02 portão cortado (idx 2)", mission.index == 2)
	_ok("portão abriu", street._tower.gate_open)
	player.flying = true
	player.global_position = Vector3(0, 61.4, -46.0)
	await create_timer(0.6).timeout
	_ok("m02 sobe ao 74º (idx 3)", mission.index == 3)
	street._do_action("vault")
	await process_frame
	_ok("m02 cofre aberto (idx 4)", mission.index == 4)
	_ok("cofre marcado", street._tower.vault_open)
	player.flying = false
	player.global_position = Vector3(0, 0.3, -32.0)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m02 concluída", mission.state == mission.State.DONE)
	_ok("m02 no save", gs.is_mission_done("m02"))
	_ok("m02 pagou 46.500 (caixa=%d)" % gs.money, gs.money == 8000 + 46500)
	_ok("m02 minutos cobrados (relógio=%d)" % gs.clock_minutes, gs.clock_minutes == 20 * 60 + 25)
	_ok("capítulo em 20%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 20)

	# ------------------------------------------------------------------ M03
	mission.start("m03")
	await process_frame
	player.flying = true
	player.global_position = Vector3(0, 69.2, -46.0)
	await create_timer(0.6).timeout
	_ok("m03 no telhado (idx 1)", mission.index == 1)
	street._do_action("vent_in")
	await process_frame
	_ok("m03 entrou no duto (idx 2)", mission.index == 2)
	var listens := [Vector3(-2.6, 64.0, -51.0), Vector3(0.0, 66.0, -51.0), Vector3(2.6, 62.0, -51.0)]
	for i in 3:
		player.global_position = listens[i]
		await create_timer(0.35).timeout
		street._do_action("listen%d" % (i + 1))
		await process_frame
		_ok("m03 grade %d (idx %d)" % [i + 1, 3 + i], mission.index == 3 + i)
	player.global_position = Vector3(0, 69.2, -46.0)
	await create_timer(0.4).timeout
	street._do_action("vent_out")
	await create_timer(0.5).timeout
	_ok("m03 concluída", mission.state == mission.State.DONE)
	_ok("m03 pagou 1.800 (caixa=%d)" % gs.money, gs.money == 8000 + 46500 + 1800)

	# a M04 começa sozinha depois da M03
	await create_timer(2.2).timeout
	_ok("m04 começou sozinha", mission.state == mission.State.RUNNING and String(mission.mission.get("id", "")) == "m04")

	# ------------------------------------------------------------------ M04
	player.flying = true
	player.global_position = Vector3(0, 30.2, -46.0)
	await create_timer(0.6).timeout
	_ok("m04 no corredor (idx 1)", mission.index == 1)
	player.global_position = Vector3(5.6, 30.2, -46.0)
	await create_timer(0.4).timeout
	street._do_action("panel")
	await process_frame
	_ok("m04 laser cortado (idx 2)", mission.index == 2)
	_ok("laser desligado", not street._tower.laser_on)
	player.global_position = Vector3(0, 12.0, -39.0)
	await create_timer(0.6).timeout
	_ok("m04 na janela do 12º (idx 3)", mission.index == 3)
	player.flying = false
	player.global_position = Vector3(0, 0.3, -30.0)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	_ok("m04 concluída", mission.state == mission.State.DONE)
	_ok("m04 no save", gs.is_mission_done("m04"))
	_ok("m04 pagou 38.000 (caixa=%d)" % gs.money, gs.money == 8000 + 46500 + 1800 + 38000)
	_ok("capítulo em 40%% (%.0f)" % gs.chapter_percent(), int(gs.chapter_percent()) == 40)

	# o save guarda as três
	var cfg := ConfigFile.new()
	var saved: Array = []
	if cfg.load("user://save.cfg") == OK:
		saved = cfg.get_value("world", "missions_done", [])
	_ok("save com m02/m03/m04", saved.has("m02") and saved.has("m03") and saved.has("m04"))

	print("teste de missões %s" % ("ok" if _fail == 0 else "FALHOU (%d)" % _fail))
	quit()
