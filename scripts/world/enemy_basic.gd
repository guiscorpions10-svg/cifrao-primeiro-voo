extends CharacterBody3D
class_name BasicEnemy
## Invasor básico: 1,70 m, armadura preta fosca, visor ciano, fuzil compacto.
## FSM: patrulha -> percebe -> ataca -> procura -> volta.
## Referência de arte: art/referencias/INIMIGOS.md

enum State { PATROL, ALERT, ATTACK, SEARCH }

const HEIGHT := 1.70
const VIEW_DISTANCE := 26.0
const VIEW_ANGLE := 62.0
const ATTACK_RANGE := 20.0
const FIRE_INTERVAL := 1.15
const DAMAGE := 8.0
const WALK_SPEED := 1.9
const CHASE_SPEED := 3.6
const GRAVITY := 22.0

var state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var patrol_index := 0
var player: Node3D
var _fire_timer := 0.0
var _search_timer := 0.0
var _last_seen := Vector3.ZERO
var _seen_once := false
var _spotted_cooldown := 0.0

var body_material: StandardMaterial3D
var visor_material: StandardMaterial3D
var muzzle: Node3D
var health := 100.0
var dead := false
var anim: AnimationPlayer
var _flash_mats: Array[StandardMaterial3D] = []
var _orig_emission: Array[Color] = []
var _orig_energy: Array[float] = []
var _orig_enabled: Array[bool] = []


func _ready() -> void:
	add_to_group("enemies")
	_build()
	# sombra de contato: o inimigo assenta no chão em vez de flutuar
	var cs := ContactShadow.new()
	cs.name = "ContactShadow"
	get_parent().add_child(cs)
	cs.follow(self, 1.15, 0.03)
	player = get_tree().get_first_node_in_group("player")
	if patrol_points.is_empty():
		patrol_points = [global_position]


func setup(points: Array[Vector3]) -> void:
	patrol_points = points
	if not patrol_points.is_empty():
		patrol_index = 0


func _build() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = HEIGHT
	shape.shape = cap
	shape.position = Vector3(0, HEIGHT * 0.5, 0)
	add_child(shape)

	# modelo real do Blender: primeiro o rigado (com animações), depois o rígido
	var model_path := "res://art/models/enemy_rig.glb"
	if not ResourceLoader.exists(model_path):
		model_path = "res://art/models/enemy_basic.glb"
	if ResourceLoader.exists(model_path):
		var inst: Node3D = (load(model_path) as PackedScene).instantiate()
		inst.rotation_degrees.y = 180.0
		add_child(inst)
		_setup_model(inst)
		muzzle = Node3D.new()
		muzzle.position = Vector3(0.26, 1.13, -0.45)
		add_child(muzzle)
		return

	body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.045, 0.05, 0.06)
	body_material.metallic = 0.65
	body_material.roughness = 0.42

	visor_material = StandardMaterial3D.new()
	visor_material.albedo_color = Color(0.15, 0.85, 1.0)
	visor_material.emission_enabled = true
	visor_material.emission = Color(0.15, 0.85, 1.0)
	visor_material.emission_energy_multiplier = 3.0

	var torso := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.28
	bm.height = 1.05
	torso.mesh = bm
	torso.position = Vector3(0, 1.02, 0)
	torso.material_override = body_material
	add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.135
	hm.height = 0.30
	head.mesh = hm
	head.position = Vector3(0, 1.56, 0)
	head.material_override = body_material
	add_child(head)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.20, 0.05, 0.06)
	visor.mesh = vm
	visor.position = Vector3(0, 1.57, -0.115)
	visor.material_override = visor_material
	add_child(visor)

	# ombreiras e fuzil compacto
	for side in [1.0, -1.0]:
		var pad := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.16, 0.10, 0.22)
		pad.mesh = pm
		pad.position = Vector3(0.30 * side, 1.38, 0)
		pad.material_override = body_material
		add_child(pad)

	var rifle := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.08, 0.09, 0.62)
	rifle.mesh = rm
	rifle.position = Vector3(0.26, 1.16, -0.16)
	rifle.material_override = body_material
	add_child(rifle)

	muzzle = Node3D.new()
	muzzle.position = Vector3(0.26, 1.16, -0.50)
	add_child(muzzle)

	for side in [1.0, -1.0]:
		var leg := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.09
		lm.height = 0.78
		leg.mesh = lm
		leg.position = Vector3(0.12 * side, 0.40, 0)
		leg.material_override = body_material
		add_child(leg)


func _setup_model(root: Node3D) -> void:
	anim = root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_collect_materials(root)
	for c in root.get_children():
		if c is MeshInstance3D and String(c.name).to_lower().begins_with("visor"):
			var m = (c as MeshInstance3D).get_active_material(0)
			if m is StandardMaterial3D:
				visor_material = m as StandardMaterial3D
	if visor_material:
		visor_material.emission_energy_multiplier = 3.0
	if anim and anim.has_animation("idle"):
		anim.play("idle")


func _collect_materials(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh:
				for s in mi.mesh.get_surface_count():
					var m = mi.get_active_material(s)
					if m is StandardMaterial3D:
						var dup: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
						mi.set_surface_override_material(s, dup)
						_flash_mats.append(dup)
						_orig_emission.append(dup.emission)
						_orig_energy.append(dup.emission_energy_multiplier)
						_orig_enabled.append(dup.emission_enabled)
		_collect_materials(c)


func _play(clip: String, blend: float = 0.15) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if anim.current_animation != clip:
		anim.play(clip, blend)


func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	_flash()
	Audio.play("impact", -5.0, randf_range(0.9, 1.1))
	if health <= 0.0:
		_die()


func _flash() -> void:
	for m in _flash_mats:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.30, 0.12)
		m.emission_energy_multiplier = 5.0
	await get_tree().create_timer(0.12).timeout
	if not is_instance_valid(self):
		return
	for i in _flash_mats.size():
		var m := _flash_mats[i]
		m.emission = _orig_emission[i]
		m.emission_energy_multiplier = _orig_energy[i]
		m.emission_enabled = _orig_enabled[i]


