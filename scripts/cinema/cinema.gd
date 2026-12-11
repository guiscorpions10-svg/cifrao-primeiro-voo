extends Node
## Cinema — gerenciador de cutscenes do capítulo 1.
## Sequências ficam em data/cutscenes.json (câmera, atores, falas, som, foco,
## efeitos). Enquanto uma cena roda: gameplay congelado, HUD desligado, câmera
## própria com dolly/travelling, DOF, grade de cor e legenda. Pular com Esc/B
## pede confirmação curta. No fim, tudo volta ao estado exato de antes.

signal started(id: String)
signal finished(id: String, skipped: bool)

const RIG_SCRIPT := preload("res://scripts/cinema/cine_rig.gd")
const STAGE_SCRIPT := preload("res://scripts/cinema/cine_stage.gd")
const DATA_PATH := "res://data/cutscenes.json"
const SHADOW_RANGE := 72.0

var playing := false
var current_id := ""
var sequences: Dictionary = {}
var auto_advance := true   # testes desligam e chamam advance()

var _seq: Dictionary = {}
var _shot := 0
var _t := 0.0
var _cue := 0
var _rig: CineRig
var _cam: Camera3D
var _stage: CineStage
var _prev_cam: Camera3D
var _prev_mouse := Input.MOUSE_MODE_VISIBLE
var _hidden: Array = []
var _hidden_props: Array[Node3D] = []
var _player: ArmorPlayer
var _player_xf := Transform3D()
var _player_vis := true
var _double: ArmorVisual
var _env: Environment
var _env_backup: Dictionary = {}
var _sun: DirectionalLight3D
var _sun_backup: Dictionary = {}
var _skip_armed := 0.0
var _shake := 0.0
var _clock := 0.0
var _finishing := false
var _stage_origin := Vector3.ZERO
var _sparks: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_data()


func _load_data() -> void:
	sequences.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("Cinema: %s não encontrado." % DATA_PATH)
		return
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Cinema: JSON inválido em %s" % DATA_PATH)
		return
	sequences = parsed


func has_scene(id: String) -> bool:
	return sequences.has(id)


func is_enabled() -> bool:
	return bool(GameState.cinematics_enabled)


## Toca uma sequência. Devolve false se não existe, se já há cena ou se as
## cinemáticas estão desligadas nas configurações.
func play(id: String) -> bool:
	if playing or not is_enabled() or not sequences.has(id):
		return false
	_seq = sequences[id]
	if not _seq.has("shots") or (_seq["shots"] as Array).is_empty():
		return false
	playing = true
	_finishing = false
	current_id = id
	_shot = 0
	_t = 0.0
	_cue = 0
	_clock = 0.0
	_skip_armed = 0.0
	_shake = 0.0
	_save_state()
	_build_render(id)
	_setup_environment()
	_start_shot()
	Audio.play_cutscene(String(_seq.get("music", "tension")))
	started.emit(id)
	return true


# ------------------------------------------------------------------ estado

func _save_state() -> void:
	_prev_cam = get_viewport().get_camera_3d()
	_prev_mouse = Input.mouse_mode
	_hidden.clear()
	for n in get_tree().get_nodes_in_group("hud"):
		if n is Control:
			var c := n as Control
			if c.visible:
				_hidden.append(c)
		elif n is CanvasLayer:
			var cl := n as CanvasLayer
			if cl.visible:
				cl.visible = false
				_hidden.append(cl)
	for c in _hidden:
		c.visible = false
	# some com letreiros/aneis do mundo que atrapalham o enquadramento
	_hidden_props.clear()
	for p in get_tree().get_nodes_in_group("cine_props"):
		if p is Node3D and (p as Node3D).visible:
			_hidden_props.append(p)
			(p as Node3D).visible = false
	GameState.ui_modal = true
	GameState.input_blocked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not get_tree().paused:
		get_tree().paused = true

	_player = get_tree().get_first_node_in_group("player") as ArmorPlayer
	if _player:
		_player_xf = _player.global_transform
		_player_vis = _player.visual.visible
		var at = _seq.get("player_at", [])
		if at is Array and at.size() == 3:
			_player.global_position = Vector3(float(at[0]), float(at[1]), float(at[2]))
			_player.rotation_degrees.y = float(_seq.get("player_rot_y", _player.rotation_degrees.y))
			_player_xf = _player.global_transform
		if bool(_seq.get("double", false)):
			_spawn_double()


