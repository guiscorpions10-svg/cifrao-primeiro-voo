extends CanvasLayer
class_name GameHUD
## HUD da fatia. Sem caixas de debug: identidade, relógio, tanque, casco,
## carga do repulsor, alvo mirado, alerta de contato do CLÁUDIO e mapa.

const MARGIN := 30

var player: ArmorPlayer
var fuel_bar: ProgressBar
var hull_bar: ProgressBar
var charge_bar: ProgressBar
var fuel_label: Label
var hull_label: Label
var charge_label: Label
var speed_label: Label
var clock_label: Label
var radio_label: Label
var money_label: Label
var subtitle: Label
var subtitle_panel: PanelContainer
var map_overlay: MapOverlay
var hint_label: Label
var target_panel: PanelContainer
var target_bar: ProgressBar
var target_name: Label
var target_hp: Label
var contact_chip: PanelContainer
var contact_label: Label
var damage_flash: ColorRect
var objective_panel: PanelContainer
var objective_step: Label
var objective_text: Label
var objective_hint: Label
var objective_dist: Label
var mission_banner: PanelContainer
var mission_banner_label: Label
var missile_panel: PanelContainer
var missile_rows: VBoxContainer
var boss_panel: PanelContainer
var boss_name: Label
var boss_phase: Label
var boss_bar: ProgressBar
const VIGNETTE_SHADER := """
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.62, 0.06, 0.04, 1.0);
uniform float strength = 0.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv * vec2(1.0, 0.82));
	float v = smoothstep(0.55, 1.30, d);
	COLOR = vec4(tint.rgb, v * strength);
}
"""

const GRAIN_SHADER := """
shader_type canvas_item;

uniform float amount = 0.055;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * vec2(1600.0, 900.0);
	float n = hash(px + vec2(fract(TIME * 11.3) * 137.0, fract(TIME * 7.9) * 71.0));
	float n2 = hash(px * 0.5 + vec2(fract(TIME * 5.1) * 33.0));
	COLOR = vec4(vec3(mix(n, n2, 0.5)), amount);
}
"""

var vignette: ColorRect
var vignette_mat: ShaderMaterial
var grain: ColorRect
var fps_label: Label
var short_flash: ColorRect
var phone_panel: PanelContainer
var phone_from: Label
var phone_body: Label
var phone_timer := 0.0
var prompt_panel: PanelContainer
var prompt_label: Label
var subtitle_who: Label
var fail_overlay: Control
var fail_reason: Label
var _banner_timer := 0.0
var _subtitle_timer := 0.0
var _map_open := false
var _pulse := 0.0
var _last_hull := -1.0


func _ready() -> void:
	add_to_group("hud")
	layer = 5
	_build()
	Claudio.line_spoken.connect(_on_claudio_line)
	GameState.money_changed.connect(_on_money)
	GameState.stats_changed.connect(refresh_identity)
	Mission.started.connect(_on_mission_started)
	Mission.objective_changed.connect(_on_objective_changed)
	Mission.completed.connect(_on_mission_completed)
	Mission.failed.connect(_on_mission_failed)
	call_deferred("_bind_player")


func _bind_player() -> void:
	player = get_tree().get_first_node_in_group("player") as ArmorPlayer
	if player:
		player.fuel_changed.connect(_on_fuel)
		player.hull_changed.connect(_on_hull)
		player.speed_changed.connect(_on_speed)
		if not player.charge_changed.is_connected(_on_charge):
			player.charge_changed.connect(_on_charge)
		if not player.short_circuited.is_connected(_on_short):
			player.short_circuited.connect(_on_short)
		_on_fuel(player.fuel, player.max_fuel)
		_on_hull(player.hull, player.max_hull)
		_on_charge(player.charge, 100.0)


# ------------------------------------------------------------------ montagem

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# flash de dano
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.7, 0.06, 0.04, 0.0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_flash)

	_build_identity(root)
	_build_clock(root)
	_build_vitals(root)
	_build_reticle(root)
	_build_target(root)
	_build_subtitle(root)
	_build_screen_fx(root)
	_build_short_flash(root)
	_build_fps(root)
	_build_phone(root)
	_build_prompt(root)
	_build_objective(root)
	_build_mission_banner(root)
	_build_missiles(root)
	_build_boss(root)
	_build_fail_overlay(root)
	_build_hint(root)

	map_overlay = MapOverlay.new()
	map_overlay.visible = false
	root.add_child(map_overlay)
	map_overlay.position = Vector2.ZERO
	map_overlay.size = Vector2(1600, 900)

	refresh_identity()


