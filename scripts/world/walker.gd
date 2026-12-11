extends Node3D
## Transeunte de fundo: caminha em linha reta entre dois pontos e volta.
## Sem navmesh, sem IA: presença só. Para se o player chega perto.

var point_a := Vector3.ZERO
var point_b := Vector3.ZERO
var speed := 1.1
var body_color := Color(0.24, 0.22, 0.24)

var _body: Node3D
var _target: Vector3
var _t := 0.0
var _phase := 0.0


func setup(a: Vector3, b: Vector3, tint: Color, phase: float = 0.0) -> void:
	point_a = a
	point_b = b
	body_color = tint
	_phase = phase


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin := Color(0.58, 0.45, 0.36)
	_capsule(0.17, 0.5, Vector3(0, 1.12, 0), body_color)
	_sphere(0.12, Vector3(0, 1.48, 0), skin)
	_capsule(0.075, 0.3, Vector3(0.21, 1.18, 0), body_color)
	_capsule(0.075, 0.3, Vector3(-0.21, 1.18, 0), body_color)
	_capsule(0.09, 0.46, Vector3(0.1, 0.62, 0), Color(0.13, 0.14, 0.17))
	_capsule(0.09, 0.46, Vector3(-0.1, 0.62, 0), Color(0.13, 0.14, 0.17))
	_t = _phase * 1.7
	_target = point_b
	global_position = point_a.lerp(point_b, fmod(_phase, 1.0))


func _capsule(radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.05)
	mi.mesh = cm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mi.material_override = m
	_body.add_child(mi)


func _sphere(radius: float, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	mi.material_override = m
	_body.add_child(mi)


func _process(delta: float) -> void:
	if _body == null:
		return
	var to_target := _target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.4:
		_target = point_a if _target == point_b else point_b
		return
	var dir := to_target.normalized()
	global_position += dir * speed * delta
	# vira para o lado do movimento
	rotation.y = atan2(dir.x, dir.z)
	_t += delta * speed * 4.4
	# passada: pernas e tronco balançam
	if _body.get_child_count() > 4:
		var swing := sin(_t) * 18.0
		(_body.get_child(4) as Node3D).rotation_degrees.x = swing
		(_body.get_child(5) as Node3D).rotation_degrees.x = -swing
		_body.position.y = absf(sin(_t)) * 0.03
