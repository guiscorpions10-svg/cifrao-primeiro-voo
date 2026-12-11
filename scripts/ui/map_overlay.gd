extends Control
class_name MapOverlay
## Mapa inteiro de Santa Dalva, desenhado como planta de engenharia.
## Bairros nomeados, ruas, pontos de interesse e as 10 missões do capítulo 1
## (concluída, atual, bloqueada). Zoom e pan com mouse, roda e toque.

const MAP_SIZE := Vector2(1400.0, 980.0)
const BG := Color(0.028, 0.037, 0.045)
const BG_LAND := Color(0.045, 0.055, 0.062)
const BLOCK := Color(0.062, 0.074, 0.082)
const ROAD := Color(0.115, 0.135, 0.145)
const ROAD_MAIN := Color(0.165, 0.190, 0.196)
const RAIL := Color(0.235, 0.215, 0.185)
const CYAN := Color(0.36, 0.70, 0.82)
const GOLD := Color(0.92, 0.68, 0.30)
const GREEN := Color(0.48, 0.86, 0.58)
const MUTED := Color(0.52, 0.60, 0.64)
const TEXT := Color(0.90, 0.91, 0.88)

const DISTRICTS := [
	{"name": "MORRO DO SINAL", "rect": Rect2(60, 50, 340, 240), "color": Color(0.070, 0.082, 0.066)},
	{"name": "BAIRRO AEROCLUBE", "rect": Rect2(1010, 50, 330, 220), "color": Color(0.056, 0.070, 0.078)},
	{"name": "VILA ESPERANÇA", "rect": Rect2(430, 300, 330, 300), "color": Color(0.060, 0.068, 0.074)},
	{"name": "CENTRO FINANCEIRO", "rect": Rect2(790, 260, 360, 340), "color": Color(0.070, 0.078, 0.090)},
	{"name": "VILA ZINCO", "rect": Rect2(60, 520, 380, 380), "color": Color(0.062, 0.070, 0.066)},
	{"name": "BAIXADA DOS TRILHOS", "rect": Rect2(430, 640, 330, 280), "color": Color(0.074, 0.068, 0.060)},
	{"name": "DOCA SECA", "rect": Rect2(1010, 640, 330, 280), "color": Color(0.058, 0.070, 0.076)},
]

const ROADS := [
	{"a": Vector2(40, 470), "b": Vector2(1360, 470), "w": 20.0, "main": true},
	{"a": Vector2(760, 40), "b": Vector2(760, 940), "w": 16.0, "main": true},
	{"a": Vector2(80, 610), "b": Vector2(250, 660), "w": 11.0, "main": true},
	{"a": Vector2(250, 660), "b": Vector2(430, 700), "w": 9.0, "main": false},
	{"a": Vector2(860, 600), "b": Vector2(1180, 770), "w": 11.0, "main": true},
	{"a": Vector2(250, 320), "b": Vector2(190, 530), "w": 8.0, "main": false},
	{"a": Vector2(1000, 250), "b": Vector2(1180, 300), "w": 9.0, "main": false},
	{"a": Vector2(430, 770), "b": Vector2(1010, 720), "w": 8.0, "main": false},
	{"a": Vector2(1010, 720), "b": Vector2(1360, 740), "w": 8.0, "main": false},
]

