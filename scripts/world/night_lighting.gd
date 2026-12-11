extends Node3D
## Noite de rua brasileira: postes com cone volumétrico falso (aditivo, roda no
## gl_compatibility), poças de luz no asfalto, poças d'água refletindo o poste,
## e a sombra de contato do Leo. Tudo em shader barato: sem SDF, sem blur.

const CONE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.68, 0.34, 1.0);
uniform float intensity = 0.34;
uniform float rim_power = 1.9;

varying float height_t;

void vertex() {
	height_t = clamp(-VERTEX.y / 6.3, 0.0, 1.0);
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), rim_power);
	float fall = smoothstep(0.0, 0.25, height_t) * (1.0 - smoothstep(0.75, 1.0, height_t));
	float flicker = 0.92 + 0.08 * sin(TIME * 3.1 + height_t * 6.0);
	ALBEDO = tint.rgb;
	ALPHA = intensity * fall * (0.35 + 0.65 * rim) * flicker;
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.30, 1.0);
uniform float intensity = 0.55;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float core = smoothstep(1.0, 0.0, d);
	float hot = smoothstep(0.45, 0.0, d);
	ALBEDO = tint.rgb * (core * core * 0.8 + hot * 0.6);
	ALPHA = intensity;
}
"""

const CONTACT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength = 0.55;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float g = 1.0 - smoothstep(0.18, 0.92, d);
	ALBEDO = vec3(0.01, 0.012, 0.016);
	ALPHA = g * strength;
}
"""

const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.80, 0.52, 1.0);
uniform float intensity = 0.60;

void vertex() {
	// billboard em shader: o quad sempre de frente para a câmera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float core = pow(max(0.0, 1.0 - d), 4.0);
	float wide = pow(max(0.0, 1.0 - d), 1.6) * 0.35;
	ALBEDO = tint.rgb;
	ALPHA = (core + wide) * intensity;
}
"""

const PUDDLE_TEXTURE_SIZE := 64

var lamps: Array[Vector3] = [
	Vector3(-5.2, 6.3, -12.0),
	Vector3(5.2, 6.3, -2.0),
	Vector3(-5.2, 6.3, 6.0),
	Vector3(5.2, 6.3, -20.0),
]

var puddles: Array[Vector3] = [
	Vector3(-1.2, 0.012, -9.0),
	Vector3(2.6, 0.012, -3.4),
	Vector3(-3.4, 0.012, 2.2),
	Vector3(1.4, 0.012, 7.4),
	Vector3(-0.4, 0.012, -15.0),
	Vector3(4.0, 0.012, 12.0),
]

var contact: MeshInstance3D
var _contact_mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	for p in lamps:
		_lamp(p)
	for p in puddles:
		_puddle(p)


func _cone_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = CONE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _pool_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = POOL_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _lamp(head: Vector3) -> void:
	# lâmpada: corpo emissivo + omni quente
	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.10
	bm.height = 0.20
	bulb.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.88, 0.62)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.82, 0.55)
	bmat.emission_energy_multiplier = 6.0
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material_override = bmat
	bulb.position = head
	add_child(bulb)

	# halo em volta da lâmpada: é o que estoura no olho de noite
	var halo := MeshInstance3D.new()
	var hm := QuadMesh.new()
	hm.size = Vector2(3.4, 3.4)
	halo.mesh = hm
	var hsh := Shader.new()
	hsh.code = HALO_SHADER
	var hmat := ShaderMaterial.new()
	hmat.shader = hsh
	hmat.set_shader_parameter("intensity", 0.55)
	halo.material_override = hmat
	halo.position = head
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

	var light := OmniLight3D.new()
	light.position = head + Vector3(0, -0.15, 0)
	light.light_color = Color(1.0, 0.78, 0.50)
	light.light_energy = 3.4
	light.omni_range = 15.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	add_child(light)

	# cone volumétrico falso
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 3.3
	cm.height = 6.3
	cm.radial_segments = 18
	cm.cap_top = false
	cm.cap_bottom = false
	cone.mesh = cm
	cone.position = head + Vector3(0, -3.15, 0)
	cone.material_override = _cone_material()
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)

	# poça de luz no chão
	var pool := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9.0, 9.0)
	pool.mesh = pm
	pool.position = Vector3(head.x, 0.02, head.z)
	pool.material_override = _pool_material()
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)


func _puddle(pos: Vector3) -> void:
	# água: albedo quase preto + rugosidade mínima = o poste vira um risco quente
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 1.05
	cm.height = 0.02
	cm.radial_segments = 20
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.025, 0.035)
	m.metallic = 1.0
	m.roughness = 0.07
	m.metallic_specular = 0.9
	m.rim_enabled = false
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Sombra de contato debaixo do Leo: multiplica o chão e some com a altura.
func attach_contact_shadow(player: Node3D) -> void:
	contact = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.45, 1.45)
	contact.mesh = pm
	var sh := Shader.new()
	sh.code = CONTACT_SHADER
	_contact_mat = ShaderMaterial.new()
	_contact_mat.shader = sh
	contact.material_override = _contact_mat
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	set_meta("follow", player)


func _process(delta: float) -> void:
	_t += delta
	if contact == null:
		return
	var body: Node3D = get_meta("follow") as Node3D
	if body == null or not is_instance_valid(body):
		return
	var p := body.global_position
	contact.global_position = Vector3(p.x, 0.015, p.z)
	var height := maxf(0.0, p.y - 0.3)
	var fade := clampf(1.0 - height / 7.0, 0.0, 1.0)
	var s := 1.0 + height * 0.08
	contact.scale = Vector3(s, 1.0, s)
	_contact_mat.set_shader_parameter("strength", 0.72 * fade)
	contact.visible = fade > 0.02
