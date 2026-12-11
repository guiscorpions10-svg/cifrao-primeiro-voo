extends Node3D
class_name SovereignTower
## Torre Sovereign (M02, M03, M04). Prédio oco: garagem no chão, saguão no 8º,
## cofre no 74º andar, DUTO no topo e corredor de laser na descida.
## A subida é a pé no portão e depois de voo pelo vão central — o tanque cobra.

signal gate_opened
signal vault_opened
signal laser_cut
signal alarm_triggered

const POS := Vector3(0, 0, -46)
const HALF := 7.5
const ROOF_Y := 68.0
const VAULT_Y := 60.0
const LOBBY_Y := 8.0

const GATE_POS := Vector3(0.0, 1.2, -38.4)
const VAULT_POS := Vector3(0.0, 61.2, -51.2)
const ROOF_POS := Vector3(0.0, 68.8, -46.0)
const PANEL_POS := Vector3(5.6, 30.2, -46.0)
const GRATES := [
	Vector3(-2.6, 64.0, -52.4),
	Vector3(0.0, 66.0, -52.4),
	Vector3(2.6, 62.0, -52.4),
]

var gate_open := false
var vault_open := false
var laser_on := true
var alarm := false
var noise := 0.0
var seen := false

var _door: MeshInstance3D
var _vault: MeshInstance3D
var _beam_meshes: Array[MeshInstance3D] = []
var _panel_light: OmniLight3D
var _cone: MeshInstance3D
var _cam_yaw := 0.0
var _seen_time := 0.0


func _ready() -> void:
	position = POS
	_build()