const POIS := [
	{"id": "oficina", "pos": Vector2(240, 690), "kind": "casa", "name": "OFICINA DO LEO", "sub": "Rua da Vala, 812"},
	{"id": "bar", "pos": Vector2(365, 612), "kind": "bar", "name": "BAR DA CLEIDE", "sub": "telhado do primeiro pouso"},
	{"id": "ferro", "pos": Vector2(145, 770), "kind": "loja", "name": "FERRO-VELHO DO NIVALDO", "sub": "sucata por quilo"},
	{"id": "viaduto", "pos": Vector2(345, 528), "kind": "obra", "name": "VIADUTO DO ZINCO", "sub": "cabo de 13,8 kV"},
	{"id": "trilhos", "pos": Vector2(600, 792), "kind": "sucata", "name": "BAIXADA DOS TRILHOS", "sub": "desmanche dos Trilhos"},
	{"id": "doca", "pos": Vector2(1180, 762), "kind": "porto", "name": "DOCA SECA", "sub": "2.400 contêineres"},
	{"id": "torre", "pos": Vector2(905, 372), "kind": "torre", "name": "TORRE SOVEREIGN", "sub": "74 andares · cofre 2"},
	{"id": "aero", "pos": Vector2(1170, 138), "kind": "pista", "name": "AEROCLUBE", "sub": "pista de 1.400 m"},
	{"id": "morro", "pos": Vector2(205, 150), "kind": "antena", "name": "MORRO DO SINAL", "sub": "sete torres"},
	{"id": "dp", "pos": Vector2(842, 562), "kind": "dp", "name": "4º DP", "sub": "delegacia"},
]

## Rótulo de cada missão: deslocamento e alinhamento para não sobrepor.
const MISSION_LABEL := {
	"m01": {"off": Vector2(26, 30), "align": "left"},
	"m02": {"off": Vector2(22, -10), "align": "left"},
	"m03": {"off": Vector2(22, 26), "align": "left"},
	"m04": {"off": Vector2(18, -34), "align": "left"},
	"m05": {"off": Vector2(-18, 58), "align": "right"},
	"m06": {"off": Vector2(22, -6), "align": "left"},
	"m07": {"off": Vector2(-20, 6), "align": "right"},
	"m08": {"off": Vector2(28, 2), "align": "left"},
	"m09": {"off": Vector2(22, -10), "align": "left"},
	"m10": {"off": Vector2(-20, -28), "align": "right"}
}

## Onde cada missão do capítulo 1 acontece no mapa.
const MISSION_POS := {
	"m01": Vector2(345, 528),
	"m02": Vector2(905, 372),
	"m03": Vector2(940, 404),
	"m04": Vector2(600, 792),
	"m05": Vector2(240, 690),
	"m06": Vector2(205, 150),
	"m07": Vector2(1180, 762),
	"m08": Vector2(842, 562),
	"m09": Vector2(560, 430),
	"m10": Vector2(870, 340),
}

var zoom := 0.72
var min_zoom := 0.45
var max_zoom := 2.6
var pan := Vector2.ZERO

var _font: Font
var _drag := false
var _drag_moved := 0.0
var _pulse := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_font = ThemeDB.fallback_font
	_build_zoom_buttons()
	call_deferred("fit")


func _build_zoom_buttons() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.position = Vector2(-186, 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for spec in [["+", 1.28], ["−", 0.78], ["⌂", 0.0]]:
		var b := UIStyle.small_button(String(spec[0]), 18)
		b.custom_minimum_size = Vector2(52, 38)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var f: float = float(spec[1])
		b.pressed.connect(func() -> void:
			Audio.play("ui", -18.0, 1.1)
			if f == 0.0:
				fit()
			else:
				_zoom_at(size * 0.5, f))
		row.add_child(b)


func fit() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	# deixa uma faixa livre embaixo para a legenda
	var z := minf((size.x - 20.0) / MAP_SIZE.x, (size.y - 74.0) / MAP_SIZE.y)
	zoom = clampf(z, min_zoom, max_zoom)
	min_zoom = minf(z * 0.9, zoom)
	pan = Vector2(0, -18)
	queue_redraw()


func _advance(delta: float) -> void:
	_pulse += delta


func _process(delta: float) -> void:
	if visible:
		_pulse += delta
		queue_redraw()


func _map_origin() -> Vector2:
	return size * 0.5 + pan - MAP_SIZE * 0.5 * zoom


func _clamp_pan() -> void:
	var limit := (MAP_SIZE * zoom - size) * 0.5
	if limit.x < 0.0:
		limit.x = 0.0
	if limit.y < 0.0:
		limit.y = 0.0
	pan.x = clampf(pan.x, -limit.x - 40.0, limit.x + 40.0)
	pan.y = clampf(pan.y, -limit.y - 40.0, limit.y + 40.0)


func _zoom_at(at: Vector2, factor: float) -> void:
	var before := (at - _map_origin()) / zoom
	var old := zoom
	zoom = clampf(zoom * factor, min_zoom, max_zoom)
	if is_equal_approx(old, zoom):
		return
	pan = at - size * 0.5 - before * zoom + MAP_SIZE * 0.5 * zoom
	_clamp_pan()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.16)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 0.86)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
			_drag_moved = 0.0
			if mb.pressed:
				grab_focus()
			accept_event()
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		_drag_moved += mm.relative.length()
		pan += mm.relative
		_clamp_pan()
		queue_redraw()
		accept_event()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		_zoom_at(mg.position, mg.factor)
		accept_event()
	elif event is InputEventPanGesture:
		pan -= (event as InputEventPanGesture).delta * 6.0
		_clamp_pan()
		queue_redraw()
		accept_event()


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	if size.x < 20.0 or size.y < 20.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_set_transform(_map_origin(), 0.0, Vector2(zoom, zoom))

	_draw_grid()
	_draw_blocks()
	_draw_districts()
	_draw_rails()
	_draw_roads()
	_draw_road_names()
	_draw_district_names()
	_draw_missions()
	_draw_pois()
	_draw_player()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_legend()


