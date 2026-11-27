extends Control

signal escolhido(indice: int)
const PONTOS := [Vector2(70, 205), Vector2(221, 103), Vector2(235, 295),
	Vector2(570, 190), Vector2(400, 81), Vector2(399, 294)]
const NOMES := ["Estufa","Oficina","Fornalha","Observatório","Cisterna","Refúgio"]
var niveis: Array = []
const OURO := Color("#d3ae72")
var selecionado := 0
var fonte: Font
var tempo := 0.0
var costas: Array[PackedVector2Array] = []

func _ready() -> void:
	size = Vector2(645, 410)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 6180
	for j in range(2):
		var margem := PackedVector2Array()
		for x in range(0, 647, 8):
			var y := sin(x * 0.016 + j * 2.0) * 22 + sin(x * 0.045) * 5 + rng.randf_range(-4, 4)
			margem.append(Vector2(x, 40 + y if j == 0 else 377 - y))
		costas.append(margem)
	for i in range(PONTOS.size()):
		var b := Button.new()
		b.flat = true
		b.tooltip_text = NOMES[i]
		b.position = PONTOS[i] - Vector2(32, 28)
		b.size = Vector2(64, 66)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for estado in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		b.pressed.connect(func(): escolhido.emit(i))
		add_child(b)

func _process(delta: float) -> void:
	tempo += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#162e30"))
	for j in range(costas.size()):
		var linha := costas[j]
		var terra := linha.duplicate()
		var borda := 0.0 if j == 0 else 410.0
		terra.append(Vector2(640, borda))
		terra.append(Vector2(0, borda))
		draw_colored_polygon(terra, Color("#32403a"))
		draw_polyline(linha, Color("#847958"), 1.5, true)
		for k in range(1, 4):
			var eco := linha.duplicate()
			for m in range(eco.size()):
				eco[m].y += k * (4.0 if j == 0 else -4.0)
			draw_polyline(eco, Color(0.61, 0.63, 0.49, 0.16), 1, true)
	for i in range(7):
		draw_line(Vector2(25 + i * 93, 0), Vector2(145 + i * 84, 410), Color(0.74, 0.69, 0.52, 0.12), 1)
	for i in range(5):
		draw_line(Vector2(0, 67 + i * 70), Vector2(645, 14 + i * 70), Color(0.74, 0.69, 0.52, 0.12), 1)
	for i in range(PONTOS.size()):
		var p: Vector2 = PONTOS[i]
		var tinta := OURO if niveis[i] > 0 or i == selecionado else Color("#87918b")
		draw_circle(p, 21, Color("#112326"))
		draw_arc(p, 22, 0, TAU, 40, tinta, 1.5, true)
		if i == selecionado:
			draw_arc(p, 27 + sin(tempo * 2.2), 0, TAU, 48, Color("#f0cf95"), 1.6, true)
		icone([2,5,3,4,1,0][i], p, tinta)
		draw_string_outline(fonte, p + Vector2(-61, 47), NOMES[i] + " · " + str(niveis[i]), HORIZONTAL_ALIGNMENT_CENTER, 122, 16, 5, Color("#182b2a"))
		draw_string(fonte, p + Vector2(-61, 47), NOMES[i] + " · " + str(niveis[i]), HORIZONTAL_ALIGNMENT_CENTER, 122, 16, Color("#efe1bf"))
	draw_rect(Rect2(0, 0, 645, 410), Color("#827653"), false, 1)
	var c := Vector2(568, 339)
	for i in range(8):
		var v := Vector2.UP.rotated(i * PI / 4)
		var r := 18.0 if i % 2 == 0 else 10.0
		draw_colored_polygon(PackedVector2Array([c + v * r, c + v.rotated(PI / 2) * 3, c]), Color("#a89772"))
	draw_arc(c, 14, 0, TAU, 32, Color("#7d806d"), 1, true)

func icone(i: int, p: Vector2, tinta: Color) -> void:
	if i == 0:
		draw_line(p + Vector2(-13, 2), p + Vector2(13, 2), tinta, 2)
		draw_arc(p + Vector2(0, 8), 7, PI, TAU, 12, tinta, 2)
		for x in [-11, 11]:
			draw_line(p + Vector2(x, -8), p + Vector2(x, 8), tinta, 2)
	elif i == 1 or i == 3:
		var ponta := p + Vector2(1, -13)
		draw_colored_polygon(PackedVector2Array([ponta,p+Vector2(9,2),p+Vector2(6,9),p+Vector2(0,12),p+Vector2(-7,8),p+Vector2(-9,2)]), tinta)
		draw_line(p + Vector2(1, 5), p + Vector2(3, 8), Color("#273831"), 2)
	elif i == 2:
		draw_polyline(PackedVector2Array([p+Vector2(-9,9),p+Vector2(-5,-3),p+Vector2(9,-10),p+Vector2(5,3),p+Vector2(-9,9)]),tinta,2,true)
		draw_line(p+Vector2(-10,12), p+Vector2(6,-6), tinta, 2)
	elif i == 4:
		draw_arc(p, 10, 0, TAU, 28, tinta, 2)
		draw_line(p+Vector2(-10,11), p+Vector2(10,-11), tinta, 2)
		draw_circle(p, 3, tinta)
	else:
		draw_polyline(PackedVector2Array([p+Vector2(-7,-9),p+Vector2(7,-9),p+Vector2(4,-4),p+Vector2(9,3),p+Vector2(6,10),p+Vector2(-6,10),p+Vector2(-9,3),p+Vector2(-4,-4),p+Vector2(-7,-9)]),tinta,2,true)
