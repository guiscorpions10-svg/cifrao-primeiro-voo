extends Node3D
## Cleide na porta do bar. NPC simples de primitivas com idle de respiração;
## existe no mundo para o pouso da M01 ter testemunha.

signal spoken

var _body: Node3D
var _t := 0.0
var _said := false
var _wave := 0.0
var _arms: Array[Node3D] = []
var _arm_rest: Array[Vector3] = []


func _ready() -> void:
	_build()
	add_to_group("npcs")


func _mat(color: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _capsule(radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.05)
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	_body.add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	_body.add_child(mi)
	return mi


func _build() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	var skin := _mat(Color(0.62, 0.47, 0.36), 0.7)
	var apron := _mat(Color(0.30, 0.33, 0.30), 0.9)
	var shirt := _mat(Color(0.45, 0.20, 0.18), 0.9)
	var hair := _mat(Color(0.35, 0.33, 0.32), 0.9)
	var shoe := _mat(Color(0.10, 0.09, 0.09), 0.8)

	_capsule(0.20, 0.54, Vector3(0, 1.16, 0), shirt)       # tronco
	var arm_r := Node3D.new()
	arm_r.position = Vector3(0.25, 1.32, 0)
	_body.add_child(arm_r)
	var limb_r := _capsule(0.075, 0.34, Vector3(0, -0.16, 0), shirt)
	_body.remove_child(limb_r)
	arm_r.add_child(limb_r)
	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.25, 1.32, 0)
	_body.add_child(arm_l)
	var limb_l := _capsule(0.075, 0.34, Vector3(0, -0.16, 0), shirt)
	_body.remove_child(limb_l)
	arm_l.add_child(limb_l)
	_arms = [arm_r, arm_l]
	_arm_rest = [Vector3.ZERO, Vector3.ZERO]
	_capsule(0.065, 0.28, Vector3(0.26, 0.94, 0), skin)
	_capsule(0.065, 0.28, Vector3(-0.26, 0.94, 0), skin)
	_capsule(0.06, 0.12, Vector3(0, 1.47, 0), skin)        # pescoço
	var head := SphereMesh.new()
	head.radius = 0.125
	head.height = 0.25
	var hm := MeshInstance3D.new()
	hm.mesh = head
	hm.position = Vector3(0, 1.60, 0)
	hm.material_override = skin
	_body.add_child(hm)
	_box(Vector3(0.24, 0.10, 0.24), Vector3(0, 1.70, 0.01), hair)
	# avental de bar
	_box(Vector3(0.34, 0.46, 0.05), Vector3(0, 1.05, -0.17), apron)
	_capsule(0.10, 0.48, Vector3(0.115, 0.62, 0), _mat(Color(0.22, 0.24, 0.26), 0.9))
	_capsule(0.10, 0.48, Vector3(-0.115, 0.62, 0), _mat(Color(0.22, 0.24, 0.26), 0.9))
	_box(Vector3(0.15, 0.09, 0.28), Vector3(0.115, 0.35, -0.03), shoe)
	_box(Vector3(0.15, 0.09, 0.28), Vector3(-0.115, 0.35, -0.03), shoe)

	var name_label := Label3D.new()
	name_label.text = "CLEIDE"
	name_label.font_size = 40
	name_label.pixel_size = 0.006
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.modulate = Color(1.0, 0.86, 0.62)
	name_label.position = Vector3(0, 2.0, 0)
	add_child(name_label)


func _process(delta: float) -> void:
	# idle: respiração + peso de um pé para o outro
	_t += delta
	if _wave > 0.0:
		_wave = maxf(0.0, _wave - delta)
		# braço direito sobe e gesticula enquanto fala
		var k := sin(_t * 9.0) * 0.35 + 0.9
		if _arms.size() == 2:
			_arms[0].rotation_degrees = Vector3(0.0, 0.0, lerpf(0.0, -118.0, minf(1.0, (1.6 - _wave) * 4.0)))
			_arms[0].rotation_degrees.x = sin(_t * 7.0) * 12.0 * k * 0.1
			_arms[1].rotation_degrees = Vector3.ZERO
	elif _arms.size() == 2 and _arms[0].rotation != Vector3.ZERO:
		_arms[0].rotation_degrees = _arms[0].rotation_degrees.lerp(Vector3.ZERO, delta * 6.0)
	if _body:
		_body.position.y = sin(_t * 1.6) * 0.012
		_body.rotation.y = sin(_t * 0.5) * 0.06


func speak() -> void:
	if _said:
		return
	_said = true
	_wave = 1.9
	spoken.emit()
