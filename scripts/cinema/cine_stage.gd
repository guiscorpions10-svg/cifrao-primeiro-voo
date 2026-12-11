extends Node3D
class_name CineStage
## Cenário extra de cada cena: poeira na oficina, god rays de sódio na rua,
## sala do conselho da Sovereign (vidro, mesa, silhuetas, fumaça) e holofotes
## da fuga. Construído na hora e destruído no fim da cena.

const DUST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.62, 1.0);
void fragment() {
	float d = distance(UV, vec2(0.5));
	ALBEDO = tint.rgb;
	ALPHA = smoothstep(0.5, 0.05, d) * 0.35;
}
"""

const SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.46, 1.0);
uniform float strength = 0.22;
void fragment() {
	float fade = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.65, UV.y);
	ALBEDO = tint.rgb * (0.9 + 0.1 * sin(TIME * 1.7 + UV.y * 6.0));
	ALPHA = fade * strength;
}
"""

const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float strength = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 g = abs(fract(UV * vec2(18.0, 10.0) + vec2(TIME * 0.05, 0.0)) - 0.5);
	float line = smoothstep(0.42, 0.5, max(g.x, g.y));
	float dots = step(0.72, hash(floor(UV * vec2(48.0, 24.0))));
	vec3 col = mix(vec3(0.16, 0.55, 0.78), vec3(0.85, 0.70, 0.36), UV.y);
	ALBEDO = col * (1.4 + dots * 0.9);
	ALPHA = (line * 0.35 + dots * 0.55) * strength;
}
"""

var origin := Vector3.ZERO
var look_offset := Vector3.ZERO
var _ci: String = ""
var _dust: CPUParticles3D
var _rays: Array[Node3D] = []
var _search: Array[SpotLight3D] = []
var _spin := 0.0
var _holo: MeshInstance3D
var _led: MeshInstance3D
var _led_mat: StandardMaterial3D


func setup(id: String, _seq: Dictionary) -> void:
	_ci = id
	process_mode = Node.PROCESS_MODE_ALWAYS
	origin = Vector3.ZERO
	position = Vector3.ZERO
	if id == "sovereign":
		origin = Vector3(0.0, 70.0, -340.0)
		position = origin
		_build_boardroom()
	elif id == "office":
		origin = Vector3(0.0, 70.0, -420.0)
		position = origin
		_build_office()
	elif id == "finale":
		origin = Vector3(-34.0, 0.0, 26.0)
		position = origin
		_build_finale()
	elif id == "meianoite":
		origin = Vector3(0.0, 130.0, -560.0)
		position = origin
		_build_midnight()
	elif id == "claudio_voice":
		_build_workshop_dust()
		_build_workshop_lights()
		_build_claudio_module()
	elif id == "escape":
		_build_searchlights()
		_build_street_shafts()
	else:
		_build_street_shafts()
	if id == "intro" or id == "montage":
		_build_workshop_dust()
		_build_workshop_lights()
	if id == "cable":
		_build_cable_lights()


func _process(delta: float) -> void:
	_spin += delta
	for i in _rays.size():
		var r := _rays[i]
		r.rotation.y = sin(_spin * 0.25 + float(i)) * 0.10
	if _holo:
		_holo.rotation.y = sin(_spin * 0.22) * 0.05
	for i in _search.size():
		var s := _search[i]
		s.rotation.y = sin(_spin * 0.55 + float(i) * 2.1) * 0.9
		s.rotation.x = -0.75 + sin(_spin * 0.35 + float(i)) * 0.12


func _additive(color: Color, strength: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = SHAFT_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strength", strength)
	return m


func _shaft(pos: Vector3, radius: float, height: float, color: Color, strength: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.25
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 20
	cm.rings = 2
	mi.mesh = cm
	mi.position = pos + Vector3(0, height * 0.5, 0)
	mi.material_override = _additive(color, strength)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_rays.append(mi)


func _build_street_shafts() -> void:
	# cone de sódio descendo dos postes da rua (barato, aditivo)
	for x in [-6.0, 6.0]:
		_shaft(Vector3(x, 0.1, -10.0), 1.5, 5.2, Color(1.0, 0.62, 0.28), 0.07)
	_shaft(Vector3(0.0, 0.1, 6.0), 1.8, 5.4, Color(1.0, 0.72, 0.36), 0.055)


## Luz de cinema na oficina: chave quente na cara do Leo e recorte frio por trás.
## É isto que faz o metal aparecer nos closes.
func _build_workshop_lights() -> void:
	var key := SpotLight3D.new()
	key.position = Vector3(1.4, 3.0, -1.4)
	key.look_at_from_position(Vector3(1.4, 3.0, -1.4), Vector3(-1.15, 1.25, -2.2), Vector3.UP)
	key.light_color = Color(1.0, 0.80, 0.58)
	key.light_energy = 7.5
	key.spot_range = 8.0
	key.spot_angle = 34.0
	key.shadow_enabled = true
	key.shadow_blur = 1.2
	add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.9, 2.4, -3.9)
	rim.light_color = Color(0.46, 0.66, 1.0)
	rim.light_energy = 4.2
	rim.omni_range = 4.5
	rim.shadow_enabled = false
	add_child(rim)


## Cena do cabo: sódio forte no cotovelo do fio e um azul frio no casco.
## Sem isto o fio e o Leo somem no escuro da rua.
func _build_cable_lights() -> void:
	var sodium := SpotLight3D.new()
	sodium.position = Vector3(-1.2, 13.0, -9.5)
	add_child(sodium)
	sodium.look_at(Vector3(0.0, 5.7, -6.0), Vector3.UP)
	sodium.light_color = Color(1.0, 0.68, 0.36)
	sodium.light_energy = 12.0
	sodium.spot_range = 28.0
	sodium.spot_angle = 24.0
	sodium.shadow_enabled = false
	add_child(sodium)
	var cool := OmniLight3D.new()
	cool.position = Vector3(0.0, 5.9, -6.0)
	cool.light_color = Color(0.52, 0.72, 1.0)
	cool.light_energy = 3.2
	cool.omni_range = 7.0
	cool.shadow_enabled = false
	add_child(cool)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.0, 6.6, -11.5)
	fill.light_color = Color(1.0, 0.78, 0.52)
	fill.light_energy = 2.2
	fill.omni_range = 9.0
	fill.shadow_enabled = false
	add_child(fill)


func _build_workshop_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.name = "Dust"
	_dust.amount = 120 if GameState.quality != "baixo" else 40
	_dust.lifetime = 9.0
	_dust.preprocess = 6.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(4.0, 1.8, 3.0)
	_dust.position = Vector3(-0.8, 1.8, -2.4)
	_dust.direction = Vector3(0.2, 1.0, 0.1)
	_dust.spread = 40.0
	_dust.gravity = Vector3(0.02, 0.03, 0.0)
	_dust.initial_velocity_min = 0.01
	_dust.initial_velocity_max = 0.09
	_dust.scale_amount_min = 0.008
	_dust.scale_amount_max = 0.022
	_dust.color = Color(1.0, 0.88, 0.66, 0.55)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DUST_SHADER
	mat.shader = sh
	quad.material = mat
	_dust.mesh = quad
	_dust.emitting = true
	add_child(_dust)
	# faíscas da montagem (o gerenciador procura por este nome)
	var sparks := CPUParticles3D.new()
	sparks.name = "BenchSparks"
	sparks.amount = 42
	sparks.lifetime = 0.6
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 60.0
	sparks.initial_velocity_min = 1.4
	sparks.initial_velocity_max = 3.6
	sparks.gravity = Vector3(0, -9.0, 0)
	sparks.scale_amount_min = 0.02
	sparks.scale_amount_max = 0.05
	sparks.color = Color(1.0, 0.76, 0.28)
	sparks.position = Vector3(0.2, 1.05, -3.2)
	sparks.emitting = false
	add_child(sparks)


func _build_searchlights() -> void:
	for i in 3:
		var l := SpotLight3D.new()
		l.position = Vector3(-10.0 + i * 10.0, 16.0, -18.0 - i * 6.0)
		l.light_color = Color(0.72, 0.82, 1.0)
		l.light_energy = 6.0
		l.spot_range = 55.0
		l.spot_angle = 12.0
		l.shadow_enabled = false
		add_child(l)
		_search.append(l)


# ------------------------------------------------------------------ Sovereign

func _mat(color: Color, metallic: float, rough: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.metallic = metallic
	m.roughness = rough
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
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
	var host: Node3D = parent if parent != null else self
	host.add_child(mi)
	return mi


func _build_boardroom() -> void:
	var floor_mat := _mat(Color(0.026, 0.030, 0.036), 0.45, 0.24)
	_box(Vector3(20, 0.2, 16), Vector3(0, -0.1, 0), floor_mat)

	# sala fechada, com uma abertura retangular para a janela (z = -6)
	var wall := _mat(Color(0.022, 0.026, 0.032), 0.05, 0.85)
	var wz := -6.0
	_box(Vector3(20, 0.9, 0.3), Vector3(0, 4.0, wz), wall)            # testa acima da janela
	_box(Vector3(20, 1.0, 0.3), Vector3(0, 0.5, wz), wall)            # peitoril
	_box(Vector3(6.2, 3.4, 0.3), Vector3(-7.0, 2.2, wz), wall)       # lateral esq.
	_box(Vector3(6.2, 3.4, 0.3), Vector3(7.0, 2.2, wz), wall)        # lateral dir.
	_box(Vector3(0.3, 4.4, 16), Vector3(-10, 2.2, 0), wall)
	_box(Vector3(0.3, 4.4, 16), Vector3(10, 2.2, 0), wall)
	_box(Vector3(20, 0.3, 16), Vector3(0, 4.3, 0), wall)
	_box(Vector3(20, 4.4, 0.3), Vector3(0, 2.2, 8.0), wall)

	# montantes da janela (abertura de 7,8 m entre z=-6)
	var frame := _mat(Color(0.09, 0.10, 0.12), 0.8, 0.4)
	for x in [-2.6, 0.0, 2.6]:
		_box(Vector3(0.09, 2.55, 0.14), Vector3(x, 2.28, -5.98), frame)
	_box(Vector3(7.9, 0.09, 0.14), Vector3(0, 3.54, -5.98), frame)
	_box(Vector3(7.9, 0.09, 0.14), Vector3(0, 1.02, -5.98), frame)

	# cidade lá fora: janelas acesas soltas no escuro (profundidade real)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# halo de cidade: chapa distante + janelas densas na frente dela
	var halo := MeshInstance3D.new()
	var hp := PlaneMesh.new()
	hp.size = Vector2(30.0, 14.0)
	halo.mesh = hp
	halo.position = Vector3(0, 3.0, -14.0)
	var hm2 := StandardMaterial3D.new()
	hm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm2.albedo_color = Color(0.10, 0.14, 0.22)
	hm2.emission_enabled = true
	hm2.emission = Color(0.13, 0.19, 0.30)
	hm2.emission_energy_multiplier = 0.9
	halo.material_override = hm2
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	for i in 90:
		var bx := rng.randf_range(-9.0, 9.0)
		var by := rng.randf_range(-1.0, 7.5)
		var bz := rng.randf_range(-12.5, -9.0)
		var w := rng.randf_range(0.18, 0.55)
		var h := rng.randf_range(0.12, 0.35)
		var win := _box(Vector3(w, h, 0.05), Vector3(bx, by, bz), _mat(Color(1.0, 0.86, 0.60), 0.0, 0.6))
		var wm := win.material_override as StandardMaterial3D
		if rng.randf() < 0.25:
			wm.albedo_color = Color(0.55, 0.72, 1.0)
		wm.emission_enabled = true
		wm.emission = wm.albedo_color
		wm.emission_energy_multiplier = 0.9
		wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# mesa do conselho
	_box(Vector3(5.6, 0.14, 2.0), Vector3(0, 0.92, -1.6), _mat(Color(0.030, 0.034, 0.042), 0.7, 0.20))
	_box(Vector3(0.45, 0.9, 0.45), Vector3(-2.0, 0.45, -1.6), frame)
	_box(Vector3(0.45, 0.9, 0.45), Vector3(2.0, 0.45, -1.6), frame)

	# mapa holográfico pequeno e discreto, sobre a mesa
	_holo = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 0.8)
	_holo.mesh = pm
	_holo.position = Vector3(0, 1.01, -1.6)
	_holo.rotation_degrees.x = -90.0
	var hm := ShaderMaterial.new()
	var hsh := Shader.new()
	hsh.code = HOLO_SHADER
	hm.shader = hsh
	hm.set_shader_parameter("strength", 0.28)
	_holo.material_override = hm
	_holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_holo)

	# silhuetas dos executivos contra a luz da janela
	for i in 3:
		var x := -1.7 + i * 1.7
		var fig := Node3D.new()
		fig.position = Vector3(x, 0, -3.0)
		fig.rotation_degrees.y = 180.0
		fig.scale = Vector3(1.15, 1.15, 1.15)
		add_child(fig)
		var suit := _mat(Color(0.020, 0.024, 0.030), 0.15, 0.55)
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.27
		cm.height = 1.55
		body.mesh = cm
		body.position = Vector3(0, 0.98, 0.0)
		body.material_override = suit
		fig.add_child(body)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.32
		head.mesh = sm
		head.position = Vector3(0, 1.80, 0)
		head.material_override = suit
		fig.add_child(head)
		# brilho do visor holográfico do executivo do meio
		if i == 1:
			var eye := MeshInstance3D.new()
			var em := SphereMesh.new()
			em.radius = 0.035
			em.height = 0.07
			eye.mesh = em
			eye.position = Vector3(0, 1.92, -0.14)
			var eye_mat := _mat(Color(0.55, 0.85, 1.0), 0.1, 0.2)
			eye_mat.emission_enabled = true
			eye_mat.emission = Color(0.55, 0.85, 1.0)
			eye_mat.emission_energy_multiplier = 6.0
			eye.material_override = eye_mat
			fig.add_child(eye)

	# luz de fundo (janela) e recortes
	var back := OmniLight3D.new()
	back.position = Vector3(0, 2.6, -5.6)
	back.light_color = Color(0.50, 0.68, 1.0)
	back.light_energy = 4.0
	back.omni_range = 12.0
	back.shadow_enabled = false
	add_child(back)
	for x in [-4.8, 4.8]:
		var rim := OmniLight3D.new()
		rim.position = Vector3(x, 2.2, 2.2)
		rim.light_color = Color(1.0, 0.58, 0.26)
		rim.light_energy = 1.8
		rim.omni_range = 9.0
		rim.shadow_enabled = false
		add_child(rim)
	var key := SpotLight3D.new()
	key.position = Vector3(0, 3.9, 3.2)
	key.rotation_degrees = Vector3(-70, 0, 0)
	key.light_color = Color(0.78, 0.86, 1.0)
	key.light_energy = 4.5
	key.spot_range = 12.0
	key.spot_angle = 44.0
	key.shadow_enabled = true
	add_child(key)
	# recorte forte atrás de cada executivo: é o que desenha a silhueta
	for x in [-1.7, 0.0, 1.7]:
		var rim2 := OmniLight3D.new()
		rim2.position = Vector3(x, 2.0, -4.6)
		rim2.light_color = Color(0.60, 0.78, 1.0)
		rim2.light_energy = 3.0
		rim2.omni_range = 2.6
		rim2.shadow_enabled = false
		add_child(rim2)
	# luz baixa quente: sobe pelos executivos e mostra o queixo e os ombros
	var up := OmniLight3D.new()
	up.position = Vector3(0, 0.30, -2.6)
	up.light_color = Color(1.0, 0.66, 0.36)
	up.light_energy = 1.1
	up.omni_range = 5.0
	up.shadow_enabled = false
	add_child(up)

	# (a fumaça em quads grandes aparecia como blocos na câmera: fora.)


# ------------------------------------------------------- M05: voz do CLÁUDIO

func _build_claudio_module() -> void:
	# o módulo de voz na bancada: LED âmbar que vira branco quando o limitador sai
	var shell := _box(Vector3(0.26, 0.16, 0.14), Vector3(0.0, 1.16, -3.36), _mat(Color(0.10, 0.11, 0.13), 0.85, 0.32))
	shell.rotation_degrees.y = 8.0
	_led_mat = _mat(Color(0.95, 0.62, 0.18), 0.1, 0.25)
	_led_mat.emission_enabled = true
	_led_mat.emission = Color(1.0, 0.58, 0.16)
	_led_mat.emission_energy_multiplier = 5.0
	_led = _box(Vector3(0.035, 0.035, 0.035), Vector3(0.095, 1.19, -3.29), _led_mat)
	# três parafusos na tampa
	for x in [-0.075, 0.0, 0.075]:
		_box(Vector3(0.018, 0.018, 0.012), Vector3(x, 1.135, -3.285), _mat(Color(0.62, 0.63, 0.65), 0.95, 0.28))
	# parafusadeira apoiada ao lado
	_box(Vector3(0.05, 0.05, 0.20), Vector3(0.24, 1.09, -3.30), _mat(Color(0.20, 0.21, 0.22), 0.7, 0.45))
	var key := SpotLight3D.new()
	key.position = Vector3(0.55, 1.85, -2.75)
	add_child(key)
	key.look_at(Vector3(0.0, 1.16, -3.36), Vector3.UP)
	key.light_color = Color(1.0, 0.82, 0.60)
	key.light_energy = 9.0
	key.spot_range = 3.2
	key.spot_angle = 30.0
	key.shadow_enabled = true
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.55, 1.35, -2.95)
	fill.light_color = Color(0.52, 0.74, 1.0)
	fill.light_energy = 1.6
	fill.omni_range = 2.4
	add_child(fill)


func set_led(white: bool) -> void:
	if _led_mat == null:
		return
	_led_mat.emission = Color(0.90, 0.96, 1.0) if white else Color(1.0, 0.58, 0.16)
	_led_mat.albedo_color = Color(0.90, 0.96, 1.0) if white else Color(0.95, 0.62, 0.18)
	_led_mat.emission_energy_multiplier = 7.0 if white else 5.0


# ------------------------------------------------------- M06: sala do homem

func _build_office() -> void:
	var floor_mat := _mat(Color(0.115, 0.120, 0.135), 0.45, 0.24)
	_box(Vector3(12, 0.2, 11), Vector3(0, -0.1, 0), floor_mat)
	var wall := _mat(Color(0.125, 0.135, 0.150), 0.06, 0.8)
	_box(Vector3(12, 0.3, 0.3), Vector3(0, 4.0, -4.2), wall)
	_box(Vector3(12, 4.2, 0.3), Vector3(0, 2.1, 4.2), wall)
	_box(Vector3(0.3, 4.2, 11), Vector3(-6, 2.1, 0), wall)
	_box(Vector3(0.3, 4.2, 11), Vector3(6, 2.1, 0), wall)
	_box(Vector3(12, 0.3, 11), Vector3(0, 4.2, 0), wall)
	# janela de chão a teto do lado esquerdo, com a cidade acesa
	var city := PlaneMesh.new()
	city.size = Vector2(9.0, 4.0)
	var cmi := MeshInstance3D.new()
	cmi.mesh = city
	cmi.position = Vector3(-5.82, 2.0, 0)
	cmi.rotation_degrees.y = 90.0
	var city_mat := _mat(Color(0.10, 0.13, 0.20), 0.0, 0.6)
	city_mat.emission_enabled = true
	city_mat.emission = Color(0.16, 0.22, 0.34)
	city_mat.emission_energy_multiplier = 1.2
	city_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmi.material_override = city_mat
	add_child(cmi)

	# mesa de canto, cadeira alta, xícara
	_box(Vector3(3.0, 0.10, 1.4), Vector3(0, 0.82, -1.5), _mat(Color(0.085, 0.090, 0.100), 0.75, 0.18))
	_box(Vector3(0.10, 0.82, 0.10), Vector3(-1.3, 0.41, -1.0), _mat(Color(0.14, 0.15, 0.16), 0.8, 0.35))
	_box(Vector3(0.10, 0.82, 0.10), Vector3(1.3, 0.41, -1.0), _mat(Color(0.14, 0.15, 0.16), 0.8, 0.35))
	_box(Vector3(0.9, 0.12, 0.9), Vector3(0, 0.55, -2.4), _mat(Color(0.12, 0.13, 0.14), 0.6, 0.4))
	_box(Vector3(0.9, 1.2, 0.12), Vector3(0, 1.2, -2.85), _mat(Color(0.12, 0.13, 0.14), 0.6, 0.4))

	# ele sentado: ombros, cabeça e a xícara na mão
	var boss := Node3D.new()
	boss.position = Vector3(0, 0.0, -2.45)
	add_child(boss)
	var suit := _mat(Color(0.045, 0.050, 0.060), 0.2, 0.55)
	var torso := MeshInstance3D.new()
	var cm2 := CapsuleMesh.new()
	cm2.radius = 0.30
	cm2.height = 1.05
	torso.mesh = cm2
	torso.position = Vector3(0, 1.05, 0)
	torso.material_override = suit
	boss.add_child(torso)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.155
	sm.height = 0.33
	head.mesh = sm
	head.position = Vector3(0, 1.78, 0.02)
	head.material_override = _mat(Color(0.26, 0.25, 0.24), 0.1, 0.55)
	boss.add_child(head)
	var cup := MeshInstance3D.new()
	var cum := CylinderMesh.new()
	cum.top_radius = 0.055
	cum.bottom_radius = 0.045
	cum.height = 0.10
	cup.mesh = cum
	cup.position = Vector3(0.22, 1.28, 0.22)
	cup.material_override = _mat(Color(0.80, 0.80, 0.78), 0.0, 0.35)
	boss.add_child(cup)

	# a pele holográfica falhando no rosto: o efeito do que a foto mostrou
	var face := MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(0.40, 0.50)
	face.mesh = fm
	face.position = Vector3(0, 1.74, 0.17)
	var fmat := ShaderMaterial.new()
	var fsh := Shader.new()
	fsh.code = HOLO_SHADER
	fmat.shader = fsh
	fmat.set_shader_parameter("strength", 0.30)
	face.material_override = fmat
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boss.add_child(face)

	# luz: cidade fria pela janela, sódio quente na nuca, recorte no vidro
	var win := OmniLight3D.new()
	win.position = Vector3(-4.6, 2.4, 0.0)
	win.light_color = Color(0.50, 0.65, 1.0)
	win.light_energy = 22.0
	win.omni_range = 16.0
	win.shadow_enabled = true
	add_child(win)
	var rim := OmniLight3D.new()
	rim.position = Vector3(1.4, 2.2, -3.4)
	rim.light_color = Color(1.0, 0.58, 0.26)
	rim.light_energy = 7.0
	rim.omni_range = 5.0
	add_child(rim)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.9, 1.9, 1.6)
	fill.light_color = Color(0.62, 0.72, 0.92)
	fill.light_energy = 5.0
	fill.omni_range = 8.0
	add_child(fill)
	# rebatida do teto: sem ela o terno preto do homem vira buraco na tela
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(0.0, 3.6, 0.4)
	bounce.light_color = Color(0.92, 0.88, 0.82)
	bounce.light_energy = 6.5
	bounce.omni_range = 11.0
	add_child(bounce)
	var desk_lamp := SpotLight3D.new()
	desk_lamp.position = Vector3(1.0, 1.5, -1.3)
	desk_lamp.rotation_degrees = Vector3(-62, 0, 18)
	desk_lamp.light_color = Color(1.0, 0.74, 0.42)
	desk_lamp.light_energy = 8.0
	desk_lamp.spot_range = 4.0
	desk_lamp.spot_angle = 34.0
	add_child(desk_lamp)


# --------------------------------------------------- M10: o fecho do capítulo

func _build_finale() -> void:
	var asphalt := _mat(Color(0.045, 0.046, 0.050), 0.1, 0.85)
	_box(Vector3(70, 0.4, 70), Vector3(0, -0.2, 0), asphalt)
	var stone := _mat(Color(0.20, 0.20, 0.21), 0.15, 0.62)
	var dark_stone := _mat(Color(0.055, 0.055, 0.062), 0.3, 0.55)
	var gold := _mat(Color(0.62, 0.46, 0.16), 0.92, 0.30)
	# escadaria e fachada do banco
	_box(Vector3(22, 0.30, 2.6), Vector3(0, 0.30, 9.4), stone)
	_box(Vector3(22, 0.30, 2.2), Vector3(0, 0.60, 7.6), stone)
	_box(Vector3(30, 15.0, 1.0), Vector3(0, 7.5, 12.0), dark_stone)
	_box(Vector3(20, 0.5, 3.0), Vector3(0, 5.2, 10.2), _mat(Color(0.26, 0.27, 0.29), 0.85, 0.32))
	for x in [-11.0, -6.6, 6.6, 11.0]:
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36
		cm.bottom_radius = 0.42
		cm.height = 9.0
		cm.radial_segments = 16
		col.mesh = cm
		col.position = Vector3(x, 5.6, 11.2)
		col.material_override = stone
		add_child(col)
		_box(Vector3(1.1, 0.4, 1.1), Vector3(x, 10.3, 11.2), gold)
	# portas de vidro apagadas
	var glass := _mat(Color(0.10, 0.10, 0.13), 0.6, 0.12)
	for x in [-2.2, 0.0, 2.2]:
		_box(Vector3(0.08, 3.6, 2.0), Vector3(x, 2.2, 11.4), glass)
	var bank_sign := Label3D.new()
	bank_sign.text = "BANCO CIFRÃO"
	bank_sign.font_size = 96
	bank_sign.pixel_size = 0.012
	bank_sign.modulate = Color(0.72, 0.64, 0.48)
	bank_sign.position = Vector3(0, 7.6, 11.4)
	add_child(bank_sign)

	# ele no alto da escadaria: exoesqueleto roxo e dourado fumando
	var boss := Node3D.new()
	boss.position = Vector3(0, 0.62, 10.2)
	boss.rotation_degrees.y = 180.0
	add_child(boss)
	var purple := _mat(Color(0.20, 0.055, 0.30), 0.72, 0.34)
	var plate := _mat(Color(0.32, 0.10, 0.46), 0.62, 0.30)
	var vgold := _mat(Color(0.86, 0.60, 0.16), 0.94, 0.22)
	for side in [1.0, -1.0]:
		_box(Vector3(0.30, 0.92, 0.34), Vector3(0.24 * side, 0.50, 0), purple, boss)
		_box(Vector3(0.34, 0.22, 0.46), Vector3(0.24 * side, 0.09, -0.02), vgold, boss)
		_box(Vector3(0.30, 0.26, 0.44), Vector3(0.52 * side, 1.68, 0), purple, boss)
		_box(Vector3(0.34, 0.06, 0.46), Vector3(0.52 * side, 1.82, 0), vgold, boss)
	_box(Vector3(0.92, 0.72, 0.54), Vector3(0, 1.42, 0), plate, boss)
	_box(Vector3(0.70, 0.16, 0.58), Vector3(0, 1.74, 0), vgold, boss)
	_box(Vector3(0.26, 0.26, 0.08), Vector3(0, 1.46, -0.29), _emissive(Color(0.62, 0.20, 1.0), 3.4), boss)
	var vhead := MeshInstance3D.new()
	var vsm := SphereMesh.new()
	vsm.radius = 0.20
	vsm.height = 0.40
	vhead.mesh = vsm
	vhead.position = Vector3(0, 2.04, 0)
	vhead.material_override = plate
	boss.add_child(vhead)
	_box(Vector3(0.10, 0.16, 0.42), Vector3(0, 2.20, 0), vgold, boss)
	_box(Vector3(0.24, 0.07, 0.06), Vector3(0, 2.06, -0.18), _emissive(Color(1.0, 0.78, 0.30), 3.0), boss)
	# machado fincado no degrau ao lado
	var axe := Node3D.new()
	axe.position = Vector3(1.5, 0.75, 10.6)
	axe.rotation_degrees = Vector3(0, 0, -22)
	add_child(axe)
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.045
	hm.bottom_radius = 0.05
	hm.height = 1.7
	handle.mesh = hm
	handle.position = Vector3(0, 0.5, 0)
	handle.material_override = _mat(Color(0.14, 0.09, 0.06), 0.25, 0.72)
	axe.add_child(handle)
	_box(Vector3(0.09, 0.62, 0.76), Vector3(0, 1.20, -0.30), plate, axe)
	_box(Vector3(0.05, 0.66, 0.12), Vector3(0, 1.20, -0.66), _emissive(Color(1.0, 0.74, 0.26), 2.0), axe)

	# entulho: pedaços de exoesqueleto pelo chão
	for i in 9:
		var d := _box(Vector3(randf_range(0.18, 0.6), 0.1, randf_range(0.16, 0.5)),
			Vector3(randf_range(-6.0, 6.0), 0.06, randf_range(0.5, 8.0)),
			plate if i % 2 == 0 else vgold)
		d.rotation_degrees = Vector3(0, randf_range(0, 360), randf_range(-8, 8))

	# fumaça subindo do exoesqueleto
	var smoke := CPUParticles3D.new()
	smoke.amount = 34
	smoke.lifetime = 6.0
	smoke.preprocess = 3.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.35
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 18.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 1.1
	smoke.gravity = Vector3(0.05, 0.08, 0)
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.8
	smoke.color = Color(0.30, 0.28, 0.34, 0.16)
	smoke.position = Vector3(0, 2.1, 10.2)
	add_child(smoke)

	# a costura, agora quase fechada: linha fina e um clarão no asfalto
	var seam := _box(Vector3(0.9, 180.0, 0.9), Vector3(0, 90.0, -52.0), _mat(Color(0.92, 0.94, 1.0), 0.0, 0.3))
	var sm := seam.material_override as StandardMaterial3D
	if sm:
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.emission_enabled = true
		sm.emission = Color(0.88, 0.92, 1.0)
		sm.emission_energy_multiplier = 3.0
	for w in [6.0, 16.0]:
		var halo := _box(Vector3(w, 180.0, 0.06), Vector3(0, 90.0, -51.9), _additive(Color(0.84, 0.90, 1.0), 0.10))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# marca de calor no asfalto onde a linha se fechou
	var scorch := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 46.0)
	scorch.mesh = pm
	scorch.position = Vector3(0, 0.02, -18.0)
	var scorch_mat := _mat(Color(0.16, 0.13, 0.12), 0.0, 0.9)
	scorch_mat.emission_enabled = true
	scorch_mat.emission = Color(0.42, 0.16, 0.06)
	scorch_mat.emission_energy_multiplier = 0.9
	scorch.material_override = scorch_mat
	add_child(scorch)

	# amanhecer: clarão laranja no horizonte da cidade, ainda baixo
	var dawn := MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2(240, 26)
	dawn.mesh = dm
	dawn.position = Vector3(0, 9.0, -120.0)
	var dmat := _additive(Color(1.0, 0.52, 0.22), 0.5)
	dawn.material_override = dmat
	dawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dawn)
	var skyline := _mat(Color(0.028, 0.026, 0.034), 0.1, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1010
	for i in 22:
		var x := rng.randf_range(-90.0, 90.0)
		var h := rng.randf_range(8.0, 34.0)
		_box(Vector3(rng.randf_range(6.0, 16.0), h, rng.randf_range(6.0, 14.0)), Vector3(x, h * 0.5, -125.0), skyline)

	# luz: sódio do fogo ao lado, frio da costura atrás, amanhecer na frente
	var fire := OmniLight3D.new()
	fire.position = Vector3(-5.5, 2.0, 4.0)
	fire.light_color = Color(1.0, 0.52, 0.20)
	fire.light_energy = 6.0
	fire.omni_range = 16.0
	add_child(fire)
	var seam_light := OmniLight3D.new()
	seam_light.position = Vector3(0, 16.0, 4.0)
	seam_light.light_color = Color(0.72, 0.82, 1.0)
	seam_light.light_energy = 4.0
	seam_light.omni_range = 40.0
	add_child(seam_light)
	var key := SpotLight3D.new()
	add_child(key)
	key.position = Vector3(3.0, 5.0, 1.0)
	key.look_at(Vector3(0.0, 1.0, 5.5), Vector3.UP)
	key.light_color = Color(1.0, 0.80, 0.60)
	key.light_energy = 7.0
	key.spot_range = 18.0
	key.spot_angle = 40.0
	key.shadow_enabled = true
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.0, 2.4, 10.4)
	rim.light_color = Color(0.74, 0.62, 1.0)
	rim.light_energy = 3.0
	rim.omni_range = 6.0
	add_child(rim)


# --------------------------------------------------- M09: a linha da meia-noite

func _build_midnight() -> void:
	# cidade lá embaixo: massa escura e janelas acesas, sem geometria pesada
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var mass := _mat(Color(0.016, 0.019, 0.026), 0.1, 0.9)
	for i in 26:
		var x := rng.randf_range(-70.0, 70.0)
		var z := rng.randf_range(-60.0, 60.0)
		var h := rng.randf_range(10.0, 46.0)
		var w := rng.randf_range(6.0, 14.0)
		var d := rng.randf_range(6.0, 14.0)
		_box(Vector3(w, h, d), Vector3(x, -60.0 + h * 0.5, z), mass)
		# janelas: pequenos quads emissivos na face virada para a câmera
		var windows := int(rng.randf_range(2.0, 6.0))
		for w2 in windows:
			var wx := x + rng.randf_range(-w * 0.35, w * 0.35)
			var wy := -60.0 + rng.randf_range(0.2, 0.9) * h
			var lit := _box(Vector3(0.35, 0.5, 0.06), Vector3(wx, wy, z + d * 0.5 + 0.04), _mat(Color(1.0, 0.84, 0.56), 0.0, 0.5))
			var lm := lit.material_override as StandardMaterial3D
			if lm:
				lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				lm.emission_enabled = true
				lm.emission = lm.albedo_color
				lm.emission_energy_multiplier = 1.1

	# a linha branca: trezentos metros de costura aberta no céu
	var seam := _box(Vector3(2.2, 300.0, 2.2), Vector3(0, 150.0, -6.0), _mat(Color(0.96, 0.97, 1.0), 0.0, 0.3))
	var sm := seam.material_override as StandardMaterial3D
	if sm:
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.emission_enabled = true
		sm.emission = Color(0.94, 0.96, 1.0)
		sm.emission_energy_multiplier = 8.0
	# halo: dois planos aditivos em volta da linha
	for w in [7.0, 18.0]:
		var halo := _box(Vector3(w, 300.0, 0.08), Vector3(0, 150.0, -5.9), _additive(Color(0.86, 0.92, 1.0), 0.16))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spill := OmniLight3D.new()
	spill.position = Vector3(0, 60.0, -6.0)
	spill.light_color = Color(0.82, 0.90, 1.0)
	spill.light_energy = 9.0
	spill.omni_range = 130.0
	add_child(spill)
	# clarão baixo: a cidade inteira olhando para cima
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, -40.0, -20.0)
	glow.light_color = Color(0.55, 0.68, 1.0)
	glow.light_energy = 6.0
	glow.omni_range = 160.0
	add_child(glow)
	# nuvem baixa atravessando a linha, para dar escala
	var haze := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	haze.mesh = plane
	haze.position = Vector3(0, 34.0, -6.0)
	var hm := ShaderMaterial.new()
	var hs := Shader.new()
	hs.code = DUST_SHADER
	hm.shader = hs
	hm.set_shader_parameter("tint", Color(0.62, 0.72, 0.92, 1.0))
	haze.material_override = hm
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haze)


func set_dust(on: bool) -> void:
	if _dust:
		_dust.emitting = on


func set_godrays(on: bool) -> void:
	for r in _rays:
		r.visible = on
