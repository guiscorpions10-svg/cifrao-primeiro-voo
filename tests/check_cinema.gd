extends SceneTree
## Checagem headless das cutscenes: dados válidos, cada cena roda do começo ao
## fim, HUD apaga e volta, jogo despausa, pulo com confirmação e montagem equipa.

func _initialize() -> void:
	await process_frame
	await process_frame
	var gs: Node = root.get_node("/root/GameState")
	var cinema: Node = root.get_node("/root/Cinema")
	gs.reset()
	gs.cinematics_enabled = true
	cinema.auto_advance = false

	print("cenas carregadas: ", cinema.sequences.size())
	for id in cinema.sequences:
		var seq: Dictionary = cinema.sequences[id]
		var total := 0.0
		var cues := 0
		var ok := true
		for s in seq["shots"]:
			total += float(s.get("dur", 0.0))
			for c in s.get("cues", []):
				cues += 1
				if float(c.get("at", 0.0)) > float(s.get("dur", 0.0)) + 0.001:
					ok = false
			if not s.has("from") or not s.has("to") or not s.has("look"):
				ok = false
		print("  %s: %.1fs, %d planos, %d cues, dados_ok=%s" % [id, total, (seq["shots"] as Array).size(), cues, ok])

	var ws: Node = (load("res://scenes/workshop.tscn") as PackedScene).instantiate()
	root.add_child(ws)
	current_scene = ws
	await create_timer(0.8).timeout
	var hud_layer: CanvasLayer = null
	for n in get_nodes_in_group("hud"):
		if n is CanvasLayer:
			hud_layer = n
	print("intro automática: tocando=", cinema.playing, " id=", cinema.current_id,
		" pausado=", paused, " hud_visivel=", hud_layer.visible if hud_layer else "n/a",
		" camera_cine=", cinema._cam != null)
	cinema.advance(30.0)
	await create_timer(0.7).timeout
	print("depois da intro: tocando=", cinema.playing, " pausado=", paused,
		" hud_visivel=", hud_layer.visible if hud_layer else "n/a",
		" equipado=", gs.equipped)

	# montagem: equipa na cena
	print("montagem iniciou: ", cinema.play("montage"), " jogador_equipado_antes=", ws.player.equipped)
	cinema.advance(20.0)
	await create_timer(0.7).timeout
	print("montagem fim: tocando=", cinema.playing, " player_equipado=", ws.player.equipped,
		" gs_equipado=", gs.equipped, " pausado=", paused)

	# pular com confirmação
	cinema.play("intro")
	cinema.advance(1.2)
	cinema.skip()
	var armed: bool = cinema._skip_armed > 0.0
	cinema.skip()
	await create_timer(0.7).timeout
	print("pulo: confirmou=", armed, " tocando=", cinema.playing, " pausado=", paused)

	ws.queue_free()
	await create_timer(0.3).timeout
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	current_scene = street
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	var before := player.global_position
	for id in ["takeoff", "cable", "sovereign", "escape"]:
		var began: bool = cinema.play(String(id))
		var cam_ok: bool = cinema._cam != null
		cinema.advance(40.0)
		await create_timer(0.8).timeout
		print("cena %s: iniciou=%s camera=%s fim=%s pausado=%s hud=%s" % [
			id, began, cam_ok, not cinema.playing, paused, street.hud.visible])
	print("posição restaurada: ", player.global_position.distance_to(before) < 0.01)
	print("teste de cinema ok")
	quit()