func _draw_grid() -> void:
	var c := Color(0.14, 0.18, 0.20, 0.18)
	for x in range(0, int(MAP_SIZE.x) + 1, 100):
		draw_line(Vector2(x, 0), Vector2(x, MAP_SIZE.y), c, 1.0)
	for y in range(0, int(MAP_SIZE.y) + 1, 100):
		draw_line(Vector2(0, y), Vector2(MAP_SIZE.x, y), c, 1.0)


func _draw_blocks() -> void:
	# Quarteirões genéricos dentro de cada bairro, com recorte para não invadir rua.
	for d in DISTRICTS:
		var r: Rect2 = d["rect"]
		var base: Color = d["color"]
		draw_rect(r, Color(base.r, base.g, base.b, 0.55))
		var step := 66.0
		var x := r.position.x + 14.0
		while x + 44.0 < r.end.x - 10.0:
			var y := r.position.y + 16.0
			while y + 38.0 < r.end.y - 10.0:
				var wr := 44.0 + fmod(x * 3.1 + y * 1.7, 14.0)
				var hr := 34.0 + fmod(x * 1.3 + y * 2.9, 16.0)
				if fmod(x + y, 4.0) > 0.8:
					draw_rect(Rect2(x, y, wr, hr), BLOCK)
				y += step
			x += step


func _draw_districts() -> void:
	for d in DISTRICTS:
		var r: Rect2 = d["rect"]
		draw_rect(r, Color(0.32, 0.45, 0.50, 0.30), false, 1.5)


func _draw_rails() -> void:
	var a := Vector2(430, 812)
	var b := Vector2(1010, 742)
	draw_line(a, b, RAIL, 4.0)
	draw_dashed_line(a, b, Color(0.10, 0.09, 0.08), 2.0, 10.0)
	for i in range(0, 9):
		var t := float(i) / 8.0
		var p := a.lerp(b, t)
		draw_line(p + Vector2(-7, -7), p + Vector2(7, 7), RAIL, 2.0)
	draw_string(_font, Vector2(560, 838), "linha férrea desativada 2009", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.55, 0.48, 0.40))


func _draw_roads() -> void:
	for r in ROADS:
		var a: Vector2 = r["a"]
		var b: Vector2 = r["b"]
		var w: float = r["w"]
		var main: bool = r["main"]
		draw_line(a, b, Color(0.02, 0.025, 0.03, 0.9), w + 5.0)
		draw_line(a, b, ROAD_MAIN if main else ROAD, w)
		if main:
			draw_dashed_line(a, b, Color(0.95, 0.74, 0.32, 0.35), 1.6, 22.0)