func _restore_state() -> void:
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	for p in _hidden_props:
		if is_instance_valid(p):
			p.visible = true
	_hidden_props.clear()
	if _player and is_instance_valid(_player):
		_player.global_transform = _player_xf
		_player.velocity = Vector3.ZERO
		if _player.visual:
			_player.visual.visible = _player_vis
	if _double and is_instance_valid(_double):
		_double.queue_free()
	_double = null
	get_tree().paused = false
	GameState.ui_modal = false
	GameState.input_blocked = false
	Input.mouse_mode = _prev_mouse
	if _prev_cam and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	_restore_environment()
	Audio.stop_cutscene()


func _build_render(id: String) -> void:
	_stage = STAGE_SCRIPT.new()
	_stage.setup(id, _seq)
	_stage_origin = _stage.origin
	_host().add_child(_stage)
	_sparks = _stage.find_child("BenchSparks", true, false)

	_cam = Camera3D.new()
	_cam.name = "CineCamera"
	_cam.fov = 50.0
	_cam.near = 0.05
	_cam.far = 600.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_near_enabled = false
	attrs.dof_blur_far_transition = 3.5
	attrs.dof_blur_amount = 0.0
	_cam.attributes = attrs
	_host().add_child(_cam)
	_cam.current = true

	_rig = RIG_SCRIPT.new()
	_host().add_child(_rig)
	_rig.setup(_seq)


func _spawn_double() -> void:
	_double = ArmorVisual.new()
	_double.name = "CineDouble"
	var st: Dictionary = GameState.style()
	_double.build(st, true, true)
	_double.set_pose("fly")
	_double.set_thrust(true, false)
	_double.rotation_degrees.y = float(_seq.get("double_rot_y", 180.0))
	var at = _seq.get("double_at", [0, 5, 0])
	_double.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	_host().add_child(_double)
	if _player and _player.visual:
		_player.visual.visible = false


func _setup_environment() -> void:
	var world_envs: Array = _host().find_children("*", "WorldEnvironment", true, false)
	var we: Node = world_envs[0] if not world_envs.is_empty() else null
	if we is WorldEnvironment and (we as WorldEnvironment).environment:
		_env = (we as WorldEnvironment).environment
		_env_backup = {
			"contrast": _env.adjustment_contrast,
			"saturation": _env.adjustment_saturation,
			"brightness": _env.adjustment_brightness,
			"glow": _env.glow_intensity,
			"fog": _env.fog_density,
			"exposure": _env.tonemap_exposure,
		}
		_env.adjustment_enabled = true
		_env.adjustment_contrast = 1.36
		_env.adjustment_saturation = 0.92
		_env.adjustment_brightness = 0.97
		_env.glow_intensity = minf(_env.glow_intensity + 0.18, 1.2)
		_env.fog_density *= 1.35
		_env.tonemap_exposure = _env.tonemap_exposure * 0.86
	var suns := get_tree().get_nodes_in_group("sun_light")
	if suns.is_empty():
		suns = _host().find_children("*", "DirectionalLight3D", true, false)
	if not suns.is_empty():
		_sun = suns[0] as DirectionalLight3D
		_sun_backup = {
			"blur": _sun.shadow_blur,
			"dist": _sun.directional_shadow_max_distance,
			"energy": _sun.light_energy,
		}
		_sun.shadow_blur = 1.1
		_sun.directional_shadow_max_distance = SHADOW_RANGE
		_sun.light_energy = float(_sun_backup["energy"]) * 1.08


func _restore_environment() -> void:
	if _env:
		_env.adjustment_contrast = float(_env_backup.get("contrast", _env.adjustment_contrast))
		_env.adjustment_saturation = float(_env_backup.get("saturation", _env.adjustment_saturation))
		_env.adjustment_brightness = float(_env_backup.get("brightness", _env.adjustment_brightness))
		_env.glow_intensity = float(_env_backup.get("glow", _env.glow_intensity))
		_env.fog_density = float(_env_backup.get("fog", _env.fog_density))
		_env.tonemap_exposure = float(_env_backup.get("exposure", _env.tonemap_exposure))
		_env = null
	if _sun:
		_sun.shadow_blur = float(_sun_backup.get("blur", _sun.shadow_blur))
		_sun.directional_shadow_max_distance = float(_sun_backup.get("dist", _sun.directional_shadow_max_distance))
		_sun.light_energy = float(_sun_backup.get("energy", _sun.light_energy))
		_sun = null