func _panel_style(alpha: float = 0.55, border: Color = Color(0.30, 0.50, 0.58, 0.35)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.028, 0.036, alpha)
	sb.border_color = border
	sb.border_width_left = 2
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.set_corner_radius_all(2)
	return sb


func _build_identity(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(MARGIN, MARGIN)
	panel.add_theme_stylebox_override("panel", _panel_style(0.5))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 1)
	panel.add_child(vbox)

	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	vbox.add_child(name_label)

	var style_label := Label.new()
	style_label.name = "StyleLabel"
	style_label.add_theme_font_size_override("font_size", 11)
	style_label.add_theme_color_override("font_color", Color(0.42, 0.74, 0.86))
	vbox.add_child(style_label)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.30, 0.45, 0.50, 0.35)
	vbox.add_child(sep)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 12)
	money_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.58))
	vbox.add_child(money_label)


func _build_clock(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -70
	panel.offset_top = 22
	panel.offset_right = 70
	panel.offset_bottom = 92
	panel.add_theme_stylebox_override("panel", _panel_style(0.5))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	panel.add_child(vbox)

	clock_label = Label.new()
	clock_label.text = "20h00"
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.add_theme_font_size_override("font_size", 21)
	clock_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	vbox.add_child(clock_label)

	var district := Label.new()
	district.text = "VILA ZINCO"
	district.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	district.add_theme_font_size_override("font_size", 9)
	district.add_theme_color_override("font_color", Color(0.48, 0.56, 0.58))
	vbox.add_child(district)

	# rádio da polícia: entra no HUD depois da M08
	radio_label = Label.new()
	radio_label.text = "▮ RÁDIO POLÍCIA · 4º DP"
	radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radio_label.add_theme_font_size_override("font_size", 8)
	radio_label.add_theme_color_override("font_color", Color(0.72, 0.62, 0.40, 0.9))
	radio_label.visible = false
	vbox.add_child(radio_label)


func _build_vitals(root: Control) -> void:
	# barra inferior: tudo dentro de uma faixa ancorada, nada estoura o canvas
	var strip := HBoxContainer.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = MARGIN
	strip.offset_right = -MARGIN
	strip.offset_top = -280
	strip.offset_bottom = -120
	strip.alignment = BoxContainer.ALIGNMENT_BEGIN
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)

	# --- canto inferior esquerdo: tanque + velocidade
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	left.size_flags_vertical = Control.SIZE_SHRINK_END
	left.add_theme_constant_override("separation", 3)
	strip.add_child(left)

	var fuel_head := HBoxContainer.new()
	fuel_head.add_theme_constant_override("separation", 8)
	left.add_child(fuel_head)
	fuel_head.add_child(_caption("TANQUE"))
	fuel_label = Label.new()
	fuel_label.add_theme_font_size_override("font_size", 11)
	fuel_label.add_theme_color_override("font_color", Color(0.66, 0.78, 0.84))
	fuel_head.add_child(fuel_label)

	fuel_bar = _make_bar(Color(0.34, 0.80, 0.96), Vector2(250, 7))
	left.add_child(fuel_bar)

	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 6)
	left.add_child(speed_row)
	speed_label = Label.new()
	speed_label.text = "0"
	speed_label.add_theme_font_size_override("font_size", 26)
	speed_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	speed_row.add_child(speed_label)
	var unit := Label.new()
	unit.text = "km/h"
	unit.add_theme_font_size_override("font_size", 11)
	unit.add_theme_color_override("font_color", Color(0.55, 0.58, 0.60))
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	speed_row.add_child(unit)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(spacer)

	# --- canto inferior direito: casco + repulsor
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(250, 0)
	right.size_flags_vertical = Control.SIZE_SHRINK_END
	right.add_theme_constant_override("separation", 3)
	strip.add_child(right)

	var hull_head := HBoxContainer.new()
	hull_head.add_theme_constant_override("separation", 8)
	hull_head.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(hull_head)
	hull_label = Label.new()
	hull_label.add_theme_font_size_override("font_size", 11)
	hull_label.add_theme_color_override("font_color", Color(0.86, 0.70, 0.62))
	hull_head.add_child(hull_label)
	hull_head.add_child(_caption("CASCO"))

	hull_bar = _make_bar(Color(0.86, 0.44, 0.26), Vector2(250, 7))
	hull_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	right.add_child(hull_bar)

	var charge_head := HBoxContainer.new()
	charge_head.add_theme_constant_override("separation", 8)
	charge_head.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(charge_head)
	charge_label = Label.new()
	charge_label.add_theme_font_size_override("font_size", 11)
	charge_label.add_theme_color_override("font_color", Color(0.62, 0.84, 0.90))
	charge_head.add_child(charge_label)
	charge_head.add_child(_caption("REPULSOR"))

	charge_bar = _make_bar(Color(0.35, 0.72, 0.86), Vector2(250, 4))
	charge_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	right.add_child(charge_bar)


