extends RefCounted
class_name UIStyle
## Estilo comum dos painéis: chapa escura, filete ciano, detalhe dourado.
## Mesmo desenho do HUD e do menu principal.

const BG := Color(0.020, 0.028, 0.036, 0.96)
const BG_SOFT := Color(0.045, 0.055, 0.065, 0.97)
const CYAN := Color(0.30, 0.62, 0.74)
const CYAN_BRIGHT := Color(0.62, 0.90, 1.0)
const GOLD := Color(0.90, 0.64, 0.28)
const TEXT := Color(0.93, 0.91, 0.85)
const MUTED := Color(0.55, 0.63, 0.66)
const DIM := Color(0.36, 0.42, 0.45)
const GREEN := Color(0.48, 0.86, 0.58)


static func panel(alpha: float = 0.97, border: Color = CYAN) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(BG_SOFT.r, BG_SOFT.g, BG_SOFT.b, alpha)
	sb.border_color = Color(border.r, border.g, border.b, 0.42)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


static func button_style(active: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if active:
		sb.bg_color = Color(0.12, 0.17, 0.20, 0.95)
		sb.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.85)
	else:
		sb.bg_color = Color(0.055, 0.07, 0.08, 0.55)
		sb.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.22)
	sb.border_width_left = 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 18
	sb.set_corner_radius_all(2)
	return sb


static func tab(button: Button, active: bool, size: int = 18) -> void:
	var normal := button_style(active)
	var hover := button_style(active)
	hover.bg_color = Color(0.17, 0.23, 0.27, 0.95)
	hover.border_color = Color(CYAN_BRIGHT.r, CYAN_BRIGHT.g, CYAN_BRIGHT.b, 0.80)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.95)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", TEXT if active else Color(0.74, 0.80, 0.82))
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_focus_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT


static func small_button(text: String, size: int = 15) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.09, 0.105, 0.9)
	normal.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.35)
	normal.set_border_width_all(1)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.set_corner_radius_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.22, 0.25, 0.95)
	hover.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.85)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_focus_color", TEXT)
	b.focus_entered.connect(func() -> void: Audio.play("ui", -24.0, 1.25))
	return b


static func label(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func rule(color: Color = CYAN) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.color = Color(color.r, color.g, color.b, 0.38)
	return r


static func bar(fill: Color = GOLD) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.12, 0.14, 0.9)
	bg.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.30)
	bg.set_border_width_all(1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(1)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fg)
	return p
