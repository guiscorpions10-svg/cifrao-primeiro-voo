extends SceneTree
## Checagem headless do cabo de 13,8 kV: encostar solta arco, derruba o Leo
## ~6 m, tira casco e o CLÁUDIO comenta.

func _initialize() -> void:
	await process_frame
	await process_frame
	root.get_node("/root/GameState").reset()
	root.get_node("/root/GameState").cinematics_enabled = false
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	var cable: Node = street.get_node("CaboAltaTensao")

	player.global_position = Vector3(0, 0.1, 7)
	await create_timer(0.4).timeout
	street.accept_contract()
	player.flying = true
	await create_timer(0.4).timeout

	var hull_before: float = player.hull
	player.global_position = Vector3(0, 5.9, -6)
	player.velocity = Vector3(0, 0, 0)
	await create_timer(0.5).timeout
	print("cabo: tocou=", cable._hits, " casco ", int(hull_before), " -> ", int(player.hull), " queda vy=", snappedf(player.velocity.y, 0.1))
	await create_timer(1.2).timeout
	print("após queda: y=", snappedf(player.global_position.y, 0.1), " voando=", player.flying)
	quit()