func _mat(color: Color, metallic: float = 0.2, rough: float = 0.7, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.metallic = metallic
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.position = pos
		sb.add_child(cs)
		add_child(sb)
	return mi


func _build() -> void:
	var concrete := _mat(Color(0.055, 0.058, 0.062), 0.25, 0.78)
	var dark := _mat(Color(0.020, 0.022, 0.026), 0.35, 0.62)
	var trim := _mat(Color(0.30, 0.32, 0.34), 0.85, 0.28)

	# chão da garagem e lajes
	_box(Vector3(HALF * 2, 0.4, HALF * 2), Vector3(0, 0.0, 0), concrete)
	# saguão: anel de piso no 8º andar (vão central de 9x9)
	for side in [
		[Vector3(HALF * 2, 0.3, 3.0), Vector3(0, LOBBY_Y, -HALF + 1.5)],
		[Vector3(HALF * 2, 0.3, 3.0), Vector3(0, LOBBY_Y, HALF - 1.5)],
		[Vector3(3.0, 0.3, HALF * 2 - 6.0), Vector3(-HALF + 1.5, LOBBY_Y, 0)],
		[Vector3(3.0, 0.3, HALF * 2 - 6.0), Vector3(HALF - 1.5, LOBBY_Y, 0)],
	]:
		_box(side[0], side[1], concrete)
	# 74º andar: anel de piso (o vão central deixa subir de voo)
	for side in [
		[Vector3(HALF * 2, 0.3, 3.4), Vector3(0, VAULT_Y, -HALF + 1.7)],
		[Vector3(HALF * 2, 0.3, 3.4), Vector3(0, VAULT_Y, HALF - 1.7)],
		[Vector3(3.4, 0.3, HALF * 2 - 6.8), Vector3(-HALF + 1.7, VAULT_Y, 0)],
		[Vector3(3.4, 0.3, HALF * 2 - 6.8), Vector3(HALF - 1.7, VAULT_Y, 0)],
	]:
		_box(side[0], side[1], dark)
	# teto e laje do telhado
	_box(Vector3(HALF * 2, 0.4, HALF * 2), Vector3(0, ROOF_Y, 0), concrete)

	# paredes maciças (sul com o portão)
	_box(Vector3(HALF * 2, ROOF_Y + 1.0, 0.4), Vector3(0, ROOF_Y * 0.5, -HALF), concrete)
	_box(Vector3(0.4, ROOF_Y + 1.0, HALF * 2), Vector3(-HALF, ROOF_Y * 0.5, 0), concrete)
	_box(Vector3(0.4, ROOF_Y + 1.0, HALF * 2), Vector3(HALF, ROOF_Y * 0.5, 0), concrete)
	# parede sul: vão do portão (0..4,4) e janela quebrada no 12º (10..14)
	_box(Vector3(HALF * 2, 5.6, 0.4), Vector3(0, 7.2, HALF), concrete)
	_box(Vector3(HALF * 2, ROOF_Y - 14.0, 0.4), Vector3(0, (ROOF_Y + 14.0) * 0.5, HALF), concrete)
	_box(Vector3(5.5, 4.0, 0.4), Vector3(-4.75, 12.0, HALF), concrete)
	_box(Vector3(5.5, 4.0, 0.4), Vector3(4.75, 12.0, HALF), concrete)
	_box(Vector3(5.5, 4.4, 0.4), Vector3(-4.75, 2.2, HALF), concrete)
	_box(Vector3(5.5, 4.4, 0.4), Vector3(4.75, 2.2, HALF), concrete)
	# moldura da janela de saída (marca verde para o jogador achar)
	var frame := _emissive(Color(0.32, 1.0, 0.52), 2.2)
	_box(Vector3(4.2, 0.10, 0.16), Vector3(0, 14.0, HALF + 0.02), frame, false)
	_box(Vector3(4.2, 0.10, 0.16), Vector3(0, 10.0, HALF + 0.02), frame, false)
	_box(Vector3(0.10, 4.0, 0.16), Vector3(-2.0, 12.0, HALF + 0.02), frame, false)
	_box(Vector3(0.10, 4.0, 0.16), Vector3(2.0, 12.0, HALF + 0.02), frame, false)

	_build_interior()
	_build_broken_window()

	# portão de serviço
	_door = _box(Vector3(4.0, 4.0, 0.35), Vector3(0, 2.0, HALF), trim)
	var stripe := _box(Vector3(4.0, 0.12, 0.4), Vector3(0, 0.7, HALF - 0.02), _emissive(Color(0.95, 0.62, 0.22), 2.4), false)
	stripe.name = "GateStripe"

	# cofre atrás de um quadro no 74º
	_box(Vector3(5.2, 2.4, 0.3), Vector3(0, VAULT_Y + 1.6, -HALF + 0.2), trim)
	_vault = _box(Vector3(3.2, 2.0, 0.25), Vector3(0, VAULT_Y + 1.4, -HALF + 0.45), _mat(Color(0.10, 0.11, 0.12), 0.9, 0.22))
	var dial := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.30
	cyl.bottom_radius = 0.30
	cyl.height = 0.12
	cyl.radial_segments = 20
	dial.mesh = cyl
	dial.rotation_degrees.x = 90.0
	dial.position = Vector3(0.0, 60.5, -HALF + 0.62)
	dial.material_override = _emissive(Color(0.30, 0.86, 1.0), 1.6)
	add_child(dial)

	# grades do duto (M03): três pontos na parede do fundo, perto do teto
	for g in GRATES:
		var grate := _box(Vector3(1.1, 0.8, 0.12), g + Vector3(0, 0, 0.2), _mat(Color(0.14, 0.15, 0.16), 0.6, 0.5), false)
		grate.name = "Grate"
		var glow := _box(Vector3(0.9, 0.06, 0.14), g + Vector3(0, 0.48, 0.26), _emissive(Color(0.55, 0.78, 1.0), 1.2), false)
		glow.name = "GrateLight"

	# corredor de laser (M04): três feixes atravessando o vão no 30º andar
	for i in 3:
		var y := 30.0 + float(i) * 1.6
		var beam := _box(Vector3(HALF * 2 - 1.0, 0.06, 0.06), Vector3(0, y, 0.0), _emissive(Color(1.0, 0.16, 0.10), 5.0), false)
		beam.name = "Laser%d" % i
		_beam_meshes.append(beam)
	# painel que corta o laser
	_box(Vector3(0.6, 0.8, 0.3), PANEL_POS, dark, false)
	_box(Vector3(0.34, 0.2, 0.08), PANEL_POS + Vector3(0, 0.1, 0.2), _emissive(Color(0.95, 0.30, 0.20), 3.0), false)
	_panel_light = OmniLight3D.new()
	_panel_light.position = PANEL_POS + Vector3(0, 0, 0.6)
	_panel_light.light_color = Color(1.0, 0.42, 0.28)
	_panel_light.light_energy = 1.2
	_panel_light.omni_range = 4.0
	add_child(_panel_light)

	# câmera do saguão: cone visível que gira
	_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 2.6
	cm.height = 5.0
	cm.radial_segments = 18
	_cone.mesh = cm
	_cone.material_override = _mat(Color(1.0, 0.20, 0.14), 0.0, 1.0, 0.10)
	_cone.position = Vector3(-4.0, LOBBY_Y + 3.2, -4.0)
	add_child(_cone)

	# luzes: sódio na garagem, frio no saguão, duro no conselho
	_omni(Vector3(0, 3.4, 0), Color(1.0, 0.68, 0.34), 3.0, 13.0)
	_omni(Vector3(0, LOBBY_Y + 3.0, 0), Color(0.55, 0.72, 1.0), 2.6, 12.0)
	_omni(Vector3(0, VAULT_Y + 2.6, 0), Color(0.80, 0.86, 1.0), 3.2, 11.0)
	_omni(Vector3(0, ROOF_Y - 2.0, 0), Color(0.90, 0.30, 0.22), 1.6, 8.0)


## Interior do vão: chapa de revestimento, nervuras e tiras de luz de
## corredor em vez do greybox nu. A parede sul fica livre (portão e janela).
func _build_interior() -> void:
	var panel := _mat(Color(0.075, 0.080, 0.090), 0.45, 0.55)
	var rib := _mat(Color(0.125, 0.130, 0.140), 0.80, 0.35)
	var warm := _emissive(Color(0.95, 0.76, 0.46), 1.7)
	var cool := _emissive(Color(0.52, 0.76, 1.0), 1.4)
	var h := ROOF_Y - 1.0
	var mid := (ROOF_Y + 1.0) * 0.5
	# revestimento nas três paredes internas
	_box(Vector3(0.14, h, HALF * 2 - 0.5), Vector3(-HALF + 0.22, mid, 0), panel)
	_box(Vector3(0.14, h, HALF * 2 - 0.5), Vector3(HALF - 0.22, mid, 0), panel)
	_box(Vector3(HALF * 2 - 0.5, h, 0.14), Vector3(0, mid, -HALF + 0.22), panel)
	# nervuras verticais: a torre deixa de ser uma caixa lisa
	for z in [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]:
		_box(Vector3(0.10, h, 0.16), Vector3(-HALF + 0.30, mid, z), rib, false)
		_box(Vector3(0.10, h, 0.16), Vector3(HALF - 0.30, mid, z), rib, false)
	for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		_box(Vector3(0.16, h, 0.10), Vector3(x, mid, -HALF + 0.30), rib, false)
	# tira de luz de corredor a cada oito metros, nas duas faces
	var lamps := [8.6, 16.6, 24.6, 32.6, 40.6, 48.6, 56.6, 64.6]
	for i in lamps.size():
		var y := float(lamps[i])
		var mat := warm if i % 2 == 0 else cool
		_box(Vector3(0.06, 0.06, HALF * 2 - 1.0), Vector3(-HALF + 0.36, y, 0), mat, false)
		_box(Vector3(0.06, 0.06, HALF * 2 - 1.0), Vector3(HALF - 0.36, y, 0), mat, false)
	# luminárias de corredor: poucas, largas, presas ao teto de cada patamar
	for y in [6.0, 22.0, 38.0, 54.0]:
		_box(Vector3(1.4, 0.08, 0.22), Vector3(0.0, y + 2.4, -HALF + 0.45), warm, false)
		_omni(Vector3(0.0, y + 2.2, -HALF + 1.6), Color(1.0, 0.80, 0.52), 1.9, 12.0)
		_omni(Vector3(0.0, y + 2.2, HALF - 2.0), Color(0.62, 0.80, 1.0), 1.1, 10.0)


## A janela do 12º andar: moldura, peitoril e os cacos que sobraram do vidro.
## O vão continua aberto — é por ele que o Leo sai na M04.
func _build_broken_window() -> void:
	var metal := _mat(Color(0.16, 0.17, 0.18), 0.85, 0.32)
	var concrete := _mat(Color(0.20, 0.20, 0.19), 0.0, 0.85)
	var glass := _mat(Color(0.52, 0.76, 0.84), 0.30, 0.06, 0.55)
	# moldura em volta do vão
	_box(Vector3(4.6, 0.16, 0.30), Vector3(0, 14.1, HALF - 0.02), metal, false)
	_box(Vector3(4.6, 0.16, 0.30), Vector3(0, 9.9, HALF - 0.02), metal, false)
	_box(Vector3(0.16, 4.2, 0.30), Vector3(-2.3, 12.0, HALF - 0.02), metal, false)
	_box(Vector3(0.16, 4.2, 0.30), Vector3(2.3, 12.0, HALF - 0.02), metal, false)
	# peitoril: laje fina que o Leo usa de apoio antes de se jogar
	_box(Vector3(4.8, 0.18, 0.9), Vector3(0, 9.85, HALF + 0.30), concrete)
	# cacos presos na moldura, em ângulos diferentes
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	for i in 16:
		var w := rng.randf_range(0.18, 0.62)
		var hgt := rng.randf_range(0.22, 0.78)
		var edge := i % 4
		var x := 0.0
		var y := 12.0
		match edge:
			0:
				x = rng.randf_range(-2.1, 2.1)
				y = 13.9 - rng.randf_range(0.0, 0.35)
			1:
				x = rng.randf_range(-2.1, 2.1)
				y = 10.1 + rng.randf_range(0.0, 0.35)
			2:
				x = -2.15 + rng.randf_range(0.0, 0.4)
				y = rng.randf_range(10.2, 13.8)
			_:
				x = 2.15 - rng.randf_range(0.0, 0.4)
				y = rng.randf_range(10.2, 13.8)
		var shard := _box(Vector3(w, hgt, 0.035), Vector3(x, y, HALF + 0.04), glass, false)
		shard.rotation_degrees = Vector3(0, 0, rng.randf_range(-28.0, 28.0))
	# cacos grandes caídos no peitoril e presos na beirada de fora
	for i in 5:
		var big := _box(Vector3(rng.randf_range(0.30, 0.70), rng.randf_range(0.30, 0.95), 0.04),
			Vector3(rng.randf_range(-1.9, 1.9), rng.randf_range(10.1, 13.7), HALF + 0.10), glass, false)
		big.rotation_degrees = Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-24.0, 24.0), rng.randf_range(-34.0, 34.0))
	# luz fria entrando pelo buraco: o vão precisa ler como aberto
	_omni(Vector3(0.0, 12.2, HALF + 2.2), Color(0.58, 0.78, 1.0), 2.4, 7.5)


