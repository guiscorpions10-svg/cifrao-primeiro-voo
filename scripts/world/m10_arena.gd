extends Node3D
## Banco da Avenida Corretora, onde a M10 fecha o capítulo: escadaria, colunas,
## vidro quebrado, marquise e a linha branca da costura ainda aberta no céu.
## O chão e a luz são os do próprio cenário: aqui só nasce o palco da luta.

const ORIGIN := Vector3(-34.0, 0.0, 26.0)

var _flicker: Array[OmniLight3D] = []
var _t := 0.0
var _seam: MeshInstance3D
var _smoke: CPUParticles3D


func _ready() -> void:
	position = ORIGIN
	_build()


func _mat(color: Color, metallic: float, rough: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.metallic = metallic
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.position = pos
		sb.add_child(cs)
		add_child(sb)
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
	var stone := _mat(Color(0.085, 0.086, 0.092), 0.2, 0.7)
	var light_stone := _mat(Color(0.20, 0.20, 0.21), 0.15, 0.62)
	var metal := _mat(Color(0.26, 0.27, 0.29), 0.85, 0.32)
	var gold := _mat(Color(0.62, 0.46, 0.16), 0.92, 0.30)

	# praça do banco (a rua passa atrás do Leo)
	_box(Vector3(28, 0.4, 24), Vector3(0, 0.02, 2), stone)
	# dois degraus largos
	_box(Vector3(22, 0.30, 2.6), Vector3(0, 0.30, 9.4), light_stone)
	_box(Vector3(22, 0.30, 2.2), Vector3(0, 0.60, 7.6), light_stone)

	# fachada do banco: parede alta, de mármore escuro
	_box(Vector3(30, 15.0, 1.0), Vector3(0, 7.5, 12.0), _mat(Color(0.055, 0.055, 0.062), 0.3, 0.55))
	# marquise sobre a porta
	_box(Vector3(20, 0.5, 3.4), Vector3(0, 5.2, 10.0), metal)
	for x in [-8.0, -4.0, 4.0, 8.0]:
		_box(Vector3(0.35, 5.2, 0.35), Vector3(x, 2.6, 8.6), metal)
	# colunas jônicas simplificadas
	for x in [-11.0, -6.6, 6.6, 11.0]:
		_box(Vector3(0.9, 0.5, 0.9), Vector3(x, 0.85, 11.2), gold)
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36
		cm.bottom_radius = 0.42
		cm.height = 9.0
		cm.radial_segments = 16
		col.mesh = cm
		col.position = Vector3(x, 5.6, 11.2)
		col.material_override = light_stone
		add_child(col)
		_box(Vector3(1.1, 0.4, 1.1), Vector3(x, 10.3, 11.2), gold)

	# portas de vidro: três folhas, duas quebradas
	var glass := _emissive(Color(0.94, 0.78, 0.46), 1.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.94, 0.78, 0.46, 0.5)
	for x in [-2.2, 0.0, 2.2]:
		_box(Vector3(0.08, 3.6, 2.0), Vector3(x, 2.2, 11.4), glass, false)
	# vidro estilhaçado no chão da entrada
	for i in 14:
		var shard := _box(Vector3(randf_range(0.08, 0.26), 0.02, randf_range(0.05, 0.22)), Vector3(randf_range(-3.0, 3.0), 0.23, randf_range(9.0, 11.0)), glass, false)
		shard.rotation_degrees.y = randf_range(0.0, 360.0)

	# letreiro do banco
	var sign := Label3D.new()
	sign.text = "BANCO CIFRÃO"
	sign.font_size = 96
	sign.pixel_size = 0.012
	sign.modulate = Color(0.96, 0.80, 0.42)
	sign.position = Vector3(0, 7.6, 11.4)
	add_child(sign)

	# carro capotado e barricada: a rua já estava em guerra
	_box(Vector3(4.0, 1.1, 1.9), Vector3(-8.5, 0.85, 1.5), _mat(Color(0.16, 0.10, 0.09), 0.55, 0.45))
	_box(Vector3(2.2, 0.8, 1.7), Vector3(-8.5, 1.65, 1.7), _mat(Color(0.10, 0.08, 0.09), 0.5, 0.5))
	for x in [-8.5]:
		for z in [0.4, 2.6]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.34
			wm.bottom_radius = 0.34
			wm.height = 0.24
			wm.radial_segments = 14
			w.mesh = wm
			w.rotation_degrees.z = 90.0
			w.position = Vector3(x - 1.1, 0.36, z)
			w.material_override = _mat(Color(0.05, 0.05, 0.05), 0.2, 0.8)
			add_child(w)
	# fogo do carro: dois cones aditivos e luz piscando
	for i in 2:
		var flame := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.02
		fm.bottom_radius = 0.42 - float(i) * 0.14
		fm.height = 1.5 + float(i) * 0.5
		fm.radial_segments = 10
		flame.mesh = fm
		var fmat := _emissive(Color(1.0, 0.46, 0.14), 4.0 - float(i))
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.albedo_color = Color(1.0, 0.46, 0.14, 0.55)
		flame.material_override = fmat
		flame.position = Vector3(-8.5 + float(i) * 0.5 - 0.25, 2.1 + float(i) * 0.3, 1.6)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
	_flicker.append(_omni(Vector3(-8.2, 2.2, 1.6), Color(1.0, 0.52, 0.18), 5.5, 16.0))
	# barricadas
	for x in [4.0, 9.0]:
		_box(Vector3(2.6, 0.16, 0.16), Vector3(x, 0.9, 4.0), metal)
		_box(Vector3(0.14, 0.9, 0.14), Vector3(x - 1.1, 0.45, 4.0), metal)
		_box(Vector3(0.14, 0.9, 0.14), Vector3(x + 1.1, 0.45, 4.0), metal)

	# postes de praça
	for x in [-10.0, 10.0]:
		_box(Vector3(0.18, 4.4, 0.18), Vector3(x, 2.2, 3.0), metal, false)
		_box(Vector3(0.7, 0.10, 0.7), Vector3(x, 4.4, 3.0), _emissive(Color(1.0, 0.86, 0.60), 3.4), false)
		_omni(Vector3(x, 4.2, 3.0), Color(1.0, 0.82, 0.56), 2.2, 9.0)

	# a costura: linha branca fina e distante, ainda aberta no céu
	_seam = MeshInstance3D.new()
	var seamm := BoxMesh.new()
	seamm.size = Vector3(1.4, 260.0, 1.4)
	_seam.mesh = seamm
	var smat := _emissive(Color(0.92, 0.94, 1.0), 6.0)
	_seam.material_override = smat
	_seam.position = Vector3(0, 140.0, -70.0)
	_seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_seam)
	_omni(Vector3(0, 40.0, -60.0), Color(0.72, 0.82, 1.0), 3.4, 70.0)

	# fumaça do prédio em volta
	_smoke = CPUParticles3D.new()
	_smoke.amount = 26
	_smoke.lifetime = 7.0
	_smoke.preprocess = 3.0
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(6, 0.4, 3)
	_smoke.direction = Vector3(0, 1, 0)
	_smoke.spread = 26.0
	_smoke.initial_velocity_min = 0.4
	_smoke.initial_velocity_max = 1.2
	_smoke.gravity = Vector3(0.12, 0.05, 0.0)
	_smoke.scale_amount_min = 1.2
	_smoke.scale_amount_max = 3.0
	_smoke.color = Color(0.22, 0.20, 0.24, 0.14)
	_smoke.position = Vector3(-6.0, 1.6, 8.0)
	add_child(_smoke)


## Onde o homem desce: no alto da escadaria, na frente das portas.
func boss_spot() -> Vector3:
	return ORIGIN + Vector3(0, 0.85, 10.6)


func player_spot() -> Vector3:
	return ORIGIN + Vector3(0, 1.2, -2.0)


func _process(delta: float) -> void:
	_t += delta
	for l in _flicker:
		if is_instance_valid(l):
			l.light_energy = 4.6 + sin(_t * 13.0) * 0.9 + sin(_t * 27.0) * 0.4
	if _seam:
		var m := _seam.material_override as StandardMaterial3D
		if m:
			m.emission_energy_multiplier = 5.0 + sin(_t * 1.7) * 1.6
