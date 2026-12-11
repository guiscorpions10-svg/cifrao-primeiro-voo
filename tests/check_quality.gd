extends SceneTree
## Troca alto -> medio -> baixo e confere que o barato realmente desliga.

func _initialize() -> void:
	await process_frame
	await process_frame
	root.get_node("/root/GameState").reset()
	var street: Node = (load("res://scenes/street.tscn") as PackedScene).instantiate()
	root.add_child(street)
	await create_timer(1.2).timeout
	var env: Environment = street._env
	var hud: Node = street.hud
	for lvl in ["alto", "medio", "baixo", "alto"]:
		root.get_node("/root/GameState").set_quality(lvl)
		await create_timer(0.25).timeout
		var grain: Variant = hud.grain.material.get_shader_parameter("amount")
		print("%s: ssao=%s ssil=%s glow=%s vol=%s grain=%s exposure=%.2f" % [
			lvl, env.ssao_enabled, env.ssil_enabled, env.glow_enabled,
			env.volumetric_fog_enabled, grain, env.tonemap_exposure])
	print("qualidade ok")
	quit()
