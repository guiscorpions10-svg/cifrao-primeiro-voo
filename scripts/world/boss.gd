extends CharacterBody3D
## Chefe do capítulo 1: ele, dentro de um exoesqueleto de placas roxas com
## acabamento dourado, 2,20 m, machado de duas mãos. Três fases:
##   1 (100–66%)  machado, passo pesado
##   2 (66–33%)   mais o golpe no chão (onda que só machuca quem está baixo)
##   3 (33–0%)    fúria: mais rápido, e joga plasma enquanto o Leo se afasta
## A fala fica para a cena final; aqui ele luta.

signal defeated
signal phase_changed(phase: int)
signal hurt(current: float, maximum: float)

const HEIGHT := 2.2
const GRAVITY := 24.0

var health := 900.0
var max_health := 900.0
var dead := false
var phase := 1
var player: Node3D

var _body: Node3D
var _arm: Node3D
var _axe: Node3D
var _visor_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _armor_mats: Array[StandardMaterial3D] = []
var _orig_emission: Array[Color] = []
var _orig_energy: Array[float] = []

var _state := "chase"
var _timer := 0.0
var _atk_cd := 1.4
var _slam_cd := 2.0
var _bolt_cd := 3.0
var _slam_done := false
var _wave: MeshInstance3D
var _wave_t := 0.0
var _telegraph: MeshInstance3D
var _bolts: Array[Node3D] = []
var _spin := 0.0
var _hit_flash := 0.0
var _speed := 3.2


func _ready() -> void:
	add_to_group("enemies")
	_build()
	var cs := ContactShadow.new()
	cs.name = "ContactShadow"
	get_parent().add_child(cs)
	cs.follow(self, 1.9, 0.04)


