extends Node3D
## Vila Zinco em greybox: rua, prédios, poste, cabo de alta tensão,
## sol com sombra e névoa leve. Aqui o Leo voa e encontra o invasor básico.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/world/enemy_basic.gd")
const CABLE_SCRIPT := preload("res://scripts/world/cable_hazard.gd")
const CLEIDE_SCRIPT := preload("res://scripts/world/cleide.gd")
const NIGHT_SCRIPT := preload("res://scripts/world/night_lighting.gd")
const WALKER_SCRIPT := preload("res://scripts/world/walker.gd")
const DOCA_SCRIPT := preload("res://scripts/world/doca_seca.gd")
const MISSILE_SCRIPT := preload("res://scripts/world/missile.gd")
const POLICE_SCRIPT := preload("res://scripts/world/police_station.gd")
const FRONTS_SCRIPT := preload("res://scripts/world/m09_fronts.gd")
const ARENA_SCRIPT := preload("res://scripts/world/m10_arena.gd")
const BOSS_SCRIPT := preload("res://scripts/world/boss.gd")

const FAR_CITY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform vec4 mass : source_color = vec4(0.030, 0.034, 0.052, 1.0);
uniform vec4 win : source_color = vec4(1.0, 0.76, 0.42, 1.0);
uniform float lit_ratio = 0.30;

varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.7, 289.1))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// janelas: grade de 1,6 m por andar, 2,2 m de vão
	vec2 cell = floor(vec2((wp.x + wp.z) * 0.45, wp.y * 0.62));
	vec2 f = fract(vec2((wp.x + wp.z) * 0.45, wp.y * 0.62));
	float pane = step(0.22, f.x) * step(f.x, 0.72) * step(0.28, f.y) * step(f.y, 0.74);
	float lit = step(1.0 - lit_ratio, hash(cell));
	vec3 col = mass.rgb + mass.rgb * 0.35 * step(0.5, fract(wp.y * 0.11));
	col += win.rgb * pane * lit * (0.55 + 0.45 * hash(cell + 7.0));
	ALBEDO = col;
}
"""

const ASPHALT_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.055, 0.058, 0.065);
uniform vec3 stain_color : source_color = vec3(0.022, 0.020, 0.018);
uniform float wetness = 0.55;
uniform sampler2D normal_tex : hint_normal;
uniform sampler2D dirt_tex : hint_default_white;
uniform float tex_scale = 0.12;

varying vec3 world_xz;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_xz.xz;
	// granulação do asfalto + remendo de piche
	float grain = fbm(p * 3.1);
	float patch = smoothstep(0.52, 0.72, fbm(p * 0.17 + vec2(11.3, 4.1)));
	// manchas de óleo: escuras e espelhadas
	float oil = smoothstep(0.64, 0.80, fbm(p * 0.42 + vec2(31.0, 7.0)));
	// poça grande: rugosidade baixa, borda irregular
	float puddle = smoothstep(0.58, 0.70, fbm(p * 0.21 + vec2(53.0, 17.0)));

	vec3 col = mix(base_color, base_color * 1.45, grain * 0.7);
	col = mix(col, col * 0.82, patch * 0.8);
	col = mix(col, stain_color, oil * 0.85);
	// sujeira e poça vêm de textura: mesma mancha em todo o quarteirão
	vec4 grime = texture(dirt_tex, p * 0.045);
	float wet_mask = texture(dirt_tex, p * 0.045 + vec2(0.5, 0.5)).a;
	col = mix(col, col * (0.55 + 0.45 * grime.r), grime.a * 0.55);
	// água parada escurece o piche e deixa a luz do poste virar risco
	col = mix(col, col * 0.52, max(puddle, wet_mask * 0.8) * wetness);
	ALBEDO = col;

	float rough = mix(0.82, 0.97, grain);
	rough = mix(rough, 0.10, puddle * wetness);
	rough = mix(rough, 0.20, oil * 0.9);
	// faixa molhada esticada no eixo da rua: dá o rastro do reflexo
	float streak = smoothstep(0.55, 0.92, vnoise(vec2(p.x * 7.0, p.y * 0.55)));
	rough = mix(rough, 0.24, streak * 0.45 * wetness);
	rough = mix(rough, 0.16, wet_mask * wetness * 0.8);
	rough = mix(rough, 0.95, grime.a * 0.25);
	ROUGHNESS = rough;
	METALLIC = mix(0.0, 0.40, max(puddle, oil * 0.7));
	SPECULAR = mix(0.45, 0.88, max(puddle * wetness, streak * 0.35));
	AO = mix(1.0, 0.72, oil * 0.6);

	// relevo do asfalto e ondulação da poça, sem textura em disco
	float e = 0.055;
	float h0 = fbm(p * 3.1) * 0.55 + puddle * fbm(p * 9.0) * 0.30;
	float hx = fbm((p + vec2(e, 0.0)) * 3.1) * 0.55 + puddle * fbm((p + vec2(e, 0.0)) * 9.0) * 0.30;
	float hz = fbm((p + vec2(0.0, e)) * 3.1) * 0.55 + puddle * fbm((p + vec2(0.0, e)) * 9.0) * 0.30;
	vec3 map_n = texture(normal_tex, p * tex_scale).rgb * 2.0 - 1.0;
	NORMAL_MAP = normalize(map_n + vec3(-(hx - h0) * 7.0, -(hz - h0) * 7.0, 0.0) * map_n.z + vec3(0.0, 0.0, 1.0));
	NORMAL_MAP_DEPTH = mix(0.85, 0.55, wet_mask * wetness);
}
"""

const WINDOW_SHADER := """
shader_type spatial;

uniform vec3 wall_color : source_color = vec3(0.36, 0.35, 0.33);
uniform vec3 lit_color : source_color = vec3(1.0, 0.86, 0.58);
uniform vec2 grid = vec2(7.0, 11.0);
uniform float lit_ratio = 0.45;
uniform sampler2D normal_tex : hint_normal;
uniform sampler2D dirt_tex : hint_default_white;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV * grid;
	vec2 f = fract(uv);
	float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.80);
	float lit = step(1.0 - lit_ratio, hash(floor(uv)));

	// sujeira: manchas largas + escorridos verticais de calha
	float blotch = vnoise(UV * 9.0) * 0.6 + vnoise(UV * 27.0) * 0.4;
	float streak = smoothstep(0.55, 0.95, vnoise(vec2(UV.x * 46.0, UV.y * 3.0)));
	float grime = clamp(blotch * 0.55 + streak * 0.45, 0.0, 1.0);
	// parapeito mais sujo que o pano de fachada
	float base_dirt = smoothstep(0.35, 0.0, UV.y);

	vec3 col = mix(wall_color, lit_color, win * lit * 0.85);
	col *= mix(1.0, 0.62, grime * 0.85);
	col = mix(col, col * vec3(0.72, 0.66, 0.58), base_dirt * 0.7);
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.20, win) * mix(1.0, 0.80, streak);
	METALLIC = mix(0.0, 0.35, win);
	EMISSION = lit_color * win * lit * 0.55;

	// reboco e tijolo: relevo fino e batente do vão, para a parede pegar a luz
	vec2 buv = UV * grid * 2.0;
	float bh = vnoise(buv) * 0.7 + vnoise(buv * 3.0) * 0.3;
	float bx = vnoise(buv + vec2(0.02, 0.0)) * 0.7 + vnoise((buv + vec2(0.02, 0.0)) * 3.0) * 0.3;
	float by = vnoise(buv + vec2(0.0, 0.02)) * 0.7 + vnoise((buv + vec2(0.0, 0.02)) * 3.0) * 0.3;
	vec2 dn = vec2(bx - bh, by - bh) * 2.2;
	vec3 map_n = texture(normal_tex, UV * vec2(3.0, 4.0)).rgb * 2.0 - 1.0;
	NORMAL_MAP = normalize(vec3(dn.x, dn.y, 1.0) + map_n * vec3(1.0, 1.0, 0.0));
	NORMAL_MAP_DEPTH = mix(0.70, 0.15, win);
	// mancha de calha vinda de textura, somada ao escorrido procedural
	vec4 grime_tex = texture(dirt_tex, UV * vec2(2.0, 2.0));
	ALBEDO *= mix(1.0, 0.70, grime_tex.a * 0.7);
	ROUGHNESS = mix(ROUGHNESS, 0.95, grime_tex.a * 0.4);
}
"""

var player: ArmorPlayer
var hud: GameHUD
var enemy: BasicEnemy
var _clock_accum := 0.0
var _window_mat: ShaderMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _mission_trigger: Node3D
var _tower: Node3D
var _next_ring: Node3D
var _next_label: Label3D
var _next_id := ""
var _near_next := false
var _marker: Node3D
var _marker_ring: MeshInstance3D
var _marker_beam: MeshInstance3D
var _marker_text: Label3D
var _marker_spin := 0.0
var _returning := false
var _cable: Node3D
var _cleide: Node3D
var _near_contract := false
var _phone_done := false
var _cable_seen := false
var _sovereign_seen := false
var _night: Node3D
var _doca: Node3D
var _photo_timer := 0.0
var _missiles: Array = []
var _missile_targets := [
	{"name": "ESCOLA", "pos": Vector3(-16, 6, 2)},
	{"name": "POSTO", "pos": Vector3(14, 5, -6)},
	{"name": "TRANSFORMADOR", "pos": Vector3(0, 8, -22)}
]
var _m07_spawned := false
var _m07_resolved := 0
var _m07_down := 0
var _police: Node3D
var _fronts: Node3D
var _evidence_panel: PanelContainer
var _evidence_info: Label
var _evidence_points := 0
var _evidence_buttons: Array[Button] = []
var _evidence_shown: Array = []
var _m09: Array = []
var _m09_done := false
var _midnight_played := false
var _fronts_cache := ""
var _front_guards := false
var _arena: Node3D
var _boss: Node3D
var _m10_down := false
var _chapter_panel: Control
var _chapter_rows: VBoxContainer


