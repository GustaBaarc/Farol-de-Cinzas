extends Control

const OURO := Color("#d4aa70")
const CREME := Color("#f2dfbb")
const VERDE := Color("#a8c3aa")
const VIDRO := Color("#142322f5")
var jogo
var modo := ""

class Lampiao:
	extends Control
	var animar := true
	var tempo := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(1200,790)
		set_process(animar)
	func _process(delta: float) -> void:
		tempo += delta
		queue_redraw()
	func _draw() -> void:
		var ouro := Color(0.85,0.70,0.43,0.66)
		for k in range(4):
			var x := 24 if k % 2 == 0 else 1176
			var y := 24 if k < 2 else 766
			var dx := 1 if k % 2 == 0 else -1
			var dy := 1 if k < 2 else -1
			var canto := Vector2(x,y)
			draw_polyline(PackedVector2Array([canto+Vector2(40*dx,0),canto,canto+Vector2(0,40*dy)]),ouro,1,true)
			draw_line(canto+Vector2(4*dx,4*dy),canto+Vector2(12*dx,12*dy),ouro,1,true)
		if not animar:
			return
		for i in range(13):
			var t := fmod(tempo * (0.12 + 0.014 * (i % 4)) + i * 0.177,1.0)
			var x := 984.0 + sin(i * 2.7 + t * 4.0) * (26 + t * 43)
			var y := 328.0 - t * 178 + (i % 3) * 7
			var a := sin(t * PI) * 0.59
			draw_circle(Vector2(x,y), 3.2, Color(1.0,0.56,0.16,a * 0.14))
			draw_circle(Vector2(x,y), 1.1 + 0.25 * (i % 3), Color(1.0,0.77,0.39,a))

func abrir(dono, tela: String) -> void:
	jogo = dono
	modo = tela
	size = Vector2(1200,790)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if modo in ["inicio", "confirmar", "config"]:
		fundo("refugio")
	elif modo in ["dia","recompensa","farol","derrota","pausa"]:
		fundo("refugio")
	if modo == "inicio":
		var lampejo := Lampiao.new()
		lampejo.animar = jogo.movimento
		add_child(lampejo)
		inicio()
	elif modo == "confirmar":
		confirmar()
	elif modo == "config":
		configurar()
	elif modo == "pausa":
		pausa()
	else:
		jogo.desenhar_dia(self)

func fundo(nome: String) -> void:
	var imagem := TextureRect.new()
	imagem.texture = jogo.arena.textura(nome)
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagem.name="Paisagem"
	imagem.position=-jogo.tela.position
	imagem.size=jogo.size
	add_child(imagem)
	var sombra := ColorRect.new()
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombra.name="LuzAmbiente"
	sombra.position=-jogo.tela.position
	sombra.size=jogo.size
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform float vivo=0.0; void fragment(){float x=1.0-smoothstep(0.12,0.75,UV.x);float y=smoothstep(0.60,1.0,UV.y);float halo=exp(-12.0*length((UV-vec2(0.86,0.39))*vec2(1.45,1.0)))*vivo*(0.65+0.18*sin(TIME*2.1)+0.12*sin(TIME*5.3)); COLOR=vec4(mix(vec3(0.028,0.055,0.052),vec3(1.0,0.48,0.12),halo),0.08+0.47*x+0.22*y+0.20*halo);}"
	mat.shader = shader
	mat.set_shader_parameter("vivo", 1.0 if modo == "inicio" and jogo.movimento else 0.0)
	sombra.material = mat
	add_child(sombra)

func rotulo(pai: Control, r: Rect2, valor: String, n: int, cor := CREME, serifa := false) -> Label:
	var l: Label = jogo.legenda(pai, r, valor, n, cor, serifa)
	return l

func painel(r: Rect2) -> Panel:
	return jogo.placa(self, r, VIDRO, Color("#897653"))

func linha(pai: Control, x: int, y: int, largura: int) -> void:
	var filete := ColorRect.new()
	filete.color = Color("#9f8357")
	filete.position = Vector2(x,y)
	filete.size = Vector2(largura,1)
	filete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(filete)
	var losango := ColorRect.new()
	losango.color = OURO
	losango.size = Vector2(7,7)
	losango.position = Vector2(x+largura/2.0,y-5)
	losango.rotation = PI/4
	losango.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(losango)

func acao(pai: Control, r: Rect2, valor: String, chamada: Callable, destaque := false) -> Button:
	var b: Button = jogo.botao(pai, r, valor, chamada, destaque)
	b.add_theme_font_override("font", jogo.serif)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", CREME)
	b.add_theme_color_override("font_hover_color", Color("#fff0cf"))
	b.add_theme_color_override("font_disabled_color", Color("#a3aca080"))
	return b

func item(pai: Control, r: Rect2, valor: String, chamada: Callable, principal := false) -> Button:
	var b := acao(pai,r,valor,chamada)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 28)
	for estado in ["normal","hover","pressed","disabled"]:
		var realce: bool = estado in ["hover","pressed"] or (estado=="normal" and principal)
		var bg := Color("#2d3c31cf") if realce else Color("#101c1c73")
		var estilo: StyleBoxFlat = jogo.moldura(bg, Color("#b79766") if realce else Color("#75644787"), 1)
		estilo.border_width_top = 0
		estilo.border_width_right = 0
		estilo.border_width_left = 3 if realce else 1
		estilo.content_margin_left = 22
		b.add_theme_stylebox_override(estado,estilo)
	return b

