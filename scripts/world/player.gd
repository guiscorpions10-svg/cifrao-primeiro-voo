extends CharacterBody3D
class_name ArmorPlayer
## Leo em terceira pessoa: anda na oficina, voa na rua.
## Voo com tanque, pose deitada quando acelera, em pé quando paira.

signal fuel_changed(current: float, maximum: float)
signal hull_changed(current: float, maximum: float)
signal speed_changed(kmh: float)
signal charge_changed(current: float, maximum: float)
signal short_circuited
signal died()

const GRAVITY := 22.0
const HOVER_DRAIN := 3.2
const BOOST_DRAIN := 6.5
const REFILL_ON_GROUND := 4.5
const MAX_PITCH := 1.15
const CHARGE_MAX := 100.0
const CHARGE_COST := 21.0
const CHARGE_REGEN := 26.0

var stats: Dictionary = {}
var max_fuel := 100.0
var fuel := 100.0
var max_hull := 100.0
var hull := 100.0
var equipped := false
var can_fly := true
var flying := false
var pose := "stand"
var spawn_point := Vector3.ZERO
var speed_kmh := 0.0
var entering_pose := ""

var visual: ArmorVisual
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var camera_collision := true
var anim: AnimationPlayer
var charge := CHARGE_MAX
var aim_target: Node3D
var _fill_light: OmniLight3D
var _rim_light: OmniLight3D
var _visor_light: OmniLight3D
var _thruster_light: OmniLight3D
var _attack_cooldown := 0.0
var _landing_anim := 0.0
var _fall_speed := 0.0
var _step_timer := 0.0
var _anim_lock := 0.0
var _short_cooldown := 0.0
var _shake := 0.0

var _yaw := 0.0
var _pitch := -0.12
var _yaw_s := 0.0
var _pitch_s := -0.12
var _impact_cooldown := 0.0
var _was_flying := false
var _claudio_low_fuel_said := false


func _ready() -> void:
	_build_body()
	_apply_stats()
	add_to_group("player")
	Claudio.line_spoken.connect(_on_claudio_line)


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.75
	shape.shape = cap
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)

	visual = ArmorVisual.new()
	visual.name = "Visual"
	add_child(visual)
	visual.build(GameState.style(), equipped, equipped)
	_attach_anim()

	pivot = Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = Vector3(0, 1.55, 0)
	add_child(pivot)

	spring = SpringArm3D.new()
	spring.spring_length = 3.6
	spring.margin = 0.28
	spring.collision_mask = 1 if camera_collision else 0
	spring.add_excluded_object(get_rid())
	pivot.add_child(spring)

	cam = Camera3D.new()
	cam.fov = 72.0
	cam.current = true
	spring.add_child(cam)
	_build_rig_lights()


## Luz de personagem presa ao pivô da câmera: o Leo nunca vira silhueta preta.
## Fria de preenchimento à esquerda da câmera, quente de recorte por trás, e
## pequenas fontes que respingam do visor e do propulsor na própria armadura.
func _build_rig_lights() -> void:
	_fill_light = OmniLight3D.new()
	_fill_light.name = "FillLight"
	_fill_light.light_color = Color(0.68, 0.79, 0.98)
	_fill_light.light_energy = 3.6
	_fill_light.omni_range = 7.0
	_fill_light.omni_attenuation = 1.1
	_fill_light.shadow_enabled = false
	_fill_light.position = Vector3(-1.35, 0.55, 1.55)
	pivot.add_child(_fill_light)

	_rim_light = OmniLight3D.new()
	_rim_light.name = "RimLight"
	_rim_light.light_color = Color(1.0, 0.68, 0.38)
	_rim_light.light_energy = 6.8
	_rim_light.omni_range = 5.0
	_rim_light.shadow_enabled = false
	_rim_light.position = Vector3(0.55, 0.35, -1.75)
	pivot.add_child(_rim_light)

	_visor_light = OmniLight3D.new()
	_visor_light.name = "VisorSpill"
	_visor_light.light_color = Color(0.35, 0.85, 1.0)
	_visor_light.light_energy = 1.1
	_visor_light.omni_range = 1.3
	_visor_light.shadow_enabled = false
	_visor_light.position = Vector3(0, 1.62, -0.30)
	add_child(_visor_light)

	_thruster_light = OmniLight3D.new()
	_thruster_light.name = "ThrusterSpill"
	_thruster_light.light_color = Color(1.0, 0.55, 0.22)
	_thruster_light.light_energy = 0.0
	_thruster_light.omni_range = 2.4
	_thruster_light.shadow_enabled = false
	_thruster_light.position = Vector3(0, 1.0, 0.45)
	add_child(_thruster_light)