func _build() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = HEIGHT
	shape.shape = cap
	shape.position = Vector3(0, HEIGHT * 0.5, 0)
	add_child(shape)
	_body = Node3D.new()
	add_child(_body)

	var purple := _mat(Color(0.20, 0.055, 0.30), 0.72, 0.34)
	var plate := _mat(Color(0.32, 0.10, 0.46), 0.62, 0.30)
	var gold := _mat(Color(0.86, 0.60, 0.16), 0.94, 0.22)
	var dark := _mat(Color(0.055, 0.05, 0.065), 0.55, 0.60)
	for m in [purple, plate]:
		_armor_mats.append(m)
		_orig_emission.append(m.emission)
		_orig_energy.append(m.emission_energy_multiplier)

	# pernas
	for side in [1.0, -1.0]:
		_box(Vector3(0.30, 0.92, 0.34), Vector3(0.24 * side, 0.50, 0.0), purple)
		_box(Vector3(0.34, 0.22, 0.46), Vector3(0.24 * side, 0.09, -0.02), gold)
		_box(Vector3(0.20, 0.30, 0.10), Vector3(0.24 * side, 0.62, -0.20), gold)

	# quadril e tronco
	_box(Vector3(0.86, 0.30, 0.50), Vector3(0, 0.98, 0), dark)
	_box(Vector3(0.92, 0.72, 0.54), Vector3(0, 1.42, 0), plate)
	_box(Vector3(0.70, 0.16, 0.58), Vector3(0, 1.74, 0), gold)
	# costas: mochila com dois escapes
	_box(Vector3(0.62, 0.56, 0.24), Vector3(0, 1.44, 0.34), dark)
	for side in [1.0, -1.0]:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.07
		pm.bottom_radius = 0.09
		pm.height = 0.44
		pipe.mesh = pm
		pipe.position = Vector3(0.22 * side, 1.52, 0.44)
		pipe.material_override = gold
		_body.add_child(pipe)

	# núcleo no peito: o que o jogador mira
	_core_mat = _emissive(Color(0.62, 0.20, 1.0), 4.5)
	_box(Vector3(0.26, 0.26, 0.08), Vector3(0, 1.46, -0.29), _core_mat)

	# ombreiras e cabeça
	for side in [1.0, -1.0]:
		_box(Vector3(0.30, 0.26, 0.44), Vector3(0.52 * side, 1.68, 0.0), purple)
		_box(Vector3(0.34, 0.06, 0.46), Vector3(0.52 * side, 1.82, 0.0), gold)
	_box(Vector3(0.30, 0.20, 0.26), Vector3(0, 1.86, 0), dark)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.20
	sm.height = 0.40
	head.mesh = sm
	head.position = Vector3(0, 2.04, 0)
	head.material_override = plate
	_body.add_child(head)
	# elmo: crista dourada e visor
	_box(Vector3(0.10, 0.16, 0.42), Vector3(0, 2.20, 0), gold)
	_visor_mat = _emissive(Color(1.0, 0.78, 0.30), 6.0)
	_box(Vector3(0.24, 0.07, 0.06), Vector3(0, 2.06, -0.18), _visor_mat)
	# queixo e mandíbula: placas
	_box(Vector3(0.20, 0.10, 0.12), Vector3(0, 1.94, -0.14), dark)

	# braço esquerdo solto, braço direito com o machado
	_box(Vector3(0.20, 0.62, 0.22), Vector3(-0.58, 1.30, 0), purple)
	_box(Vector3(0.22, 0.20, 0.24), Vector3(-0.58, 0.98, 0), gold)
	_arm = Node3D.new()
	_arm.position = Vector3(0.58, 1.62, 0)
	_body.add_child(_arm)
	_box(Vector3(0.20, 0.60, 0.22), Vector3(0, -0.30, 0), purple, _arm)
	_box(Vector3(0.24, 0.22, 0.26), Vector3(0, -0.56, 0), gold, _arm)
	_axe = Node3D.new()
	_axe.position = Vector3(0, -0.62, 0)
	_arm.add_child(_axe)
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.045
	hm.bottom_radius = 0.05
	hm.height = 1.7
	handle.mesh = hm
	handle.position = Vector3(0, -0.55, 0)
	handle.material_override = _mat(Color(0.14, 0.09, 0.06), 0.25, 0.72)
	_axe.add_child(handle)
	# lâmina: dois planos grossos com corte dourado
	var blade := _box(Vector3(0.09, 0.62, 0.76), Vector3(0, -1.20, -0.30), plate, _axe)
	blade.rotation_degrees.x = -8.0
	_box(Vector3(0.05, 0.66, 0.12), Vector3(0, -1.20, -0.66), _emissive(Color(1.0, 0.74, 0.26), 3.2), _axe)
	_box(Vector3(0.13, 0.16, 0.20), Vector3(0, -1.20, 0.04), gold, _axe)

	# luzes: plasma roxo do núcleo e dourado do visor
	var core_light := OmniLight3D.new()
	core_light.position = Vector3(0, 1.46, -0.40)
	core_light.light_color = Color(0.62, 0.24, 1.0)
	core_light.light_energy = 2.4
	core_light.omni_range = 4.0
	_body.add_child(core_light)
	var eye_light := OmniLight3D.new()
	eye_light.position = Vector3(0, 2.06, -0.34)
	eye_light.light_color = Color(1.0, 0.76, 0.30)
	eye_light.light_energy = 1.2
	eye_light.omni_range = 2.2
	_body.add_child(eye_light)

	# telegrafia no chão (anel que acende antes do golpe)
	_telegraph = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.4
	torus.outer_radius = 2.6
	torus.rings = 32
	torus.ring_segments = 4
	_telegraph.mesh = torus
	var tm := _emissive(Color(1.0, 0.30, 0.20), 3.0)
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_telegraph.material_override = tm
	_telegraph.position = Vector3(0, 0.06, 0)
	_telegraph.visible = false
	_telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_telegraph)


func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	var host: Node3D = parent if parent else _body
	host.add_child(mi)
	return mi


# --------------------------------------------------------------- combate

func take_damage(amount: float) -> void:
	if dead:
		return
	health = maxf(0.0, health - amount)
	hurt.emit(health, max_health)
	_hit_flash = 0.14
	for i in _armor_mats.size():
		var m := _armor_mats[i]
		m.emission_enabled = true
		m.emission = Color(1.0, 0.34, 0.14)
		m.emission_energy_multiplier = 4.0
	Audio.play("impact", -5.0, randf_range(0.85, 1.0))
	_check_phase()
	if health <= 0.0:
		_die()