func _draw_road_names() -> void:
	draw_string(_font, Vector2(470, 462), "AVENIDA CORRETORA", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.68, 0.70, 0.66))
	draw_string(_font, Vector2(772, 180), "AV. CENTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.68, 0.70, 0.66))
	draw_string(_font, Vector2(96, 652), "RUA DA VALA", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.78, 0.74, 0.62))
	draw_string(_font, Vector2(982, 702), "VIA DO PORTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.68, 0.70, 0.66))


func _draw_district_names() -> void:
	for d in DISTRICTS:
		var r: Rect2 = d["rect"]
		var p := Vector2(r.position.x + 14.0, r.position.y + 30.0)
		draw_rect(Rect2(p + Vector2(-4, -20), Vector2(_font.get_string_size(String(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 8, 26)), Color(0.02, 0.03, 0.04, 0.55))
		draw_string(_font, p, String(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.66, 0.80, 0.84, 0.86))


func _draw_missions() -> void:
	for i in GameState.CHAPTER_MISSIONS.size():
		var m: Dictionary = GameState.CHAPTER_MISSIONS[i]
		var id := String(m["id"])
		if not MISSION_POS.has(id):
			continue
		var p: Vector2 = MISSION_POS[id]
		var state := GameState.mission_state(id)
		var col := MUTED
		var fill := Color(0.10, 0.12, 0.13, 0.85)
		var ring := 16.0
		if state == "done":
			col = GREEN
			fill = Color(0.16, 0.34, 0.20, 0.90)
		elif state == "current":
			col = GOLD
			fill = Color(0.42, 0.28, 0.08, 0.95)
			var beat := 0.5 + 0.5 * sin(_pulse * 2.6)
			draw_circle(p, ring + 12.0 + 6.0 * beat, Color(GOLD.r, GOLD.g, GOLD.b, 0.10 + 0.10 * beat))
			draw_arc(p, ring + 9.0 + 4.0 * beat, 0.0, TAU, 40, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 2.0)
		draw_circle(p, ring, fill)
		draw_arc(p, ring, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.95), 2.4)
		var num := "%02d" % (i + 1)
		var tw := _font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(_font, p + Vector2(-tw * 0.5, 6), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
		if state == "done":
			draw_line(p + Vector2(-7, 1), p + Vector2(-2, 6), GREEN, 2.4)
			draw_line(p + Vector2(-2, 6), p + Vector2(7, -5), GREEN, 2.4)
		elif state == "locked":
			draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 8)), col, false, 1.6)

		# nome da missão, com chapa escura atrás para não se perder no mapa
		var spec: Dictionary = MISSION_LABEL.get(id, {"off": Vector2(ring + 8.0, -4.0), "align": "left"})
		var off: Vector2 = spec["off"]
		var name_size := 23 if state == "current" else 21
		var label_pos := p + off + Vector2(0, 6)
		var txt := String(m["name"])
		var text_w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
		if String(spec["align"]) == "right":
			label_pos.x -= text_w
		var anchor := p + off
		draw_line(anchor, p + Vector2(-signf(off.x) * ring * 0.9, -signf(off.y) * ring * 0.9), Color(col.r, col.g, col.b, 0.35), 1.4)
		draw_rect(Rect2(label_pos + Vector2(-5, -name_size), Vector2(text_w + 10, name_size + 8)), Color(0.02, 0.03, 0.04, 0.80))
		var name_col := TEXT if state != "locked" else Color(0.66, 0.70, 0.70)
		draw_string(_font, label_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, GOLD if state == "current" else name_col)
		if state == "current":
			var sub := "AQUI AGORA · " + String(m["place"])
			var sw := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_rect(Rect2(label_pos + Vector2(-5, 8), Vector2(maxf(sw, text_w) + 10, 22)), Color(0.02, 0.03, 0.04, 0.80))
			draw_string(_font, label_pos + Vector2(0, 25), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.94, 0.80, 0.52))
		elif state == "locked":
			draw_string(_font, label_pos + Vector2(0, 19), "bloqueada", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.52, 0.56, 0.56))


