extends MeshInstance3D
class_name ContactShadow
## Mancha escura no chão sob um personagem. Some e cresce quando ele sobe.
## Barata de propósito: um quad com shader aditivo invertido, sem luz extra.

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength = 0.62;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float g = 1.0 - smoothstep(0.16, 0.94, d);
	ALBEDO = vec3(0.008, 0.010, 0.014);
	ALPHA = g * strength;
}
"""

var target: Node3D
var size := 1.1
var ground_y := 0.03


## Chamar depois de add_child. O quad fica no pai do personagem (mundo).
func follow(character: Node3D, quad_size: float = 1.1, floor_y: float = 0.03) -> void:
	target = character
	size = quad_size
	ground_y = floor_y
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	mesh = pm
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	global_position = Vector3(target.global_position.x, ground_y, target.global_position.z)


func _process(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	var p := target.global_position
	var h := maxf(0.0, p.y - ground_y)
	global_position = Vector3(p.x, ground_y, p.z)
	# no alto a mancha some; no chão fica cheia
	var k := clampf(1.0 - h / 6.0, 0.0, 1.0)
	scale = Vector3.ONE * (0.75 + h * 0.18)
	if material_override is ShaderMaterial:
		(material_override as ShaderMaterial).set_shader_parameter("strength", 0.62 * k)
	visible = k > 0.02