func _build_reticle(root: Control) -> void:
	var center := Control.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var dot := ColorRect.new()
	dot.position = Vector2(-1, -1)
	dot.size = Vector2(2, 2)
	dot.color = Color(0.86, 0.94, 1.0, 0.9)
	center.add_child(dot)

	for dir in [Vector2(0, -9), Vector2(0, 7), Vector2(-9, 0), Vector2(7, 0)]:
		var tick := ColorRect.new()
		var horizontal := absf(dir.x) > 0.0
		tick.size = Vector2(3, 1) if horizontal else Vector2(1, 3)
		tick.position = dir
		tick.color = Color(0.80, 0.90, 0.96, 0.55)
		center.add_child(tick)


func _build_target(root: Control) -> void:
	target_panel = PanelContainer.new()
	target_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	target_panel.offset_left = -130
	target_panel.offset_top = 104
	target_panel.offset_right = 130
	target_panel.offset_bottom = 166
	target_panel.add_theme_stylebox_override("panel", _panel_style(0.55, Color(0.60, 0.28, 0.24, 0.55)))
	target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_panel.visible = false
	root.add_child(target_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	target_panel.add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vbox.add_child(head)

	target_name = Label.new()
	target_name.text = "INVASOR"
	target_name.add_theme_font_size_override("font_size", 10)
	target_name.add_theme_color_override("font_color", Color(0.90, 0.62, 0.52))
	head.add_child(target_name)

	target_hp = Label.new()
	target_hp.text = "100"
	target_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	target_hp.add_theme_font_size_override("font_size", 10)
	target_hp.add_theme_color_override("font_color", Color(0.72, 0.74, 0.74))
	head.add_child(target_hp)

	target_bar = _make_bar(Color(0.88, 0.32, 0.24), Vector2(260, 4))
	vbox.add_child(target_bar)

	# alerta de contato
	contact_chip = PanelContainer.new()
	contact_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	contact_chip.offset_left = -90
	contact_chip.offset_top = 104
	contact_chip.offset_right = 90
	contact_chip.offset_bottom = 140
	contact_chip.add_theme_stylebox_override("panel", _panel_style(0.6, Color(0.85, 0.55, 0.20, 0.7)))
	contact_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contact_chip.visible = false
	root.add_child(contact_chip)

	contact_label = Label.new()
	contact_label.text = "▲ CONTATO"
	contact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contact_label.add_theme_font_size_override("font_size", 11)
	contact_label.add_theme_color_override("font_color", Color(0.96, 0.75, 0.35))
	contact_chip.add_child(contact_label)


func _build_subtitle(root: Control) -> void:
	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_panel.position = Vector2(-400, -320)
	subtitle_panel.custom_minimum_size = Vector2(800, 0)
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.04, 0.66)
	sb.border_color = Color(0.32, 0.78, 0.95, 0.75)
	sb.border_width_left = 2
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	sb.set_corner_radius_all(2)
	subtitle_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(subtitle_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 1)
	subtitle_panel.add_child(vbox)

	subtitle_who = Label.new()
	subtitle_who.text = "CLÁUDIO"
	subtitle_who.add_theme_font_size_override("font_size", 10)
	subtitle_who.add_theme_color_override("font_color", Color(0.34, 0.80, 0.96))
	vbox.add_child(subtitle_who)

	subtitle = Label.new()
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(760, 0)
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.92, 0.91, 0.87))
	vbox.add_child(subtitle)
	subtitle_panel.visible = false


