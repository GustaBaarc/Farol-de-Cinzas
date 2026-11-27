extends Control

var indice := 0
var jogo
var fonte: Font
var destaque := false
var dentro := false

func _ready() -> void:
	mouse_entered.connect(func(): dentro=true; queue_redraw())
	mouse_exited.connect(func(): dentro=false; queue_redraw())

func _can_drop_data(_p: Vector2, item: Variant) -> bool:
	return item is int and not jogo.ocupado and jogo.regras.pode_jogar(item,indice==3,indice)

func _drop_data(_p: Vector2,item: Variant) -> void:
	jogo.call_deferred("soltar_carta",item,indice)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and jogo.foco>=0:
		jogo.call_deferred("soltar_carta",jogo.foco,indice)
		accept_event()

func _draw() -> void:
	var cor := Color("#ffbc79") if indice==3 else Color("#b9f0c7")
	if indice==2: cor=Color("#ffd396")
	if indice==3:
		var p := Vector2(size.x/2,44)
		draw_circle(p,39,Color("#221f20ed"))
		draw_arc(p,38,0,TAU,64,Color("#a28762"),1.25,true)
		draw_arc(p,33,0.2,PI-0.2,32,Color("#e5b174"),1.2,true)
		var chama := PackedVector2Array([p+Vector2(-13,6),p+Vector2(-12,-7),p+Vector2(-6,-3),p+Vector2(-2,-23),p+Vector2(5,-13),p+Vector2(9,-17),p+Vector2(14,1),p+Vector2(8,9)])
		draw_colored_polygon(chama,Color("#ee9657"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-6,6),p+Vector2(1,-8),p+Vector2(6,6)]),Color("#ffdd94"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-21,9),p+Vector2(21,9),p+Vector2(10,19),p+Vector2(-11,19)]),Color("#a77c57"))
		draw_string_outline(fonte,Vector2(0,108),"Queimar",HORIZONTAL_ALIGNMENT_CENTER,size.x,21,4,Color("#161416"))
		draw_string(fonte,Vector2(0,108),"Queimar",HORIZONTAL_ALIGNMENT_CENTER,size.x,21,Color("#f6d4a1"))
	if not destaque: return
	if indice==3:
		draw_arc(Vector2(size.x/2,44),42,0,TAU,72,cor,3 if dentro else 1.5,true)
	else:
		var r := Rect2(Vector2(2,2),size-Vector2(4,4))
		for canto in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			var p: Vector2 = r.position+canto*r.size
			var dir: Vector2 = Vector2.ONE-2*canto
			draw_polyline(PackedVector2Array([p+Vector2(17*dir.x,0),p,p+Vector2(0,17*dir.y)]),cor,2.5 if dentro else 1.2,true)