func _ready() -> void:
	if Mission.state != Mission.State.RUNNING:
		Mission.state = Mission.State.IDLE
		Mission.mission = {}
		Mission.index = 0
	GameState.input_blocked = false
	GameState.equipped = true
	GameState.has_armor = true
	_build_environment()
	_build_ground()
	_build_buildings()
	_build_street_furniture()
	_build_power_lines()
	_build_dust()
	_build_props()
	_build_clouds()
	_build_nav_lights()
	_build_ground_haze()
	_spawn_player()
	_build_night()
	_build_background_city()
	_build_street_life()
	_spawn_enemy()
	_spawn_enemy(Vector3(-4.5, 0.2, -20.0), [
		Vector3(-4.5, 0.2, -20.0),
		Vector3(-4.5, 0.2, -34.0),
		Vector3(2.0, 0.2, -34.0),
		Vector3(2.0, 0.2, -20.0)
	])
	_build_hud()
	_build_pause()
	_build_mission_world()
	_build_tower()
	_build_doca()
	_build_police()
	_build_fronts()
	_build_evidence_panel()
	_build_arena()
	_build_chapter_panel()
	_build_cable_hazard()
	_build_cleide()
	Mission.started.connect(_on_mission_started)
	Mission.completed.connect(_on_mission_completed)
	Mission.failed.connect(_on_mission_failed)
	Mission.objective_changed.connect(_on_objective_advanced)
	player.died.connect(_on_player_died)
	Audio.start_ambience()
	Claudio.say("street_enter", true, true)
	_cine_from_query()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	# noite urbana: azul profundo no alto, glow de sódio no horizonte
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.016, 0.026, 0.055)
	sky_mat.sky_horizon_color = Color(0.085, 0.070, 0.090)
	sky_mat.sky_curve = 0.13
	sky_mat.sky_energy_multiplier = 0.55
	sky_mat.ground_bottom_color = Color(0.012, 0.014, 0.020)
	sky_mat.ground_horizon_color = Color(0.105, 0.080, 0.070)
	sky_mat.ground_curve = 0.04
	sky_mat.ground_energy_multiplier = 0.35
	sky_mat.sun_angle_max = 1.0
	sky_mat.sun_curve = 0.04
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.30, 0.38, 0.58)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.22
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.11, 0.155)
	env.fog_light_energy = 0.85
	env.fog_density = 0.0085
	env.fog_sky_affect = 0.20
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_length = 55.0
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_albedo = Color(0.55, 0.58, 0.72)
	env.ssao_enabled = true
	env.ssao_intensity = 1.7
	env.ssao_radius = 1.5
	env.ssil_enabled = true
	env.ssil_intensity = 1.0
	env.ssil_radius = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.02
	env.adjustment_brightness = 1.0
	GameState.apply_quality(env)
	_env = env
	we.environment = env
	add_child(we)
	GameState.quality_changed.connect(func(_lvl: String) -> void: GameState.apply_quality(_env))

	# lua: luz fria, sombra longa e suave
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-34, 132, 0)
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.light_energy = 1.05
	moon.shadow_enabled = true
	# bias baixo = sombra colada no pé; normal_bias alto = sem serrilhado
	moon.shadow_bias = 0.015
	moon.shadow_normal_bias = 2.6
	moon.shadow_blur = 2.0
	moon.directional_shadow_max_distance = 70.0
	moon.directional_shadow_split_1 = 0.06
	moon.directional_shadow_split_2 = 0.14
	moon.directional_shadow_split_3 = 0.35
	moon.shadow_opacity = 0.85
	moon.add_to_group("sun_light")
	add_child(moon)
	_sun = moon

	# build web (gl_compatibility / rasterizador de software): sombra menor e sem
	# volumétrico, que o compatibility nem usa — é o que segura o frame
	if OS.has_feature("web"):
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		env.volumetric_fog_enabled = false
		moon.directional_shadow_max_distance = 45.0
	else:
		RenderingServer.directional_shadow_atlas_set_size(4096, true)

	# rebatida quente da cidade vindo de baixo (sem sombra)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(-6, 210, 0)
	bounce.light_color = Color(1.0, 0.62, 0.34)
	bounce.light_energy = 0.22
	bounce.shadow_enabled = false
	add_child(bounce)


func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


func _static_box(size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


## Objetos soltos na rua: lata, cone e caixa. Têm física, então o casco
## do Leo empurra eles no pouso e no impacto.
func _build_props() -> void:
	var can_mat := _mat(Color(0.40, 0.38, 0.32), 0.55, 0.45)
	var cone_mat := _mat(Color(0.62, 0.24, 0.08), 0.1, 0.62)
	var box_mat := _mat(Color(0.30, 0.24, 0.18), 0.0, 0.88)
	var cans := [
		Vector3(-1.7, 0.26, 9.2), Vector3(1.3, 0.26, 7.6),
		Vector3(-2.5, 0.26, 5.1), Vector3(0.7, 0.26, 3.0),
		Vector3(44.0, 0.26, -43.0), Vector3(48.5, 0.26, -40.5),
	]
	for p in cans:
		_debris_box(p, Vector3(0.36, 0.50, 0.36), 2.4, can_mat)
	_debris_box(Vector3(2.3, 0.34, 6.2), Vector3(0.42, 0.62, 0.42), 3.2, cone_mat)
	_debris_box(Vector3(-3.1, 0.32, 10.6), Vector3(0.62, 0.56, 0.46), 5.5, box_mat)
	_debris_box(Vector3(-14.0, 0.32, 14.0), Vector3(0.55, 0.50, 0.40), 4.5, box_mat)


func _debris_box(pos: Vector3, size: Vector3, mass: float, mat: Material) -> void:
	var rb := RigidBody3D.new()
	rb.mass = mass
	rb.position = pos
	rb.rotation.y = randf_range(0.0, TAU)
	rb.linear_damp = 0.35
	rb.angular_damp = 0.6
	rb.add_to_group("debris")
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	rb.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	rb.add_child(cs)
	add_child(rb)


func _build_ground() -> void:
	var ash := Shader.new()
	ash.code = ASPHALT_SHADER
	var asphalt := ShaderMaterial.new()
	asphalt.shader = ash
	asphalt.set_shader_parameter("normal_tex", load("res://art/textures/asphalt_normal.png"))
	asphalt.set_shader_parameter("dirt_tex", load("res://art/textures/asphalt_dirt.png"))
	asphalt.set_shader_parameter("tex_scale", 0.12)
	var sidewalk := _mat(Color(0.19, 0.185, 0.175), 0.0, 0.86)
	sidewalk.normal_enabled = true
	sidewalk.normal_texture = load("res://art/textures/sidewalk_normal.png")
	sidewalk.normal_scale = 0.8
	sidewalk.uv1_scale = Vector3(6, 6, 1)
	_static_box(Vector3(140, 0.4, 140), Vector3(0, -0.2, -10), asphalt)
	# calçadas
	_static_box(Vector3(60, 0.36, 4.0), Vector3(0, 0.02, -8), sidewalk)
	_static_box(Vector3(60, 0.36, 4.0), Vector3(0, 0.02, 8), sidewalk)
	# faixa central tracejada
	var paint := _mat(Color(0.86, 0.82, 0.62), 0.0, 0.7)
	for i in 12:
		var dash := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 0.02, 0.16)
		dash.mesh = bm
		dash.position = Vector3(-24 + i * 4.4, 0.005, 0)
		dash.material_override = paint
		add_child(dash)


func _window_material() -> ShaderMaterial:
	if _window_mat == null:
		var sh := Shader.new()
		sh.code = WINDOW_SHADER
		_window_mat = ShaderMaterial.new()
		_window_mat.shader = sh
		_window_mat.set_shader_parameter("wall_color", Color(0.21, 0.20, 0.19))
		_window_mat.set_shader_parameter("lit_ratio", 0.35)
		_window_mat.set_shader_parameter("normal_tex", load("res://art/textures/facade_normal.png"))
		_window_mat.set_shader_parameter("dirt_tex", load("res://art/textures/facade_dirt.png"))
	return _window_mat


func _build_buildings() -> void:
	var wall := _mat(Color(0.30, 0.29, 0.27), 0.0, 0.9)
	wall.normal_enabled = true
	wall.normal_texture = load("res://art/textures/wall_normal.png")
	wall.normal_scale = 1.1
	wall.uv1_scale = Vector3(3, 3, 1)
	var roof := _mat(Color(0.14, 0.14, 0.15), 0.0, 0.95)
	var facade := _window_material()

	# fileiras laterais (fachada com janelas) e quarteirões ao fundo
	for i in 5:
		var h := 16.0 + float(i % 3) * 7.0
		var z := -22.0 + i * 13.0
		_static_box(Vector3(11, h, 10), Vector3(-19.5, h * 0.5, z), facade)
		_static_box(Vector3(11.4, 0.5, 10.4), Vector3(-19.5, h + 0.2, z), roof)
		var h2 := 13.0 + float((i + 1) % 4) * 5.0
		_static_box(Vector3(10, h2, 10), Vector3(19.0, h2 * 0.5, z + 4.0), facade)
		_static_box(Vector3(10.4, 0.5, 10.4), Vector3(19.0, h2 + 0.2, z + 4.0), roof)

	# fundo da rua
	_static_box(Vector3(30, 28, 12), Vector3(-2, 14, -46), facade)
	_static_box(Vector3(26, 20, 12), Vector3(24, 10, -48), wall)

	# bar da Cleide: prédio baixo na frente da oficina, onde a M01 termina
	_static_box(Vector3(9.0, 8.0, 9.0), Vector3(9.5, 4.0, -6.0), facade)
	_static_box(Vector3(9.4, 0.5, 9.4), Vector3(9.5, 8.2, -6.0), roof)
	var sign := Label3D.new()
	sign.text = "BAR DA CLEIDE"
	sign.font_size = 64
	sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.72, 0.36)
	sign.position = Vector3(9.5, 5.6, -1.52)
	add_child(sign)

	# dois prédios baixos na frente (enquadram a rua)
	_static_box(Vector3(9, 8, 8), Vector3(-13, 4, 16), wall)
	_static_box(Vector3(9, 11, 8), Vector3(13, 5.5, 16), facade)


