extends SceneTree
## Checagem headless do lote 2: animação por estado, movimento sem deslizar
## parado, e inimigo recebendo dano / morrendo.

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/street.tscn")
	var street: Node = scene.instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout

	var player: CharacterBody3D = get_first_node_in_group("player")
	if player == null:
		print("FALHA: sem player")
		quit()
		return
	print("idle -> ", player.anim.current_animation if player.anim else "SEM ANIM")

	var p0: Vector3 = player.global_position
	Input.action_press("move_forward")
	await create_timer(1.0).timeout
	var p1: Vector3 = player.global_position
	print("walk -> ", player.anim.current_animation if player.anim else "SEM ANIM",
		" | andou ", snappedf(p0.distance_to(p1), 0.01), " m")
	Input.action_release("move_forward")
	await create_timer(0.8).timeout
	print("parou -> ", player.anim.current_animation if player.anim else "SEM ANIM",
		" | velocidade ", snappedf(player.velocity.length(), 0.01))

	var enemy: CharacterBody3D = get_first_node_in_group("enemies")
	if enemy == null:
		print("FALHA: sem inimigo")
		quit()
		return
	print("inimigo idle -> ", enemy.anim.current_animation if enemy.anim else "SEM ANIM")
	enemy.take_damage(40.0)
	await create_timer(0.25).timeout
	print("inimigo vida -> ", enemy.health, " morto=", enemy.dead)
	enemy.take_damage(40.0)
	enemy.take_damage(40.0)
	await create_timer(0.4).timeout
	print("inimigo morreu -> morto=", enemy.dead, " anim=", enemy.anim.current_animation if enemy.anim else "SEM ANIM")
	quit()
