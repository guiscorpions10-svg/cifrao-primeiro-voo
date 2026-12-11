extends SceneTree
## Checagem headless: lista as animações dos GLBs rigados.

func _initialize() -> void:
	for path in [
		"res://art/models/leo_furtivo_rig.glb",
		"res://art/models/enemy_rig.glb"
	]:
		if not ResourceLoader.exists(path):
			print("FALTA: ", path)
			continue
		var scene: PackedScene = load(path)
		var inst: Node = scene.instantiate()
		var anim := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim == null:
			print("SEM AnimationPlayer: ", path)
		else:
			print(path, " -> ", anim.get_animation_list())
		inst.free()
	quit()