func _build_objective(root: Control) -> void:
	objective_panel = PanelContainer.new()
	objective_panel.position = Vector2(MARGIN, 150)
	objective_panel.custom_minimum_size = Vector2(330, 0)
	objective_panel.add_theme_stylebox_override("panel", _panel_style(0.62, Color(0.35, 0.78, 0.92, 0.55)))
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_panel.visible = false
	root.add_child(objective_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	objective_panel.add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)
	objective_step = Label.new()
	objective_step.text = "OBJETIVO 1/4"
	objective_step.add_theme_font_size_override("font_size", 10)
	objective_step.add_theme_color_override("font_color", Color(0.45, 0.80, 0.92))
	head.add_child(objective_step)
	objective_dist = Label.new()
	objective_dist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	objective_dist.add_theme_font_size_override("font_size", 11)
	objective_dist.add_theme_color_override("font_color", Color(0.85, 0.88, 0.86))
	head.add_child(objective_dist)

	objective_text = Label.new()
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_text.custom_minimum_size = Vector2(300, 0)
	objective_text.add_theme_font_size_override("font_size", 16)
	objective_text.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	vbox.add_child(objective_text)

	objective_hint = Label.new()
	objective_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_hint.custom_minimum_size = Vector2(300, 0)
	objective_hint.add_theme_font_size_override("font_size", 11)
	objective_hint.add_theme_color_override("font_color", Color(0.58, 0.64, 0.66))
	vbox.add_child(objective_hint)


## M10: barra do chefe, no alto e no centro, com nome, fase e vida.
func _build_boss(root: Control) -> void:
	boss_panel = PanelContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -280
	boss_panel.offset_top = 96
	boss_panel.offset_right = 280
	boss_panel.offset_bottom = 176
	boss_panel.add_theme_stylebox_override("panel", _panel_style(0.66, Color(0.72, 0.40, 1.0, 0.8)))
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	root.add_child(boss_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	boss_panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)
	boss_name = Label.new()
	boss_name.text = "EXOESQUELETO"
	boss_name.add_theme_font_size_override("font_size", 12)
	boss_name.add_theme_color_override("font_color", Color(0.90, 0.78, 1.0))
	boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(boss_name)
	boss_phase = Label.new()
	boss_phase.text = "FASE 1"
	boss_phase.add_theme_font_size_override("font_size", 10)
	boss_phase.add_theme_color_override("font_color", Color(0.98, 0.78, 0.40))
	row.add_child(boss_phase)

	boss_bar = _make_bar(Color(0.62, 0.28, 1.0), Vector2(520, 10))
	boss_bar.max_value = 100.0
	boss_bar.value = 100.0
	boss_bar.show_percentage = false
	vbox.add_child(boss_bar)


func set_boss(display_name: String, current: float, maximum: float, phase: int) -> void:
	if boss_panel == null:
		return
	boss_panel.visible = true
	boss_name.text = display_name
	boss_phase.text = "FASE %d" % phase
	boss_bar.max_value = maxf(1.0, maximum)
	boss_bar.value = clampf(current, 0.0, maximum)


func hide_boss() -> void:
	if boss_panel:
		boss_panel.visible = false