func _die() -> void:
	dead = true
	velocity = Vector3.ZERO
	state = State.SEARCH
	for c in find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	_corpse_fall()
	_play("die", 0.1)
	Audio.play("impact", -3.0, 0.9)
	_burst_sparks()
	Claudio.say("enemy_down", true)
	await get_tree().create_timer(4.5).timeout
	if is_instance_valid(self):
		queue_free()


## Queda com inércia: o corpo perde a base, tomba para o lado do tiro e
## assenta no chão. Não é ragdoll de osso, mas para de tombar rígido.
func _corpse_fall() -> void:
	set_physics_process(false)
	var away := Vector3.FORWARD
	if player != null and is_instance_valid(player):
		away = (global_position - player.global_position)
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var axis := Vector3.UP.cross(away).normalized()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation", rotation + axis * deg_to_rad(84.0), 0.52) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y - 0.62, 0.52) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# deslize curto depois do impacto
	tw.chain().tween_property(self, "position", position + away * 0.45 + Vector3(0, 0.04, 0), 0.30) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _burst_sparks() -> void:
	var p := CPUParticles3D.new()
	p.amount = 28
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.02
	p.scale_amount_max = 0.05
	p.color = Color(0.5, 0.85, 1.0)
	p.position = Vector3(0, 1.1, 0)
	add_child(p)
	p.emitting = true


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		return
	_spotted_cooldown = maxf(0.0, _spotted_cooldown - delta)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	var sees := _can_see_player()
	match state:
		State.PATROL:
			_patrol(delta)
			if sees:
				_enter_alert()
		State.ALERT:
			_face(player.global_position - global_position, delta, 8.0)
			if sees:
				state = State.ATTACK
		State.ATTACK:
			_attack(delta, sees)
		State.SEARCH:
			_search(delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# animação por estado
	var moving := Vector2(velocity.x, velocity.z).length() > 0.4
	if state == State.ATTACK and sees:
		_play("aim", 0.2)
	elif moving:
		_play("walk", 0.2)
	else:
		_play("idle", 0.25)


func _patrol(delta: float) -> void:
	if patrol_points.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var target := patrol_points[patrol_index]
	var to := target - global_position
	to.y = 0.0
	if to.length() < 1.0:
		patrol_index = (patrol_index + 1) % patrol_points.size()
		return
	var dir := to.normalized()
	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	_face(dir, delta, 4.0)


func _enter_alert() -> void:
	state = State.ALERT
	_last_seen = player.global_position
	if not _seen_once:
		_seen_once = true
		Claudio.say("enemy_spotted", true, true)
	if visor_material:
		visor_material.emission_energy_multiplier = 8.0
		get_tree().create_timer(0.6).timeout.connect(func() -> void:
			if is_instance_valid(self) and visor_material:
				visor_material.emission_energy_multiplier = 3.0
		)


func _attack(delta: float, sees: bool) -> void:
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_face(to, delta, 6.0)
	if sees:
		_last_seen = player.global_position
	if dist > ATTACK_RANGE:
		velocity.x = to.normalized().x * CHASE_SPEED
		velocity.z = to.normalized().z * CHASE_SPEED
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if sees:
			_fire_timer -= delta
			if _fire_timer <= 0.0:
				_fire_timer = FIRE_INTERVAL
				_fire()
	if not sees:
		_search_timer += delta
		if _search_timer > 3.0:
			_search_timer = 0.0
			state = State.SEARCH


func _search(delta: float) -> void:
	var to := _last_seen - global_position
	to.y = 0.0
	if to.length() < 1.5:
		_search_timer += delta
		velocity.x = 0.0
		velocity.z = 0.0
		if _search_timer > 2.5:
			_search_timer = 0.0
			state = State.PATROL
	else:
		var dir := to.normalized()
		velocity.x = dir.x * CHASE_SPEED
		velocity.z = dir.z * CHASE_SPEED
		_face(dir, delta, 5.0)


func _face(dir: Vector3, delta: float, speed: float) -> void:
	if dir.length() < 0.01:
		return
	var look := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, look, speed * delta)


func _can_see_player() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var eye := global_position + Vector3(0, 1.55, 0)
	var target := player.global_position + Vector3(0, 1.1, 0)
	var to := target - eye
	if to.length() > VIEW_DISTANCE:
		return false
	var forward := -global_transform.basis.z
	forward.y = 0.0
	var flat := to
	flat.y = 0.0
	if flat.length() < 0.1:
		return true
	if rad_to_deg(forward.angle_to(flat.normalized())) > VIEW_ANGLE:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, target)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	return hit.get("collider") == player


func _fire() -> void:
	if player == null or not is_instance_valid(player):
		return
	var from := muzzle.global_position
	var to := player.global_position + Vector3(0, 1.1, 0)
	_play("shoot", 0.06)
	Audio.play("shot", -8.0, randf_range(0.92, 1.08))
	_tracer(from, to)
	if player.has_method("take_damage"):
		player.take_damage(DAMAGE)
		Claudio.say("hit_taken", false)


func _tracer(from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var dist := from.distance_to(to)
	bm.size = Vector3(0.035, 0.035, dist)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.9, 1.0)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	get_parent().add_child(mi)
	mi.global_position = from.lerp(to, 0.5)
	mi.look_at(to, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	get_tree().create_timer(0.06).timeout.connect(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
	)