func _omni(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)


# ------------------------------------------------------------------ interação

func gate_distance(p: Vector3) -> float:
	return p.distance_to(GATE_POS + POS)


func open_gate() -> void:
	if gate_open:
		return
	gate_open = true
	var tw := create_tween()
	tw.tween_property(_door, "position:y", 6.2, 1.2).set_trans(Tween.TRANS_SINE)
	Audio.play("servo", -6.0, 0.9)
	gate_opened.emit()


func vault_distance(p: Vector3) -> float:
	return p.distance_to(VAULT_POS + POS)


func breach_vault() -> void:
	if vault_open or not gate_open:
		return
	vault_open = true
	var tw := create_tween()
	tw.tween_property(_vault, "position:x", 1.4, 0.8)
	Audio.play("spark", -4.0, 1.0)
	vault_opened.emit()


func panel_distance(p: Vector3) -> float:
	return p.distance_to(PANEL_POS + POS)


func cut_laser() -> void:
	if not laser_on:
		return
	laser_on = false
	for b in _beam_meshes:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
	_panel_light.light_color = Color(0.35, 1.0, 0.5)
	Audio.play("spark", -8.0, 0.8)
	laser_cut.emit()


func reset() -> void:
	gate_open = false
	vault_open = false
	laser_on = true
	alarm = false
	noise = 0.0
	seen = false
	_seen_time = 0.0
	if _door:
		_door.position.y = 2.0
	if _vault:
		_vault.position.x = 0.0
	for b in _beam_meshes:
		b.scale = Vector3.ONE
		b.visible = true
	if _panel_light:
		_panel_light.light_color = Color(1.0, 0.42, 0.28)
	_cone.visible = true