# ------------------------------------------------------------------ linha do tempo

func _process(delta: float) -> void:
	if not playing or not auto_advance or _finishing:
		return
	_step(delta)


func advance(seconds: float) -> void:
	var dt := minf(seconds, 1.0 / 30.0)
	var n := int(round(seconds / dt))
	for i in maxi(n, 1):
		if not playing or _finishing:
			return
		_step(dt)


func _start_shot() -> void:
	_cue = 0
	_t = 0.0
	if _rig:
		_rig.set_skip_armed(_skip_armed > 0.0)
	var shots: Array = _seq["shots"]
	var s: Dictionary = shots[_shot]
	if s.has("actor") and _double == null and bool(_seq.get("double", false)):
		_spawn_double()


func _step(dt: float) -> void:
	_clock += dt
	if _skip_armed > 0.0:
		_skip_armed = maxf(0.0, _skip_armed - dt)
		if _rig:
			_rig.set_skip_armed(_skip_armed > 0.0)
	var shots: Array = _seq["shots"]
	var s: Dictionary = shots[_shot]
	var dur := maxf(0.05, float(s.get("dur", 4.0)))
	_t += dt
	var u := clampf(_t / dur, 0.0, 1.0)
	var e := _ease(String(s.get("ease", "in_out")), u)
	var from := _v(s.get("from", [0, 1, 0]))
	var to := _v(s.get("to", s.get("from", [0, 1, 0])))
	var look := _v(s.get("look", [0, 1, 0]))
	var look_to := _v(s.get("look_to", s.get("look", [0, 1, 0])))
	var pos := from.lerp(to, e)
	var target := look.lerp(look_to, e)
	if bool(_seq.get("stage_local", false)):
		pos += _stage_origin
		target += _stage_origin + _stage.look_offset
	var handheld := 0.012 + float(s.get("shake", 0.0)) + _shake
	pos += Vector3(sin(_clock * 1.7), sin(_clock * 2.3 + 1.1), cos(_clock * 1.3)) * handheld
	target += Vector3(sin(_clock * 0.9), cos(_clock * 1.4), 0.0) * handheld * 0.6
	_shake = maxf(0.0, _shake - dt * 1.6)
	if _cam:
		_cam.global_position = pos
		_cam.look_at(target, Vector3.UP)
		var fovs: Array = s.get("fov", [50.0, 50.0])
		_cam.fov = lerpf(float(fovs[0]), float(fovs[1]), e)
		_apply_dof(float(s.get("dof", 0.0)))
	if _double and s.has("actor"):
		_apply_actor(s["actor"], e)
	if _rig:
		_rig.set_streaks(float(s.get("speed", 0.0)) * (0.45 + 0.55 * e))
	_apply_cues(s)
	if _t >= dur:
		_next_shot()


func _apply_dof(distance: float) -> void:
	if _cam == null or _cam.attributes == null:
		return
	var attrs := _cam.attributes as CameraAttributesPractical
	var amount := 0.095 if GameState.quality == "alto" else (0.06 if GameState.quality == "medio" else 0.0)
	if distance <= 0.0 or amount <= 0.0:
		attrs.dof_blur_amount = 0.0
		return
	attrs.dof_blur_amount = amount
	attrs.dof_blur_far_distance = distance
	attrs.dof_blur_far_transition = maxf(2.0, distance * 0.55)


func _apply_actor(spec: Dictionary, e: float) -> void:
	if _double == null:
		return
	var a := _v(spec.get("from", [0, 5, 0]))
	var b := _v(spec.get("to", spec.get("from", [0, 5, 0])))
	_double.position = a.lerp(b, e)
	var la := _v(spec.get("look", [0, 0, -20]))
	if _double.is_inside_tree() and _double.global_position.distance_to(la) > 0.05:
		_double.look_at(la, Vector3.UP)
	if String(spec.get("pose", "fly")) != "":
		_double.set_pose(String(spec.get("pose", "fly")))
	var thrust := bool(spec.get("thrust", true))
	_double.set_thrust(thrust, bool(spec.get("boost", false)))


func _apply_cues(s: Dictionary) -> void:
	var cues: Array = s.get("cues", [])
	while _cue < cues.size() and float(cues[_cue].get("at", 0.0)) <= _t:
		_fire(cues[_cue])
		_cue += 1


