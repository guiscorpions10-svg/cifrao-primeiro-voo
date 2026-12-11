extends SceneTree
## Checagem headless da voz: todas as falas de data/ têm áudio, o mapa abre,
## play() devolve duração e o botão de voz desliga de verdade.

func _initialize() -> void:
	await process_frame
	await process_frame
	var gs: Node = root.get_node("/root/GameState")
	var fails := 0
	var map: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice.json"))
	if typeof(map) != TYPE_DICTIONARY:
		print("FALHA: data/voice.json nao abre")
		quit()
		return
	var m: Dictionary = map
	print("voice.json: ", m.size(), " falas")

	var faltando := 0
	var claudio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/claudio_lines.json"))
	for ctx in claudio:
		for line in claudio[ctx]:
			if not m.has("CLÁUDIO|" + String(line).strip_edges()):
				faltando += 1
				print("sem audio: claudio/", ctx)
	var scenes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cutscenes.json"))
	var cues := 0
	for sid in scenes:
		for shot in scenes[sid].get("shots", []):
			for cue in shot.get("cues", []):
				var say: Variant = cue.get("say")
				if typeof(say) == TYPE_ARRAY and say.size() >= 2:
					cues += 1
					if not m.has("%s|%s" % [String(say[0]).strip_edges().to_upper(), String(say[1]).strip_edges()]):
						faltando += 1
						print("sem audio: ", sid, " / ", say[0])
	if faltando > 0:
		print("FALHA: ", faltando, " falas sem audio")
		fails += 1
	else:
		print("OK: ", cues, " falas de cutscene e todas as do Claudio tem audio")

	var sem_arquivo := 0
	for k in m:
		var f := String((m[k] as Dictionary).get("file", ""))
		if not ResourceLoader.exists("res://" + f):
			sem_arquivo += 1
	if sem_arquivo > 0:
		print("FALHA: ", sem_arquivo, " arquivos ausentes")
		fails += 1
	else:
		print("OK: todos os arquivos existem")

	var voice: Node = root.get_node_or_null("Voice")
	if voice == null:
		print("FALHA: autoload Voice ausente")
		quit()
		return

	var fala := ""
	for ctx in claudio:
		fala = String(claudio[ctx][0])
		break
	gs.set("voice_enabled", true)
	var dur := float(voice.call("play", "CLÁUDIO", fala))
	print("play ligado -> duracao ", snappedf(dur, 0.01), " s | tocando=", bool(voice.call("is_speaking")))
	if dur <= 0.5 or not bool(voice.call("is_speaking")):
		print("FALHA: voz nao tocou")
		fails += 1
	else:
		print("OK: voz tocou")
	voice.call("stop")

	var esp := float(voice.call("play", "ESPINELA", "Pagou adiantado. Anotado. Isso te dá crédito, garoto — e crédito é a única coisa que eu vendo."))
	print("espinela -> ", snappedf(esp, 0.01), " s")
	if esp <= 0.5:
		print("FALHA: Espinela sem audio")
		fails += 1
	voice.call("stop")

	gs.set("voice_enabled", false)
	var off := float(voice.call("play", "CLÁUDIO", fala))
	print("play desligado -> duracao ", off, " | tocando=", bool(voice.call("is_speaking")))
	if off != 0.0 or bool(voice.call("is_speaking")):
		print("FALHA: voz tocou com o botao desligado")
		fails += 1
	else:
		print("OK: texto sem audio quando a voz esta desligada")

	gs.set("voice_enabled", true)
	gs.call("save_settings")
	gs.set("voice_enabled", false)
	gs.call("save_settings")
	gs.set("voice_enabled", true)
	gs.call("load_settings")
	print("save/load com voz desligada -> ", gs.get("voice_enabled"))
	if bool(gs.get("voice_enabled")):
		print("FALHA: ajuste de voz nao foi salvo")
		fails += 1
	else:
		print("OK: ajuste salvo em settings.cfg")
	gs.set("voice_enabled", true)
	gs.call("save_settings")

	print("TOTAL_FALHAS=", fails)
	quit()