func _build_mission_banner(root: Control) -> void:
	mission_banner = PanelContainer.new()
	mission_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mission_banner.offset_left = -260
	mission_banner.offset_top = 190
	mission_banner.offset_right = 260
	mission_banner.offset_bottom = 260
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.09, 0.05, 0.82)
	sb.border_color = Color(0.95, 0.74, 0.32, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	mission_banner.add_theme_stylebox_override("panel", sb)
	mission_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_banner.visible = false
	root.add_child(mission_banner)

	mission_banner_label = Label.new()
	mission_banner_label.text = "MISSÃO CONCLUÍDA"
	mission_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_banner_label.add_theme_font_size_override("font_size", 20)
	mission_banner_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	mission_banner.add_child(mission_banner_label)


## M07: tempo até o alvo de cada míssil, no canto direito do HUD.
func _build_missiles(root: Control) -> void:
	missile_panel = PanelContainer.new()
	missile_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	missile_panel.offset_left = -300
	missile_panel.offset_top = 120
	missile_panel.offset_right = -MARGIN
	missile_panel.offset_bottom = 220
	missile_panel.add_theme_stylebox_override("panel", _panel_style(0.62, Color(0.85, 0.32, 0.20, 0.7)))
	missile_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	missile_panel.visible = false
	root.add_child(missile_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	missile_panel.add_child(vbox)

	var head := Label.new()
	head.text = "MÍSSEIS EM VOO"
	head.add_theme_font_size_override("font_size", 10)
	head.add_theme_color_override("font_color", Color(0.95, 0.62, 0.45))
	vbox.add_child(head)

	missile_rows = VBoxContainer.new()
	missile_rows.add_theme_constant_override("separation", 1)
	vbox.add_child(missile_rows)


func set_missiles(rows: Array) -> void:
	set_fronts(rows, "MÍSSEIS EM VOO")


## Painel de frentes/tempos no canto direito (mísseis da M07, frentes da M09).
func set_fronts(rows: Array, title: String = "MÍSSEIS EM VOO") -> void:
	if missile_panel == null:
		return
	for c in missile_rows.get_children():
		c.queue_free()
	missile_panel.visible = not rows.is_empty()
	var head := missile_rows.get_parent().get_child(0) as Label
	if head:
		head.text = title
	for r in rows:
		var l := Label.new()
		l.text = String(r)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(0.94, 0.90, 0.84))
		missile_rows.add_child(l)


func _build_fail_overlay(root: Control) -> void:
	fail_overlay = Control.new()
	fail_overlay.position = Vector2.ZERO
	fail_overlay.size = Vector2(1600, 900)
	fail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	fail_overlay.visible = false
	root.add_child(fail_overlay)

	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(1600, 900)
	dim.color = Color(0.10, 0.02, 0.02, 0.72)
	fail_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.position = Vector2.ZERO
	center.size = Vector2(1600, 900)
	fail_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.055, 0.97)
	sb.border_color = Color(0.80, 0.28, 0.20, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "MISSÃO FALHOU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.95, 0.55, 0.42))
	vbox.add_child(title)

	fail_reason = Label.new()
	fail_reason.text = "O tanque acabou longe de casa."
	fail_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fail_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fail_reason.custom_minimum_size = Vector2(480, 0)
	fail_reason.add_theme_font_size_override("font_size", 15)
	fail_reason.add_theme_color_override("font_color", Color(0.82, 0.80, 0.76))
	vbox.add_child(fail_reason)

	var retry := Button.new()
	retry.text = "TENTAR DE NOVO"
	retry.custom_minimum_size = Vector2(0, 46)
	retry.add_theme_font_size_override("font_size", 17)
	retry.pressed.connect(_retry_mission)
	vbox.add_child(retry)

	var back := Button.new()
	back.text = "VOLTAR À OFICINA"
	back.custom_minimum_size = Vector2(0, 40)
	back.add_theme_font_size_override("font_size", 15)
	back.pressed.connect(func() -> void:
		Mission.abandon()
		GameState.goto_scene("res://scenes/workshop.tscn"))
	vbox.add_child(back)


func _build_fps(root: Control) -> void:
	if not GameState.DEBUG_TOOLS:
		return
	fps_label = Label.new()
	fps_label.text = "0 FPS"
	fps_label.position = Vector2(900, 58)
	fps_label.add_theme_font_size_override("font_size", 16)
	fps_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.55))
	root.add_child(fps_label)


func _build_screen_fx(root: Control) -> void:
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	vignette_mat = ShaderMaterial.new()
	vignette_mat.shader = sh
	vignette = ColorRect.new()
	vignette.position = Vector2.ZERO
	vignette.size = Vector2(1600, 900)
	vignette.color = Color(1, 1, 1, 1)
	vignette.material = vignette_mat
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	var gs := Shader.new()
	gs.code = GRAIN_SHADER
	var gm := ShaderMaterial.new()
	gm.shader = gs
	gm.set_shader_parameter("amount", 0.0 if GameState.quality == "baixo" else 0.05)
	GameState.quality_changed.connect(func(level: String) -> void:
		gm.set_shader_parameter("amount", 0.0 if level == "baixo" else 0.05))
	grain = ColorRect.new()
	grain.position = Vector2.ZERO
	grain.size = Vector2(1600, 900)
	grain.color = Color(1, 1, 1, 1)
	grain.material = gm
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grain)


