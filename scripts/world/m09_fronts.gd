extends Node3D
## As três frentes da M09: escola municipal, subestação do Tinto e o portão de
## contêineres da Doca Seca. Cada frente tem pontos de interação próprios.

const SCHOOL := Vector3(-18.0, 0.0, 6.0)
const SUBSTATION := Vector3(30.0, 0.0, -30.0)
const GATE := Vector3(46.0, 0.0, -48.0)

var gate_closed := false
var substation_on := false
var school_clear := false
var _door: Node3D
var _gate_left: MeshInstance3D
var _gate_right: MeshInstance3D
var _breakers: Array[MeshInstance3D] = []
var _school_lights: Array[OmniLight3D] = []
var _sub_lights: Array[OmniLight3D] = []
var _spin := 0.0
var _beacon: MeshInstance3D


func _ready() -> void:
	_build_school()
	_build_substation()
	_build_gate()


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


# --------------------------------------------------------------- a escola

func _build_school() -> void:
	var wall := _mat(Color(0.34, 0.33, 0.30), 0.0, 0.88)
	var roof := _mat(Color(0.16, 0.16, 0.17), 0.0, 0.92)
	var concrete := _mat(Color(0.24, 0.24, 0.23), 0.0, 0.9)

	_box(Vector3(14, 0.3, 12), SCHOOL + Vector3(0, 0.15, 0), concrete)
	_box(Vector3(12, 7.0, 9), SCHOOL + Vector3(0, 3.5, -1.0), wall)
	_box(Vector3(12.6, 0.5, 9.6), SCHOOL + Vector3(0, 7.2, -1.0), roof)
	# ginásio: bloco baixo ao lado, com a porta de enrolar
	_box(Vector3(8, 5.0, 7), SCHOOL + Vector3(9.0, 2.5, 1.0), wall)
	_box(Vector3(8.4, 0.4, 7.4), SCHOOL + Vector3(9.0, 5.2, 1.0), roof)
	_door = Node3D.new()
	_door.position = SCHOOL + Vector3(9.0, 0.0, 4.0)
	add_child(_door)
	var door_mesh := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(4.0, 3.4, 0.2)
	door_mesh.mesh = dbm
	door_mesh.position = Vector3(0, 1.7, 0)
	door_mesh.material_override = _mat(Color(0.22, 0.26, 0.24), 0.55, 0.55)
	_door.add_child(door_mesh)

	# letreiro e janelas acesas do ginásio
	var sign := Label3D.new()
	sign.text = "ESCOLA MUNICIPAL\nVILA ESPERANÇA"
	sign.font_size = 52
	sign.pixel_size = 0.009
	sign.modulate = Color(0.92, 0.94, 1.0)
	sign.position = SCHOOL + Vector3(-1.0, 6.2, 3.55)
	add_child(sign)
	for i in 4:
		var lit := _emissive(Color(1.0, 0.84, 0.58), 2.4)
		_box(Vector3(1.6, 1.3, 0.12), SCHOOL + Vector3(-4.2 + float(i) * 2.8, 3.6, 3.55), lit, false)
	# duas saídas obstruídas: caçamba na porta da frente
	_box(Vector3(3.0, 1.6, 2.2), SCHOOL + Vector3(-3.0, 0.9, 4.4), _mat(Color(0.22, 0.20, 0.16), 0.3, 0.85))
	_school_lights.append(_omni(SCHOOL + Vector3(9.0, 3.2, 4.6), Color(1.0, 0.86, 0.60), 3.4, 10.0, true))
	_school_lights.append(_omni(SCHOOL + Vector3(-4.0, 3.0, 5.0), Color(0.86, 0.90, 1.0), 2.6, 9.0))

	# fumaça do drone que cortou a porta
	var smoke := CPUParticles3D.new()
	smoke.amount = 50
	smoke.lifetime = 4.0
	smoke.preprocess = 2.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.7
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 35.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 1.4
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 1.4
	smoke.color = Color(0.20, 0.20, 0.22, 0.35)
	smoke.position = SCHOOL + Vector3(9.0, 3.4, 4.2)
	add_child(smoke)


func school_door_pos() -> Vector3:
	return SCHOOL + Vector3(9.0, 1.3, 4.6)

func school_people_pos() -> Vector3:
	return SCHOOL + Vector3(9.0, 1.3, 3.2)


func open_school_door() -> void:
	if _door == null:
		return
	var tw := create_tween()
	tw.tween_property(_door, "rotation:x", deg_to_rad(-84.0), 0.9).set_trans(Tween.TRANS_CUBIC)
	Audio.play("servo", -6.0, 1.1)
	school_clear = true


# ----------------------------------------------------------- a subestação

