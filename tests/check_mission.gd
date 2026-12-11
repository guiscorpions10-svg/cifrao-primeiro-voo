extends SceneTree
## Checagem headless da M01: gatilho -> decolar -> chegar -> pousar -> voltar,
## com recompensa creditada e dívida abatida.

func _initialize() -> void:
	await process_frame
	await process_frame
	root.get_node("/root/GameState").reset()
	root.get_node("/root/GameState").cinematics_enabled = false  # cenas têm teste próprio
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")

	# o anel NÃO inicia sozinho: só avisa o prompt
	player.global_position = Vector3(0, 0.1, 7)
	await create_timer(0.6).timeout
	var hud: Node = street.hud
	print("sem E: estado=", root.get_node("/root/Mission").state, " prompt=", hud.prompt_panel.visible if hud else "n/a")

	# aperta E no anel
	print("aceitou: ", street.accept_contract())
	await create_timer(0.4).timeout
	print("estado após E: ", root.get_node("/root/Mission").state, " objetivo=", root.get_node("/root/Mission").index)

	# (a) decolar
	player.flying = true
	await create_timer(0.2).timeout
	print("após decolar: objetivo=", root.get_node("/root/Mission").index, " texto=", root.get_node("/root/Mission").objective().get("text", ""))

	# (b) chegar ao telhado
	player.global_position = Vector3(9.5, 10.0, -6.0)
	await create_timer(0.4).timeout
	print("após chegar: objetivo=", root.get_node("/root/Mission").index, " texto=", root.get_node("/root/Mission").objective().get("text", ""))

	# (c) pousar no alvo (desce e encosta na laje)
	player.flying = false
	player.global_position = Vector3(9.5, 9.2, -6.0)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	print("após pousar: objetivo=", root.get_node("/root/Mission").index, " no_chao=", player.is_on_floor())

	# Cleide falou no pouso?
	print("cleide falou: ", street.get_node("Cleide")._said if street.has_node("Cleide") else false)

	# (d) voltar para a oficina
	player.global_position = Vector3(0, 0.2, 12)
	player.velocity = Vector3.ZERO
	await create_timer(1.2).timeout
	print("estado final: ", root.get_node("/root/Mission").state, " dinheiro=", root.get_node("/root/GameState").money, " dívida=", root.get_node("/root/GameState").debt)
	quit()
