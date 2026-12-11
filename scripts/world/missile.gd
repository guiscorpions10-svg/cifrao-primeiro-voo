extends StaticBody3D
class_name PlasmaMissile
## Míssil de ogiva de plasma da M07. Voa em linha reta e baixa até o alvo,
## com tempo até o impacto. Abatido por tiro (take_damage) ou por choque com o
## corpo do Leo. Se chegar ao alvo, conta como perda.

signal destroyed(missile: Node3D)
signal impacted(missile: Node3D)

var target := Vector3.ZERO
var target_name := "ALVO"
var speed := 4.0
var health := 60.0
var max_health := 60.0
var dead := false
var resolved := false
var time_left := 45.0
var sees := false
var state := 2

var _mesh: MeshInstance3D
var _glow: OmniLight3D
var _trail: CPUParticles3D
var _spin := 0.0
var _player: Node3D


func setup(from: Vector3, to: Vector3, label: String, seconds: float) -> void:
	global_position = from
	target = to
	target_name = label
	time_left = seconds
	var dist := from.distance_to(to)
	speed = dist / maxf(seconds, 1.0)
	look_at(to, Vector3.UP)


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 2.4
	cs.shape = shape
	cs.rotation_degrees.x = 90.0
	add_child(cs)

	_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.10
	cm.bottom_radius = 0.30
	cm.height = 2.2
	cm.radial_segments = 12
	_mesh.mesh = cm
	_mesh.rotation_degrees.x = 90.0
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.20, 0.21, 0.23)
	body.metallic = 0.85
	body.roughness = 0.35
	_mesh.material_override = body
	add_child(_mesh)

	# ogiva de plasma: emissiva e quente, é o que se vê de longe
	var tip := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.52
	tip.mesh = sm
	tip.position = Vector3(0, 0, -1.15)
	var tip_mat := StandardMaterial3D.new()
	tip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tip_mat.albedo_color = Color(1.0, 0.42, 0.16)
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(1.0, 0.36, 0.12)
	tip_mat.emission_energy_multiplier = 7.0
	tip.material_override = tip_mat
	add_child(tip)

	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.44, 0.18)
	_glow.light_energy = 3.4
	_glow.omni_range = 7.0
	_glow.shadow_enabled = false
	_glow.position = Vector3(0, 0, -1.0)
	add_child(_glow)

	_trail = CPUParticles3D.new()
	_trail.amount = 40
	_trail.lifetime = 0.9
	_trail.local_coords = false
	_trail.direction = Vector3(0, 0, 1)
	_trail.spread = 12.0
	_trail.initial_velocity_min = 1.0
	_trail.initial_velocity_max = 3.0
	_trail.gravity = Vector3(0, 0.4, 0)
	_trail.scale_amount_min = 0.10
	_trail.scale_amount_max = 0.26
	_trail.color = Color(1.0, 0.55, 0.22, 0.55)
	_trail.position = Vector3(0, 0, 1.2)
	add_child(_trail)

	_player = get_tree().get_first_node_in_group("player") as Node3D


func _physics_process(delta: float) -> void:
	if dead or resolved:
		return
	_spin += delta
	time_left = maxf(0.0, time_left - delta)
	global_position = global_position.move_toward(target, speed * delta)
	if _glow:
		_glow.light_energy = 3.0 + sin(_spin * 9.0) * 0.9
	if _mesh:
		_mesh.rotate_object_local(Vector3(0, 0, 1), delta * 2.2)

	# choque com o corpo: o Pesado derruba com o ombro, o Ágil com o peito
	if _player and is_instance_valid(_player):
		var p := _player as Node3D
		if p.global_position.distance_to(global_position) < 2.6:
			if "take_damage" in p:
				p.take_damage(14.0)
			take_damage(70.0)
			return

	if time_left <= 0.0 or global_position.distance_to(target) < 1.6:
		_impact()


func take_damage(amount: float) -> void:
	if dead or resolved:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_destroy()


func _destroy() -> void:
	dead = true
	resolved = true
	Audio.play("impact", -2.0, 0.8)
	Audio.play("spark", -6.0, 1.2)
	_burst(Color(1.0, 0.62, 0.24), 26)
	destroyed.emit(self)
	queue_free()


func _impact() -> void:
	resolved = true
	dead = true
	Audio.play("impact", 0.0, 0.55)
	_burst(Color(1.0, 0.34, 0.12), 40)
	impacted.emit(self)
	queue_free()


func _burst(color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.34
	p.color = color
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = global_position
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)