func _build_short_flash(root: Control) -> void:
	short_flash = ColorRect.new()
	short_flash.position = Vector2.ZERO
	short_flash.size = Vector2(1600, 900)
	short_flash.color = Color(0.55, 0.85, 1.0, 0.0)
	short_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(short_flash)


func _on_short() -> void:
	if short_flash == null:
		return
	var tw := create_tween()
	short_flash.color = Color(0.65, 0.92, 1.0, 0.55)
	tw.tween_property(short_flash, "color:a", 0.0, 0.55)
	Audio.play("spark", -4.0, 0.8)
	if subtitle_panel:
		subtitle_panel.visible = false
		_subtitle_timer = 0.0


func _build_phone(root: Control) -> void:
	phone_panel = PanelContainer.new()
	phone_panel.position = Vector2(MARGIN, 300)
	phone_panel.custom_minimum_size = Vector2(340, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.06, 0.94)
	sb.border_color = Color(0.85, 0.72, 0.35, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	phone_panel.add_theme_stylebox_override("panel", sb)
	phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_panel.visible = false
	root.add_child(phone_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	phone_panel.add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vbox.add_child(head)

	var icon := Label.new()
	icon.text = "▮ MENSAGEM"
	icon.add_theme_font_size_override("font_size", 9)
	icon.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
	head.add_child(icon)

	phone_from = Label.new()
	phone_from.text = "ESPINELA"
	phone_from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_from.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phone_from.add_theme_font_size_override("font_size", 9)
	phone_from.add_theme_color_override("font_color", Color(0.62, 0.64, 0.66))
	head.add_child(phone_from)

	phone_body = Label.new()
	phone_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_body.custom_minimum_size = Vector2(300, 0)
	phone_body.add_theme_font_size_override("font_size", 14)
	phone_body.add_theme_color_override("font_color", Color(0.94, 0.93, 0.88))
	vbox.add_child(phone_body)


func show_phone(sender: String, text: String, seconds: float = 9.0) -> void:
	if phone_panel == null:
		return
	phone_from.text = sender
	phone_body.text = text
	phone_panel.visible = true
	phone_timer = seconds
	Audio.play("phone", -2.0)  # toque do celular: -2 dB no bus SFX (música -12, UI -26)


func _build_prompt(root: Control) -> void:
	prompt_panel = PanelContainer.new()
	prompt_panel.position = Vector2(620, 170)
	prompt_panel.custom_minimum_size = Vector2(240, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.06, 0.95)
	sb.border_color = Color(0.95, 0.75, 0.35, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	prompt_panel.add_theme_stylebox_override("panel", sb)
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.visible = false
	root.add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.text = "E · ACEITAR CONTRATO"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.60))
	prompt_panel.add_child(prompt_label)


func show_prompt(text: String) -> void:
	if prompt_panel == null:
		return
	prompt_label.text = text
	prompt_panel.visible = true


func hide_prompt() -> void:
	if prompt_panel:
		prompt_panel.visible = false


## Fala de qualquer personagem na legenda (CLÁUDIO, Cleide, Leo).
func show_line(speaker: String, text: String, seconds: float = 6.0) -> void:
	if subtitle == null:
		return
	subtitle_who.text = speaker
	subtitle.text = text
	subtitle_panel.visible = true
	var spoken := Voice.play(speaker, text)
	_subtitle_timer = maxf(seconds, spoken + 0.4) if spoken > 0.0 else seconds


func _build_hint(root: Control) -> void:
	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint_label.position = Vector2(-360, 30)
	hint_label.custom_minimum_size = Vector2(330, 0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.add_theme_font_size_override("font_size", 11)
	hint_label.add_theme_color_override("font_color", Color(0.62, 0.66, 0.68, 0.75))
	hint_label.text = "M mapa  ·  Q atirar  ·  Espaço subir  ·  Esc pausa"
	root.add_child(hint_label)


func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color(0.58, 0.62, 0.64))
	return l


func _make_bar(color: Color, size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = size
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.11, 0.85)
	bg.set_corner_radius_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


# ------------------------------------------------------------------ atualização

func refresh_identity() -> void:
	var n := find_child("NameLabel", true, false) as Label
	if n:
		n.text = GameState.player_name.to_upper()
	var s := find_child("StyleLabel", true, false) as Label
	if s:
		var st := GameState.style()
		s.text = "ARMADURA %s · %s" % [String(st["nome"]).to_upper(), String(st["tagline"])]
	_on_money(GameState.money)


func _on_money(amount: int) -> void:
	if money_label:
		money_label.text = "R$ %s   ·   dívida R$ %s" % [_fmt(amount), _fmt(GameState.debt)]


func _fmt(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _on_fuel(current: float, maximum: float) -> void:
	if fuel_bar == null:
		return
	fuel_bar.max_value = maximum
	fuel_bar.value = current
	if fuel_label:
		fuel_label.text = "%d %%  ·  %ds" % [int(current / maxf(maximum, 1.0) * 100.0), int(current)]
	var fill := fuel_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		fill.bg_color = Color(0.95, 0.38, 0.22) if current < maximum * 0.2 else Color(0.34, 0.80, 0.96)


func _on_hull(current: float, maximum: float) -> void:
	if hull_bar:
		hull_bar.max_value = maximum
		hull_bar.value = current
	if hull_label:
		hull_label.text = "%d" % int(current)
	if _last_hull >= 0.0 and current < _last_hull - 0.5:
		_flash_damage()
	_last_hull = current


func _flash_damage() -> void:
	if damage_flash:
		var tw := create_tween()
		damage_flash.color = Color(0.72, 0.06, 0.04, 0.22)
		tw.tween_property(damage_flash, "color:a", 0.0, 0.45)
	if vignette_mat:
		var vw := create_tween()
		vignette_mat.set_shader_parameter("strength", 0.95)
		vw.tween_method(func(v: float) -> void: vignette_mat.set_shader_parameter("strength", v), 0.95, 0.0, 1.1)


func _on_charge(current: float, maximum: float) -> void:
	if charge_bar:
		charge_bar.max_value = maximum
		charge_bar.value = current
	if charge_label:
		charge_label.text = "%d%%" % int(current / maxf(maximum, 1.0) * 100.0)


func _on_speed(kmh: float) -> void:
	if speed_label:
		speed_label.text = "%d" % int(round(kmh))


func _on_mission_started(mission: Dictionary) -> void:
	var objs: Array = mission["objectives"]
	objective_panel.visible = true
	objective_step.text = "%s  ·  OBJETIVO 1/%d" % [String(mission["chapter"]), objs.size()]
	var o: Dictionary = objs[0]
	objective_text.text = String(o["text"])
	objective_hint.text = String(o.get("hint", ""))
	fail_overlay.visible = false


func _on_objective_changed(index: int, o: Dictionary) -> void:
	if not Mission.is_running():
		return
	var objs: Array = Mission.mission["objectives"]
	objective_panel.visible = true
	objective_step.text = "%s  ·  OBJETIVO %d/%d" % [String(Mission.mission["chapter"]), index + 1, objs.size()]
	objective_text.text = String(o["text"])
	objective_hint.text = String(o.get("hint", ""))
	objective_dist.text = ""


func _on_mission_completed(mission: Dictionary) -> void:
	objective_panel.visible = false
	mission_banner.visible = true
	var reward := int(mission.get("reward", 0))
	if reward > 0:
		mission_banner_label.text = "MISSÃO CONCLUÍDA   ·   +R$ %s" % _fmt(reward)
	else:
		mission_banner_label.text = "MISSÃO CONCLUÍDA   ·   %s" % String(mission.get("reward_note", ""))
	_banner_timer = 5.0
	_on_money(GameState.money)


func _on_mission_failed(reason: String) -> void:
	objective_panel.visible = false
	fail_overlay.visible = true
	match reason:
		"tanque":
			fail_reason.text = "O tanque acabou longe da oficina. O CLÁUDIO registrou a queda para o relatório."
		"casco":
			fail_reason.text = "O casco não aguentou. A armadura desligou antes de chegar em casa."
		"alarme":
			fail_reason.text = "A câmera do saguão viu o Leo e a torre fechou. Pesado faz barulho: passe devagar ou use outra armadura."
		"vila":
			fail_reason.text = "Os três mísseis chegaram. A escola, o posto e o transformador. O bairro viu o Leo chegar tarde."
		"foto":
			fail_reason.text = "A foto saiu tremida. Sem imagem nítida, não há prova."
		_:
			fail_reason.text = "A missão foi interrompida."
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.ui_modal = true
	for b in fail_overlay.find_children("*", "Button", true, false):
		(b as Button).grab_focus()
		break


func _retry_mission() -> void:
	fail_overlay.visible = false
	GameState.ui_modal = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if player:
		player.global_position = player.spawn_point
		player.velocity = Vector3.ZERO
		player.refuel_full()
	Mission.restart()


func _on_claudio_line(text: String, _context: String) -> void:
	if subtitle == null:
		return
	subtitle_who.text = "CLÁUDIO"
	subtitle.text = text
	subtitle_panel.visible = true
	_subtitle_timer = 5.5
	Audio.play("ui", -26.0, 1.5)


func _process(delta: float) -> void:
	_pulse += delta
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			subtitle_panel.visible = false
	if clock_label:
		clock_label.text = GameState.clock_text()
	if radio_label:
		radio_label.visible = GameState.police_radio
	if phone_timer > 0.0:
		phone_timer -= delta
		if phone_timer <= 0.0 and phone_panel:
			phone_panel.visible = false
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			mission_banner.visible = false
	if fps_label:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if player == null:
		_bind_player()
		return
	_update_target()
	_update_objective_distance()


func _bearing_arrow(target: Vector3) -> String:
	if player == null or player.cam == null:
		return ""
	var forward := -player.cam.global_transform.basis.z
	forward.y = 0.0
	var dir := target - player.global_position
	dir.y = 0.0
	if forward.length() < 0.01 or dir.length() < 0.01:
		return ""
	var ang := rad_to_deg(forward.signed_angle_to(dir.normalized(), Vector3.UP))
	if absf(ang) < 22.0:
		return "↑"
	if ang > 157.0 or ang < -157.0:
		return "↓"
	if ang >= 0.0:
		return "→" if ang < 112.0 else "↘"
	return "←" if ang > -112.0 else "↙"


func _update_objective_distance() -> void:
	if objective_panel == null or not objective_panel.visible or player == null:
		return
	if not Mission.is_running():
		return
	var o := Mission.objective()
	var target: Vector3 = o.get("pos", player.global_position)
	var d := player.global_position.distance_to(target)
	var arrow := _bearing_arrow(target)
	objective_dist.text = "%s  %d m" % [arrow, int(d)]
	if d < 12.0:
		objective_dist.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	else:
		objective_dist.add_theme_color_override("font_color", Color(0.85, 0.88, 0.86))


func _update_target() -> void:
	if player == null or target_panel == null:
		return
	var t := player.aim_target
	if t and is_instance_valid(t) and not (("dead" in t) and t.dead):
		target_panel.visible = true
		contact_chip.visible = false
		target_bar.max_value = 100.0
		target_bar.value = float(t.health) if "health" in t else 100.0
		target_hp.text = "%d" % int(target_bar.value)
		return
	target_panel.visible = false

	# sem alvo mirado: alerta se algum inimigo viu o Leo e está perto
	var seen: Node3D = null
	var dist := 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or ("dead" in e and e.dead):
			continue
		var d := (e as Node3D).global_position.distance_to(player.global_position)
		var alerted: bool = ("sees" in e and e.sees) or ("state" in e and int(e.state) >= 2)
		if alerted and d < dist:
			dist = d
			seen = e as Node3D
	if seen:
		contact_chip.visible = true
		contact_label.text = "▲ CONTATO · %d m" % int(dist)
		contact_label.modulate.a = 0.65 + 0.35 * absf(sin(_pulse * 3.2))
	else:
		contact_chip.visible = false


var _map_prev_mouse := Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map"):
		_map_open = not _map_open
		map_overlay.visible = _map_open
		GameState.ui_modal = _map_open
		if _map_open:
			_map_prev_mouse = Input.mouse_mode
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			map_overlay.refresh(GameState.clock_minutes)
			if map_overlay.has_method("fit"):
				map_overlay.fit()
			Claudio.say("map_open", true, true)
		else:
			Input.mouse_mode = _map_prev_mouse
		get_viewport().set_input_as_handled()
