extends SceneTree
## Checagem headless: estados de voo (decolagem, pairado, voo acelerado, pouso).

func _initialize() -> void:
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var player: CharacterBody3D = get_first_node_in_group("player")
	if player == null:
		print("FALHA: sem player")
		quit()
		return

	player.equipped = true
	player.can_fly = true
	Input.action_press("thruster")
	await create_timer(0.18).timeout
	print("decolagem -> flying=", player.flying, " anim=", player.anim.current_animation)
	await create_timer(1.6).timeout
	print("subindo -> alt=", snappedf(player.global_position.y, 0.1), " anim=", player.anim.current_animation)

	Input.action_press("move_forward")
	Input.action_press("sprint")
	await create_timer(1.6).timeout
	print("acelerado -> anim=", player.anim.current_animation, " vel=", snappedf(player.velocity.length(), 0.1))
	Input.action_release("move_forward")
	Input.action_release("sprint")

	Input.action_release("thruster")
	await create_timer(2.0).timeout
	print("pairado -> anim=", player.anim.current_animation)
	quit()