func _attach_anim() -> void:
	anim = visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		anim.play("idle")


func _play(clip: String, blend: float = 0.18) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if anim.current_animation != clip:
		anim.play(clip, blend)


func _update_anim() -> void:
	if anim == null or not equipped:
		return
	if _anim_lock > 0.0:
		# deixa decolagem/pouso terminarem antes de voltar ao estado de voo
		_anim_lock -= get_physics_process_delta_time()
		return
	if _landing_anim > 0.0:
		_landing_anim -= get_physics_process_delta_time()
		return
	var horiz := Vector2(velocity.x, velocity.z).length()
	if flying:
		if horiz > 6.0:
			_play("fly_fast", 0.22)
		else:
			_play("hover", 0.22)
		return
	if horiz < 0.4:
		_play("idle")
	elif horiz < 4.6:
		_play("walk")
		if anim.current_animation == "walk":
			anim.speed_scale = clampf(horiz / 2.6, 0.7, 1.7)
	else:
		_play("run", 0.2)
		if anim.current_animation == "run":
			anim.speed_scale = clampf(horiz / 5.2, 0.8, 1.6)


func _apply_stats() -> void:
	stats = GameState.stats()
	max_fuel = float(stats["tanque"])
	max_hull = float(stats["casco"])
	fuel = max_fuel
	hull = max_hull
	fuel_changed.emit(fuel, max_fuel)
	hull_changed.emit(hull, max_hull)


func refresh_stats(keep_ratio: bool = true) -> void:
	var old_max_fuel := max_fuel
	var old_max_hull := max_hull
	stats = GameState.stats()
	max_fuel = float(stats["tanque"])
	max_hull = float(stats["casco"])
	if keep_ratio:
		fuel = max_fuel * (fuel / max(1.0, old_max_fuel))
		hull = max_hull * (hull / max(1.0, old_max_hull))
	else:
		fuel = max_fuel
		hull = max_hull
	fuel_changed.emit(fuel, max_fuel)
	hull_changed.emit(hull, max_hull)


func set_equipped(value: bool) -> void:
	equipped = value
	visual.build(GameState.style(), value, value)
	visual.set_pose(pose)
	_attach_anim()


## Repulsor de mão: hitscan curto, dano e faísca no que acertar.
func _attack() -> void:
	_attack_cooldown = 0.45
	Audio.play("shot", -4.0, randf_range(0.95, 1.05))
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * 45.0
	var space := get_world_3d().direct_space_state
	var hit_point := to
	var hit_enemy := false
	if space:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.exclude = [get_rid()]
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			hit_point = hit["position"]
			var target = hit.get("collider")
			if target and target.has_method("take_damage"):
				target.take_damage(float(stats.get("dano", 40.0)))
				hit_enemy = true
				Audio.play("impact", -3.0)
			else:
				Audio.play("spark", -10.0)
	if not hit_enemy:
		# mira assistida curta: terceira pessoa sem soft aim não acerta nada
		var best := _find_aim_target()
		if best and best.has_method("take_damage"):
			hit_point = best.global_position + Vector3(0, 1.1, 0)
			best.take_damage(float(stats.get("dano", 40.0)))
	_beam(visual.to_global(Vector3(0.42, 0.75, -0.2)), hit_point)


