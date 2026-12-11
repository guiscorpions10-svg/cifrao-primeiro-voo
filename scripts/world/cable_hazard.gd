extends Node3D
## Cabo de 13,8 kV atravessando a rota do primeiro voo.
## Visível de longe (silhueta + brilho no fio) e letal o suficiente para
## ensinar: encostar solta um arco, derruba o Leo ~6 m e tira casco.

signal shorted

const ZAP_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float intensity = 1.0;
uniform vec4 tint : source_color = vec4(0.55, 0.85, 1.0, 1.0);

void fragment() {
	float edge = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	float flick = 0.75 + 0.25 * sin(TIME * 47.0) * sin(TIME * 13.0);
	ALBEDO = tint.rgb * (2.2 + flick) * intensity;
	ALPHA = (0.55 + 0.45 * flick) * edge;
}
"""

const RADIUS := 0.45
const DAMAGE := 18.0

var a := Vector3(-9.0, 6.6, -16.0)
var b := Vector3(0.0, 5.7, -6.0)
var c := Vector3(9.0, 7.0, 10.0)
var _zap_timer := 0.0
var _zap: MeshInstance3D
var _zap_mat: ShaderMaterial
var _areas: Array[Area3D] = []
var _hits := 0
var _gate := 0.0


func _ready() -> void:
	_build_visual()
	_build_area(a, b)
	_build_area(b, c)


func _material(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _wire(from: Vector3, to: Vector3, radius: float, mat: Material, glow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = from.distance_to(to)
	cm.radial_segments = 8
	mi.mesh = cm
	var dir := (to - from).normalized()
	mi.quaternion = Quaternion(Vector3.UP, dir)
	mi.position = (from + to) * 0.5
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if glow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi


func _build_visual() -> void:
	var dark := _material(Color(0.05, 0.05, 0.06), 0.0)
	var hot := _material(Color(0.75, 0.30, 0.10), 2.4)

	# os dois vãos do cabo, com uma barriga entre eles
	var mid := (a + b) * 0.5 + Vector3(0, -0.35, 0)
	_wire(a, mid, 0.05, dark)
	_wire(mid, b, 0.05, dark)
	_wire(b, c, 0.05, dark)
	# núcleo quente: o fio brilha contra o céu rasante
	_wire(a, mid, 0.018, hot, true)
	_wire(mid, b, 0.018, hot, true)
	_wire(b, c, 0.018, hot, true)

	# postes com sinalizador piscando nas pontas
	for p in [a, c]:
		var pole := _wire(Vector3(p.x, 0.0, p.z), Vector3(p.x, p.y + 0.4, p.z), 0.12, dark)
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var lamp := _material(Color(1.0, 0.18, 0.10), 5.0)
		var bulb := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.16
		bm.height = 0.32
		bulb.mesh = bm
		bulb.material_override = lamp
		bulb.position = Vector3(p.x, p.y + 0.55, p.z)
		add_child(bulb)

	# arco elétrico: aparece só no curto
	var sh := Shader.new()
	sh.code = ZAP_SHADER
	_zap_mat = ShaderMaterial.new()
	_zap_mat.shader = sh
	var zm := BoxMesh.new()
	zm.size = Vector3(0.30, 5.2, 0.30)
	_zap = MeshInstance3D.new()
	_zap.mesh = zm
	_zap.material_override = _zap_mat
	_zap.visible = false
	_zap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_zap)


func _build_area(from: Vector3, to: Vector3) -> void:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.9, from.distance_to(to))
	cs.shape = box
	area.add_child(cs)
	area.position = (from + to) * 0.5
	var dir := (to - from).normalized()
	area.quaternion = Quaternion(Vector3.FORWARD, dir)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	_areas.append(area)


func _process(delta: float) -> void:
	if _gate > 0.0:
		_gate = maxf(0.0, _gate - delta)


func _on_body_entered(body: Node3D) -> void:
	if not body.has_method("take_short"):
		return
	if body.get("flying") == false and body.get("global_position").y < 2.0:
		return
	trigger(body)


func trigger(player: Node3D) -> void:
	if _gate > 0.0:
		return
	_gate = 1.2
	_hits += 1
	_spark(player.global_position)
	player.take_short(DAMAGE)
	shorted.emit()


func _spark(at: Vector3) -> void:
	_zap.visible = true
	_zap.global_position = at + Vector3(0, 1.4, 0)
	_zap.scale = Vector3(1, 1, 1)
	_zap_mat.set_shader_parameter("intensity", 1.0)
	var tw := create_tween()
	tw.tween_property(_zap, "scale", Vector3(1.9, 1.15, 1.9), 0.16)
	tw.tween_property(_zap, "scale", Vector3(0.55, 1.9, 0.55), 0.26)
	tw.tween_interval(0.9)
	tw.tween_method(func(v: float) -> void: _zap_mat.set_shader_parameter("intensity", v), 1.0, 0.0, 0.45)
	tw.tween_callback(func() -> void: _zap.visible = false)

	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 1.15
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.14
	p.color = Color(0.65, 0.9, 1.0)
	p.position = at
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

	Audio.play("short", -2.0)
	Audio.play("impact", -4.0, 0.8)
