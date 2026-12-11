extends Node3D
## 4º Distrito Policial — estacionamento nos fundos, porta de vidro e recepção
## com balcão. A M08 acontece aqui: sem arma, sem ameaça, só a prova.

const ORIGIN := Vector3(-44.0, 0.0, -46.0)

var _mara: Node3D
var _glass: MeshInstance3D
var _lamp: Array[OmniLight3D] = []
var _spin := 0.0
var _talking := false


func _ready() -> void:
	position = ORIGIN
	_build()


func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, solid: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
	return mi


func _omni(pos: Vector3, color: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	add_child(l)
	return l


func _build() -> void:
	var asphalt := _mat(Color(0.11, 0.11, 0.12), 0.0, 0.92)
	var concrete := _mat(Color(0.30, 0.30, 0.29), 0.0, 0.88)
	var wall := _mat(Color(0.42, 0.41, 0.39), 0.0, 0.85)
	var steel := _mat(Color(0.26, 0.27, 0.28), 0.8, 0.42)

	# estacionamento e calçada
	_box(Vector3(26, 0.3, 22), Vector3(0, 0.15, 2), asphalt)
	_box(Vector3(26, 0.32, 6), Vector3(0, 0.16, -9), concrete)

	# prédio do DP: fachada com porta de vidro e janelas
	_box(Vector3(20, 7.0, 10), Vector3(0, 3.5, -16), wall)
	_box(Vector3(21, 0.5, 11), Vector3(0, 7.2, -16), _mat(Color(0.20, 0.20, 0.21), 0.0, 0.9))
	# vão da porta
	_box(Vector3(4.2, 3.0, 0.4), Vector3(0, 1.5, -11.0), _mat(Color(0.03, 0.03, 0.035), 0.1, 0.6), false)
	_glass = _box(Vector3(3.9, 2.9, 0.10), Vector3(0, 1.5, -11.0), _emissive(Color(0.42, 0.52, 0.60), 0.55), false)
	# recepção: balcão e cadeira
	_box(Vector3(5.4, 1.05, 0.9), Vector3(0, 0.52, -13.2), _mat(Color(0.30, 0.24, 0.17), 0.1, 0.7))
	_box(Vector3(5.6, 0.10, 1.0), Vector3(0, 1.08, -13.2), _mat(Color(0.10, 0.10, 0.11), 0.6, 0.4))
	# vidro fosco atrás do balcão e o brasão da guarda
	_box(Vector3(9.0, 2.2, 0.12), Vector3(0, 2.4, -15.9), _emissive(Color(0.20, 0.26, 0.24), 0.4), false)
	_box(Vector3(1.6, 0.9, 0.08), Vector3(-3.6, 4.4, -10.92), _emissive(Color(0.55, 0.62, 0.55), 0.5), false)

	# Mara atrás do balcão (ombros, cabeça, quepe)
	_mara = Node3D.new()
	_mara.position = Vector3(-0.6, 0.0, -14.0)
	add_child(_mara)
	var uniform := _mat(Color(0.10, 0.12, 0.15), 0.15, 0.62)
	var torso := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.26
	cap.height = 1.30
	torso.mesh = cap
	torso.position = Vector3(0, 0.95, 0)
	torso.material_override = uniform
	_mara.add_child(torso)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.145
	sm.height = 0.31
	head.mesh = sm
	head.position = Vector3(0, 1.62, 0.02)
	head.material_override = _mat(Color(0.42, 0.30, 0.24), 0.0, 0.7)
	_mara.add_child(head)
	var hat := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.19
	cm.height = 0.09
	hat.mesh = cm
	hat.position = Vector3(0, 1.79, 0.01)
	hat.material_override = _mat(Color(0.06, 0.08, 0.11), 0.3, 0.5)
	_mara.add_child(hat)

	# viaturas no estacionamento
	for i in 2:
		var p := Vector3(-8.0 + float(i) * 7.0, 0.0, 4.0)
		_box(Vector3(2.0, 1.1, 4.4), p + Vector3(0, 0.85, 0), _mat(Color(0.10, 0.12, 0.14), 0.6, 0.35))
		_box(Vector3(1.9, 0.8, 1.8), p + Vector3(0, 1.55, -0.4), _mat(Color(0.07, 0.09, 0.11), 0.4, 0.3))
		# giroflex
		_box(Vector3(0.7, 0.12, 0.25), p + Vector3(0, 2.0, -0.4), _emissive(Color(0.25, 0.45, 1.0), 4.0), false)

	# postes de sódio e luz fria da entrada
	var cold := _omni(Vector3(0, 3.4, -10.4), Color(0.70, 0.82, 1.0), 4.2, 10.0, true)
	_lamp.append(cold)
	for p in [Vector3(-10.0, 0.0, -2.0), Vector3(10.0, 0.0, -2.0)]:
		_box(Vector3(0.2, 7.0, 0.2), p + Vector3(0, 3.5, 0), steel)
		_lamp.append(_omni(p + Vector3(0, 6.6, 0), Color(1.0, 0.74, 0.42), 4.6, 16.0, true))
		_box(Vector3(0.7, 0.28, 0.4), p + Vector3(0, 7.0, 0), _emissive(Color(1.0, 0.80, 0.52), 5.0), false)

	# poeira de asfalto no ar
	var dust := CPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 9.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(12, 2.5, 10)
	dust.direction = Vector3(0.3, 0.15, 0.2)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.04
	dust.initial_velocity_max = 0.2
	dust.gravity = Vector3(0.01, -0.01, 0)
	dust.scale_amount_min = 0.02
	dust.scale_amount_max = 0.05
	dust.color = Color(1.0, 0.94, 0.82, 0.2)
	add_child(dust)


func reception_distance(p: Vector3) -> float:
	return p.distance_to(global_position + Vector3(0.0, 1.3, -12.2))


func break_glass(heavy: bool) -> void:
	if _glass == null:
		return
	if heavy:
		_glass.queue_free()
		_glass = null
		Audio.play("impact", -4.0, 0.7)
		Audio.play("spark", -8.0, 1.3)
	else:
		Audio.play("servo", -14.0, 1.2)


func tick(delta: float) -> void:
	_spin += delta
	if _mara and _talking:
		_mara.rotation.y = sin(_spin * 1.4) * 0.10


func set_talking(on: bool) -> void:
	_talking = on


func reset() -> void:
	_talking = false
	if _mara:
		_mara.rotation.y = 0.0