func _fire(cue: Dictionary) -> void:
	if cue.has("say"):
		var say: Array = cue["say"]
		if say.size() >= 2 and _rig:
			_rig.say(String(say[0]), String(say[1]), float(cue.get("hold", 4.0)))
	if cue.has("sound"):
		Audio.play(String(cue["sound"]), float(cue.get("db", -8.0)), float(cue.get("pitch", 1.0)))
	if cue.has("fx"):
		_fx(String(cue["fx"]), cue)
	if cue.has("equip"):
		if _player:
			_player.set_equipped(true)
			GameState.equipped = true
			GameState.has_armor = true
	if cue.has("assemble") and _player and _player.visual:
		_player.visual.assemble()
	if cue.has("step"):
		Audio.play("step", -12.0, randf_range(0.85, 1.1))
	if cue.has("title") and _rig:
		_rig.title(String(cue["title"]), String(cue.get("sub", "")))
	if cue.has("music"):
		Audio.play_cutscene(String(cue["music"]))
	if cue.has("led") and _stage:
		_stage.set_led(bool(cue.get("led", true)))


func _fx(kind: String, cue: Dictionary) -> void:
	match kind:
		"sparks":
			if _sparks is CPUParticles3D:
				var p := _sparks as CPUParticles3D
				p.emitting = true
				await get_tree().create_timer(float(cue.get("time", 1.4)), true).timeout
				if is_instance_valid(p):
					p.emitting = false
			Audio.play("spark", -6.0, randf_range(0.9, 1.1))
		"shake":
			_shake = maxf(_shake, float(cue.get("amount", 0.12)))
			Audio.play("impact", -10.0, 0.7)
		"whoosh":
			Audio.play("whoosh", -8.0, randf_range(0.9, 1.1))
		"dust":
			if _stage:
				_stage.set_dust(true)
		"godrays":
			if _stage:
				_stage.set_godrays(true)
		"siren":
			Audio.play("siren", -18.0, randf_range(0.95, 1.05))
		"streaks":
			if _rig:
				_rig.pulse_streaks(float(cue.get("amount", 0.5)))


func _next_shot() -> void:
	_shot += 1
	if _shot >= (_seq["shots"] as Array).size():
		finish(false)
		return
	_start_shot()


func skip() -> void:
	if not playing or _finishing:
		return
	if _skip_armed > 0.0:
		finish(true)
		return
	_skip_armed = 2.4
	if _rig:
		_rig.set_skip_armed(true)


func finish(skipped: bool) -> void:
	if not playing or _finishing:
		return
	_finishing = true
	if _rig:
		await _rig.fade_out(0.28)
	if _rig and is_instance_valid(_rig):
		_rig.queue_free()
	if _cam and is_instance_valid(_cam):
		_cam.queue_free()
	if _stage and is_instance_valid(_stage):
		_stage.queue_free()
	_rig = null
	_cam = null
	_stage = null
	_sparks = null
	_restore_state()
	playing = false
	_finishing = false
	var id := current_id
	current_id = ""
	finished.emit(id, skipped)


var _debug_index := 0


func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		if GameState.DEBUG_TOOLS and not get_tree().paused and event.is_action_pressed("debug_cine"):
			_debug_play()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("cine_skip") or event.is_action_pressed("menu"):
		skip()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ util

## F7 no build de desenvolvimento: percorre as cenas da cena atual.
func _debug_play() -> void:
	var scene_name := ""
	if get_tree().current_scene:
		scene_name = get_tree().current_scene.name.to_lower()
	var ids: Array = ["takeoff", "cable", "sovereign", "escape"]
	if scene_name.contains("workshop") or not has_scene("takeoff"):
		ids = ["intro", "montage"]
	if get_tree().get_first_node_in_group("player") == null:
		return
	var id := String(ids[_debug_index % ids.size()])
	_debug_index += 1
	GameState.seen_intro = true
	play(id)


func _host() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null else get_tree().root


func _v(a: Variant) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		var arr: Array = a
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO


func _ease(kind: String, u: float) -> float:
	match kind:
		"linear":
			return u
		"out":
			return 1.0 - pow(1.0 - u, 3.0)
		"in":
			return u * u * u
		_:
			return u * u * (3.0 - 2.0 * u)


func scene_duration(id: String) -> float:
	var total := 0.0
	if not sequences.has(id):
		return total
	for s in sequences[id].get("shots", []):
		total += float(s.get("dur", 0.0))
	return total
