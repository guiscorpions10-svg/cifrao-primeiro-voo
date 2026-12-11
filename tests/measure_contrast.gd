extends SceneTree
## Mede a leitura do peitoral do Leo na captura: média, desvio e % de pretos.

func _initialize() -> void:
	var img := Image.load_from_file("/workspace/chats/38c696d682c9a7129ca57c32/art/capturas/33-rua-luz.png")
	if img == null:
		print("FALHA: sem imagem")
		quit()
		return
	var regions := {
		"peitoral": Rect2i(509, 364, 18, 16),
		"capacete": Rect2i(504, 342, 28, 18),
		"pernas": Rect2i(504, 455, 30, 70),
		"asfalto": Rect2i(200, 600, 120, 30),
	}
	for name in regions:
		var r: Rect2i = regions[name]
		var total := 0.0
		var total_sq := 0.0
		var dark := 0
		var lo := 255
		var hi := 0
		var n := 0
		for y in range(r.position.y, r.position.y + r.size.y):
			for x in range(r.position.x, r.position.x + r.size.x):
				var c := img.get_pixel(x, y)
				var lum := (c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722) * 255.0
				total += lum
				total_sq += lum * lum
				if lum < 12.0:
					dark += 1
				lo = mini(lo, int(lum))
				hi = maxi(hi, int(lum))
				n += 1
		var mean := total / float(n)
		var var_ := maxf(0.0, total_sq / float(n) - mean * mean)
		print("%s: media=%.1f desvio=%.1f min=%d max=%d pretos=%.0f%%" % [name, mean, sqrt(var_), lo, hi, 100.0 * float(dark) / float(n)])
	quit()