func inicio() -> void:
	rotulo(self,Rect2(64,48,500,96),"Farol de",77,CREME,true)
	rotulo(self,Rect2(62,124,560,108),"Cinzas",97,CREME,true)
	linha(self,68,251,354)
	var perfil: Dictionary = jogo.arquivos.perfis[jogo.slot]
	var ativa: bool = not perfil.is_empty() and perfil.fase not in ["farol","derrota"]
	for i in range(3):
		var d: Dictionary = jogo.arquivos.perfis[i]
		var b := acao(self,Rect2(68+i*119,289,111,47),"Arquivo " + ["I","II","III"][i],jogo.selecionar_slot.bind(i),i==jogo.slot)
		b.add_theme_font_size_override("font_size",17)
		b.tooltip_text = resumo(d)
	rotulo(self,Rect2(69,344,540,38),resumo(perfil),17,VERDE)
	var novo := item(self,Rect2(69,406,352,55),"Novo jogo",jogo.pedir_inicio,not ativa)
	var continuar := item(self,Rect2(69,467,352,55),"Continuar",jogo.continuar,ativa)
	continuar.disabled = not ativa
	var preferido := continuar if ativa else novo
	preferido.grab_focus()
	item(self,Rect2(69,528,352,55),"Configurações",jogo.abrir_painel.bind("config"))
	item(self,Rect2(69,589,352,55),"Sair",jogo.sair)
	var status := "" if perfil.is_empty() else "%d expedições   ·   %d faróis acesos" % [perfil.expedicoes,perfil.vitorias]
	rotulo(self,Rect2(70,700,560,33),status,15,OURO)

func resumo(d: Dictionary) -> String:
	if d.is_empty():
		return "Disponível para uma nova expedição"
	if d.fase == "farol":
		return "Expedição concluída · Farol aceso"
	if d.fase == "derrota":
		return "A dupla regressou à margem"
	if not d.has("noite"):
		return "Expedição da versão 0.4"
	return "Noite %d · %s · Chama %d" % [d.noite+1,{"recompensa":"Escolha de técnica","dia":"Farol"}.get(d.fase,"Turno %d" % d.ciclo),d.chama]

func confirmar() -> void:
	var p := painel(Rect2(65,210,570,350))
	rotulo(p,Rect2(30,23,508,61),"Recomeçar neste arquivo?",32,CREME,true)
	linha(p,32,103,505)
	var d: Dictionary = jogo.arquivos.perfis[jogo.slot]
	var l := rotulo(p,Rect2(32,116,505,96),"As regras mudaram. Comece uma expedição na 0.7 com seu histórico. O save original da 0.4 fica guardado." if not d.has("noite") else "A expedição será substituída. Seu histórico de viagens e vitórias fica neste arquivo.",18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acao(p,Rect2(32,245,238,54),"Nova expedição",jogo.reiniciar,true)
	acao(p,Rect2(287,245,248,54),"Voltar",jogo.menu)

func pausa() -> void:
	var p := painel(Rect2(56,103,444,530))
	rotulo(p,Rect2(31,22,370,65),"Expedição pausada",33,CREME,true)
	rotulo(p,Rect2(32,90,382,50),"Arquivo %s   ·   %s" % [["I","II","III"][jogo.slot], "Falha ao salvar" if jogo.falha_save else "Último checkpoint disponível"],16,VERDE)
	linha(p,32,151,377)
	item(p,Rect2(32,182,378,54),"Retomar",jogo.mostrar,true)
	item(p,Rect2(32,310,378,54),"Configurações",jogo.abrir_painel.bind("config"))
	item(p,Rect2(32,374,378,54),"Voltar ao refúgio",jogo.voltar_refugio)

func configurar() -> void:
	var p := painel(Rect2(64,78,535,630))
	rotulo(p,Rect2(31,20,470,65),"Configurações",40,CREME,true)
	linha(p,32,105,470)
	volume_slider(p,129,"Volume dos efeitos",jogo.volume,jogo.definir_volume,true)
	volume_slider(p,235,"Som ambiente",jogo.volume_ambiente,jogo.definir_ambiente,false)
	for i in range(2):
		var b := CheckButton.new()
		b.text = "Tela cheia" if i == 0 else "Movimento de câmera"
		b.position = Vector2(32,349+i*66)
		b.size = Vector2(466,52)
		b.add_theme_font_size_override("font_size",20)
		b.button_pressed = jogo.cheia if i == 0 else jogo.movimento
		p.add_child(b)
		if i == 0:
			b.toggled.connect(jogo.definir_tela)
		else:
			b.toggled.connect(jogo.definir_movimento)
	acao(p,Rect2(32,514,210,53),"Voltar",jogo.voltar_config,true)

func volume_slider(pai: Control, y: int, texto: String, valor_inicial: int, aplicar: Callable, previa: bool) -> void:
	rotulo(pai,Rect2(32,y,318,38),texto,22)
	var valor := rotulo(pai,Rect2(380,y,90,38),"%d%%" % valor_inicial,20,OURO)
	var slider := HSlider.new()
	slider.position = Vector2(34,y+52)
	slider.size = Vector2(461,33)
	slider.max_value = 100
	slider.step = 1
	slider.value = valor_inicial
	pai.add_child(slider)
	slider.value_changed.connect(func(v: float):
		aplicar.call(int(v))
		valor.text = "%d%%" % int(v)
	)
	if previa:
		slider.drag_ended.connect(func(_mudou: bool): jogo.tocar("sino"))