func _beam(from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, from.distance_to(to))
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.9, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.9, 1.0)
	m.emission_energy_multiplier = 6.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	get_parent().add_child(mi)
	mi.global_position = from.lerp(to, 0.5)
	mi.look_at(to, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
	)


func assemble_armor() -> void:
	visual.build(GameState.style(), true)
	visual.assemble()
	equipped = true
	Claudio.say("equip", true, true)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# o quadro em que o ponteiro é capturado traz um delta absurdo: descarta
		if event.relative.length() > 140.0:
			return
		var sens := 0.0026 * float(GameState.sensitivity)
		_yaw -= event.relative.x * sens
		var dy: float = event.relative.y * sens * 0.85
		if GameState.invert_y:
			dy = -dy
		_pitch = clampf(_pitch - dy, -0.85, 0.55)
	elif event is InputEventMouseButton and event.pressed:
		if not GameState.ui_modal and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Olhar do analógico (eixo direito) + suavidade da câmera. O pivô persegue
## o alvo com atraso configurável; a mira continua saindo do pivô real.
func _apply_look(delta: float) -> void:
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if pad.length() > 0.14:
		var ps := 2.4 * float(GameState.pad_sensitivity) * delta
		_yaw -= pad.x * ps
		var py := pad.y * ps
		if GameState.invert_y:
			py = -py
		_pitch = clampf(_pitch - py, -0.85, 0.55)
	var smooth := clampf(float(GameState.camera_smoothing), 0.0, 1.0)
	if smooth < 0.02:
		_yaw_s = _yaw
		_pitch_s = _pitch
	else:
		var w := 1.0 - exp(-lerpf(60.0, 6.0, smooth) * delta)
		_yaw_s = lerp_angle(_yaw_s, _yaw, w)
		_pitch_s = lerpf(_pitch_s, _pitch, w)
	if pivot:
		pivot.rotation.y = _yaw_s
		pivot.rotation.x = _pitch_s


func _physics_process(delta: float) -> void:
	_apply_look(delta)
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_short_cooldown = maxf(0.0, _short_cooldown - delta)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.7)
		cam.h_offset = randf_range(-1.0, 1.0) * _shake * 0.22
		cam.v_offset = randf_range(-1.0, 1.0) * _shake * 0.22
	elif cam and (cam.h_offset != 0.0 or cam.v_offset != 0.0):
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := pivot.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var dir := (right * input.x + forward * -input.y)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var thrust := Input.is_action_pressed("thruster")
	var boost := Input.is_action_pressed("sprint")
	var moving := dir.length() > 0.12

	# E corta o motor: é assim que se pousa de propósito
	if flying and Input.is_action_just_pressed("interact"):
		_stop_flight()

	if not flying and equipped and can_fly and thrust and fuel > 0.5 and not GameState.input_blocked:
		_start_flight()

	if flying and not equipped:
		flying = false

	if flying:
		_fly_physics(delta, dir, moving, thrust, boost)
	else:
		_walk_physics(delta, dir, moving, boost)

	if not flying:
		if fuel < max_fuel and is_on_floor():
			fuel = minf(max_fuel, fuel + REFILL_ON_GROUND * delta)
			fuel_changed.emit(fuel, max_fuel)
		_was_flying = false
	else:
		_was_flying = true

	speed_kmh = velocity.length() * 3.6
	speed_changed.emit(speed_kmh)
	_update_pose(dir, moving)
	_update_anim()
	Audio.set_thruster(flying, clampf(velocity.length() / maxf(1.0, float(stats.get("velo_voo", 17.0))), 0.0, 1.0))
	_footsteps(delta, moving)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if charge < CHARGE_MAX:
		charge = minf(CHARGE_MAX, charge + CHARGE_REGEN * delta)
		charge_changed.emit(charge, CHARGE_MAX)
	if _thruster_light:
		var want := 3.2 if flying else 0.0
		_thruster_light.light_energy = lerpf(_thruster_light.light_energy, want, 8.0 * delta)
	aim_target = _find_aim_target()
	if Input.is_action_just_pressed("attack") and _attack_cooldown <= 0.0 and equipped and charge >= CHARGE_COST:
		charge -= CHARGE_COST
		charge_changed.emit(charge, CHARGE_MAX)
		_attack()