func _check_phase() -> void:
	var ratio := health / maxf(1.0, max_health)
	var want := 1
	if ratio <= 0.33:
		want = 3
	elif ratio <= 0.66:
		want = 2
	if want != phase:
		phase = want
		_speed = 3.2 + 0.9 * float(phase - 1)
		_state = "stagger"
		_timer = 0.9
		_telegraph.visible = false
		Audio.play("servo", -4.0, 0.7)
		phase_changed.emit(phase)


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		return
	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _hit_flash <= 0.0:
			for i in _armor_mats.size():
				var m := _armor_mats[i]
				m.emission = _orig_emission[i]
				m.emission_energy_multiplier = _orig_energy[i]
				m.emission_enabled = false
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	_spin += delta
	_visor_mat.emission_energy_multiplier = 4.5 + sin(_spin * 4.0) * 1.4
	_core_mat.emission_energy_multiplier = 3.8 + sin(_spin * 2.3) * 1.2

	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_face(to, delta)

	_atk_cd = maxf(0.0, _atk_cd - delta)
	_slam_cd = maxf(0.0, _slam_cd - delta)
	_bolt_cd = maxf(0.0, _bolt_cd - delta)

	match _state:
		"chase":
			var want := 1.8 if dist < 3.4 else _speed
			velocity.x = to.normalized().x * want if dist > 0.1 else 0.0
			velocity.z = to.normalized().z * want if dist > 0.1 else 0.0
			if dist <= 6.2 and _atk_cd <= 0.0:
				_begin_swing()
			elif phase >= 2 and dist > 6.0 and dist < 15.0 and _slam_cd <= 0.0:
				_begin_slam()
			elif phase >= 3 and dist > 13.0 and _bolt_cd <= 0.0:
				_throw_bolt()
		"windup":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_arm.rotation_degrees.x = lerpf(_arm.rotation_degrees.x, -125.0, 8.0 * delta)
			_telegraph.scale = Vector3.ONE * (1.0 + (0.85 - maxf(_timer, 0.0)))
			if _timer <= 0.0:
				_swing()
		"swing":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_arm.rotation_degrees.x = lerpf(_arm.rotation_degrees.x, 35.0, 22.0 * delta)
			if _timer <= 0.0:
				_state = "recover"
				_timer = 0.5
				_telegraph.visible = false
		"recover":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_arm.rotation_degrees.x = lerpf(_arm.rotation_degrees.x, 0.0, 6.0 * delta)
			if _timer <= 0.0:
				_state = "chase"
				_atk_cd = 1.1 + randf() * 0.6
		"slam_windup":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_body.rotation_degrees.x = lerpf(_body.rotation_degrees.x, 18.0, 6.0 * delta)
			_telegraph.scale = Vector3.ONE * (1.0 + (1.0 - maxf(_timer, 0.0)) * 2.0)
			if _timer <= 0.0:
				_slam()
		"slam_recover":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_body.rotation_degrees.x = lerpf(_body.rotation_degrees.x, 0.0, 6.0 * delta)
			if _timer <= 0.0:
				_state = "chase"
				_slam_cd = 4.2
				_atk_cd = 0.7
		"stagger":
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			_body.rotation_degrees.z = sin(_timer * 26.0) * 3.0
			if _timer <= 0.0:
				_body.rotation_degrees.z = 0.0
				_state = "chase"

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = maxf(velocity.y, -0.1)
	move_and_slide()

	# onda de choque: cresce e machuca quem está no chão
	if _wave and is_instance_valid(_wave):
		_wave_t += delta
		var r := clampf(_wave_t / 0.55, 0.0, 1.0)
		_wave.scale = Vector3.ONE * (0.4 + r * 15.6)
		if r >= 1.0:
			_wave.queue_free()
			_wave = null
	_update_bolts(delta)


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.05:
		return
	var look := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, look, 5.0 * delta)