# ------------------------------------------------------------------ por frame

func tick(player: CharacterBody3D, delta: float) -> void:
	if player == null:
		return
	var p: Vector3 = player.global_position - POS

	# câmera do saguão girando
	_cam_yaw += delta * 0.7
	_cone.rotation.y = _cam_yaw
	var to_player := Vector3(p.x + 4.0, 0.0, p.z + 4.0).normalized()
	var facing := Vector3(sin(_cam_yaw), 0.0, cos(_cam_yaw))
	var in_lobby := absf(p.y - LOBBY_Y) < 3.0
	var inside := to_player.dot(facing) > 0.86 and Vector2(p.x + 4.0, p.z + 4.0).length() < 14.0
	seen = in_lobby and inside
	var style_noise := 0.0
	if GameState.style_id == "pesado":
		style_noise = 3.0
	elif GameState.style_id == "agil":
		style_noise = 1.5
	var moving := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length()
	noise = style_noise * clampf(moving, 0.0, 1.0)
	if seen and noise > 0.8 and not alarm:
		_seen_time += delta
		if _seen_time > 1.4:
			alarm = true
			alarm_triggered.emit()
	else:
		_seen_time = maxf(0.0, _seen_time - delta * 0.5)

	# lasers: corte no casco
	if laser_on and not alarm:
		for i in 3:
			var y := 30.0 + float(i) * 1.6
			if absf(p.y - y) < 0.45 and absf(p.z) < HALF:
				player.take_damage(9.0 * delta)
				break

	# portão fechado barra a entrada: empurra o Leo para fora
	if not gate_open and absf(p.z - HALF) < 1.0 and p.y < 4.2 and absf(p.x) < 2.2:
		player.global_position.z = POS.z + HALF + 1.1
