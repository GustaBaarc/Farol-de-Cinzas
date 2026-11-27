extends Control

signal examinada(uid: int)
signal pegou(uid: int)
var uid := -1
var dados: Dictionary
var arte: Texture2D
var serifa: Font
var disponivel := true
var marcada := false
var sobre := false
var fantasma := false
var suspensa := false
var levante := 0.0
const TAM := Vector2(162,214)
const OURO := Color("#d7b77e")

func _ready() -> void:
	size=TAM
	custom_minimum_size=TAM
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if fantasma:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		return
	mouse_entered.connect(func(): sobre=true; elevar())
	mouse_exited.connect(func(): sobre=false; elevar())
	focus_entered.connect(func(): marcada=true; elevar())
	focus_exited.connect(func(): marcada=false; elevar())
	focus_mode=FOCUS_ALL

func elevar() -> void:
	z_index=12 if sobre or marcada else 0
	queue_redraw()

func _process(dt: float) -> void:
	var fim := 13.0 if (sobre or marcada) and not fantasma and not suspensa else 0.0
	if levante!=fim:
		levante=move_toward(levante,fim,dt*190)
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		examinada.emit(uid)
	elif e.is_action_pressed("ui_accept"):
		examinada.emit(uid)
		accept_event()

func _get_drag_data(_p: Vector2) -> Variant:
	if not disponivel or fantasma: return null
	var copia = get_script().new()
	copia.dados=dados
	copia.arte=arte
	copia.serifa=serifa
	copia.fantasma=true
	var suporte := Control.new()
	suporte.add_child(copia)
	copia.scale=Vector2.ONE*0.72
	copia.position=Vector2(-TAM.x*0.36,-TAM.y*0.72-12)
	copia.rotation=-0.04
	set_drag_preview(suporte)
	suspensa=true
	modulate.a=0.25
	pegou.emit(uid)
	return uid

func _notification(tipo: int) -> void:
	if tipo==NOTIFICATION_DRAG_END and suspensa:
		suspensa=false
		modulate.a=1.0
		elevar()

func moldura(r: Rect2,cor: Color,borda: Color,raio: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color=cor
	box.border_color=borda
	box.set_border_width_all(2)
	box.set_corner_radius_all(raio)
	draw_style_box(box,r)

func _draw() -> void:
	if dados.is_empty() or not arte: return
	draw_set_transform(Vector2(0,-levante))
	var w := TAM.x
	var tinta := Color("#34796f") if int(dados.owner)==0 else Color("#b36146")
	var clara := Color("#25574f") if int(dados.owner)==0 else Color("#7d3f32")
	var linha := Color("#fff0bb") if sobre or marcada else Color("#172a3a")
	moldura(Rect2(3,5,w,214),Color(0.02,0.02,0.025,0.68),Color.TRANSPARENT,9)
	moldura(Rect2(0,0,w,214),tinta,linha,8)
	draw_rect(Rect2(4,4,w-8,206),linha.darkened(0.33),false,1)
	draw_texture_rect(arte,Rect2(7,7,w-14,102),false,Color.WHITE if disponivel else Color("#a19c94"))
	draw_rect(Rect2(7,109,w-14,99),Color("#eae7cb") if int(dados.owner)==0 else Color("#f2dfbf"))
	draw_line(Vector2(7,109),Vector2(w-7,109),OURO,1.5)
	draw_circle(Vector2(17,17),14.5,Color("#24344a"))
	draw_arc(Vector2(17,17),13,0,TAU,36,OURO,1.6,true)
	draw_string(serifa,Vector2(4,23),str(int(dados.custo)),HORIZONTAL_ALIGNMENT_CENTER,26,18,Color.WHITE)
	var fonte := ThemeDB.fallback_font
	var titulo_tam := 16 if dados.name.length()<17 else 14
	draw_string(serifa,Vector2(7,132),dados.name,HORIZONTAL_ALIGNMENT_CENTER,w-14,titulo_tam,Color("#233043"))
	draw_multiline_string(fonte,Vector2(11,154),dados.use,HORIZONTAL_ALIGNMENT_CENTER,w-22,13,2,Color("#283443"))
	draw_line(Vector2(35,180),Vector2(w-35,180),Color("#ad9475"),1)
	draw_string(fonte,Vector2(6,197),"BRUXA" if int(dados.owner)==0 else "OLEIRO",HORIZONTAL_ALIGNMENT_CENTER,w-12,11,clara)