## Alvo dentro do cone curto de mira (o HUD usa para mostrar a vida do inimigo).
func _find_aim_target() -> Node3D:
	if cam == null or not equipped:
		return null
	var from := cam.global_position
	var aim := -cam.global_transform.basis.z
	var best: Node3D = null
	var best_angle := deg_to_rad(16.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e is Node3D:
			continue
		if "dead" in e and e.dead:
			continue
		var target_pos: Vector3 = (e as Node3D).global_position + Vector3(0, 1.1, 0)
		var dir := target_pos - from
		if dir.length() > 45.0:
			continue
		var ang := aim.angle_to(dir.normalized())
		if ang < best_angle and _has_line_of_sight(from, target_pos, e):
			best_angle = ang
			best = e as Node3D
	return best


func _has_line_of_sight(from: Vector3, to: Vector3, target: Node) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	return hit.get("collider") == target


func _walk_physics(delta: float, dir: Vector3, moving: bool, boost: bool) -> void:
	var base := float(stats.get("velo_solo", 5.0))
	var speed := base * (1.6 if boost else 1.0)
	var accel := 90.0 if is_on_floor() else 14.0
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if moving:
		var look := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, look, 10.0 * delta)


func _fly_physics(delta: float, dir: Vector3, moving: bool, thrust: bool, boost: bool) -> void:
	var fly_speed := float(stats.get("velo_voo", 17.0))
	var target_h := dir * fly_speed * (1.25 if boost else 1.0)
	velocity.x = move_toward(velocity.x, target_h.x, fly_speed * 3.0 * delta)
	velocity.z = move_toward(velocity.z, target_h.z, fly_speed * 3.0 * delta)

	var target_v := -1.2  # pairar custa, mas segura a altitude
	if thrust:
		target_v = fly_speed * (0.85 if boost else 0.62)
	velocity.y = move_toward(velocity.y, target_v, 26.0 * delta)

	var drain := HOVER_DRAIN + (BOOST_DRAIN if (thrust or moving) else 0.0)
	fuel = maxf(0.0, fuel - drain * delta)
	fuel_changed.emit(fuel, max_fuel)
	if fuel < max_fuel * 0.2 and not _claudio_low_fuel_said:
		_claudio_low_fuel_said = true
		Claudio.say("low_fuel", false, true)
	if fuel <= 0.0:
		_stop_flight(true)

	if not is_on_floor():
		_fall_speed = maxf(_fall_speed, -velocity.y)
	var before := velocity.length()
	move_and_slide()
	var after := velocity.length()
	if moving:
		var look := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, look, 8.0 * delta)
	if after < before - 4.5 and before > 9.0 and _impact_cooldown <= 0.0:
		_on_impact(before - after)
	# só pousa de verdade quando está DESCENDO — subir do chão no impulso não conta
	if is_on_floor() and _was_flying and velocity.y <= 0.5:
		# peso do pouso: queda alta sacode a câmera e some rápido
		shake(clampf(_fall_speed / 16.0, 0.0, 1.0) * 1.3)
		_push_debris(clampf(_fall_speed * 0.4, 1.0, 8.0))
		_fall_speed = 0.0
		Claudio.say("landed", false, true)
		visual.set_thrust(false, false)
		flying = false


func _start_flight() -> void:
	flying = true
	velocity.y = maxf(velocity.y, 3.2)
	_claudio_low_fuel_said = false
	_play("takeoff", 0.1)
	_anim_lock = 0.45
	Audio.play("thruster_start", -8.0)
	if not GameState.has_armor:
		GameState.has_armor = true
	Claudio.say("first_flight", true)


