extends Node2D

var jogo

func _process(_delta: float) -> void:
	visible=jogo.em_arraste
	if visible: queue_redraw()

func _draw() -> void:
	if not jogo.em_arraste or jogo.foco<0: return
	var carta: Control=jogo.tela.get_node_or_null("Copia%d" % jogo.foco)
	if not carta: return
	var inicio := carta.position+Vector2(75,-3)
	var fim := get_local_mouse_position()
	if inicio.distance_to(fim)<48: return
	var curvatura := (inicio+fim)*0.5+Vector2(0,-55)
	var indice := -1
	for i in 4:
		var a: Control=jogo.tela.get_node("Alvo%d" % i)
		if a.get_rect().has_point(fim) and a.destaque: indice=i
	var cor := Color("#ffe1aa") if indice<0 else (Color("#ffa25f") if indice==3 else Color("#c0f0c5"))
	for k in range(1,14):
		var t:=k/15.0
		var p:=inicio.bezier_interpolate(curvatura,curvatura,fim,t)
		draw_circle(p,1.6+1.3*t,Color(cor,0.45+0.45*t))
	var dir := (fim-curvatura).normalized()
	var asa := dir.orthogonal()*5.2
	draw_colored_polygon(PackedVector2Array([fim,fim-dir*13+asa,fim-dir*9,fim-dir*13-asa]),cor)
	var c: Dictionary=jogo.regras.carta(jogo.foco)
	if indice==3:
		var ganho := int(jogo.regras.bal.luz_queima+jogo.regras.bal.luz_forno[jogo.regras.s.salas[2]])
		jogo.instrucao.text="Queimar %s · %s · +%d Chama e +1 Cinza · perde a cópia" % [c.name,c.burn,ganho]
	elif indice>=0:
		jogo.instrucao.text="Jogar %s · %s" % [c.name,c.use]
	else:
		jogo.instrucao.text="Solte no alvo para jogar ou no braseiro para queimar."
