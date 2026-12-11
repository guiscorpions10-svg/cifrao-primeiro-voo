extends Node3D
class_name ArmorVisual
## Corpo do Leo: civil (oficina) ou armadura montada peça por peça.
## Primitivas por enquanto: a forma final vem com os modelos.
## Escala alvo do herói: 1,85 m com armadura (quadril a 0,95 m).

const FLAME_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.35, 0.78, 1.0, 1.0);
uniform vec4 tip_color : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform float intensity = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float flick = hash(vec2(floor(TIME * 34.0), floor(UV.y * 7.0)));
	float shape = smoothstep(0.0, 0.16, y) * (1.0 - smoothstep(0.45, 1.0, y + flick * 0.15));
	vec3 col = mix(tip_color.rgb, core_color.rgb, y);
	ALBEDO = col * (1.5 + flick * 0.7) * intensity;
	ALPHA = shape * 0.9;
}
"""

var style: Dictionary = {}
var body: Node3D
var pieces: Array[Node3D] = []
var flames: Array[Node3D] = []
var emitters: Array[CPUParticles3D] = []
var visor_material: StandardMaterial3D
var _assembled := false
var _armored := false
var _flame_mat: ShaderMaterial
var _pose := "stand"


# ------------------------------------------------------------------ construção

func build(style_data: Dictionary, with_armor: bool, rigged: bool = false) -> void:
	style = style_data
	_armored = with_armor
	for c in get_children():
		c.queue_free()
	pieces.clear()
	flames.clear()
	emitters.clear()
	body = Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 0.95, 0)
	add_child(body)
	if with_armor:
		if rigged:
			_build_rigged()
		else:
			_build_armor()
	else:
		_build_civil()
	set_pose(_pose)


func _mat(color: Color, metallic: float, rough: float, emissive: Color = Color(0, 0, 0), energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	# verniz fino na chapa: é o que faz o metal aparecer na luz de rua
	if metallic > 0.30:
		m.clearcoat_enabled = true
		m.clearcoat = 0.55
		m.clearcoat_roughness = 0.22
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	(parent if parent else body).add_child(mi)
	return mi


func _capsule(radius: float, height: float, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = max(height, radius * 2.05)
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	(parent if parent else body).add_child(mi)
	return mi


func _sphere(radius: float, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	(parent if parent else body).add_child(mi)
	return mi


func _build_civil() -> void:
	var skin := _mat(Color(0.60, 0.46, 0.36), 0.0, 0.85)
	var shirt := _mat(Color(0.22, 0.26, 0.28), 0.0, 0.92)
	var pants := _mat(Color(0.19, 0.21, 0.24), 0.0, 0.95)
	var shoe := _mat(Color(0.08, 0.08, 0.09), 0.0, 0.8)
	var hair := _mat(Color(0.10, 0.08, 0.07), 0.0, 0.9)

	_capsule(0.19, 0.52, Vector3(0, 0.28, 0), shirt)          # tronco
	_capsule(0.07, 0.30, Vector3(0.26, 0.30, 0), shirt)       # braço dir.
	_capsule(0.07, 0.30, Vector3(-0.26, 0.30, 0), shirt)      # braço esq.
	_capsule(0.062, 0.28, Vector3(0.27, 0.02, 0), skin)
	_capsule(0.062, 0.28, Vector3(-0.27, 0.02, 0), skin)
	_capsule(0.055, 0.12, Vector3(0, 0.60, 0), skin)          # pescoço
	_sphere(0.125, Vector3(0, 0.72, 0), skin)                 # cabeça
	_box(Vector3(0.22, 0.07, 0.23), Vector3(0, 0.80, 0.01), hair)
	_capsule(0.098, 0.46, Vector3(0.115, -0.30, 0), pants)    # coxa
	_capsule(0.098, 0.46, Vector3(-0.115, -0.30, 0), pants)
	_capsule(0.078, 0.42, Vector3(0.115, -0.68, 0), pants)    # canela
	_capsule(0.078, 0.42, Vector3(-0.115, -0.68, 0), pants)
	_box(Vector3(0.15, 0.10, 0.30), Vector3(0.115, -0.90, -0.04), shoe)
	_box(Vector3(0.15, 0.10, 0.30), Vector3(-0.115, -0.90, -0.04), shoe)
	_assembled = true


func _build_rigged() -> void:
	var path := "res://art/models/leo_%s_rig.glb" % String(style.get("id", "furtivo"))
	if not ResourceLoader.exists(path):
		_build_armor()
		return
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = Vector3(0, -0.95, 0)
	inst.rotation_degrees.y = 180.0
	body.add_child(inst)
	for child in inst.get_children():
		if child is Node3D:
			pieces.append(child)
	_add_flame(Vector3(0.42, -0.23, 0.0), 1.0)
	_add_flame(Vector3(-0.42, -0.23, 0.0), -1.0)
	_assembled = true


func _build_armor() -> void:
	# modelo real gerado no Blender; se não existir, cai nas primitivas
	var model_path := "res://art/models/armor_%s.glb" % String(style.get("id", "furtivo"))
	if ResourceLoader.exists(model_path):
		_build_armor_model(model_path)
		return
	_build_armor_primitives()


func _build_armor_model(path: String) -> void:
	var packed: PackedScene = load(path)
	var inst: Node3D = packed.instantiate()
	inst.position = Vector3(0, -0.95, 0)   # origem do modelo é o pé; body é o quadril
	inst.rotation_degrees.y = 180.0        # Blender -Y -> Godot +Z; vira para -Z
	body.add_child(inst)
	for child in inst.get_children():
		if child is Node3D:
			pieces.append(child)
			if child is MeshInstance3D and String(child.name).to_lower().begins_with("visor"):
				var m = (child as MeshInstance3D).get_active_material(0)
				if m is StandardMaterial3D:
					visor_material = m as StandardMaterial3D
	# verniz no modelo: cada chapa metálica ganha brilho de tinta automotiva
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(k)
			if mat == null:
				mat = mi.mesh.surface_get_material(k)
			if mat is StandardMaterial3D:
				var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				if sm.metallic > 0.30:
					sm.clearcoat_enabled = true
					sm.clearcoat = 0.60
					sm.clearcoat_roughness = 0.20
				mi.set_surface_override_material(k, sm)
	# empuxo sai das palmas
	_add_flame(Vector3(0.42, -0.23, 0.0), 1.0)
	_add_flame(Vector3(-0.42, -0.23, 0.0), -1.0)
	_assembled = false


func _build_armor_primitives() -> void:
	var sil: String = String(style.get("silhueta", "fino"))
	var base: Color = style.get("cor", Color(0.1, 0.1, 0.12))
	var accent: Color = style.get("acento", Color(0.3, 0.8, 1.0))
	var metal: float = float(style.get("metal", 0.4))
	var rough: float = float(style.get("rugosidade", 0.6))

	var torso := 1.0
	var limb := 1.0
	if sil == "grosso":
		torso = 1.20
		limb = 1.26
	elif sil == "leve":
		torso = 0.94
		limb = 0.90

	var plate := _mat(base.lightened(0.03), metal, rough)
	var dark := _mat(base.darkened(0.45), metal * 0.7, minf(rough + 0.12, 1.0))
	var accent_mat := _mat(accent, 0.3, 0.30, accent, 6.0)
	visor_material = accent_mat

	# quadril / abdômen / peitoral
	pieces.append(_box(Vector3(0.34, 0.24, 0.26), Vector3(0, -0.06, 0), plate))
	pieces.append(_box(Vector3(0.40, 0.22, 0.27), Vector3(0, 0.10, 0), dark))
	pieces.append(_box(Vector3(0.52 * torso, 0.46, 0.30 * torso), Vector3(0, 0.35, 0), plate))
	pieces.append(_box(Vector3(0.56 * torso, 0.13, 0.32 * torso), Vector3(0, 0.56, 0), plate))
	pieces.append(_box(Vector3(0.13, 0.13, 0.03), Vector3(0, 0.40, -0.155 * torso), accent_mat))
	pieces.append(_box(Vector3(0.34, 0.36, 0.16), Vector3(0, 0.34, 0.21), dark))

	# braços, ombros, propulsores nas palmas
	for side in [1.0, -1.0]:
		pieces.append(_sphere(0.13, Vector3(0.31 * torso * side, 0.54, 0), plate))
		if sil == "grosso":
			pieces.append(_box(Vector3(0.20, 0.15, 0.30), Vector3(0.40 * side, 0.58, 0), dark))
		pieces.append(_capsule(0.072 * limb, 0.36, Vector3(0.40 * torso * side, 0.30, 0), plate))
		pieces.append(_capsule(0.066 * limb, 0.34, Vector3(0.42 * torso * side, 0.00, 0), dark))
		pieces.append(_box(Vector3(0.12, 0.15, 0.10), Vector3(0.42 * torso * side, -0.20, -0.01), dark))
		pieces.append(_capsule(0.05, 0.12, Vector3(0.42 * torso * side, -0.28, -0.02), dark))
		_add_flame(Vector3(0.42 * torso * side, -0.34, -0.02), side)

	# pescoço, elmo, visor
	pieces.append(_capsule(0.07, 0.12, Vector3(0, 0.64, 0), dark))
	pieces.append(_sphere(0.155, Vector3(0, 0.76, 0), plate))
	pieces.append(_box(Vector3(0.19, 0.13, 0.20), Vector3(0, 0.68, -0.01), dark))
	pieces.append(_box(Vector3(0.24, 0.07, 0.06), Vector3(0, 0.755, -0.15), accent_mat))

	# pernas e botas
	for side in [1.0, -1.0]:
		pieces.append(_capsule(0.105 * limb, 0.50, Vector3(0.145 * side, -0.32, 0), plate))
		pieces.append(_capsule(0.085 * limb, 0.46, Vector3(0.145 * side, -0.66, 0), dark))
		pieces.append(_box(Vector3(0.17, 0.15, 0.30), Vector3(0.145 * side, -0.88, -0.03), dark))

	# carenagem laranja do cortador de grama no estilo ágil
	if sil == "leve":
		pieces.append(_box(Vector3(0.30, 0.16, 0.20), Vector3(0, 0.12, 0.19), _mat(Color(0.85, 0.35, 0.05), 0.3, 0.6)))

	_assembled = false


func _add_flame(pos: Vector3, _side: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.015
	cm.bottom_radius = 0.075
	cm.height = 0.55
	cm.radial_segments = 10
	cm.rings = 2
	mi.mesh = cm
	mi.position = pos
	if _flame_mat == null:
		var sh := Shader.new()
		sh.code = FLAME_SHADER
		_flame_mat = ShaderMaterial.new()
		_flame_mat.shader = sh
	mi.material_override = _flame_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	body.add_child(mi)
	flames.append(mi)

	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.30
	p.direction = Vector3(0, -1, 0)
	p.spread = 9.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 4.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.12
	p.color = Color(0.55, 0.85, 1.0, 0.85)
	p.emitting = false
	p.position = pos + Vector3(0, -0.18, 0)
	body.add_child(p)
	emitters.append(p)


# ------------------------------------------------------------------ animação

## Montagem peça por peça: cada peça chega voando e trava no lugar.
func assemble(duration_per_piece: float = 0.14) -> void:
	if not _armored:
		return
	for i in pieces.size():
		var p := pieces[i]
		var target := p.position
		var target_rot := p.rotation
		var target_scale := p.scale
		p.position = target + Vector3(randf_range(-0.9, 0.9), randf_range(0.6, 1.8), randf_range(-0.9, 0.9))
		p.rotation = Vector3(randf_range(-1.0, 1.0), randf_range(-1.5, 1.5), randf_range(-1.0, 1.0))
		p.scale = Vector3(0.35, 0.35, 0.35)
		p.visible = true
		var tw := create_tween()
		tw.tween_interval(i * duration_per_piece)
		tw.set_parallel(true)
		tw.tween_property(p, "position", target, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", target_rot, 0.22)
		tw.tween_property(p, "scale", target_scale, 0.16)
	_assembled = true


func is_assembled() -> bool:
	return _assembled


func set_pose(mode: String) -> void:
	_pose = mode
	if body == null:
		return
	if mode == "fly":
		body.position.y = 1.15
		body.rotation_degrees.x = -74.0
	else:
		body.position.y = 0.95
		body.rotation_degrees.x = 0.0
	_update_flames()


func set_thrust(on: bool, boost: bool = false) -> void:
	set_meta("thrust", on)
	set_meta("boost", boost)
	_update_flames()


func _update_flames() -> void:
	var on := bool(get_meta("thrust", false))
	var boost := bool(get_meta("boost", false))
	for f in flames:
		f.visible = on
		if on:
			f.rotation_degrees = Vector3(-90, 0, 0) if _pose == "fly" else Vector3(0, 0, 0)
			var s := 1.25 if boost else 0.95
			f.scale = Vector3(s, s * (1.45 if boost else 1.0), s)
	for e in emitters:
		e.emitting = on


func flash_visor(color: Color) -> void:
	if visor_material == null:
		return
	visor_material.emission = color
	visor_material.albedo_color = color
