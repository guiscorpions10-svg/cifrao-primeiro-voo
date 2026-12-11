extends SceneTree
## Monta o palco da cena `meianoite` e confere o JSON, sem depender de entrar
## no jogo à meia-noite (o teste de missões roda com cinema desligado).


func _initialize() -> void:
	await process_frame
	var raw := FileAccess.get_file_as_string("res://data/cutscenes.json")
	var data = JSON.parse_string(raw)
	if not data is Dictionary:
		print("FALHA  cutscenes.json ilegível")
		quit(1)
		return
	var c: Dictionary = data.get("meianoite", {})
	print("cena meianoite: %d planos, título %s" % [c.get("shots", []).size(), String(c.get("title", "?"))])
	if c.is_empty() or c.get("shots", []).size() != 3:
		print("FALHA  cena meianoite ausente ou com planos errados")
		quit(1)
		return
	var lines := 0
	for s in c["shots"]:
		for cue in s.get("cues", []):
			if cue.has("say"):
				lines += 1
	print("legendas PT-BR: %d" % lines)

	var stage_script: GDScript = load("res://scripts/cinema/cine_stage.gd")
	var stage: Node3D = stage_script.new()
	root.add_child(stage)
	stage.setup("meianoite", {})
	await process_frame
	var meshes := 0
	for n in stage.get_children():
		if n is MeshInstance3D:
			meshes += 1
	print("palco montado: %d malhas" % meshes)
	var ok := lines == 3 and meshes > 20

	# a cena final do capítulo usa o mesmo palco e precisa montar também
	var fin: Dictionary = data.get("finale", {})
	var fin_lines := 0
	for s in fin.get("shots", []):
		for cue in s.get("cues", []):
			if cue.has("say"):
				fin_lines += 1
	print("cena finale: %d planos, %d legendas" % [fin.get("shots", []).size(), fin_lines])
	var stage2: Node3D = stage_script.new()
	root.add_child(stage2)
	stage2.setup("finale", {})
	await process_frame
	var meshes2 := 0
	for n in stage2.get_children():
		if n is MeshInstance3D:
			meshes2 += 1
	print("palco do finale montado: %d malhas" % meshes2)
	ok = ok and fin_lines == 7 and fin.get("shots", []).size() == 5 and meshes2 > 40
	print("teste das cenas do fecho %s" % ("ok" if ok else "FALHOU"))
	quit(0 if ok else 1)