func _cylinder_between(a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	mi.mesh = cm
	var dir := (b - a).normalized()
	mi.quaternion = Quaternion(Vector3.UP, dir)
	mi.position = (a + b) * 0.5
	mi.material_override = mat
	add_child(mi)
	return mi


func _place_model(path: String, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * scale
	add_child(inst)
	return inst


func _build_street_furniture() -> void:
	var positions := [Vector3(-6.5, 0, -12), Vector3(6.5, 0, -2), Vector3(-6.5, 0, 6)]
	for i in positions.size():
		var p: Vector3 = positions[i]
		var rot := 0.0 if p.x < 0 else 180.0
		var pole := _place_model("res://art/models/pole.glb", p, rot)
		if pole == null:
			_static_box(Vector3(0.22, 7.0, 0.22), p + Vector3(0, 3.5, 0), _mat(Color(0.20, 0.21, 0.22), 0.7, 0.5))
		if i < 2:
			var light := OmniLight3D.new()
			light.position = p + Vector3(1.3 if p.x < 0 else -1.3, 6.4, 0)
			light.light_color = Color(1.0, 0.80, 0.55)
			light.light_energy = 1.6
			light.omni_range = 9.0
			light.shadow_enabled = false
			add_child(light)

	# carros parados na rua
	_place_model("res://art/models/car.glb", Vector3(-3.1, 0, -6.0), 0.0)
	_place_model("res://art/models/car.glb", Vector3(3.4, 0, 3.0), 180.0)
	_place_model("res://art/models/car.glb", Vector3(-2.9, 0, 15.0), 0.0)

	# cabo de alta tensão vindo do Blender (barriga pronta)
	_place_model("res://art/models/cable.glb", Vector3(0, 0, -16.0))


func _build_power_lines() -> void:
	var steel := _mat(Color(0.24, 0.23, 0.22), 0.75, 0.45)
	var cable := _mat(Color(0.06, 0.06, 0.07), 0.4, 0.6)

	# duas torres de alta tensão na calçada
	for z in [-16.0, 10.0]:
		for x in [-9.0, 9.0]:
			_static_box(Vector3(0.34, 10.0, 0.34), Vector3(x, 5.0, z), steel)
		_static_box(Vector3(18.6, 0.30, 0.30), Vector3(0, 9.3, z), steel)
		_static_box(Vector3(18.6, 0.30, 0.30), Vector3(0, 8.2, z), steel)
		# cabos com barriga (três segmentos)
		for k in 3:
			var off := -6.0 + k * 6.0
			var top := Vector3(off, 9.2, z)
			var mid := Vector3(off * 0.5, 8.35, z + 0.2)
			_cylinder_between(top + Vector3(-3, 0, 0), mid, 0.035, cable)
			_cylinder_between(mid, top + Vector3(3, 0, 0), 0.035, cable)

	# cabo atravessando a rua baixo — o obstáculo do primeiro voo
	for k in 2:
		var y := 6.4 + k * 0.6
		_cylinder_between(Vector3(-9, y, -16), Vector3(0, y - 0.9, -6), 0.03, cable)
		_cylinder_between(Vector3(0, y - 0.9, -6), Vector3(9, y, 10), 0.03, cable)


func _dust_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


func _dust_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dust_texture()
	m.albedo_color = tint
	m.disable_receive_shadows = true
	return m


func _build_dust() -> void:
	# poeira alta: grãos pequenos suspensos que atravessam o sol rasante
	var high := CPUParticles3D.new()
	high.amount = 140
	high.lifetime = 11.0
	high.preprocess = 5.0
	high.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	high.emission_box_extents = Vector3(34, 7, 34)
	high.direction = Vector3(0.6, 0.15, 0.3)
	high.spread = 180.0
	high.initial_velocity_min = 0.04
	high.initial_velocity_max = 0.22
	high.gravity = Vector3(0.01, -0.005, 0.0)
	high.scale_amount_min = 0.015
	high.scale_amount_max = 0.045
	high.color = Color(1.0, 0.94, 0.82, 0.28)
	high.position = Vector3(0, 5.0, 2.0)
	add_child(high)


func _build_ground_haze() -> void:
	# scattering falso: nuvens de poeira grandes e fracas coladas no chão,
	# mais densas perto do asfalto do que no alto
	var haze := CPUParticles3D.new()
	haze.amount = 90
	haze.lifetime = 14.0
	haze.preprocess = 6.0
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	haze.emission_box_extents = Vector3(30, 0.9, 30)
	haze.direction = Vector3(1.0, 0.05, 0.35)
	haze.spread = 180.0
	haze.initial_velocity_min = 0.08
	haze.initial_velocity_max = 0.35
	haze.gravity = Vector3(0.02, 0.01, 0.0)
	haze.scale_amount_min = 0.9
	haze.scale_amount_max = 2.6
	haze.color = Color(1.0, 0.88, 0.70, 0.10)
	haze.material_override = _dust_material(Color(1, 1, 1, 1))
	haze.position = Vector3(0, 0.6, 2.0)
	add_child(haze)


const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 base_col : source_color = vec4(0.042, 0.052, 0.082, 1.0);
uniform vec4 lit_col : source_color = vec4(0.30, 0.36, 0.52, 1.0);
uniform vec4 city_col : source_color = vec4(0.62, 0.34, 0.12, 1.0);
uniform float coverage = 0.58;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		v += vnoise(p) * amp;
		p *= 2.07;
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 dir = normalize(world_pos - CAMERA_POSITION_WORLD);
	float h = clamp(dir.y, 0.0, 1.0);
	vec2 uv = dir.xz / max(h, 0.10) * 0.85 + vec2(TIME * 0.0016, TIME * 0.0008);
	float n = fbm(uv * 1.05);
	float band = smoothstep(0.02, 0.18, h) * (1.0 - smoothstep(0.60, 0.95, h));
	float cover = smoothstep(coverage, coverage + 0.12, n) * band;

	// luar nos topos: denso e alto = mais claro, nunca branco
	float top = clamp((n - coverage) * 2.6, 0.0, 1.0) * (0.30 + 0.70 * h);
	vec3 col = mix(base_col.rgb, lit_col.rgb, top * 0.55);

	// base pegando o glow de sódio da cidade
	float horizon = pow(1.0 - h, 5.0);
	col = mix(col, city_col.rgb * 0.65, horizon * 0.60);
	col *= 0.85 + 0.35 * n;

	// glow de sódio no horizonte mesmo onde não há nuvem
	float glow = pow(1.0 - h, 9.0) * 0.30;

	ALBEDO = col + city_col.rgb * glow;
	ALPHA = clamp(max(cover * 0.88, glow * 0.55), 0.0, 1.0);
}
"""

var _clouds: MeshInstance3D
var _nav_lights: Array[OmniLight3D] = []
var _nav_meshes: Array[MeshInstance3D] = []
var _blink := 0.0


func _build_clouds() -> void:
	var sh := Shader.new()
	sh.code = CLOUD_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var sphere := SphereMesh.new()
	sphere.radius = 520.0
	sphere.height = 1040.0
	sphere.radial_segments = 32
	sphere.rings = 16
	_clouds = MeshInstance3D.new()
	_clouds.name = "Clouds"
	_clouds.mesh = sphere
	_clouds.material_override = mat
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.extra_cull_margin = 600.0
	add_child(_clouds)


func _build_nav_lights() -> void:
	# luzes de navegação noturna nos topos: leitura de cidade viva
	var positions := [
		Vector3(-19.5, 17.0, -9.0), Vector3(19.0, 14.5, -5.0),
		Vector3(-19.5, 23.5, 4.0), Vector3(19.0, 19.5, 8.0),
		Vector3(-19.5, 30.5, 17.0), Vector3(19.0, 24.5, 21.0),
	]
	var on_mat := StandardMaterial3D.new()
	on_mat.albedo_color = Color(0.85, 0.12, 0.08)
	on_mat.emission_enabled = true
	on_mat.emission = Color(1.0, 0.16, 0.10)
	on_mat.emission_energy_multiplier = 6.0
	for i in positions.size():
		var p: Vector3 = positions[i]
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.28, 0.28)
		mi.mesh = bm
		mi.material_override = on_mat
		mi.position = p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_nav_meshes.append(mi)

		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(1.0, 0.22, 0.14)
		l.light_energy = 1.4
		l.omni_range = 4.0
		l.shadow_enabled = false
		add_child(l)
		_nav_lights.append(l)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 1.2, 12)
	player.equipped = true
	player.can_fly = true
	add_child(player)
	player.spawn_point = player.position


func _spawn_enemy(at: Vector3 = Vector3(3.0, 0.2, -4.0), route: Array = []) -> void:
	var e := ENEMY_SCRIPT.new()
	e.position = at
	add_child(e)
	var pts: Array[Vector3] = []
	for p in route:
		pts.append(p)
	if pts.is_empty():
		pts = [
			Vector3(3.0, 0.2, -4.0),
			Vector3(3.0, 0.2, -14.0),
			Vector3(-1.5, 0.2, -14.0),
			Vector3(-1.5, 0.2, -2.0)
		]
	e.setup(pts)
	if enemy == null:
		enemy = e


func _build_hud() -> void:
	hud = GameHUD.new()
	hud.name = "HUD"
	add_child(hud)


func _build_pause() -> void:
	var pause := CanvasLayer.new()
	pause.set_script(load("res://scripts/ui/pause_menu.gd"))
	pause.name = "PauseMenu"
	add_child(pause)


# ------------------------------------------------------------- missão no mundo

func _ring_material(color: Color, energy: float = 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_ring(radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.16
	torus.outer_radius = radius + 0.16
	torus.rings = 48
	torus.ring_segments = 8
	mi.mesh = torus
	mi.material_override = _ring_material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_mission_world() -> void:
	# gatilho de contrato na calçada em frente à oficina
	_mission_trigger = Node3D.new()
	_mission_trigger.name = "MissionTrigger"
	_mission_trigger.position = Vector3(0.0, 0.30, 7.0)
	add_child(_mission_trigger)
	_mission_trigger.add_to_group("cine_props")
	_mission_trigger.add_child(_make_ring(2.1, Color(0.95, 0.72, 0.30)))
	var label := Label3D.new()
	label.text = "CONTRATO\nPRIMEIRO VOO"
	label.font_size = 48
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.82, 0.45)
	label.position = Vector3(0, 1.7, 0)
	_mission_trigger.add_child(label)

	# marcador do objetivo (criado na hora de começar a missão)
	_marker = Node3D.new()
	_marker.name = "MissionMarker"
	_marker.visible = false
	_marker.add_to_group("cine_props")
	add_child(_marker)
	_marker_ring = _make_ring(2.6, Color(0.35, 0.90, 1.0))
	_marker.add_child(_marker_ring)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.12
	cyl.height = 26.0
	cyl.radial_segments = 8
	beam.mesh = cyl
	beam.material_override = _ring_material(Color(0.35, 0.90, 1.0), 2.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 13.0, 0)
	_marker.add_child(beam)
	_marker_beam = beam
	_marker_text = Label3D.new()
	_marker_text.text = "OBJETIVO"
	_marker_text.font_size = 42
	_marker_text.pixel_size = 0.006
	_marker_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker_text.modulate = Color(0.75, 0.95, 1.0)
	_marker_text.position = Vector3(0, 3.2, 0)
	_marker.add_child(_marker_text)


func _objective_landing_pad(pos: Vector3) -> void:
	# laje do telhado onde o Leo tem que pousar (fica visível de longe)
	var pad := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(9.0, 0.25, 9.0)
	pad.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.17, 0.18)
	m.roughness = 0.85
	pad.material_override = m
	pad.position = Vector3(pos.x, pos.y - 0.15, pos.z)
	add_child(pad)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	cs.shape = shape
	var sb := StaticBody3D.new()
	sb.position = pad.position
	sb.add_child(cs)
	add_child(sb)


func _build_tower() -> void:
	_tower = load("res://scripts/world/sovereign_tower.gd").new()
	_tower.name = "SovereignTower"
	add_child(_tower)
	_tower.alarm_triggered.connect(_on_tower_alarm)


func _build_doca() -> void:
	_doca = DOCA_SCRIPT.new()
	_doca.name = "DocaSeca"
	add_child(_doca)


func _build_police() -> void:
	_police = POLICE_SCRIPT.new()
	_police.name = "Policia"
	add_child(_police)


func _build_fronts() -> void:
	_fronts = FRONTS_SCRIPT.new()
	_fronts.name = "Frentes"
	add_child(_fronts)


func _build_arena() -> void:
	_arena = ARENA_SCRIPT.new()
	_arena.name = "BancoCorretora"
	add_child(_arena)


## Fecha o capítulo: caixa, dívida e o que ficou marcado no save.
func _build_chapter_panel() -> void:
	_chapter_panel = Control.new()
	_chapter_panel.name = "ChapterPanel"
	_chapter_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_chapter_panel.visible = false
	add_child(_chapter_panel)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.014, 0.020, 0.82)
	_chapter_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_panel.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.040, 0.038, 0.048, 0.98)
	sb.border_color = Color(0.86, 0.68, 0.28, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 38
	sb.content_margin_right = 38
	sb.content_margin_top = 28
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var kicker := Label.new()
	kicker.text = "CAPÍTULO 1 · O PRIMEIRO VOO"
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", Color(0.66, 0.64, 0.58))
	v.add_child(kicker)

	var title := Label.new()
	title.text = "CAPÍTULO 1 CONCLUÍDO"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	v.add_child(title)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(0.86, 0.68, 0.28, 0.55)
	v.add_child(line)

	_chapter_rows = VBoxContainer.new()
	_chapter_rows.add_theme_constant_override("separation", 6)
	v.add_child(_chapter_rows)

	var epilogue := Label.new()
	epilogue.text = "Ele não foi embora. Foi para outro lugar. E o senhor tem uma foto, um protocolo e um capítulo inteiro atrás de si."
	epilogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	epilogue.custom_minimum_size = Vector2(540, 0)
	epilogue.add_theme_font_size_override("font_size", 13)
	epilogue.add_theme_color_override("font_color", Color(0.72, 0.72, 0.70))
	v.add_child(epilogue)

	var back := Button.new()
	back.text = "VOLTAR AO JOGO"
	back.custom_minimum_size = Vector2(0, 46)
	back.pressed.connect(_close_chapter_panel)
	v.add_child(back)


func _row(label_text: String, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_chapter_rows.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(230, 0)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.60, 0.64, 0.66))
	row.add_child(l)
	var val := Label.new()
	val.text = value
	val.add_theme_font_size_override("font_size", 14)
	val.add_theme_color_override("font_color", color)
	row.add_child(val)


func _show_chapter_panel() -> void:
	if _chapter_panel == null:
		return
	for c in _chapter_rows.get_children():
		c.queue_free()
	_row("MISSÕES FECHADAS", "10 de 10  ·  100%", Color(0.78, 0.92, 0.72))
	_row("CAIXA", "R$ %s" % hud._fmt(GameState.money), Color(0.95, 0.86, 0.62))
	_row("DÍVIDA COM O ESPINELA", "quitada" if GameState.debt <= 0 else "R$ %s" % hud._fmt(GameState.debt), Color(0.95, 0.86, 0.62))
	_row("PROTOCOLO", GameState.protocol if GameState.protocol != "" else "nenhum", Color(0.72, 0.86, 1.0))
	var lost := "nenhuma — as três frentes cobertas"
	if GameState.m09_lost == "school":
		lost = "a escola da Vila Esperança"
	elif GameState.m09_lost == "sub":
		lost = "a subestação do posto"
	elif GameState.m09_lost == "gate":
		lost = "o portão da doca"
	_row("FRENTE PERDIDA NA M09", lost, Color(1.0, 0.66, 0.52) if GameState.m09_lost != "" else Color(0.78, 0.90, 0.78))
	_row("O HOMEM", "foragido pela costura", Color(1.0, 0.66, 0.52))
	_chapter_panel.visible = true
	GameState.ui_modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for b in _chapter_panel.find_children("*", "Button", true, false):
		(b as Button).grab_focus()
		break


func _close_chapter_panel() -> void:
	if _chapter_panel:
		_chapter_panel.visible = false
	GameState.ui_modal = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if hud:
		hud.show_line("CLÁUDIO", "Chamado 47 encerrado. O senhor pode andar pela cidade. Eu fico de olho no céu.", 6.0)


func _build_evidence_panel() -> void:
	_evidence_panel = PanelContainer.new()
	_evidence_panel.set_anchors_preset(Control.PRESET_CENTER)
	_evidence_panel.position = Vector2(-270, -190)
	_evidence_panel.custom_minimum_size = Vector2(540, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.05, 0.058, 0.97)
	sb.border_color = Color(0.32, 0.62, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_evidence_panel.add_theme_stylebox_override("panel", sb)
	_evidence_panel.visible = false
	add_child(_evidence_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	_evidence_panel.add_child(v)
	var title := Label.new()
	title.text = "O QUE MOSTRAR À DELEGADA MARA"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	v.add_child(title)
	_evidence_info = Label.new()
	_evidence_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_evidence_info.custom_minimum_size = Vector2(490, 0)
	_evidence_info.add_theme_font_size_override("font_size", 13)
	_evidence_info.add_theme_color_override("font_color", Color(0.66, 0.76, 0.84))
	v.add_child(_evidence_info)
	var opts := [
		["A FOTO DO HOMEM SEM HOLOGRAMA", "photo"],
		["O ÁUDIO DA SALA DO CONSELHO", "audio"],
		["O MAPA DA TORRE", "map"],
		["A PLACA DE PLASMA NO BOLSO", "plate"]
	]
	for o in opts:
		var b := Button.new()
		b.text = String(o[0])
		b.custom_minimum_size = Vector2(490, 42)
		b.set_meta("evidence", String(o[1]))
		b.pressed.connect(_show_evidence.bind(String(o[1])))
		v.add_child(b)
		_evidence_buttons.append(b)


func _on_tower_alarm() -> void:
	if Mission.is_running() and String(Mission.mission.get("id", "")) == "m02":
		Mission.fail("alarme")


## Anel de contrato das missões 2 em diante. A M01 usa o anel fixo da calçada.
func _ring_position_for(id: String) -> Vector3:
	match id:
		"m02":
			return Vector3(0.0, 1.3, -30.0)
		"m03":
			return Vector3(0.0, 69.2, -46.0)
		"m06", "m07":
			return Vector3(46.0, 8.0, -50.0)
		"m08":
			return Vector3(-44.0, 6.0, -38.0)
		"m09":
			return Vector3(0.0, 1.3, 12.0)
		"m10":
			return Vector3(-34.0, 1.3, 22.0)
		_:
			return Vector3(0.0, 1.3, 12.0)


func _make_next_ring() -> void:
	_next_ring = Node3D.new()
	_next_ring.name = "NextContract"
	_next_ring.add_to_group("cine_props")
	add_child(_next_ring)
	_next_ring.add_child(_make_ring(2.1, Color(0.42, 0.92, 1.0)))
	_next_label = Label3D.new()
	_next_label.font_size = 42
	_next_label.pixel_size = 0.006
	_next_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_next_label.modulate = Color(0.72, 0.95, 1.0)
	_next_label.position = Vector3(0, 2.1, 0)
	_next_ring.add_child(_next_label)


## Próxima missão liberada fora a M01 (que tem anel próprio).
func _next_unlocked() -> String:
	for m in GameState.CHAPTER_MISSIONS:
		var id := String(m["id"])
		if id == "m01":
			continue
		if not GameState.is_mission_done(id) and Mission.is_unlocked(id):
			return id
	return ""


# ------------------------------------------------------- M10: o confronto

func _setup_m10(mission: Dictionary) -> void:
	mission["minutes"] = 46
	_clear_boss()
	_m10_down = false
	if hud:
		hud.hide_boss()


func _clear_boss() -> void:
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
	_boss = null


func _start_boss() -> void:
	if _boss != null and is_instance_valid(_boss):
		return
	if _arena == null:
		return
	_boss = BOSS_SCRIPT.new()
	_boss.name = "O HOMEM"
	add_child(_boss)
	_boss.global_position = _arena.boss_spot()
	_boss.player = player
	_boss.defeated.connect(_on_boss_defeated)
	_boss.phase_changed.connect(_on_boss_phase)
	Audio.play("land", -2.0, 0.55)
	if hud:
		hud.show_line("O HOMEM", "Você venceu a leva, garoto. Não a noite.", 5.0)
	player.shake(1.0)


func _on_boss_phase(p: int) -> void:
	if hud == null:
		return
	match p:
		2:
			hud.show_line("CLÁUDIO", "Casco dele em dois terços. Ele vai bater no chão agora: sai do chão, chefe.", 5.0)
		_:
			hud.show_line("CLÁUDIO", "Ele está furioso e o núcleo está aberto. Última fase. Eu acredito no senhor. Não repita isso.", 5.5)


func _update_boss(_delta: float) -> void:
	if _boss == null or not is_instance_valid(_boss):
		return
	if hud:
		hud.set_boss("EXOESQUELETO", float(_boss.health), float(_boss.max_health), int(_boss.phase))


func _on_boss_defeated() -> void:
	if _m10_down:
		return
	_m10_down = true
	if hud:
		hud.hide_boss()
		hud.show_line("LEO", "Fica no chão. Só isso. Fica no chão.", 4.0)
	await get_tree().create_timer(2.2).timeout
	if not Mission.is_running():
		return
	if Cinema.play("finale"):
		await Cinema.finished
	await get_tree().create_timer(0.8).timeout
	Mission.advance_objective()


func _update_mission_hub(delta: float) -> void:
	if Mission.state != Mission.State.IDLE or _returning:
		if _next_ring:
			_next_ring.visible = false
		return
	if not GameState.is_mission_done("m01"):
		return
	var nid := _next_unlocked()
	if nid == "":
		if _next_ring:
			_next_ring.visible = false
		return
	if _next_ring == null or nid != _next_id:
		if _next_ring == null:
			_make_next_ring()
		_next_id = nid
		_next_label.text = "%s · %s" % [String(Mission.MISSIONS[nid]["name"]), "E PARA ACEITAR"]
	_next_ring.global_position = _ring_position_for(nid)
	_next_ring.visible = true
	_next_ring.rotate_y(delta * 0.6)
	var d := player.global_position.distance_to(_next_ring.global_position)
	_near_next = d < 5.0
	if _near_next:
		hud.show_prompt("E · ACEITAR · %s" % String(Mission.MISSIONS[nid]["name"]))
		if Input.is_action_just_pressed("interact"):
			hud.hide_prompt()
			_near_next = false
			if nid == "m05":
				# a bancada é na oficina: o anel leva o Leo para casa
				GameState.goto_scene("res://scenes/workshop.tscn")
				return
			Mission.start(nid)
	else:
		hud.hide_prompt()


## Executa a ação de interação do objetivo atual (E).
func _do_action(action: String) -> void:
	match action:
		"gate":
			_tower.open_gate()
			Claudio.say("m02_step1", true, true)
			match GameState.style_id:
				"furtivo":
					hud.show_line("CLÁUDIO", "Corte limpo. O portão subiu sem barulho. Ninguém no saguão ouviu.", 5.0)
				"pesado":
					hud.show_line("CLÁUDIO", "O portão subiu e o trilho gemeu até o terceiro andar. Isso foi você, chefe.", 5.0)
				_:
					hud.show_line("CLÁUDIO", "Corte rápido. O portão abriu antes de a câmera virar.", 5.0)
		"vault":
			if not _tower.gate_open:
				Claudio.say("m02_alarm", true, true)
				return
			_tower.breach_vault()
			Claudio.say("m02_step3", true, true)
			match GameState.style_id:
				"pesado":
					hud.show_line("CLÁUDIO", "O senhor tirou o cofre da parede. Quarenta quilos a mais e vinte segundos de tanque na saída.", 5.5)
				"furtivo":
					hud.show_line("CLÁUDIO", "Fechadura derretida. Sem faísca, sem alarme. O senhor é bom nisso. Isso me preocupa.", 5.5)
				_:
					hud.show_line("CLÁUDIO", "Cabo, alavanca, cofre aberto. Rápido, mas a câmera do corredor pegou o movimento.", 5.5)
		"vent_in":
			Claudio.say("m03_step1", true, true)
		"listen1":
			Claudio.say("m03_step2", true, true)
		"listen2":
			Claudio.say("m03_step3", true, true)
		"listen3":
			Claudio.say("m03_step4", true, true)
			Mission.notify_action(action)
			# a cena central do capítulo: a sala do conselho vista pela grade
			await get_tree().create_timer(1.4).timeout
			Cinema.play("sovereign")
			return
		"vent_out":
			Claudio.say("m03_step5", true, true)
		"panel":
			_tower.cut_laser()
			Claudio.say("m04_step3", true, true)
		"breaker":
			if _doca:
				_doca.cut_breaker()
			Claudio.say("m06_step2", true, true)
			Mission.notify_action(action)
			await get_tree().create_timer(1.2).timeout
			hud.show_line("CLÁUDIO", "Seis segundos. Paire parado na marca verde e não mexa o propulsor.", 5.0)
			return
		"post":
			Claudio.say("m06_step4", true, true)
			Mission.notify_action(action)
			hud.show_line("LEO", "Esse é o dono da Sovereign. Amanhã ele vai dizer que é montagem.", 5.5)
			await get_tree().create_timer(2.6).timeout
			Cinema.play("office")
			return
		"reception":
			if _police:
				_police.set_talking(true)
			Claudio.say("m08_step1", true, true)
			_open_evidence_panel()
			return
		"protocol":
			GameState.protocol = "4471-B"
			GameState.police_radio = true
			GameState.save_game()
			Claudio.say("m08_step4", true, true)
			if _police:
				_police.set_talking(false)
			Mission.notify_action(action)
			return
		_:
			return
	Mission.notify_action(action)


func _on_mission_started(mission: Dictionary) -> void:
	if _tower:
		_tower.reset()
	if _doca:
		_doca.reset()
	if _police:
		_police.reset()
	if _fronts:
		_fronts.reset()
	_midnight_played = false
	_m09_done = false
	_m09 = []
	_fronts_cache = ""
	_evidence_points = 0
	_evidence_shown = []
	if _evidence_panel:
		_evidence_panel.visible = false
	if _fronts and hud:
		hud.set_fronts([], "")
	var mid := String(mission.get("id", ""))
	if mid == "m08":
		_setup_m08(mission)
	elif mid == "m09":
		_setup_m09(mission)
	elif mid == "m10":
		_setup_m10(mission)
	_photo_timer = 0.0
	_m07_spawned = false
	_m07_resolved = 0
	_m07_down = 0
	_clear_missiles()
	if hud:
		hud.set_missiles([])
	if _next_ring:
		_next_ring.visible = false
	if _mission_trigger:
		_mission_trigger.visible = false
	if hud:
		hud.hide_prompt()
	var objs: Array = mission["objectives"]
	for o in objs:
		if String(o["type"]) == "land":
			_objective_landing_pad(o["pos"])
	_refresh_marker()


func _on_objective_advanced(index: int, o: Dictionary) -> void:
	# M10: chegou ao banco, o exoesqueleto desce
	if String(Mission.mission.get("id", "")) == "m10" and index == 1:
		_start_boss()
		return
	# a Cleide só entra na M01 (pouso no telhado do bar)
	if String(Mission.mission.get("id", "")) != "m01":
		return
	if index != 3 or _cleide == null:
		return
	_cleide.speak()
	# espera a fala do pouso do CLÁUDIO sair antes da Cleide entrar
	await get_tree().create_timer(1.8).timeout
	_on_cleide_speaks()


func _on_mission_completed(mission: Dictionary) -> void:
	_marker.visible = false
	_clear_missiles()
	if hud:
		hud.hide_prompt()
		hud.set_missiles([])
	var id := String(mission.get("id", ""))
	GameState.save_game()
	if id == "m01":
		_returning = true
		await get_tree().create_timer(1.5).timeout
		# cena de fuga do capítulo antes de voltar para a oficina
		if Cinema.play("escape"):
			await Cinema.finished
		await get_tree().create_timer(0.8).timeout
		GameState.save_game()
		GameState.goto_scene("res://scenes/workshop.tscn")
		return
	if id == "m10":
		GameState.chapter1_done = true
		GameState.save_game()
		await get_tree().create_timer(1.4).timeout
		_show_chapter_panel()
		return
	if id == "m03":
		# o curto estala no ombro do traje: a M04 começa aqui, sem corte
		await get_tree().create_timer(1.6).timeout
		if _tower:
			_tower.reset()
		Mission.start("m04")
		Claudio.say("m04_ignite", true, true)
		return
	# m02 e m04: rua livre, próximo anel aparece sozinho


func _on_mission_failed(_reason: String) -> void:
	_marker.visible = false
	_clear_missiles()
	if hud:
		hud.set_missiles([])
		hud.set_fronts([], "")
		hud.hide_boss()
	_clear_boss()
	if _evidence_panel:
		_evidence_panel.visible = false


# ------------------------------------------------------- M08: a delegacia

## O tempo da missão muda com o estilo e com a dívida paga no Espinela.
func _setup_m08(mission: Dictionary) -> void:
	var minutes := 15
	match GameState.style_id:
		"agil":
			minutes = 12
		"pesado":
			minutes = 18
	if GameState.debt_choice != "quitada":
		minutes = maxi(minutes, 25)
	mission["minutes"] = minutes
	if _police:
		_police.break_glass(GameState.style_id == "pesado")
	if GameState.style_id == "pesado" and hud:
		hud.show_line("CLÁUDIO", "O senhor entrou pela porta de vidro. A delegada ouviu do estacionamento.", 5.0)
	elif GameState.style_id == "furtivo" and hud:
		hud.show_line("CLÁUDIO", "Ninguém viu o senhor entrar. Para a delegada, o senhor apareceu no balcão.", 5.0)


func _open_evidence_panel() -> void:
	if _evidence_panel == null:
		return
	_evidence_points = 0
	_evidence_shown = []
	for b in _evidence_buttons:
		b.disabled = false
	_update_evidence_info()
	_evidence_panel.visible = true
	GameState.ui_modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_evidence_info() -> void:
	if _evidence_info == null:
		return
	var lines := [
		"Mara: \"Você invadiu um prédio, quebrou um vidro e me trouxe uma foto. Eu tenho trinta e um homens e quatrocentas mil pessoas.\"",
		"Resistência dela: %d de 3. A foto sozinha é deepfake; o áudio sozinho não é identificado; o mapa é mapa de cidade." % _evidence_points
	]
	_evidence_info.text = "\n".join(lines)


func _show_evidence(kind: String) -> void:
	if kind in _evidence_shown:
		return
	_evidence_shown.append(kind)
	for b in _evidence_buttons:
		if String(b.get_meta("evidence", "")) == kind:
			b.disabled = true
	var plate := false
	match kind:
		"photo":
			_evidence_points += 1
			if hud:
				hud.show_line("MARA", "Isso é deepfake. Todo mundo faz isso com um celular e paciência.", 4.5)
		"audio":
			_evidence_points += 1
			if hud:
				hud.show_line("MARA", "Gravação não identificada. Não vale como prova sem origem.", 4.5)
		"map":
			if hud:
				hud.show_line("MARA", "Isso é mapa de cidade, garoto. Eu tenho um na parede.", 4.5)
		"plate":
			_evidence_points += 3
			plate = true
			if hud:
				hud.show_line("MARA", "...", 2.2)
	_update_evidence_info()
	if plate:
		Audio.play("phone", -6.0, 0.9)
		await get_tree().create_timer(2.4).timeout
		Claudio.say("m08_step3", true, true)
		await get_tree().create_timer(1.2).timeout
		if hud:
			hud.show_phone("RUBEM TAVARES", "Vandalismo, doutora. É um menor com problema. Eu mando a papelada.", 8.0)
	if _evidence_points >= 3:
		await get_tree().create_timer(0.8).timeout
		_evidence_panel.visible = false
		GameState.ui_modal = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if hud:
			hud.show_line("MARA", "Chama o escrivão. E senta, garoto. Isso vai levar um tempo.", 5.0)
		Mission.notify_action("reception")


# ------------------------------------------------------- M09: as três frentes

func _setup_m09(mission: Dictionary) -> void:
	_m09 = [
		{"id": "school", "name": "ESCOLA", "time": 150.0, "state": "open", "steps": 0, "need": 2},
		{"id": "sub", "name": "SUBESTAÇÃO", "time": 150.0, "state": "open", "steps": 0, "need": 3},
		{"id": "gate", "name": "DOCA", "time": 150.0, "state": "open", "steps": 0, "need": 2}
	]
	mission["minutes"] = 22
	_spawn_front_guards()


## Um guarda por frente da M09: a frente não fica vazia quando o Leo chega.
func _spawn_front_guards() -> void:
	if _front_guards or _fronts == null:
		return
	_front_guards = true
	for id in ["school", "sub", "gate"]:
		var pts: Array[Vector3] = _fronts.guard_pair(String(id))
		_spawn_enemy(pts[0], pts)


func _front_point(f: Dictionary) -> Vector3:
	if _fronts == null:
		return Vector3.ZERO
	var s := int(f["steps"])
	match String(f["id"]):
		"school":
			return _fronts.school_door_pos() if s == 0 else _fronts.school_people_pos()
		"sub":
			return _fronts.breaker_pos(mini(s, 2))
		_:
			return _fronts.gate_pos(mini(s, 1))


func _front_radius(f: Dictionary) -> float:
	match String(f["id"]):
		"school":
			return 8.0
		"sub":
			return 5.0
		_:
			return 6.5


func _update_fronts(delta: float) -> void:
	var o := Mission.objective()
	if String(o.get("type", "")) != "fronts" or _fronts == null:
		return
	# relógio: a meia-noite cai no meio da missão
	if not _midnight_played and GameState.clock_minutes >= 24 * 60:
		_midnight_played = true
		Claudio.say("m09_midnight", true, true)
		Cinema.play("meianoite")
		return
	var rows: Array = []
	var resolved := 0
	for f in _m09:
		var st := String(f["state"])
		if st == "open":
			f["time"] = maxf(0.0, float(f["time"]) - delta)
			if float(f["time"]) <= 0.0:
				f["state"] = "lost"
				GameState.m09_lost = String(f["id"])
				if hud:
					hud.show_line("CLÁUDIO", "%s: o senhor não chegou. Eu registrei a hora." % String(f["name"]), 4.5)
			st = String(f["state"])
		if st == "open":
			rows.append("%s  ·  %d/%d  ·  %ds" % [String(f["name"]), int(f["steps"]), int(f["need"]), int(ceil(float(f["time"])))])
		elif st == "saved":
			resolved += 1
			rows.append("%s  ·  COBERTA" % String(f["name"]))
		else:
			resolved += 1
			rows.append("%s  ·  PERDIDA" % String(f["name"]))
	var key := "|".join(rows)
	if key != _fronts_cache:
		_fronts_cache = key
		hud.set_fronts(rows, "FRENTES ABERTAS")

	if resolved >= 2 and not _m09_done:
		_m09_done = true
		hud.set_fronts([], "")
		Mission.advance_objective()
		return

	# interação com a frente mais próxima
	var best: Dictionary = {}
	var best_d := 999.0
	for f in _m09:
		if String(f["state"]) != "open":
			continue
		var p := _front_point(f)
		var d := player.global_position.distance_to(p)
		if d < _front_radius(f) and d < best_d:
			best = f
			best_d = d
	if best.is_empty():
		hud.hide_prompt()
		return
	var id := String(best["id"])
	var label := "E · %s" % _front_verb(id, int(best["steps"]))
	if id == "gate" and GameState.style_id == "furtivo":
		hud.show_prompt("FURTIVO NÃO EMPURRA CONTÊINER")
		return
	hud.show_prompt(label)
	if Input.is_action_just_pressed("interact") and not GameState.ui_modal:
		_hit_front(best)


func _front_verb(id: String, step: int) -> String:
	match id:
		"school":
			return "ABRIR A SAÍDA DO GINÁSIO" if step == 0 else "TIRAR AS PESSOAS DA PORTA"
		"sub":
			return "RELIGAR O DISJUNTOR %d DE 3" % (step + 1)
		_:
			return "EMPURRAR O CONTÊINER %d DE 2" % (step + 1)


func _hit_front(f: Dictionary) -> void:
	var id := String(f["id"])
	var step := int(f["steps"])
	match id:
		"school":
			if step == 0:
				_fronts.open_school_door()
				hud.show_line("CLÁUDIO", "Porta do ginásio aberta. Sessenta pessoas e uma saída só. Ande.", 4.0)
			else:
				hud.show_line("CLÁUDIO", "Todo mundo para fora. A formatura pode esperar.", 4.0)
		"sub":
			_fronts.set_breaker(step)
			hud.show_line("CLÁUDIO", "Disjuntor %d de 3. %s" % [step + 1, "A UTI aguenta." if step == 2 else "Mais dois."], 4.0)
		_:
			hud.show_line("CLÁUDIO", "Contêiner na posição. %s" % ("O portão fechou." if step == 1 else "Mais um."), 4.0)
	f["steps"] = step + 1
	if int(f["steps"]) >= int(f["need"]):
		f["state"] = "saved"
		GameState.m09_saved.append(id)
		match id:
			"school":
				if _fronts:
					_fronts.school_clear = true
			"sub":
				if _fronts:
					_fronts.power_on()
			_:
				if _fronts:
					_fronts.close_gate()
		Claudio.say("m09_step2", true, true)
		GameState.save_game()
	else:
		Audio.play("servo", -8.0, 1.0)


# ------------------------------------------------------- M06: a foto

## Pairar parado dentro da marca por seis segundos trava o visor.
func _update_photo(delta: float) -> void:
	var o := Mission.objective()
	if String(o.get("type", "")) != "photo":
		return
	var point: Vector3 = o.get("pos", player.global_position)
	var radius := float(o.get("radius", 8.0))
	var d := player.global_position.distance_to(point)
	var steady := player.flying and player.velocity.length() < 2.2
	if d <= radius and steady:
		_photo_timer += delta
		hud.show_prompt("FOTOGRAFANDO · %d/6 s" % int(_photo_timer))
		if _photo_timer >= 6.0:
			_photo_timer = 0.0
			hud.hide_prompt()
			Claudio.say("m06_step3", true, true)
			Mission.advance_objective()
		return
	_photo_timer = 0.0
	if d <= radius:
		hud.show_prompt("PARE DE TREMER · o visor não trava")
	else:
		hud.hide_prompt()


# ------------------------------------------------------- M07: os mísseis

func _clear_missiles() -> void:
	for m in _missiles:
		if is_instance_valid(m):
			m.queue_free()
	_missiles.clear()


func _spawn_missiles() -> void:
	var from := Vector3(46.0, 8.0, -58.0)
	var secs := [45.0, 55.0, 60.0]
	for i in _missile_targets.size():
		var t: Dictionary = _missile_targets[i]
		var m: Node3D = MISSILE_SCRIPT.new()
		add_child(m)
		m.setup(from + Vector3(float(i) * 2.4 - 2.4, 0.0, 0.0), t["pos"], String(t["name"]), float(secs[i]))
		m.destroyed.connect(_on_missile_destroyed)
		m.impacted.connect(_on_missile_impacted)
		_missiles.append(m)


func _update_missiles(_delta: float) -> void:
	var o := Mission.objective()
	if String(o.get("type", "")) != "missiles":
		return
	if not _m07_spawned:
		_m07_spawned = true
		_spawn_missiles()
		_start_missile_lines()
	var rows: Array = []
	for m in _missiles:
		if is_instance_valid(m) and not m.resolved:
			rows.append("%s  ·  %ds" % [String(m.target_name), int(ceil(m.time_left))])
	hud.set_missiles(rows)
	if _m07_resolved >= 3:
		hud.set_missiles([])
		if _m07_down >= 1:
			Mission.advance_objective()
		else:
			Mission.fail("vila")


func _start_missile_lines() -> void:
	Claudio.say("m07_step1", true, true)
	await get_tree().create_timer(3.4).timeout
	if not Mission.is_running():
		return
	Claudio.say("m07_step2", true, true)
	await get_tree().create_timer(3.2).timeout
	if not Mission.is_running() or hud == null:
		return
	hud.show_line("LEO", "Escola primeiro. Escola sempre primeiro.", 4.0)


func _on_missile_destroyed(m: Node3D) -> void:
	_m07_resolved += 1
	_m07_down += 1
	if hud:
		hud.show_line("CLÁUDIO", "%s abatido. Faltam %d." % [String(m.target_name), maxi(0, 3 - _m07_resolved)], 3.5)


func _on_missile_impacted(m: Node3D) -> void:
	_m07_resolved += 1
	if hud:
		hud.show_line("CLÁUDIO", "%s atingido. Eu registrei a hora." % String(m.target_name), 3.5)


func _on_player_died() -> void:
	if Mission.is_running():
		Mission.fail("casco")


## Aceita o contrato do anel (E, ou chamado direto nos testes).
func accept_contract() -> bool:
	if Mission.state != Mission.State.IDLE or not _near_contract:
		return false
	if hud:
		hud.hide_prompt()
	_near_contract = false
	Mission.start("m01")
	Cinema.play("takeoff")
	return true


func _debug_short() -> void:
	if player == null or _cable == null:
		return
	player.flying = false
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 6.1, -6.0)
	player.shake(0.7)
	(_cable as Node).trigger(player)


func _build_background_city() -> void:
	# a rua continua: massa de prédios ao longe + chão que não acaba
	var far := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(700, 700)
	far.mesh = fm
	var far_mat := StandardMaterial3D.new()
	far_mat.albedo_color = Color(0.020, 0.023, 0.032)
	far_mat.roughness = 1.0
	far.material_override = far_mat
	far.position = Vector3(0, -0.26, -120)
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)

	var sh := Shader.new()
	sh.code = FAR_CITY_SHADER
	var city_mat := ShaderMaterial.new()
	city_mat.shader = sh
	city_mat.set_shader_parameter("lit_ratio", 0.30)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260
	for i in 46:
		var x := rng.randf_range(-150.0, 150.0)
		var z := rng.randf_range(-70.0, -260.0)
		if absf(x) < 26.0:
			x += 40.0 * signf(x if x != 0.0 else 1.0)
		var h := rng.randf_range(12.0, 46.0)
		if rng.randf() < 0.16:
			h = rng.randf_range(46.0, 70.0)
		var w := rng.randf_range(12.0, 26.0)
		var d := rng.randf_range(12.0, 26.0)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, d)
		mi.mesh = bm
		mi.material_override = city_mat
		mi.position = Vector3(x, h * 0.5 - 0.3, z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	# antena de TV com luz vermelha piscando
	var a := Vector3(-58.0, 0.0, -168.0)
	_static_box(Vector3(1.2, 62.0, 1.2), a + Vector3(0, 31.0, 0), _mat(Color(0.05, 0.05, 0.06), 0.3, 0.6))
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	bulb.mesh = sm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.20, 0.12)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.15, 0.08)
	bmat.emission_energy_multiplier = 5.0
	bulb.material_override = bmat
	bulb.position = a + Vector3(0, 62.6, 0)
	add_child(bulb)
	var red := OmniLight3D.new()
	red.position = a + Vector3(0, 62.6, 0)
	red.light_color = Color(1.0, 0.16, 0.10)
	red.light_energy = 1.4
	red.omni_range = 14.0
	add_child(red)
	_nav_lights.append(red)
	_nav_meshes.append(bulb)


## Atalho de teste no navegador: ?cine=<id> toca a cena logo na rua.
## Só serve para conferir enquadramento; não muda nada do jogo normal.
func _cine_from_query() -> void:
	if not OS.has_feature("web") or not GameState.DEBUG_TOOLS:
		return
	var q: Variant = JavaScriptBridge.eval("location.search", true)
	if typeof(q) != TYPE_STRING:
		return
	var s := String(q)
	# sem ?dev=1 a URL não faz nada: a versão pública começa no menu
	if not GameState.debug_enabled:
		return
	# ?style=pesado testa a missão com outro corpo
	var ast := s.find("style=")
	if ast >= 0:
		GameState.select_style(String(s.substr(ast + 6).get_slice("&", 0)))
	# ?done=m01 marca uma missão como paga (teste de progresso)
	var ad := s.find("done=")
	if ad >= 0:
		for id in s.substr(ad + 5).get_slice("&", 0).split(","):
			GameState.complete_mission(String(id))
	# ?mission=m02 começa a missão logo que a rua carrega (teste de fluxo)
	var am := s.find("mission=")
	if am >= 0:
		var mid := s.substr(am + 8).get_slice("&", 0)
		await get_tree().create_timer(1.4).timeout
		Mission.start(mid)
		# ?front=school|sub|gate cai direto na frente da M09 (teste de palco)
		var af := s.find("front=")
		if af >= 0 and mid == "m09":
			await get_tree().create_timer(1.0).timeout
			_teleport_to_front(s.substr(af + 6).get_slice("&", 0))
		return
	var at := s.find("cine=")
	if at < 0:
		return
	var id := s.substr(at + 5).get_slice("&", 0)
	if id.is_empty():
		return
	await get_tree().create_timer(1.2).timeout
	Cinema.play(id)



## Atalho de teste (?front=): cai na frente da M09 já aberta, olhando para ela.
## Só existe com ?dev=1; o build publicado não tem esse caminho.
func _teleport_to_front(id: String) -> void:
	if not GameState.debug_enabled or _fronts == null or player == null:
		return
	var to: Vector3 = _fronts.front_view(id)
	var look: Vector3 = _fronts.front_target(id)
	player.teleport_look(to, look)
	player.flying = false
	# holofote de teste: as frentes ficam longe dos postes e a captura sairia preta
	var lamp := OmniLight3D.new()
	lamp.position = to + Vector3(0, 4.0, 0)
	lamp.light_color = Color(1.0, 0.86, 0.66)
	lamp.light_energy = 9.0
	lamp.omni_range = 34.0
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.position = look + Vector3(0, 3.0, 0)
	fill.light_color = Color(0.72, 0.84, 1.0)
	fill.light_energy = 5.0
	fill.omni_range = 26.0
	add_child(fill)
	GameState.clock_minutes = maxi(GameState.clock_minutes, 23 * 60 + 45)
	if hud:
		var n := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if (e as Node3D).global_position.distance_to(look) < 22.0:
				n += 1
		hud.show_line("TESTE", "Frente %s carregada. %d guarda(s) na área." % [id, n], 5.0)


func _build_street_life() -> void:	# lanterninhas dos carros parados e a luz que sobra delas no chão
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(0.85, 0.10, 0.08)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.12, 0.08)
	red.emission_energy_multiplier = 3.0
	var warm := StandardMaterial3D.new()
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warm.albedo_color = Color(1.0, 0.86, 0.62)
	warm.emission_enabled = true
	warm.emission = Color(1.0, 0.82, 0.55)
	warm.emission_energy_multiplier = 2.4

	var cars := [Vector3(-3.1, 0, -6.0), Vector3(3.4, 0, 3.0), Vector3(-2.9, 0, 15.0)]
	for c in cars:
		var light_l := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.16, 0.10, 0.06)
		light_l.mesh = lm
		light_l.material_override = red
		light_l.position = c + Vector3(-0.55, 0.62, -1.85)
		add_child(light_l)
		var light_r := light_l.duplicate() as MeshInstance3D
		light_r.position = c + Vector3(0.55, 0.62, -1.85)
		add_child(light_r)
		var head := MeshInstance3D.new()
		head.mesh = lm
		head.material_override = warm
		head.position = c + Vector3(-0.55, 0.62, 1.85)
		add_child(head)
		var head2 := head.duplicate() as MeshInstance3D
		head2.position = c + Vector3(0.55, 0.62, 1.85)
		add_child(head2)

	# sacadas acesas: janela quente + luz fraca na parede
	var balcony_spots := [Vector3(-13.9, 7.2, -18.0), Vector3(13.9, 9.6, -26.0), Vector3(-13.9, 12.0, 8.0)]
	for b in balcony_spots:
		var pane := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 1.1, 2.2)
		pane.mesh = pm
		pane.material_override = warm
		pane.position = b
		add_child(pane)
		var l := OmniLight3D.new()
		l.position = b + Vector3(1.2 if b.x < 0 else -1.2, 0.2, 0)
		l.light_color = Color(1.0, 0.76, 0.48)
		l.light_energy = 0.85
		l.omni_range = 6.0
		add_child(l)

	# outdoor: painel escuro + letreiro fraco
	var board := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.2, 3.4, 6.4)
	board.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.06, 0.06, 0.07)
	bmat.roughness = 0.85
	board.material_override = bmat
	board.position = Vector3(17.6, 8.2, -14.0)
	add_child(board)
	var lettering := Label3D.new()
	lettering.text = "CIFRÃO\nMOTORES"
	lettering.font_size = 64
	lettering.pixel_size = 0.012
	lettering.modulate = Color(0.55, 0.85, 0.95, 0.65)
	lettering.position = Vector3(17.4, 8.2, -14.0)
	lettering.rotation_degrees.y = -90.0
	add_child(lettering)
	var blight := OmniLight3D.new()
	blight.position = Vector3(16.4, 6.6, -14.0)
	blight.light_color = Color(0.55, 0.82, 1.0)
	blight.light_energy = 0.55
	blight.omni_range = 7.0
	add_child(blight)

	# transeuntes no fundo: linha reta, sem IA
	var people := [
		[Vector3(-11.0, 0.08, -34.0), Vector3(9.0, 0.08, -34.0), Color(0.22, 0.20, 0.26), 0.0],
		[Vector3(10.0, 0.08, -40.0), Vector3(-8.0, 0.08, -40.0), Color(0.30, 0.18, 0.16), 0.4],
		[Vector3(-6.0, 0.08, -46.0), Vector3(6.0, 0.08, -46.0), Color(0.16, 0.22, 0.24), 0.7],
	]
	for row in people:
		var w: Node3D = WALKER_SCRIPT.new()
		w.setup(row[0], row[1], row[2], row[3])
		add_child(w)


func _build_night() -> void:
	_night = NIGHT_SCRIPT.new()
	_night.name = "Noite"
	add_child(_night)
	if player:
		_night.attach_contact_shadow(player)


func _build_cable_hazard() -> void:
	_cable = CABLE_SCRIPT.new()
	_cable.name = "CaboAltaTensao"
	add_child(_cable)
	_cable.shorted.connect(_on_cable_shorted)


func _on_cable_shorted() -> void:
	if _phone_done or player == null:
		return
	_phone_done = true
	# a cobrança chega dois segundos depois do acidente, em cima da queda
	await get_tree().create_timer(2.2).timeout
	if hud == null or player == null:
		return
	hud.show_line("CLÁUDIO", "Curto no cabo. Casco em " + str(int(player.hull)) + ". Estou registrando o conserto como prejuízo.", 5.0)
	await get_tree().create_timer(2.6).timeout
	if hud == null:
		return
	hud.show_phone("ESPINELA", "Sexta, 2.900. Tabela nova se atrasar. Bom fim de semana.", 9.0)
	await get_tree().create_timer(2.4).timeout
	if hud == null:
		return
	hud.show_line("CLÁUDIO", "R$ 61.400 em aberto. Com sua receita atual, quitação em nove anos e quatro meses.", 6.0)
	await get_tree().create_timer(3.4).timeout
	if hud == null:
		return
	hud.show_line("LEO", "Eu sei quanto é. Não precisa calcular em voz alta.", 5.0)


func _build_cleide() -> void:
	_cleide = CLEIDE_SCRIPT.new()
	_cleide.name = "Cleide"
	_cleide.position = Vector3(11.7, 8.3, -6.4)
	_cleide.rotation_degrees.y = -90.0
	add_child(_cleide)


func _on_cleide_speaks() -> void:
	if hud == null:
		return
	hud.show_line("CLEIDE", "Leo? Menino, você tá voando em cima do meu telhado. Desce daí e me ajuda com a caixa d'água.", 8.0)


func _debug_teleport() -> void:
	if player == null:
		return
	var o := Mission.objective()
	if o.is_empty():
		return
	player.flying = false
	player.visual.set_thrust(false, false)
	player.velocity = Vector3.ZERO
	player.global_position = o.get("pos", player.global_position) + Vector3(0.0, 2.2, 0.0)


func _refresh_marker() -> void:
	if _marker == null:
		return
	if not Mission.is_running():
		_marker.visible = false
		return
	var o := Mission.objective()
	if o.is_empty():
		_marker.visible = false
		return
	if String(o["type"]) == "takeoff" or String(o["type"]) == "boss":
		_marker.visible = false
		return
	_marker.visible = true
	_marker.global_position = o["pos"] + Vector3(0, 0.35, 0)
	_marker_text.text = String(o["text"]).to_upper()
	# de perto o rótulo 3D toma a tela inteira: some a partir de 16 m
	var d := player.global_position.distance_to(o["pos"])
	_marker_text.visible = d > 16.0
	if _marker_beam:
		_marker_beam.visible = d > 6.0


func _process(delta: float) -> void:
	_clock_accum += delta
	if _clock_accum >= 4.0:
		_clock_accum = 0.0
		GameState.advance(1)

	# farol de topo piscando (cada um no seu ritmo)
	_blink += delta
	for i in _nav_lights.size():
		var phase := fmod(_blink + float(i) * 0.7, 2.4)
		var on := phase < 0.55
		_nav_lights[i].light_energy = 1.6 if on else 0.05
		if i < _nav_meshes.size():
			_nav_meshes[i].visible = true

	# o céu de nuvens acompanha o jogador (não some no fim da rua)
	if _clouds and player:
		_clouds.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)

	if player == null or _returning:
		return

	# ferramenta de desenvolvimento: F10 dispara o curto do cabo no Leo
	if GameState.debug_enabled and Input.is_action_just_pressed("debug_short"):
		_debug_short()
		return

	# ferramenta de desenvolvimento: F9 pula para o objetivo atual
	if GameState.debug_enabled and Mission.is_running() and Input.is_action_just_pressed("debug_teleport"):
		_debug_teleport()
		return

	# gatilho do contrato: o Leo precisa andar até o anel e apertar E
	if Mission.state == Mission.State.IDLE and _mission_trigger and _mission_trigger.visible:
		var d := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(0.0, 7.0))
		_mission_trigger.rotate_y(delta * 0.6)
		_near_contract = d < 4.2
		if _near_contract:
			hud.show_prompt("E · ACEITAR CONTRATO")
			if Input.is_action_just_pressed("interact"):
				accept_contract()
		else:
			hud.hide_prompt()

	if _tower:
		_tower.tick(player, delta)
	if _doca:
		_doca.tick(delta)

	_update_mission_hub(delta)

	if Mission.is_running():
		# cena do cabo: primeira aproximação do fio energizado
		if not _cable_seen and player.flying and player.global_position.distance_to(Vector3(0.0, 5.7, -6.0)) < 13.0:
			_cable_seen = true
			Cinema.play("cable")
			return
		# cena da Sovereign: depois do cabo, quando o Leo sobe acima dos telhados
		if _cable_seen and not _sovereign_seen and player.global_position.y > 11.0:
			_sovereign_seen = true
			Cinema.play("sovereign")
			return
		# objetivo de interação: E junto do ponto (portão, cofre, grade, painel)
		var cur := Mission.objective()
		if String(cur.get("type", "")) == "interact":
			var point: Vector3 = cur.get("pos", player.global_position)
			if player.global_position.distance_to(point) <= float(cur.get("radius", 4.0)):
				hud.show_prompt("E · %s" % String(cur["text"]))
				if Input.is_action_just_pressed("interact") and not GameState.ui_modal:
					hud.hide_prompt()
					_do_action(String(cur.get("action", "")))
			else:
				hud.hide_prompt()
		var mid := String(Mission.mission.get("id", ""))
		if mid == "m06":
			_update_photo(delta)
		elif mid == "m07":
			_update_missiles(delta)
		elif mid == "m09":
			_update_fronts(delta)
		elif mid == "m10":
			_update_boss(delta)
		Mission.evaluate(player)
		_refresh_marker()
		_marker_spin += delta
		_marker.rotate_y(delta * 0.9)
		if _marker_beam:
			_marker_beam.scale = Vector3(1.0, 1.0 + sin(_marker_spin * 2.0) * 0.06, 1.0)
		# falha: tanque zerado longe de casa
		var home_dist := player.global_position.distance_to(Vector3(0.0, 1.2, 12.0))
		if player.fuel <= 0.6 and home_dist > 55.0:
			Mission.fail("tanque")
