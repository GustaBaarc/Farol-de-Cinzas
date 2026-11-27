extends Node2D

signal terminou
var arte: Texture2D
var tipo: String
var inicio: Vector2
var destino: Vector2
var cor: Color
var tempo := 0.0
var duracao := 0.32
var texto := ""

func _process(delta: float) -> void:
	tempo += delta
	if tempo >= duracao:
		set_process(false)
		terminou.emit()
		queue_free()
	else:
		queue_redraw()

func ponto(t: float) -> Vector2:
	return inicio.lerp(destino, t) - Vector2(0, sin(t * PI) * 53.0)

func _draw() -> void:
	var t := clampf(tempo / duracao, 0, 1)
	var luz := Color(cor, 1 - t)
	if tipo == "sacrificio" and arte:
		var altura := 76.0*(1.0-t)
		var topo := destino+Vector2(-38,-38-22*t)
		draw_texture_rect_region(arte,Rect2(topo,Vector2(76,altura)),Rect2(Vector2.ZERO,Vector2(arte.get_width(),arte.get_height()*(1.0-t))))
		draw_line(topo+Vector2(0,altura),topo+Vector2(76,altura),Color(1,0.66,0.24,1.0-t),3.0)
	elif tipo == "voo":
		for k in range(14, -1, -1):
			var u := maxf(0, t - k * 0.014)
			var p := ponto(u)
			var forca := (15 - k) / 15.0
			draw_circle(p, 3 + 9 * forca, Color(cor, 0.06 + forca * 0.18))
			draw_circle(p + Vector2(0, sin(k * 2.0 + t * 17) * k * 0.60), 1 + forca * 3, Color(cor, forca))
		draw_circle(ponto(t), 4.2, Color("#fff0bd"))
	elif tipo == "corte":
		var sentido := 1.0 if destino.x >= inicio.x else -1.0
		var fita := PackedVector2Array()
		var limite := minf(t * 2.8, 1.0)
		for k in range(13):
			var u := limite * k / 12.0
			fita.append(destino + Vector2((u - 0.55) * 134 * sentido, 44 - u * 108 + 18 * sin(u * PI)))
		for k in range(12, -1, -1):
			var u := limite * k / 12.0
			fita.append(destino + Vector2((u - 0.55) * 134 * sentido, 44 - u * 108 + 32 * sin(u * PI)))
		if limite > 0.02:
			draw_colored_polygon(fita, Color("#ffe7be") * Color(1, 1, 1, 1 - t))
	elif tipo == "guarda":
		var p := destino
		var forma := PackedVector2Array([p + Vector2(-40, -36), p + Vector2(0, -53), p + Vector2(40, -36), p + Vector2(35, 8), p + Vector2(0, 38), p + Vector2(-35, 8), p + Vector2(-40, -36)])
		draw_colored_polygon(forma, Color(cor, (1 - t) * 0.20))
		draw_polyline(forma, luz, 3, true)
	elif tipo == "onda":
		for i in range(3):
			draw_arc(destino, 12 + 83 * t + i * 8, 0, TAU, 64, Color(cor, (1 - t) * (0.6 - i * 0.15)), 2, true)
	elif tipo == "cacos":
		for i in 9:
			var direcao := Vector2.from_angle(i*TAU/9.0)
			var p := destino + direcao*85*t + Vector2.DOWN*55*t*t
			var lado := direcao.orthogonal()*(6.0-3*t)
			draw_colored_polygon(PackedVector2Array([p-lado,p+lado,p+direcao*13]),luz)
	elif tipo == "numero":
		var p := destino - Vector2(0, 48 * t)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0.04, 0.06, 0.06, minf(1, (1 - t) * 4)))
		draw_string(font, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(cor, minf(1, (1 - t) * 4)))
	else:
		var fogo := tipo == "cinza"
		for i in range(20):
			var a := i * 2.39996
			var raio := (18 + (i * 17) % 55) * t
			var p := destino + Vector2(cos(a), sin(a)) * raio
			p.y -= (49 * t * t if fogo else 0.0)
			draw_line(p, p + Vector2(cos(a), sin(a)) * (1 - t) * 10, luz, 2 + i % 3, true)
