extends Node3D
## Doca Seca — pátio 4. Contêineres, refletores de sódio, subestação velha e a
## plataforma onde o homem desce do comboio. A M06 acontece aqui: cortar o
## disjuntor derruba a pele holográfica dele por seis segundos.

const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float strength = 1.0;
uniform vec3 tint_a : source_color = vec3(0.16, 0.55, 0.78);
uniform vec3 tint_b : source_color = vec3(0.85, 0.70, 0.36);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 g = abs(fract(UV * vec2(22.0, 30.0) + vec2(0.0, TIME * 0.35)) - 0.5);
	float line = smoothstep(0.40, 0.5, max(g.x, g.y));
	float dots = step(0.70, hash(floor(UV * vec2(60.0, 90.0)) + floor(TIME * 12.0)));
	vec3 col = mix(tint_a, tint_b, UV.y);
	ALBEDO = col * (1.3 + dots * 1.1);
	ALPHA = (line * 0.30 + dots * 0.55) * strength;
}
"""

const ORIGIN := Vector3(46.0, 0.0, -58.0)

var breaker_cut := false
var hologram_off := 0.0
var _holo: MeshInstance3D
var _holo_light: OmniLight3D
var _breaker_led: MeshInstance3D
var _flood: Array[OmniLight3D] = []
var _flicker := 0.0
var _boss: Node3D


func _ready() -> void:
	position = ORIGIN
	_build()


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


func _build() -> void:
	var concrete := _mat(Color(0.20, 0.195, 0.185), 0.0, 0.9)
	var steel := _mat(Color(0.24, 0.25, 0.26), 0.8, 0.42)
	var rust := _mat(Color(0.30, 0.20, 0.14), 0.35, 0.85)

	# laje do pátio, mais alta que o asfalto
	_box(Vector3(30, 0.3, 24), Vector3(0, 0.15, 0), concrete)

	# cerca de tela nas laterais e no fundo
	for i in 7:
		_box(Vector3(0.12, 3.0, 0.12), Vector3(-14.0, 1.5, -11.0 + i * 3.6), steel)
		_box(Vector3(0.12, 3.0, 0.12), Vector3(14.0, 1.5, -11.0 + i * 3.6), steel)
	for i in 8:
		_box(Vector3(0.12, 3.0, 0.12), Vector3(-13.0 + i * 3.7, 1.5, -12.0), steel)
	_box(Vector3(28.0, 0.06, 0.06), Vector3(0, 2.9, -12.0), steel, false)
	_box(Vector3(0.06, 0.06, 22.0), Vector3(-14.0, 2.9, 0), steel, false)
	_box(Vector3(0.06, 0.06, 22.0), Vector3(14.0, 2.9, 0), steel, false)

	# contêineres empilhados: massa que dá escala ao pátio
	var colors := [Color(0.34, 0.16, 0.13), Color(0.16, 0.24, 0.28), Color(0.28, 0.26, 0.16)]
	for i in 3:
		var c := _mat(colors[i], 0.5, 0.7)
		_box(Vector3(6.0, 2.6, 2.4), Vector3(-9.0 + i * 0.0, 1.3 + i * 2.6, -8.0), c)
	_box(Vector3(6.0, 2.6, 2.4), Vector3(9.5, 1.3, -8.5), _mat(colors[1], 0.5, 0.7))
	_box(Vector3(6.0, 2.6, 2.4), Vector3(9.5, 3.9, -8.5), _mat(colors[2], 0.5, 0.7))

	# carreta do comboio, faróis acesos
	_box(Vector3(2.4, 2.4, 7.0), Vector3(-6.0, 1.4, 4.0), _mat(Color(0.06, 0.065, 0.075), 0.6, 0.45))
	_box(Vector3(2.2, 1.6, 2.2), Vector3(-6.0, 1.0, 8.4), _mat(Color(0.05, 0.055, 0.06), 0.7, 0.4))
	for x in [-0.8, 0.8]:
		var head := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.16, 0.08)
		head.mesh = bm
		head.material_override = _emissive(Color(1.0, 0.92, 0.78), 4.0)
		head.position = Vector3(-6.0 + x, 0.9, 9.55)
		add_child(head)
	_omni(Vector3(-6.0, 1.0, 10.4), Color(1.0, 0.90, 0.72), 2.6, 9.0)

	# refletores nos postes: sódio forte, é o que ilumina o pátio
	for p in [Vector3(-11.0, 0.0, 2.0), Vector3(11.0, 0.0, 2.0), Vector3(0.0, 0.0, -10.0)]:
		_box(Vector3(0.22, 7.0, 0.22), p + Vector3(0, 3.5, 0), steel)
		var lamp := _box(Vector3(0.9, 0.4, 0.5), p + Vector3(0, 7.0, 0), _emissive(Color(1.0, 0.78, 0.46), 5.0), false)
		lamp.rotation_degrees.x = 22.0
		var l := _omni(p + Vector3(0, 6.6, 0.4), Color(1.0, 0.74, 0.42), 5.2, 20.0, true)
		_flood.append(l)

	# subestação velha: caixa de disjuntor no canto, com LED verde
	_box(Vector3(1.4, 2.0, 0.8), Vector3(6.0, 1.0, 6.0), _mat(Color(0.22, 0.23, 0.22), 0.6, 0.6))
	_box(Vector3(1.5, 0.12, 0.9), Vector3(6.0, 2.06, 6.0), steel, false)
	_breaker_led = MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.07
	lm.height = 0.14
	_breaker_led.mesh = lm
	_breaker_led.material_override = _emissive(Color(0.30, 1.0, 0.45), 5.0)
	_breaker_led.position = Vector3(6.0, 1.55, 5.58)
	add_child(_breaker_led)
	# transformador e fios descendo do poste
	_box(Vector3(1.6, 1.8, 1.2), Vector3(8.4, 0.9, 6.0), _mat(Color(0.26, 0.27, 0.26), 0.7, 0.5))
	for i in 3:
		var wire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.03
		cm.height = 5.0
		cm.radial_segments = 5
		wire.mesh = cm
		wire.material_override = _mat(Color(0.05, 0.05, 0.06), 0.4, 0.6)
		wire.position = Vector3(6.6 + i * 0.5, 3.6, 5.9)
		wire.rotation_degrees.z = 8.0 * (i - 1)
		add_child(wire)

	# plataforma do homem: piso elevado, holofote frio e a figura
	_box(Vector3(5.0, 0.4, 4.0), Vector3(-6.0, 0.2, -6.0), _mat(Color(0.10, 0.105, 0.11), 0.5, 0.5))
	_boss = Node3D.new()
	_boss.position = Vector3(-6.0, 0.4, -6.0)
	add_child(_boss)
	var suit := _mat(Color(0.045, 0.05, 0.058), 0.35, 0.45)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.30
	cap.height = 1.62
	body.mesh = cap
	body.position = Vector3(0, 0.95, 0)
	body.material_override = suit
	_boss.add_child(body)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.17
	sm.height = 0.36
	head.mesh = sm
	head.position = Vector3(0, 1.86, 0)
	head.material_override = suit
	_boss.add_child(head)
	# a pele holográfica: uma casca aditiva em volta da figura
	_holo = MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.30
	hc.bottom_radius = 0.42
	hc.height = 2.1
	hc.radial_segments = 24
	_holo.mesh = hc
	_holo.position = Vector3(0, 1.05, 0)
	var hm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = HOLO_SHADER
	hm.shader = sh
	hm.set_shader_parameter("strength", 0.85)
	_holo.material_override = hm
	_holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boss.add_child(_holo)
	_holo_light = _omni(Vector3(-6.0, 2.2, -6.0), Color(0.42, 0.72, 1.0), 2.4, 6.0)
	# holofote frio de cima: recorta a figura contra o escuro
	var spot := SpotLight3D.new()
	spot.position = Vector3(-6.0, 8.0, -6.0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.light_color = Color(0.72, 0.84, 1.0)
	spot.light_energy = 6.0
	spot.spot_range = 14.0
	spot.spot_angle = 26.0
	spot.shadow_enabled = true
	add_child(spot)

	# marca da foto: anel no ar, na altura do visor
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.9
	torus.outer_radius = 2.2
	torus.rings = 48
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = _emissive(Color(0.35, 0.95, 0.55), 3.0)
	ring.position = Vector3(-6.0, 9.5, -6.0)
	ring.rotation_degrees.x = 90.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# poeira de cimento no ar
	var dust := CPUParticles3D.new()
	dust.amount = 70
	dust.lifetime = 9.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(13, 3, 10)
	dust.direction = Vector3(0.4, 0.2, 0.2)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.25
	dust.gravity = Vector3(0.01, -0.01, 0)
	dust.scale_amount_min = 0.02
	dust.scale_amount_max = 0.06
	dust.color = Color(1.0, 0.92, 0.78, 0.22)
	dust.position = Vector3(0, 3.0, 0)
	add_child(dust)


func breaker_distance(p: Vector3) -> float:
	return p.distance_to(global_position + Vector3(6.0, 1.4, 6.0))


func cut_breaker() -> void:
	if breaker_cut:
		return
	breaker_cut = true
	hologram_off = 6.0
	if _breaker_led:
		_breaker_led.material_override = _emissive(Color(0.35, 0.06, 0.05), 1.0)
	for l in _flood:
		l.light_energy = 0.15
	Audio.play("spark", -3.0, 0.7)
	Audio.play("impact", -8.0, 0.5)


func photo_distance(p: Vector3) -> float:
	return p.distance_to(global_position + Vector3(-6.0, 9.5, -6.0))


func tick(delta: float) -> void:
	_flicker += delta
	if hologram_off > 0.0:
		hologram_off = maxf(0.0, hologram_off - delta)
		if _holo:
			_holo.visible = hologram_off > 0.0
		if _holo_light:
			_holo_light.light_energy = 0.4 if hologram_off > 0.0 else 2.4
		if hologram_off <= 0.0 and breaker_cut:
			# a energia volta: refletores e pele holográfica de novo
			for l in _flood:
				l.light_energy = 5.2
			if _breaker_led:
				_breaker_led.material_override = _emissive(Color(0.30, 1.0, 0.45), 5.0)
	if _holo and hologram_off <= 0.0:
		_holo.visible = true
		_holo.rotation.y = sin(_flicker * 0.6) * 0.05


func reset() -> void:
	breaker_cut = false
	hologram_off = 0.0
	if _holo:
		_holo.visible = true
	for l in _flood:
		l.light_energy = 5.2
	if _breaker_led:
		_breaker_led.material_override = _emissive(Color(0.30, 1.0, 0.45), 5.0)
