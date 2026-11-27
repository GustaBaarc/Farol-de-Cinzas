extends Control

var simbolo := ""
var valor := ""
var tom := Color.WHITE

func _draw() -> void:
	var p := Vector2(14,size.y/2)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142322eb"))
	draw_rect(Rect2(Vector2.ZERO,size),tom.darkened(0.42),false,1)
	match simbolo:
		"Guarda","Interceptação":
			var forma := PackedVector2Array([p+Vector2(-6,-7),p+Vector2(6,-7),p+Vector2(5,2),p+Vector2(0,7),p+Vector2(-5,2)])
			draw_colored_polygon(forma,tom)
			draw_line(p+Vector2(0,-4),p+Vector2(0,3),Color("#27404a"),1.4)
		"Veneno":
			draw_circle(p+Vector2(-2,-1),5,tom)
			draw_circle(p+Vector2(3,-4),3,tom)
			draw_circle(p+Vector2(3,5),2,tom)
			draw_circle(p+Vector2(-3,-2),1.4,Color("#25302c"))
		"Sangramento":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-8),p+Vector2(-5,1),p+Vector2(5,1)]),tom)
			draw_circle(p+Vector2(0,2),5,tom)
		"Brecha":
			draw_polyline(PackedVector2Array([p+Vector2(4,-8),p+Vector2(-3,0),p+Vector2(2,0),p+Vector2(-4,7)]),tom,2.4,true)
	draw_string(ThemeDB.fallback_font,Vector2(25,size.y/2+5),valor,HORIZONTAL_ALIGNMENT_LEFT,size.x-26,13,Color("#f7eddd"))
