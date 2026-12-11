extends SceneTree
## Checagem headless do menu de pausa: congela o jogo, abre as quatro seções,
## mexe nas configurações (e confere que voltam do user://), lê o progresso do
## save real, testa zoom/pan do mapa e retoma.

func _initialize() -> void:
	await process_frame
	await process_frame
	var gs: Node = root.get_node("/root/GameState")
	var audio: Node = root.get_node("/root/Audio")
	gs.reset()
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout

	var pause: Node = street.get_node_or_null("PauseMenu")
	print("pausa existe: ", pause != null)
	pause.toggle()
	await create_timer(0.3).timeout
	print("pausado: ", paused, " menu visível: ", pause.visible,
		" ui_modal: ", gs.ui_modal, " música alvo: ", audio._music_target)
	print("mouse: ", Input.mouse_mode)

	for i in [0, 1, 2, 3]:
		pause._show_section(i)
		await create_timer(0.15).timeout
		print("seção %d: %s | filhos=%d | título=%s" % [
			i, pause.SECTIONS[i], pause._content.get_child_count(), pause._section_title.text])

	# mapa: zoom e pan
	pause._show_section(1)
	await create_timer(0.2).timeout
	var map: Control = pause._map
	var z0: float = map.zoom
	map._zoom_at(map.size * 0.5, 1.25)
	map.pan += Vector2(40, 25)
	print("mapa: zoom %.3f -> %.3f | pan %s | missões=%d" % [z0, map.zoom, map.pan, gs.CHAPTER_MISSIONS.size()])

	# progresso: save real
	print("progresso antes: %d/%d  cap=%.0f%% total=%.0f%%" % [
		gs.missions_done_in_chapter(), gs.CHAPTER_MISSIONS.size(),
		gs.chapter_percent(), gs.total_percent()])
	gs.complete_mission("m01")
	print("progresso depois de m01: %d/%d  cap=%.0f%%  atual=%s  estado m02=%s m03=%s" % [
		gs.missions_done_in_chapter(), gs.CHAPTER_MISSIONS.size(), gs.chapter_percent(),
		gs.mission_current, gs.mission_state("m02"), gs.mission_state("m03")])

	# configurações: grava, estraga a memória, relê do arquivo
	gs.sensitivity = 1.75
	gs.pad_sensitivity = 1.35
	gs.invert_y = true
	gs.camera_smoothing = 0.8
	gs.music_volume = 0.42
	gs.sfx_volume = 0.63
	gs.fullscreen = false
	gs.set_quality("medio")
	gs.save_settings()
	gs.sensitivity = 1.0
	gs.pad_sensitivity = 1.0
	gs.invert_y = false
	gs.camera_smoothing = 0.35
	gs.music_volume = 0.75
	gs.sfx_volume = 0.95
	gs.quality = "alto"
	gs.load_settings()
	gs.apply_settings()
	await create_timer(0.1).timeout
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	print("config relida: mouse=%.2f pad=%.2f inv=%s cam=%.2f música=%.2f (%.1f dB) sfx=%.2f (%.1f dB) qual=%s" % [
		gs.sensitivity, gs.pad_sensitivity, gs.invert_y, gs.camera_smoothing,
		gs.music_volume, AudioServer.get_bus_volume_db(music_bus),
		gs.sfx_volume, AudioServer.get_bus_volume_db(sfx_bus), gs.quality])

	# retomar devolve o estado
	pause._show_section(0)
	pause._close()
	await create_timer(0.2).timeout
	print("retomado: pausado=%s menu=%s modal=%s música alvo=%.1f" % [
		paused, pause.visible, gs.ui_modal, audio._music_target])

	# o save guarda as missões
	gs.save_game()
	gs.missions_done = []
	gs.load_game()
	print("save: missões no arquivo=", gs.missions_done, " atual=", gs.mission_current)
	print("teste de pausa ok")
	quit()
