extends SceneTree
## Mede contraste (luma média, desvio, faixa) de um recorte das capturas de rua.

func _luma(img: Image, rect: Rect2i) -> Array:
	var sum := 0.0
	var sum2 := 0.0
	var lo := 9.0
	var hi := -9.0
	var n := 0
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			var c := img.get_pixel(x, y)
			var l := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			sum += l
			sum2 += l * l
			lo = minf(lo, l)
			hi = maxf(hi, l)
			n += 1
	var mean := sum / float(n)
	var var_ := maxf(0.0, sum2 / float(n) - mean * mean)
	return [mean, sqrt(var_), lo, hi]

func _initialize() -> void:
	var rect := Rect2i(200, 120, 640, 300)
	for name in ["60-antes-rua", "61-depois-rua"]:
		var path := ProjectSettings.globalize_path("res://art/capturas/%s.png" % name)
		var img := Image.load_from_file(path)
		if img == null:
			print(name, ": falhou")
			continue
		var r := _luma(img, rect)
		print("%s: média=%.1f desvio=%.1f min=%.1f max=%.1f (0-255)" % [name, r[0] * 255.0, r[1] * 255.0, r[2] * 255.0, r[3] * 255.0])
	quit()