func _build_substation() -> void:
	var steel := _mat(Color(0.26, 0.27, 0.28), 0.8, 0.4)
	var rust := _mat(Color(0.28, 0.19, 0.14), 0.4, 0.85)
	var concrete := _mat(Color(0.22, 0.22, 0.21), 0.0, 0.9)

	_box(Vector3(16, 0.3, 14), SUBSTATION + Vector3(0, 0.15, 0), concrete)
	for i in 3:
		var p := SUBSTATION + Vector3(-5.0 + float(i) * 1.4, 0.0, -3.0)
		_box(Vector3(1.0, 2.2, 1.0), p + Vector3(0, 1.1, 0), rust)                       # transformador
		_box(Vector3(0.16, 5.0, 0.16), p + Vector3(0, 4.0, 0), steel)                     # poste
		_box(Vector3(1.2, 0.16, 0.16), p + Vector3(0, 6.4, 0), steel)
	# três caixas de disjuntor ao longo do muro
	for i in 3:
		var p := SUBSTATION + Vector3(-4.0 + float(i) * 3.0, 0.0, 4.0)
		_box(Vector3(1.0, 1.6, 0.5), p + Vector3(0, 0.9, 0), _mat(Color(0.24, 0.25, 0.24), 0.6, 0.55))
		var led := _box(Vector3(0.08, 0.08, 0.06), p + Vector3(0.28, 1.35, 0.28), _emissive(Color(1.0, 0.22, 0.16), 4.0), false)
		_breakers.append(led)
	# cerca
	for i in 9:
		_box(Vector3(0.1, 2.6, 0.1), SUBSTATION + Vector3(-8.0 + float(i) * 2.0, 1.3, 7.0), steel)
	_box(Vector3(16.0, 0.06, 0.06), SUBSTATION + Vector3(0, 2.5, 7.0), steel, false)
	# sinalizadores
	_beacon = _box(Vector3(0.3, 0.3, 0.3), SUBSTATION + Vector3(0, 7.0, 0), _emissive(Color(1.0, 0.30, 0.16), 5.0), false)
	_sub_lights.append(_omni(SUBSTATION + Vector3(0, 5.0, 2.0), Color(0.62, 0.78, 1.0), 3.0, 14.0, true))
	_sub_lights.append(_omni(SUBSTATION + Vector3(-4.0, 2.0, 4.5), Color(1.0, 0.70, 0.40), 2.4, 8.0))


func breaker_pos(i: int) -> Vector3:
	return SUBSTATION + Vector3(-4.0 + float(i) * 3.0, 1.2, 4.5)


func set_breaker(i: int) -> void:
	if i < 0 or i >= _breakers.size():
		return
	_breakers[i].material_override = _emissive(Color(0.30, 1.0, 0.45), 5.0)


func power_on() -> void:
	substation_on = true
	for l in _sub_lights:
		l.light_energy = 6.0
	Audio.play("spark", -6.0, 1.4)


# --------------------------------------------------------------- o portão

func _build_gate() -> void:
	var steel := _mat(Color(0.30, 0.31, 0.32), 0.8, 0.45)
	var orange := _mat(Color(0.55, 0.24, 0.10), 0.4, 0.7)
	# o vão do portão, entre dois pilares
	_box(Vector3(0.8, 4.0, 0.8), GATE + Vector3(-6.0, 2.0, 0), steel)
	_box(Vector3(0.8, 4.0, 0.8), GATE + Vector3(6.0, 2.0, 0), steel)
	# dois contêineres que fecham o vão
	_gate_left = _box(Vector3(5.6, 2.6, 2.4), GATE + Vector3(-2.9, 1.3, 0), orange)
	_gate_right = _box(Vector3(5.6, 2.6, 2.4), GATE + Vector3(2.9, 1.3, 0), _mat(Color(0.16, 0.24, 0.28), 0.5, 0.7))
	for c in [_gate_left, _gate_right]:
		if c:
			var body := StaticBody3D.new()
			body.position = c.position
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(5.6, 2.6, 2.4)
			cs.shape = shape
			body.add_child(cs)
			add_child(body)
	# luz de emergência do portão
	_omni(GATE + Vector3(0, 4.2, 2.0), Color(1.0, 0.52, 0.22), 3.0, 9.0, true)


func gate_pos(i: int) -> Vector3:
	return GATE + Vector3(-2.9 + float(i) * 5.8, 1.4, 1.6)


func close_gate() -> void:
	if gate_closed:
		return
	gate_closed = true
	var tw := create_tween()
	tw.set_parallel(true)
	if _gate_left:
		tw.tween_property(_gate_left, "position:z", _gate_left.position.z - 1.6, 1.2).set_trans(Tween.TRANS_CUBIC)
	if _gate_right:
		tw.tween_property(_gate_right, "position:z", _gate_right.position.z - 1.6, 1.2).set_trans(Tween.TRANS_CUBIC)
	Audio.play("servo", -4.0, 0.8)
	Audio.play("impact", -8.0, 0.7)


func tick(delta: float) -> void:
	_spin += delta
	if _beacon:
		_beacon.visible = fmod(_spin, 1.2) < 0.6


func reset() -> void:
	gate_closed = false
	substation_on = false
	school_clear = false
	if _door:
		_door.rotation.x = 0.0


## Atalho de teste (?front=): de onde se vê a frente, e para onde olhar.
func front_view(id: String) -> Vector3:
	match id:
		"school":
			return Vector3(-4.0, 0.5, 20.0)
		"sub":
			return Vector3(30.0, 0.5, -16.0)
		_:
			return Vector3(46.0, 0.5, -34.0)


func front_target(id: String) -> Vector3:
	match id:
		"school":
			return Vector3(-18.0, 3.5, 6.0)
		"sub":
			return Vector3(30.0, 2.8, -30.0)
		_:
			return Vector3(46.0, 2.8, -48.0)


## Ronda curta dos guardas de cada frente (M09).
func guard_pair(id: String) -> Array[Vector3]:
	match id:
		"school":
			return [Vector3(-8.0, 0.2, 9.0), Vector3(-3.0, 0.2, 10.0)]
		"sub":
			return [Vector3(21.0, 0.2, -25.0), Vector3(25.0, 0.2, -24.0)]
		_:
			return [Vector3(40.0, 0.2, -44.0), Vector3(44.0, 0.2, -42.0)]
