extends CanvasLayer
class_name CineRig
## Camada de imagem da cutscene: barras de cinema, grade de cor fria com
## quentes de sódio, granulado, riscos de velocidade, legenda PT-BR, cartão de
## título, dica de pular e fade. Tudo processa com o jogo pausado.

const GRADE_SHADER := """
shader_type canvas_item;
render_mode blend_mul;
uniform vec4 cool : source_color = vec4(0.86, 0.93, 1.04, 1.0);
uniform vec4 warm : source_color = vec4(1.05, 1.00, 0.92, 1.0);
uniform float vignette = 0.42;
void fragment() {
	vec2 uv = UV;
	float v = smoothstep(0.30, 0.92, length(uv * 2.0 - 1.0));
	vec3 tint = mix(warm.rgb, cool.rgb, v);
	float edge = smoothstep(0.45, 1.05, length(uv * 2.0 - 1.0));
	COLOR = vec4(mix(tint, vec3(0.52, 0.56, 0.62), edge * vignette), 1.0);
}
"""

const STREAK_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.66, 0.82, 1.0, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.7, 289.1))) * 43758.5453); }
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float a = atan(uv.y, uv.x);
	float n = hash(vec2(floor(a * 46.0), floor(r * 7.0 - TIME * 9.0)));
	float streak = smoothstep(0.42, 1.05, r) * step(0.84, n);
	float fade = smoothstep(1.25, 0.55, r);
	COLOR = vec4(tint.rgb, streak * fade * strength * 0.30);
}
"""

const GRAIN_SHADER := """
shader_type canvas_item;
uniform float amount = 0.055;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = UV * vec2(1600.0, 900.0);
	float n = hash(px + vec2(fract(TIME * 11.3) * 137.0, fract(TIME * 7.9) * 71.0));
	COLOR = vec4(vec3(n), amount);
}
"""

const WHO_COLOR := {
	"CLÁUDIO": Color(0.55, 0.88, 1.00),
	"O HOMEM": Color(0.95, 0.84, 0.66),
	"LEO": Color(0.96, 0.94, 0.88),
	"CLEIDE": Color(1.00, 0.80, 0.42),
	"ESPINELA": Color(0.96, 0.55, 0.42),
	"SOVEREIGN": Color(0.82, 0.72, 1.00),
}

var _root: Control
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _streak_rect: ColorRect
var _streak_mat: ShaderMaterial
var _streak := 0.0
var _streak_target := 0.0
var _pulse := 0.0
var _sub: PanelContainer
var _sub_who: Label
var _sub_text: Label
var _say_t := 0.0
var _skip: Label
var _title_box: VBoxContainer
var _title: Label
var _title_sub: Label
var _title_t := 0.0
var _fade: ColorRect


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var grade := ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gmat := ShaderMaterial.new()
	var gsh := Shader.new()
	gsh.code = GRADE_SHADER
	gmat.shader = gsh
	grade.material = gmat
	_root.add_child(grade)

	var grain := ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nmat := ShaderMaterial.new()
	var nsh := Shader.new()
	nsh.code = GRAIN_SHADER
	nmat.shader = nsh
	nmat.set_shader_parameter("amount", 0.0 if GameState.quality == "baixo" else 0.05)
	grain.material = nmat
	_root.add_child(grain)

	_streak_rect = ColorRect.new()
	_streak_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_streak_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_mat = ShaderMaterial.new()
	var ssh := Shader.new()
	ssh.code = STREAK_SHADER
	_streak_mat.shader = ssh
	_streak_mat.set_shader_parameter("strength", 0.0)
	_streak_rect.material = _streak_mat
	_root.add_child(_streak_rect)

	_bar_top = ColorRect.new()
	_bar_top.color = Color(0.005, 0.006, 0.008, 1.0)
	_bar_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar_top.offset_bottom = 0.0
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_top)

	_bar_bot = ColorRect.new()
	_bar_bot.color = Color(0.005, 0.006, 0.008, 1.0)
	_bar_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar_bot.offset_top = 0.0
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_bot)

	_sub = PanelContainer.new()
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.custom_minimum_size = Vector2(1100, 0)
	_sub.position = Vector2(-550, -230)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.015, 0.02, 0.72)
	sb.border_color = Color(0.42, 0.66, 0.76, 0.55)
	sb.border_width_left = 3
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.set_corner_radius_all(2)
	_sub.add_theme_stylebox_override("panel", sb)
	_root.add_child(_sub)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_sub.add_child(v)
	_sub_who = Label.new()
	_sub_who.add_theme_font_size_override("font_size", 13)
	_sub_who.add_theme_constant_override("outline_size", 4)
	_sub_who.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	v.add_child(_sub_who)
	_sub_text = Label.new()
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_text.custom_minimum_size = Vector2(1056, 0)
	_sub_text.add_theme_font_size_override("font_size", 21)
	_sub_text.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90))
	_sub_text.add_theme_constant_override("outline_size", 5)
	_sub_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	v.add_child(_sub_text)

	_skip = Label.new()
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.position = Vector2(-430, -64)
	_skip.custom_minimum_size = Vector2(410, 0)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.text = "Esc / B  ·  pular cena"
	_skip.add_theme_font_size_override("font_size", 14)
	_skip.add_theme_color_override("font_color", Color(0.62, 0.68, 0.72, 0.85))
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_skip)

	_title_box = VBoxContainer.new()
	_title_box.set_anchors_preset(Control.PRESET_CENTER)
	_title_box.position = Vector2(-600, -80)
	_title_box.custom_minimum_size = Vector2(1200, 0)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.modulate.a = 0.0
	_root.add_child(_title_box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_title_box.add_child(_title)
	_title_sub = Label.new()
	_title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub.add_theme_font_size_override("font_size", 18)
	_title_sub.add_theme_color_override("font_color", Color(0.86, 0.68, 0.36))
	_title_box.add_child(_title_sub)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


## Chamado pelo gerenciador depois de entrar na árvore.
func setup(_seq: Dictionary) -> void:
	var h := 104.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_bar_top, "offset_bottom", h, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bar_bot, "offset_top", -h, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_fade, "color:a", 0.0, 0.40)
	title(String(_seq.get("title", "")), String(_seq.get("subtitle", "")))


func _process(delta: float) -> void:
	if _say_t > 0.0:
		_say_t -= delta
		if _say_t <= 0.0:
			_sub.visible = false
	if _title_t > 0.0:
		_title_t -= delta
		if _title_t <= 0.0:
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_title_box, "modulate:a", 0.0, 0.6)
	_streak = lerpf(_streak, _streak_target, clampf(delta * 3.4, 0.0, 1.0))
	_pulse = maxf(0.0, _pulse - delta * 2.0)
	if _streak_mat:
		_streak_mat.set_shader_parameter("strength", _streak + _pulse)


func say(who: String, text: String, hold: float = 4.0) -> void:
	if _sub == null:
		return
	_sub_who.text = who
	_sub_who.add_theme_color_override("font_color", WHO_COLOR.get(who, Color(0.6, 0.86, 1.0)))
	_sub_text.text = text
	_sub.visible = true
	_say_t = maxf(hold, 1.6)
	var spoken := Voice.play(who, text)
	if spoken > 0.0:
		_say_t = maxf(_say_t, spoken + 0.5)
	Audio.play("ui", -26.0, 1.55)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_sub.modulate.a = 0.0
	tw.tween_property(_sub, "modulate:a", 1.0, 0.18)


func title(text: String, sub: String = "") -> void:
	if _title == null or text == "":
		return
	_title.text = text
	_title_sub.text = sub
	_title_t = 4.2
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_title_box, "modulate:a", 1.0, 0.7)


func set_skip_armed(armed: bool) -> void:
	if _skip == null:
		return
	_skip.text = "Esc / B de novo  ·  pular cena" if armed else "Esc / B  ·  pular cena"
	_skip.add_theme_color_override("font_color", Color(0.98, 0.78, 0.38, 0.95) if armed else Color(0.62, 0.68, 0.72, 0.85))


func set_streaks(value: float) -> void:
	_streak_target = clampf(value, 0.0, 1.2)


func pulse_streaks(amount: float) -> void:
	_pulse = maxf(_pulse, amount)


func fade_out(seconds: float) -> void:
	if _fade == null:
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", 1.0, seconds)
	await tw.finished
