extends Node2D

const TAM := Vector2(1200,790)
const AMBIENTES := ["travessia","reservatorio","jardim","forja"]
const PISO := [0.614,0.614,0.617,0.607]
const BASE := [Vector2(241,476),Vector2(431,486),Vector2(912,483)]
const ALTURAS := [216,240,249,234,263,284]
var texturas := {}
var figuras: Array[Texture2D] = []
var passos := [0.0,0.0,0.0]
var clareza := [0.0,0.0,0.0]
var movimento := true
var intensidade := 0.6
var adversario := 0
var tempo := 0.0
var elipse: Texture2D

func imagem(nome: String, png: bool) -> Image:
	var caminho := "res://arte/"+nome+(".png" if png else ".jpg")
	if FileAccess.file_exists(caminho):
		var img := Image.new()
		var bytes := FileAccess.get_file_as_bytes(caminho)
		var erro := img.load_png_from_buffer(bytes) if png else img.load_jpg_from_buffer(bytes)
		if erro==OK: return img
	var importada := load(caminho) as Texture2D
	var img := importada.get_image()
	if img.is_compressed(): img.decompress()
	return img

func textura(nome: String) -> Texture2D:
	if texturas.has(nome): return texturas[nome]
	if nome.begins_with("tecnica"):
		var i := nome.substr(7).to_int()
		var folha := textura("arcanos")
		var linhas := [0.0,0.166,0.333,0.499,0.646,0.796,1.0]
		var linha := floori(i/4.0)
		var atlas := AtlasTexture.new()
		atlas.atlas=folha
		atlas.region=Rect2(i%4*folha.get_width()/4.0+2,linhas[linha]*folha.get_height()+2,folha.get_width()/4.0-4,(linhas[linha+1]-linhas[linha])*folha.get_height()-4)
		atlas.filter_clip=true
		texturas[nome]=atlas
	else:
		texturas[nome]=ImageTexture.create_from_image(imagem(nome,true))
	return texturas[nome]

func _ready() -> void:
	var folha := imagem("viajantes",true)
	folha.convert(Image.FORMAT_RGBA8)
	var largura: float=folha.get_width()/1536.0
	var altura: float=folha.get_height()/1024.0
	var inicio_x := [34,522,1025]
	var fim_x := [509,1013,1505]
	for i in 6:
		var x := int(inicio_x[i%3]*largura)
		var y := int((10 if i<3 else 517)*altura)
		var cel := Vector2i(int(fim_x[i%3]*largura)-x,int((507 if i<3 else 1011)*altura)-y)
		var recorte := folha.get_region(Rect2i(Vector2i(x,y),cel))
		var bytes := recorte.get_data()
		for p in range(0,bytes.size(),4):
			var a := smoothstep(68,227,bytes[p+3])
			bytes[p+3]=0 if a<0.06 else roundi(255*a)
		recorte=Image.create_from_data(cel.x,cel.y,false,Image.FORMAT_RGBA8,bytes)
		var limite := recorte.get_used_rect()
		figuras.append(ImageTexture.create_from_image(recorte.get_region(limite)))
	var g := Gradient.new()
	g.colors=PackedColorArray([Color(0.035,0.035,0.055,0.78),Color(0.045,0.04,0.06,0.48),Color(0.04,0.04,0.06,0)])
	g.offsets=PackedFloat32Array([0,0.44,1])
	var tex := GradientTexture2D.new()
	tex.gradient=g
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(0.5,0.5)
	tex.fill_to=Vector2(1,0.5)
	tex.width=128
	tex.height=48
	elipse=tex

func margem() -> Vector2:
	return (get_viewport_rect().size-TAM)*0.5

func pe(i: int) -> Vector2:
	return BASE[i]+Vector2(passos[i],0)

func indice_arte(i: int) -> int:
	return i if i<2 else adversario+2

func corpo(i: int) -> Rect2:
	var id := indice_arte(i)
	var tex := figuras[id]
	var h := float(ALTURAS[id])
	var w := h*tex.get_width()/tex.get_height()
	return Rect2(pe(i)-Vector2(w/2,h),Vector2(w,h))

func posicao_na_tela(i: int) -> Vector2:
	return corpo(i).get_center()

func mudar_inimigo(i: int) -> void:
	adversario=i
	queue_redraw()

func erguer_elenco() -> void:
	passos=[0.0,0.0,0.0]
	clareza=[0.0,0.0,0.0]
	queue_redraw()

func avance(i: int, alvo: int) -> void:
	if not movimento: return
	var rumo: float = signf(BASE[alvo].x-BASE[i].x)
	var t := create_tween()
	t.tween_method(func(v: float): passos[i]=v,0.0,rumo*58.0,0.12).set_trans(Tween.TRANS_QUAD)
	t.tween_method(func(v: float): passos[i]=v,rumo*58.0,0.0,0.22)
	await t.finished

func impacto(i: int) -> void:
	clareza[i]=0.5 if movimento else 0.0

func velar(y1: float, y2: float, w: float, a: float, b: float) -> void:
	var p := PackedVector2Array([Vector2(0,y1),Vector2(w,y1),Vector2(w,y2),Vector2(0,y2)])
	var ca := Color(0.026,0.041,0.06,a)
	var cb := Color(0.026,0.041,0.06,b)
	draw_polygon(p,PackedColorArray([ca,ca,cb,cb]))

func _process(dt: float) -> void:
	tempo+=dt
	for i in 3: clareza[i]=move_toward(clareza[i],0,dt*2.5)
	queue_redraw()

func _draw() -> void:
	if figuras.size()<6: return
	var tam := get_viewport_rect().size
	var m := margem()
	var fundo := textura(AMBIENTES[adversario])
	var piso: float = PISO[adversario]
	var y := m.y+480
	var escala := maxf(tam.x/fundo.get_width(),maxf(y/(piso*fundo.get_height()),(tam.y-y)/((1.0-piso)*fundo.get_height())))
	var dim := fundo.get_size()*escala
	var canto := Vector2((tam.x-dim.x)/2,y-dim.y*piso)
	draw_texture_rect(fundo,Rect2(canto,dim),false)
	velar(0,m.y+146,tam.x,0.73,0.0)
	for i in 3:
		var base: Vector2 = pe(i)+m
		var r := corpo(i)
		draw_texture_rect(elipse,Rect2(base-Vector2(r.size.x*0.48,8),Vector2(r.size.x*0.96,16)),false)
		draw_texture_rect(elipse,Rect2(base-Vector2(r.size.x*0.31,3),Vector2(r.size.x*0.62,6)),false)
		r.position+=m
		var tint := Color(0.95,0.96,1).lerp(Color(1.5,1.26,1.08),clareza[i])
		draw_texture_rect(figuras[indice_arte(i)],r,false,tint)
	if movimento:
		for n in 12:
			var p := m+Vector2(fmod(83+n*153+tempo*(2+n%3),1200),165+fmod(n*73-tempo*3+10000,280))
			draw_circle(p,0.8+n%2,Color(1,0.83,0.51,0.18+0.15*sin(tempo+n)))
	velar(m.y+547,tam.y,tam.x,0,0.92)