func _stop_flight(engine_dead: bool = false) -> void:
	if not flying:
		return
	flying = false
	visual.set_thrust(false, false)
	visual.set_pose("stand")
	_play("land", 0.12)
	_anim_lock = 0.5
	_landing_anim = 0.6
	Audio.play("land", -6.0)
	if engine_dead:
		Claudio.say("fuel_empty", true, true)


func _update_pose(dir: Vector3, moving: bool) -> void:
	if flying:
		visual.set_thrust(true, moving and Input.is_action_pressed("sprint"))
		var new_pose := "fly" if (moving and velocity.length() > 6.0) else "stand"
		if new_pose != pose:
			pose = new_pose
			visual.set_pose(pose)
		if velocity.y > 8.0:
			Claudio.say("flying_high", false)
	else:
		visual.set_thrust(false, false)
		if pose != "stand":
			pose = "stand"
			visual.set_pose("stand")


func _footsteps(delta: float, moving: bool) -> void:
	if not is_on_floor() or not moving or flying:
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = 0.42 if velocity.length() < 4.6 else 0.30
		Audio.play("step", -16.0, randf_range(0.85, 1.15))


func _on_impact(force: float) -> void:
	_impact_cooldown = 1.2
	var dmg := clampf(force * 2.0, 4.0, 26.0)
	take_damage(dmg)
	_push_debris(clampf(force * 0.55, 2.0, 14.0))
	Claudio.say("collision", false, true)


## Impacto do casco empurra lata, cone e caixa pequena perto do Leo.
func _push_debris(power: float) -> void:
	for n in get_tree().get_nodes_in_group("debris"):
		var rb := n as RigidBody3D
		if rb == null:
			continue
		var d := rb.global_position - global_position
		var dist := d.length()
		if dist > 3.4 or dist < 0.01:
			continue
		d.y = 0.0
		var fall := 1.0 - dist / 3.4
		rb.apply_impulse(d.normalized() * power * fall + Vector3.UP * power * 0.35 * fall)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Teletransporte de teste (?front=): vai para `pos` e mira em `target`.
func teleport_look(pos: Vector3, target: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	var d := (target - pos).normalized()
	_yaw = atan2(d.x, d.z)
	_yaw_s = _yaw
	_pitch = asin(clampf(d.y, -1.0, 1.0))
	_pitch_s = _pitch
	rotation.y = _yaw
	if pivot:
		pivot.rotation.y = _yaw
		pivot.rotation.x = _pitch


## Curto no cabo de alta tensão: arco, queda de ~6 m, casco e fala do CLÁUDIO.
func take_short(amount: float) -> void:
	if _short_cooldown > 0.0:
		return
	_short_cooldown = 3.0
	if flying:
		flying = false
		visual.set_thrust(false, false)
		visual.set_pose("stand")
	velocity = Vector3(velocity.x * 0.3, -13.5, velocity.z * 0.3)
	shake(0.9)
	take_damage(amount)
	short_circuited.emit()
	Claudio.say("cable_hit", true, true)


func take_damage(amount: float) -> void:
	if hull <= 0.0:
		return
	hull = maxf(0.0, hull - amount)
	hull_changed.emit(hull, max_hull)
	if hull <= 0.0:
		_respawn()


func _respawn() -> void:
	flying = false
	visual.set_thrust(false, false)
	global_position = spawn_point
	velocity = Vector3.ZERO
	hull = max_hull * 0.4
	fuel = max_fuel * 0.5
	hull_changed.emit(hull, max_hull)
	fuel_changed.emit(fuel, max_fuel)
	died.emit()
	Claudio.say("fuel_empty", true, true)


func set_input_blocked(blocked: bool) -> void:
	GameState.input_blocked = blocked
	if blocked:
		velocity = Vector3.ZERO


func refuel_full() -> void:
	fuel = max_fuel
	hull = max_hull
	fuel_changed.emit(fuel, max_fuel)
	hull_changed.emit(hull, max_hull)


func _on_claudio_line(_text: String, _context: String) -> void:
	pass