func _draw_pois() -> void:
	for p in POIS:
		var pos: Vector2 = p["pos"]
		var kind := String(p["kind"])
		var col := Color(0.58, 0.76, 0.86)
		match kind:
			"casa":
				col = GREEN
			"torre":
				col = Color(0.82, 0.60, 0.94)
			"porto", "sucata", "obra":
				col = Color(0.78, 0.66, 0.46)
			"bar":
				col = GOLD
		draw_circle(pos, 7.0, Color(0.03, 0.04, 0.05, 0.9))
		draw_circle(pos, 4.5, col)
		if kind == "casa":
			draw_rect(Rect2(pos + Vector2(-13, -13), Vector2(26, 26)), col, false, 2.0)
		# só os pontos sem missão em cima ganham nome, para não duplicar rótulo
		if not ["oficina", "bar", "ferro", "aero"].has(String(p["id"])):
			continue
		var name := String(p["name"])
		var np := pos + Vector2(16, 20)
		if String(p["id"]) == "oficina":
			np = pos + Vector2(-14, -22)
		var nw := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		if String(p["id"]) == "oficina":
			np.x -= nw
		draw_rect(Rect2(np + Vector2(-4, -14), Vector2(nw + 8, 20)), Color(0.02, 0.03, 0.04, 0.72))
		draw_string(_font, np, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.70, 0.78, 0.80))


func _draw_player() -> void:
	var home: Vector2 = Vector2(240, 690)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var p := home
	if player:
		var w := player.global_position
		p = home + Vector2(w.x, w.z) * 3.2
		p.x = clampf(p.x, 70.0, 1330.0)
		p.y = clampf(p.y, 60.0, 920.0)
	var beat := 0.5 + 0.5 * sin(_pulse * 3.4)
	draw_circle(p, 13.0 + 6.0 * beat, Color(CYAN.r, CYAN.g, CYAN.b, 0.14 + 0.12 * beat))
	draw_circle(p, 8.0, Color(0.05, 0.10, 0.13, 1.0))
	draw_arc(p, 8.0, 0.0, TAU, 28, CYAN, 2.2)
	# seta apontando para onde a câmera olha
	var dir := Vector2.UP
	var cam_node = player.get("cam") if player else null
	if cam_node is Camera3D:
		var f: Vector3 = -(cam_node as Camera3D).global_transform.basis.z
		if Vector2(f.x, f.z).length() > 0.01:
			dir = Vector2(f.x, f.z).normalized()
	draw_line(p, p + dir * 20.0, CYAN, 3.0)
	var tri := PackedVector2Array([p + dir * 26.0, p + dir.rotated(2.5) * 18.0, p + dir.rotated(-2.5) * 18.0])
	draw_colored_polygon(tri, CYAN)
	draw_string(_font, p + Vector2(14, -12), "VOCÊ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CYAN)


func _draw_legend() -> void:
	var y := size.y - 62.0
	draw_rect(Rect2(0, y - 12, size.x, 74), Color(0.020, 0.030, 0.040, 0.96))
	draw_line(Vector2(0, y - 12), Vector2(size.x, y - 12), Color(0.30, 0.52, 0.60, 0.35), 1.0)
	draw_circle(Vector2(32, y + 12), 7.0, GOLD)
	draw_string(_font, Vector2(48, y + 18), "missão atual", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	draw_circle(Vector2(180, y + 12), 7.0, GREEN)
	draw_string(_font, Vector2(196, y + 18), "concluída", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	draw_circle(Vector2(300, y + 12), 7.0, MUTED)
	draw_string(_font, Vector2(316, y + 18), "bloqueada", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	draw_circle(Vector2(32, y + 42), 7.0, CYAN)
	draw_string(_font, Vector2(48, y + 48), "sua posição", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	draw_string(_font, Vector2(180, y + 48), "roda/pinça dá zoom · arraste move", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