func _begin_swing() -> void:
	_state = "windup"
	_timer = 0.82 - 0.16 * float(phase - 1)
	_telegraph.visible = true
	_telegraph.scale = Vector3.ONE
	Audio.play("servo", -6.0, 0.8)


func _swing() -> void:
	_state = "swing"
	_timer = 0.26
	Audio.play("servo", -8.0, 1.4)
	var to := player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var facing := -global_transform.basis.z
	var front := facing.dot(to.normalized()) if d > 0.01 else 1.0
	if d <= 6.6 and front > 0.15 and player.global_position.y < 4.0:
		if player.has_method("take_damage"):
			player.take_damage(18.0)
		if player.has_method("shake"):
			player.shake(1.2)
		Audio.play("impact", -2.0)


func _begin_slam() -> void:
	_state = "slam_windup"
	_timer = 0.95
	_slam_done = false
	_telegraph.visible = true
	_telegraph.scale = Vector3.ONE
	Audio.play("servo", -5.0, 0.6)


func _slam() -> void:
	_state = "slam_recover"
	_timer = 0.9
	_telegraph.visible = false
	_body.rotation_degrees.x = 0.0
	Audio.play("impact", -1.0, 0.6)
	_wave = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.55
	torus.rings = 40
	torus.ring_segments = 4
	_wave.mesh = torus
	var wm := _emissive(Color(0.70, 0.24, 1.0), 4.0)
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wave.material_override = wm
	_wave.position = Vector3(0, 0.1, 0)
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wave)
	_wave_t = 0.0
	# quem estiver baixo e perto leva o impacto; voar acima de 2,6 m salva
	var flat := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if flat <= 16.0 and player.global_position.y < 2.6:
		if player.has_method("take_damage"):
			player.take_damage(22.0)
		if player.has_method("shake"):
			player.shake(1.6)


func _throw_bolt() -> void:
	_bolt_cd = 2.8
	_state = "recover"
	_timer = 0.45
	var bolt := Node3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = _emissive(Color(0.80, 0.34, 1.0), 7.0)
	bolt.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(0.72, 0.28, 1.0)
	light.light_energy = 3.0
	light.omni_range = 4.0
	bolt.add_child(light)
	add_child(bolt)
	bolt.global_position = global_position + Vector3(0, 1.5, 0) - global_transform.basis.z * 0.7
	var aim := (player.global_position + Vector3(0, 1.1, 0) - bolt.global_position).normalized()
	bolt.set_meta("dir", aim)
	bolt.set_meta("life", 3.0)
	_bolts.append(bolt)
	Audio.play("shot", -6.0, 0.8)


func _update_bolts(delta: float) -> void:
	for b in _bolts.duplicate():
		if not is_instance_valid(b):
			_bolts.erase(b)
			continue
		var dir: Vector3 = b.get_meta("dir", Vector3.FORWARD)
		b.global_position += dir * 17.0 * delta
		var life := float(b.get_meta("life", 0.0)) - delta
		b.set_meta("life", life)
		if player and is_instance_valid(player):
			if b.global_position.distance_to(player.global_position + Vector3(0, 1.1, 0)) < 1.1:
				if player.has_method("take_damage"):
					player.take_damage(14.0)
				if player.has_method("shake"):
					player.shake(0.8)
				life = 0.0
		if life <= 0.0:
			_bolts.erase(b)
			b.queue_free()


func _die() -> void:
	if dead:
		return
	dead = true
	_state = "dead"
	velocity = Vector3.ZERO
	_telegraph.visible = false
	for c in find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	# o exoesqueleto tomba, fumando
	var tw := create_tween()
	tw.tween_property(_body, "rotation_degrees:x", -78.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "position:y", 0.55, 1.1)
	_burst(Color(0.72, 0.30, 1.0), 46)
	Audio.play("impact", 0.0, 0.5)
	await get_tree().create_timer(1.4).timeout
	if is_instance_valid(self):
		_burst(Color(1.0, 0.62, 0.20), 30)
		defeated.emit()


func _burst(color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -11.0, 0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.09
	p.color = color
	p.position = Vector3(0, 1.2, 0)
	_body.add_child(p)
	p.emitting = true
