extends SceneTree
## Custo do que está na rua: conta luz, malha e material depois de montar a
## cena. Serve para comparar lotes de acabamento sem depender de FPS da VM.

func _initialize() -> void:
	var scene: Node = load("res://scenes/street.tscn").instantiate() if ResourceLoader.exists("res://scenes/street.tscn") else null
	if scene == null:
		var s := Node3D.new()
		s.set_script(load("res://scripts/world/street.gd"))
		scene = s
	root.add_child(scene)
	await process_frame
	await process_frame
	var lights := scene.find_children("*", "Light3D", true, false)
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var shadows := 0
	for l in lights:
		if (l as Light3D).shadow_enabled:
			shadows += 1
	var tris := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(i)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				tris += (idx as PackedInt32Array).size() / 3 if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	print("CUSTO luzes=%d (com sombra=%d) malhas=%d triangulos=%d" % [lights.size(), shadows, meshes.size(), int(tris)])
	quit()
