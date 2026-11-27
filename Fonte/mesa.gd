extends Control

const Regras = preload("res://regras.gd")
const Arquivos = preload("res://arquivos.gd")
const Porto = preload("res://porto.gd")
const Atlas = preload("res://atlas.gd")
const Palco = preload("res://arena.gd")
const Carta = preload("res://carta.gd")
const Efeito = preload("res://efeito.gd")
const MUSGO := Color("#a6edd2")
const BRASA := Color("#ffd298")
const TINTA := Color("#fff2cf")
const VIDRO := Color("#122623f2")
const BORDA := Color("#847657")
var regras := Regras.new()
const Mira = preload("res://mira.gd")
const Alvo = preload("res://alvo.gd")
const Distintivo = preload("res://distintivo.gd")
var em_arraste := false
var instrucao: Label
var arquivos := Arquivos.new()
var arena := Palco.new()
var efeitos := Node2D.new()
var tela: Control
var serif := SystemFont.new()
var musica := AudioStreamPlayer.new()
var atmosfera := AudioStreamPlayer.new()
var sons := {}
var paisagens_sonoras := {}
var som_atual := ""
var preferencias := ConfigFile.new()
var painel_atual := ""
var foco := -1

var sala := 0
var slot := 0
var volume := 75
var volume_ambiente := 35
var movimento := true
var cheia := false
var teste := false
var ensaiar_animacao := false
var ocupado := false
var jogando := false
var falha_save := false

var aviso := ""
var fase: String:
	get: return str(regras.s.get("fase",""))

func _ready() -> void:
	serif.font_names = PackedStringArray(["Trebuchet MS","Segoe UI","DejaVu Sans"])
	serif.font_weight=700
	add_child(arena)
	add_child(efeitos)
	efeitos.z_index = 50
	add_child(musica)
	add_child(atmosfera)
	preparar_sons()
	resized.connect(reposicionar)
	teste = "--verificar" in OS.get_cmdline_user_args()
	ensaiar_animacao = teste and "--animar-ensaio" in OS.get_cmdline_user_args()
	if teste:
		arquivos.pasta = "user://ensaio_05_%d" % Time.get_ticks_usec()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(arquivos.pasta))
	else:
		ler_preferencias()
	arquivos.carregar()
	aplicar_preferencias()
	menu()
	if teste:
		call_deferred("verificar")

func quadro() -> void:
	if is_instance_valid(tela):
		remove_child(tela)
		tela.queue_free()
	tela = Control.new()
	tela.position = (size-Vector2(1200,790))*0.5
	efeitos.position=tela.position
	tela.size = Vector2(1200,790)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tela)

func abrir_painel(nome: String) -> void:
	painel_atual = nome
	quadro()
	arena.visible = false
	arena.set_process(false)
	
	var porto := Porto.new()
	tela.add_child(porto)
	porto.abrir(self,nome)
	ambiente("refugio")
	if falha_save:
		legenda(tela,Rect2(620,16,550,35),"Falha ao gravar o último checkpoint.",18,BRASA)

func menu() -> void:
	jogando = false
	abrir_painel("inicio")

func pedir_inicio() -> void:
	var d: Dictionary = arquivos.perfis[slot]
	if not d.is_empty() and (not d.has("noite") or d.fase not in ["farol","derrota"]):
		abrir_painel("confirmar")
	else:
		reiniciar()

func reiniciar() -> void:
	var d: Dictionary = arquivos.perfis[slot]
	regras.nova(79 if teste else randi())
	regras.s.expedicoes = int(d.get("expedicoes",0))+1
	regras.s.vitorias = int(d.get("vitorias",0))
	foco = -1
	aviso = ""
	jogando = true
	arena.erguer_elenco()
	gravar()
	mostrar()

func gravar() -> bool:
	falha_save = not arquivos.gravar(slot,regras.fotografia())
	return not falha_save

func continuar() -> void:
	var d: Dictionary = arquivos.perfis[slot]
	if d.is_empty():
		return
	if not d.has("folego"):
		abrir_painel("confirmar")
		return
	regras.restaurar(d)
	jogando = true
	foco = -1
	aviso = ""
	arena.erguer_elenco()
	mostrar()

func voltar_refugio() -> void:
	if falha_save and not gravar():
		abrir_painel("pausa")
		return
	menu()
func selecionar_slot(indice: int) -> void:
	if indice not in [0,1,2]:
		return
	slot = indice
	gravar_preferencias()
	menu()

func voltar_config() -> void:
	if jogando:
		abrir_painel("pausa")
	else:
		menu()

func sair() -> void:
	get_tree().quit()

func ler_preferencias() -> void:
	if preferencias.load(arquivos.pasta.path_join("preferencias_farol.cfg")) != OK:
		return
	slot = clampi(int(preferencias.get_value("geral","slot",0)),0,2)
	volume = clampi(int(preferencias.get_value("audio","volume",75)),0,100)
	volume_ambiente = clampi(int(preferencias.get_value("audio","ambiente",35)),0,100)
	cheia = bool(preferencias.get_value("video","cheia",false))
	movimento = bool(preferencias.get_value("video","movimento",true))

func gravar_preferencias() -> void:
	preferencias.set_value("geral","slot",slot)
	preferencias.set_value("audio","volume",volume)
	preferencias.set_value("audio","ambiente",volume_ambiente)
	preferencias.set_value("video","cheia",cheia)
	preferencias.set_value("video","movimento",movimento)
	if preferencias.save(arquivos.pasta.path_join("preferencias_farol.cfg")) != OK:
		push_warning("Não foi possível gravar as configurações.")

func aplicar_preferencias() -> void:
	arena.movimento = movimento
	atmosfera.volume_db = linear_to_db(maxf(0.0001,volume_ambiente/100.0))
	musica.volume_db = linear_to_db(maxf(0.001, volume/100.0))
	if not teste:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cheia else DisplayServer.WINDOW_MODE_WINDOWED)

func definir_volume(v: int) -> void:
	volume = clampi(v,0,100)
	musica.volume_db = linear_to_db(maxf(0.001, volume/100.0))
	if volume == 0:
		musica.stop()
	gravar_preferencias()

func definir_tela(v: bool) -> void:
	cheia = v
	aplicar_preferencias()
	gravar_preferencias()

func definir_movimento(v: bool) -> void:
	movimento = v
	arena.movimento = v
	gravar_preferencias()

func preparar_sons() -> void:
	# Tons curtos sintetizados para o papel, o forno e o sino.
	for nome in ["papel", "brasa", "sino", "golpe", "semente", "ceramica"]:
		var ruido := RandomNumberGenerator.new()
		ruido.seed = 52
		var fluxo := AudioStreamWAV.new()
		fluxo.format = AudioStreamWAV.FORMAT_16_BITS
		fluxo.mix_rate = 22050
		var dados := PackedByteArray()
		var n := 9800 if nome in ["brasa", "sino"] else 4400
		dados.resize(n * 2)
		for i in range(n):
			var t := float(i) / 22050.0
			var onda := sin(TAU * t * 330.0) + 0.4 * sin(TAU * t * 660.0)
			if nome == "brasa":
				onda = ruido.randf_range(-0.9, 0.9) + 0.45 * sin(TAU * t * 92.0)
			elif nome == "semente":
				onda = sin(TAU*(392.0*t+510*t*t)) + 0.35*sin(TAU*784*t)
			elif nome == "ceramica":
				onda = sin(TAU*810*t) + 0.55*sin(TAU*1277*t) + ruido.randf_range(-0.8,0.8)*exp(-t*50)
			elif nome == "papel":
				onda = ruido.randf_range(-0.45, 0.45) + 0.4 * sin(TAU * t * 480.0)
			elif nome == "golpe":
				onda = sin(TAU * t * (130.0 - 95.0 * t)) + ruido.randf_range(-0.3, 0.3)
			var envelope := minf(t * 140.0, 1.0) * pow(1.0 - float(i) / n, 3.0)
			dados.encode_s16(i * 2, int(onda * envelope * 6300.0))
		fluxo.data = dados
		sons[nome] = fluxo

func tocar(nome: String) -> void:
	if volume > 0 and not teste:
		musica.stream = sons[nome]
		musica.play()

func moldura(fundo: Color, borda: Color, raio := 5) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(raio)
	return estilo

func placa(pai: Control, r: Rect2, fundo: Color, borda: Color) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", moldura(fundo, borda))
	pai.add_child(p)
	p.position = r.position
	p.size = r.size
	return p

func legenda(pai: Control, r: Rect2, valor: String, tam: int, cor := TINTA, titulo := false) -> Label:
	var l := Label.new()
	pai.add_child(l)
	l.position = r.position
	l.size = r.size
	l.text = valor
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	if titulo:
		l.add_theme_font_override("font", serif)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func botao(pai: Control, r: Rect2, valor: String, executar: Callable, quente := false) -> Button:
	var b := Button.new()
	pai.add_child(b)
	b.position = r.position
	b.size = r.size
	b.text = valor
	var base := Color("#503528") if quente else Color("#233c37")
	var borda := BRASA.darkened(0.42) if quente else MUSGO.darkened(0.5)
	b.add_theme_stylebox_override("normal", moldura(base, borda))
	b.add_theme_stylebox_override("hover", moldura(base.lightened(0.1), TINTA))
	b.add_theme_stylebox_override("pressed", moldura(base.darkened(0.2), TINTA))
	b.add_theme_stylebox_override("disabled", moldura(base.darkened(0.4), borda.darkened(0.5)))
	b.add_theme_font_size_override("font_size", 16)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		if not ocupado:
			executar.call()
	)
	return b


func efeito(tipo: String, origem: Vector2, destino: Vector2, cor: Color, segundos: float, mensagem := ""):
	var e := Efeito.new()
	e.tipo = tipo
	e.inicio = origem
	e.destino = destino
	e.cor = cor
	e.duracao = segundos
	e.texto = mensagem
	efeitos.add_child(e)
	return e

func definir_ambiente(v: int) -> void:
	volume_ambiente = clampi(v,0,100)
	atmosfera.volume_db = linear_to_db(maxf(0.0001,volume_ambiente/100.0))
	atmosfera.stream_paused = volume_ambiente == 0
	gravar_preferencias()

func ambiente(local: String) -> void:
	if teste or local == som_atual:
		return
	som_atual = local
	if not paisagens_sonoras.has(local):
		paisagens_sonoras[local] = criar_ambiente(local)
	atmosfera.stream = paisagens_sonoras[local]
	atmosfera.play()
	atmosfera.stream_paused = volume_ambiente == 0

func criar_ambiente(local: String) -> AudioStreamWAV:
	var fogo := local in ["refugio","forja","oficina"]
	var vento := local in ["travessia","observatorio"]
	var rng := RandomNumberGenerator.new()
	rng.seed = local.hash()
	var fluxo := AudioStreamWAV.new()
	fluxo.format = AudioStreamWAV.FORMAT_16_BITS
	fluxo.mix_rate = 11025
	var n := 33075
	var junta := 768
	var onda := PackedFloat32Array()
	onda.resize(n + junta)
	var filtrado := 0.0
	var estalo := 0.0
	for i in range(onda.size()):
		var t := float(i) / n
		var ruido := rng.randf_range(-1.0,1.0)
		filtrado = lerpf(filtrado,ruido,0.044 if fogo else 0.087)
		estalo *= 0.88
		if fogo and rng.randf() < 0.0011:
			estalo = rng.randf_range(0.15,0.55)
		var mare := (0.56 + 0.32 * sin(TAU*t) + 0.12 * cos(TAU*3.0*t)) if vento else 0.53
		onda[i] = filtrado * mare + ruido * estalo * 0.4
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in range(n):
		var v := float(onda[i])
		if i < junta:
			v = lerpf(onda[n+i],v,float(i)/junta)
		pcm.encode_s16(i*2,int(clampf(v,-1.0,1.0)*11500))
	fluxo.data = pcm
	fluxo.loop_mode = AudioStreamWAV.LOOP_FORWARD
	fluxo.loop_end = n
	return fluxo


func texto(pai: Control, x: int, y: int, w: int, h: int, valor: String, tam:=17, cor:=TINTA, titulo:=false) -> Label:
	var l := legenda(pai,Rect2(x,y,w,h),valor,tam,cor,titulo)
	l.clip_text = true
	return l



func reposicionar() -> void:
	if is_instance_valid(tela):
		tela.position=(size-Vector2(1200,790))*0.5
		efeitos.position=tela.position
		for filho in tela.get_children():
			if filho is Porto:
				for camada in ["Paisagem","LuzAmbiente"]:
					var fundo := filho.get_node_or_null(camada) as Control
					if fundo:
						fundo.position=-tela.position
						fundo.size=size

func intencao(e: Dictionary,escuro: bool) -> String:
	if e.acao=="golpe":
		var n := int(e.valor)+(int(regras.bal.penumbra) if escuro else 0)
		var i := int(regras.s.protetor if fase=="combate" and regras.s.protetor>=0 else e.alvo)
		return "%d dano → %s" % [n,["Bruxa","Oleiro"][i]]
	if e.acao=="roubo": return "Rouba %d Cinzas" % int(e.valor)
	return "Apaga %d Chama" % int(e.valor)

func rotulo_campo(r: Rect2,t: String,n: int,cor: Color,titulo:=false,centrado:=false) -> Label:
	var l := legenda(tela,r,t,n,cor,titulo)
	l.add_theme_constant_override("outline_size",4)
	l.add_theme_color_override("font_outline_color",Color("#111921c9"))
	if centrado: l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

func mostrar() -> void:
	if fase!="combate":
		abrir_painel(fase)
		return
	painel_atual=""
	quadro()
	arena.visible=true
	arena.set_process(true)
	var s := regras.s
	var noite: Dictionary = regras.bal.noites[s.noite]
	arena.mudar_inimigo(int(noite.arte))
	ambiente(Palco.AMBIENTES[int(noite.arte)])
	var lugares := ["Travessia das Marés","Cisterna de Sal","Estufa Afogada","Travessia das Marés","Fornalha do Farol"]
	rotulo_campo(Rect2(34,20,510,22),"NOITE %s    /    TURNO %d" % [["I","II","III","IV","V"][s.noite],s.ciclo],14,BRASA)
	rotulo_campo(Rect2(32,43,590,49),lugares[s.noite],36,TINTA,true)
	rotulo_campo(Rect2(804,22,250,38),"Chama  %d    ·    Cinzas  %d" % [s.chama,s.cinzas],19,TINTA,true)
	botao(tela,Rect2(1071,23,100,34),"Pausa   Ⅱ",abrir_painel.bind("pausa")).disabled=ocupado
	var lista := PackedStringArray()
	for e in regras.intencoes(): lista.append(intencao(e,s.chama<=regras.bal.limiar))
	var y := arena.corpo(2).position.y-46.0
	var largura := 182 if lista.size()==1 else 295
	var aviso_inimigo := placa(tela,Rect2(arena.pe(2).x-largura/2.0,y,largura,32),Color("#301d21e8"),Color("#ad7460"))
	legenda(aviso_inimigo,Rect2(3,0,largura-6,32),"  /  ".join(lista),14,Color("#ffe1b5")).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		var area := arena.corpo(i).grow(16)
		criar_alvo(i,area)
		var hp := int(s.hp if i==2 else s.vida[i])
		var maximo := int(noite.hp if i==2 else regras.bal.vida[i])
		var nome: String = noite.nome if i==2 else regras.dados.heroes[i]
		vital(i,nome,hp,maximo)
	criar_alvo(3,Rect2(24,577,141,125))
	rotulo_campo(Rect2(18,721,154,34),"%d / %d" % [s.folego,regras.bal.folego],28,Color("#fce0a4"),true,true)
	rotulo_campo(Rect2(18,752,154,25),"FÔLEGO",13,BRASA,false,true)
	var mao: Array = s.mao[0]+s.mao[1]
	var passo := minf(135.0,672.0/maxi(1,mao.size()-1))
	for i in mao.size():
		var c := Carta.new()
		var uid := int(mao[i])
		var offset := i-(mao.size()-1.0)/2.0
		c.uid=uid
		c.dados=regras.carta(uid)
		c.serifa=serif
		c.arte=arena.textura(c.dados.arte)
		c.disponivel=not ocupado and regras.custo(uid)<=s.folego
		c.marcada=uid==foco
		c.position=Vector2(600+offset*passo-81,562+pow(absf(offset)/maxf(1,(mao.size()-1.0)/2.0),2)*8)
		c.pivot_offset=Vector2(81,210)
		c.scale=Vector2.ONE*0.91
		c.rotation=clampf(offset*0.022,-0.085,0.085)
		c.name="Copia%d" % uid
		c.tooltip_text="%s · %d Fôlego\n%s\nQueimar · %s" % [c.dados.name,regras.custo(uid),c.dados.use,c.dados.burn]
		c.examinada.connect(selecionar)
		c.pegou.connect(iniciar_arraste)
		tela.add_child(c)
	var mira := Mira.new()
	mira.jogo=self
	mira.z_index=14
	tela.add_child(mira)
	var fechar := botao(tela,Rect2(1020,673,159,53),"Encerrar turno",encerrar_turno,true)
	var acao_final := moldura(Color("#eeb461"),Color("#263445"),12)
	acao_final.set_border_width_all(3)
	acao_final.shadow_size=2
	acao_final.shadow_offset=Vector2(0,3)
	fechar.add_theme_stylebox_override("normal",acao_final)
	var aceso := acao_final.duplicate() as StyleBoxFlat
	aceso.bg_color=Color("#ffd391")
	fechar.add_theme_stylebox_override("hover",aceso)
	fechar.add_theme_color_override("font_color",Color("#302b31"))
	fechar.add_theme_color_override("font_hover_color",Color("#302b31"))
	fechar.add_theme_font_override("font",serif)
	fechar.name="Encerrar"
	fechar.disabled=ocupado
	rotulo_campo(Rect2(1016,736,165,23),"Compra %d   ·   Descarte %d" % [s.compra[0].size()+s.compra[1].size(),s.descarte[0].size()+s.descarte[1].size()],13,TINTA,false,true)
	for i in 2:
		if regras.pode_reacender(i):
			botao(tela,Rect2(1019,584+i*38,161,34),"Reacender "+["Bruxa","Oleiro"][i],pedir_reacender.bind(i)).disabled=ocupado
	placa(tela,Rect2(292,550,616,29),Color("#17262bee"),Color.TRANSPARENT)
	instrucao=rotulo_campo(Rect2(140,550,920,27),"",16,TINTA,false,true)
	atualizar_alvos()
	if falha_save: instrucao.text="Falha ao salvar a ação neste arquivo."

func criar_alvo(i: int,r: Rect2) -> void:
	var a := Alvo.new()
	a.jogo=self
	a.indice=i
	a.fonte=serif
	a.name="Alvo%d" % i
	a.position=r.position
	a.size=r.size
	tela.add_child(a)

func vital(i: int,nome: String,hp: int,maximo: int) -> void:
	var p := arena.pe(i)
	var w := 162 if i!=2 else 205
	placa(tela,Rect2(p.x-w/2.0,p.y+7,w,35),Color("#17262bdd"),Color.TRANSPARENT)
	rotulo_campo(Rect2(p.x-w/2.0-17,p.y+5,w+34,24),nome,17,TINTA,true,true)
	var barra := placa(tela,Rect2(p.x-w/2.0,p.y+31,w,13),Color("#201c23"),Color("#c4a476"))
	if hp>0:
		var cheio := (w-4)*clampf(float(hp)/maximo,0,1)
		placa(barra,Rect2(2,2,cheio,9),Color("#e96e61") if i==2 else Color("#57be9c"),Color.TRANSPARENT)
		placa(barra,Rect2(3,2,maxf(1,cheio-2),2),Color("#ebc6a0"),Color.TRANSPARENT)
	rotulo_campo(Rect2(p.x-43,p.y+24,86,27),"%d / %d" % [hp,maximo],13,Color.WHITE,false,true)
	var estados := []
	if i==2:
		if regras.s.veneno: estados.append(["Veneno",regras.s.veneno,Color("#badf87"),"Dano no fim do turno. Perde uma carga."])
		if regras.s.sangue: estados.append(["Sangramento",regras.s.sangue,Color("#ff9283"),"Dano antes de cada intenção inimiga."])
		if regras.s.brecha: estados.append(["Brecha",1,BRASA,"A próxima técnica de combo recebe dano adicional."])
	else:
		if regras.s.bloqueio[i]: estados.append(["Guarda",regras.s.bloqueio[i],Color("#b1d5ea"),"Absorve dano até o início do próximo turno."])
		if regras.s.protetor==i: estados.append(["Interceptação",1,BRASA,"Recebe os golpes dirigidos à dupla neste turno."])
	for k in estados.size():
		var d := Distintivo.new()
		d.simbolo=estados[k][0]
		d.valor=str(estados[k][1])
		d.tom=estados[k][2]
		d.tooltip_text=d.simbolo+" · "+estados[k][3]
		d.position=Vector2(p.x+(k-estados.size()/2.0)*48,p.y+46)
		d.size=Vector2(45,22)
		d.mouse_filter=Control.MOUSE_FILTER_PASS
		tela.add_child(d)

func selecionar(uid: int) -> void:
	if ocupado: return
	foco=uid
	for item in tela.get_children():
		if item is Carta:
			item.marcada=item.uid==uid
			item.elevar()
	atualizar_alvos()

func iniciar_arraste(uid: int) -> void:
	em_arraste=true
	selecionar(uid)

func atualizar_alvos() -> void:
	var valido := regras.na_mao(foco)
	for i in 4:
		var a := tela.get_node("Alvo%d" % i) as Alvo
		a.destaque=valido and regras.pode_jogar(foco,i==3,i)
		a.queue_redraw()
	instrucao.text=aviso
	if valido:
		var c := regras.carta(foco)
		var alvo := "Inimigo" if regras.ofensiva(c.basic) else "Aliado"
		instrucao.text="%s · %s     |     Braseiro · %s" % [alvo,c.use,c.burn]
		if regras.custo(foco)>regras.s.folego: instrucao.text="Fôlego insuficiente para "+str(c.name)
	elif aviso.is_empty() and regras.s.ciclo==1 and regras.s.noite==0:
		instrucao.text="Arraste a carta até o alvo para jogar ou até o braseiro para queimar."

func _notification(tipo: int) -> void:
	if tipo==NOTIFICATION_DRAG_END and em_arraste:
		em_arraste=false
		if not get_viewport().gui_is_drag_successful():
			foco=-1
			if is_instance_valid(instrucao) and painel_atual=="": atualizar_alvos()

func soltar_carta(uid: int,alvo: int) -> void:
	if ocupado or fase!="combate": return
	var fogo := alvo==3
	if not regras.pode_jogar(uid,fogo,alvo): return
	var c := regras.carta(uid)
	var dono := int(c.owner)
	var p: Dictionary = c.fire if fogo else c.basic
	var aliado := alvo if alvo<2 else (regras.mais_ferido() if p.has("heal") else dono)
	var atingido := 2 if regras.ofensiva(p) else aliado
	var antes := int(regras.s.hp)
	var origem := arena.posicao_na_tela(dono)
	var fim := arena.posicao_na_tela(atingido)
	if not regras.jogar(uid,fogo,alvo): return
	ocupado=true
	foco=-1
	em_arraste=false
	gravar()
	tocar("brasa" if fogo else "papel")
	aviso=str(regras.s.registro.back())
	if fase=="combate": mostrar()
	if fogo:
		var braseiro := Vector2(94,621)
		var chama=efeito("sacrificio",braseiro,braseiro,BRASA,0.58)
		chama.arte=arena.textura(c.arte)
		efeito("cinza",braseiro,braseiro,BRASA,0.52)
	if not teste or ensaiar_animacao:
		if atingido==2 and dono==1:
			await arena.avance(dono,2)
			efeito("corte",origem,fim,BRASA,0.24)
		elif atingido==2:
			efeito("voo",origem,fim,MUSGO,0.26)
			await get_tree().create_timer(0.24).timeout
		else:
			efeito("guarda" if p.has("block") else "onda",origem,fim,MUSGO,0.35)
		if antes>regras.s.hp:
			arena.impacto(2)
			efeito("numero",fim,fim,BRASA,0.49,"−%d" % (antes-regras.s.hp))
		await get_tree().create_timer(0.16).timeout
	ocupado=false
	mostrar()

func encerrar_turno() -> void:
	if ocupado or fase!="combate": return
	ocupado=true
	foco=-1
	aviso="O inimigo age."
	mostrar()
	for e in regras.intencoes():
		var alvo := int(regras.s.protetor if regras.s.protetor>=0 else e.alvo)
		var hp := int(regras.s.vida[alvo])
		regras.acao_inimiga(e)
		regras.verificar_inimigo()
		if not teste or ensaiar_animacao:
			if fase!="recompensa" and e.acao=="golpe":
				await arena.avance(2,alvo)
				var fim := arena.posicao_na_tela(alvo)
				arena.impacto(alvo)
				efeito("numero",fim,fim,BRASA,0.44,"−%d" % (hp-regras.s.vida[alvo]) if hp!=regras.s.vida[alvo] else "Defendido")
				tocar("golpe")
			await get_tree().create_timer(0.18).timeout
		if fase!="combate": break
	regras.fim_ciclo()
	ocupado=false
	aviso=""
	gravar()
	mostrar()

func _shortcut_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or ocupado: return
	if e.keycode==KEY_F11: definir_tela(not cheia)
	elif e.keycode==KEY_ESCAPE:
		match painel_atual:
			"config": voltar_config()
			"confirmar": menu()
			"pausa": mostrar()
			_:
				if jogando: abrir_painel("pausa")
	elif painel_atual=="" and fase=="combate":
		var mao: Array = regras.s.mao[0]+regras.s.mao[1]
		if e.keycode>=KEY_1 and e.keycode<=KEY_9:
			var i: int=e.keycode-KEY_1
			if i<mao.size(): selecionar(mao[i])
		elif e.keycode==KEY_0 and mao.size()==10: selecionar(mao.back())
		elif e.keycode==KEY_Q and foco>=0: soltar_carta(foco,3)
		elif e.keycode==KEY_U and foco>=0: soltar_carta(foco,2 if regras.ofensiva(regras.carta(foco).basic) else regras.mais_ferido())
		elif e.keycode==KEY_SPACE: encerrar_turno()
		else: return
	else: return
	get_viewport().set_input_as_handled()

const SALAS := ["Estufa","Oficina","Fornalha","Observatório","Cisterna","Refúgio"]
const PINTURAS := ["jardim","oficina","forja","observatorio","reservatorio","refugio"]
const FUNCOES := ["Cultiva técnicas da Bruxa. Níveis superiores ampliam o poder das curas, das sementes e dos golpes.","Libera técnicas do Oleiro e reforça golpes e guardas nos níveis superiores.","Aumenta a luz de cada queima e permite forjar cópias de técnicas já disponíveis.","Revela intenções das próximas noites e protege a Chama do desgaste periódico.","Recupera vida dos dois aliados e garante um mínimo de Chama ao anoitecer.","Amplia cada mão. A partir do segundo nível, a dupla conserva mais técnicas por ciclo."]

func desenhar_dia(porto: Control) -> void:
	var s := regras.s
	if fase=="dia":
		var p: Panel = porto.painel(Rect2(35,40,1130,704))
		texto(p,28,16,820,65,"O farol entre duas noites",40,TINTA,true)
		texto(p,30,85,1050,31,"Amanhecer após a noite %d     ·     %d Cinzas     ·     Chama %d / %d" % [s.noite+1,s.cinzas,s.chama,regras.bal.max_chama],19,BRASA)
		var atlas := Atlas.new()
		atlas.niveis = s.salas
		atlas.fonte = serif
		atlas.selecionado = sala
		atlas.position = Vector2(24,145)
		atlas.escolhido.connect(escolher_sala)
		p.add_child(atlas)
		var foto := TextureRect.new()
		foto.texture = arena.textura(PINTURAS[sala])
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		foto.position = Vector2(695,144)
		foto.size = Vector2(405,147)
		p.add_child(foto)
		texto(p,695,301,405,49,"%s   ·   nível %d" % [SALAS[sala],s.salas[sala]],29,TINTA,true)
		var info := texto(p,696,354,398,101,FUNCOES[sala],18)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var progresso := PackedStringArray()
		for c in regras.dados.cards:
			if int(c.sala)==sala and int(c.nivel)==int(s.salas[sala])+1:
				progresso.append(c.name)
		var preco := regras.preco(sala)
		var b := botao(p,Rect2(695,464,405,45),"Nível máximo" if preco<0 else "Melhorar · %d Cinzas" % preco,melhorar,true)
		b.disabled = preco<0 or s.cinzas<preco
		if not progresso.is_empty():
			b.tooltip_text = "Técnicas do próximo nível · "+", ".join(progresso)
		if sala==2 and s.salas[2]>0:
			var op := OptionButton.new()
			op.position = Vector2(695,520)
			op.size = Vector2(212,39)
			p.add_child(op)
			for tipo in regras.elegiveis():
				op.add_item(regras.dados.cards[tipo].name,tipo)
			var forja := botao(p,Rect2(913,520,187,39),"Forjar · %d Cinzas" % regras.bal.forja,func(): forjar(op.get_selected_id()))
			forja.disabled = s.cinzas < regras.bal.forja
		if sala==3 and s.salas[3]>0:
			var linhas := PackedStringArray()
			for noite in range(s.noite+1,mini(s.noite+s.salas[3]+1,regras.bal.noites.size())):
				var atos := PackedStringArray()
				for e in regras.padrao(noite,1): atos.append(intencao(e,false))
				linhas.append("N%d  %s" % [noite+1," / ".join(atos)])
			texto(p,696,511,408,78,"\n".join(linhas),15,MUSGO)
		botao(p,Rect2(24,621,201,49),"Pausa",abrir_painel.bind("pausa"))
		botao(p,Rect2(696,621,404,49),"Iniciar a noite %d" % (s.noite+2),anoitecer,true)
	elif fase=="recompensa":
		var p: Panel = porto.painel(Rect2(55,183,1090,420))
		texto(p,30,20,1000,60,"A luz resistiu à noite %d" % (s.noite+1),38,TINTA,true)
		texto(p,32,85,990,39,"+%d Cinzas   ·   Escolha uma técnica para a dupla" % regras.bal.recompensa,19,BRASA)
		for i in s.ofertas.size():
			var tipo := int(s.ofertas[i])
			var c: Dictionary = regras.dados.cards[tipo]
			var x: int = 32+i*343
			miniatura(p,Rect2(x,134,55,55),-1,tipo)
			texto(p,x+66,153,258,34,regras.dados.heroes[int(c.owner)],17,MUSGO)
			texto(p,x,196,325,32,c.use,17)
			texto(p,x,230,325,32,"Queimar · "+c.burn,16,BRASA)
			botao(p,Rect2(x,290,321,50),c.name,receber.bind(tipo),true)
		botao(p,Rect2(32,358,125,38),"Pausa",abrir_painel.bind("pausa"))
	else:
		var p: Panel = porto.painel(Rect2(64,240,740,300))
		texto(p,30,22,680,65,"O farol voltou a arder." if fase=="farol" else "A maré tomou o farol.",39,BRASA,true)
		texto(p,32,105,680,65,"A Bruxa e o Oleiro atravessaram as cinco noites." if fase=="farol" else s.motivo,20)
		botao(p,Rect2(32,202,270,52),"Voltar ao refúgio",menu,true)

func escolher_sala(i: int) -> void:
	sala = i
	mostrar()

func receber(tipo: int) -> void:
	if regras.receber(tipo):
		gravar()
		mostrar()

func melhorar() -> void:
	if regras.investir(sala):
		gravar()
		mostrar()

func forjar(tipo: int) -> void:
	if regras.forjar(tipo):
		gravar()
		mostrar()

func anoitecer() -> void:
	if regras.anoitecer():
		aviso = ""
		foco = -1
		arena.erguer_elenco()
		gravar()
		mostrar()

func pedir_reacender(dono: int) -> void:
	if not regras.pode_reacender(dono): return
	var d := ConfirmationDialog.new()
	d.title = "Reacender o descarte"
	d.dialog_text = "Pagar %d de Chama para embaralhar o descarte de %s? Restarão %d de Chama.%s" % [regras.bal.reacender,regras.dados.heroes[dono],maxi(0,regras.s.chama-int(regras.bal.reacender))," A expedição terminará." if regras.s.chama<=regras.bal.reacender else ""]
	d.ok_button_text = "Reacender"
	d.cancel_button_text = "Comprar menos"
	tela.add_child(d)
	d.confirmed.connect(func():
		regras.reacender(dono)
		gravar()
		mostrar())
	d.canceled.connect(d.queue_free)
	d.popup_centered()

func clicar_teste(b: Control) -> void:
	var centro := b.get_global_rect().get_center()
	var mov := InputEventMouseMotion.new()
	mov.position = centro
	get_viewport().push_input(mov,true)
	for apertado in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
		e.pressed = apertado
		e.position = centro
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func capturar(nome: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			await RenderingServer.frame_post_draw
			var pasta := arg.trim_prefix("--capturas=")
			get_viewport().get_texture().get_image().save_png(pasta.path_join(nome+".png"))

func tecla_teste(codigo: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode=codigo
		e.pressed=down
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func arrastar_teste(origem: Control, destino: Control) -> void:
	var a := origem.get_global_rect().get_center()
	var b := destino.get_global_rect().get_center()
	var pos := a
	for i in 7:
		if i == 1 or i == 6:
			var click := InputEventMouseButton.new()
			click.position=pos
			click.global_position=pos
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=i==1
			click.button_mask=MOUSE_BUTTON_MASK_LEFT if i==1 else 0
			get_viewport().push_input(click,true)
		else:
			var mover_mouse := InputEventMouseMotion.new()
			var anterior := pos
			pos = a if i==0 else a.lerp(b,(i-1)/4.0)
			mover_mouse.position=pos
			mover_mouse.global_position=pos
			mover_mouse.relative=pos-anterior
			mover_mouse.button_mask=MOUSE_BUTTON_MASK_LEFT if i>1 else 0
			get_viewport().push_input(mover_mouse,true)
		await get_tree().process_frame

func miniatura(pai: Control, r: Rect2, celula: int, tipo := -1) -> void:
	var sprite := TextureRect.new()
	sprite.texture = arena.textura(regras.dados.cards[tipo].arte) if tipo>=0 else arena.textura("tecnica"+str(celula))
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.position = r.position
	sprite.size = r.size
	pai.add_child(sprite)


func verificar() -> void:
	await capturar("refugio")
	reiniciar()
	regras.s.mao=[[0,2,3],[5,7,8]]
	regras.s.compra=[[1,4],[6,9]]
	mostrar()
	await get_tree().process_frame
	await capturar("combate")
	var antes := regras.fotografia()
	await arrastar_teste(tela.get_node("Copia5"),tela.get_node("Alvo0"))
	if antes!=regras.fotografia(): 
		falhar_teste("soltura inválida gastou recurso")
		return
	await arrastar_teste(tela.get_node("Copia5"),tela.get_node("Alvo2"))
	while ocupado: await get_tree().process_frame
	if regras.s.hp!=antes.hp-4 or regras.s.folego!=2 or 5 not in regras.s.descarte[1]: 
		falhar_teste("golpe normal pelo arraste")
		return
	await arrastar_teste(tela.get_node("Copia0"),tela.get_node("Alvo3"))
	while ocupado: await get_tree().process_frame
	if regras.s.veneno!=5 or regras.s.queimadas!=[0] or regras.s.chama!=8 or regras.s.cinzas!=1: 
		falhar_teste("queima no braseiro")
		return
	await arrastar_teste(tela.get_node("Copia7"),tela.get_node("Alvo1"))
	while ocupado: await get_tree().process_frame
	if regras.s.protetor!=1 or regras.s.bloqueio[1]!=5 or regras.s.folego!=0: 
		falhar_teste("guarda no aliado")
		return
	await capturar("efeitos")
	await tecla_teste(KEY_ESCAPE)
	if painel_atual!="pausa": 
		falhar_teste("pausa")
		return
	await tecla_teste(KEY_ESCAPE)
	var estado := regras.fotografia()
	menu()
	arquivos.carregar()
	continuar()
	if regras.fotografia()!=estado or falha_save: 
		falhar_teste("retomada")
		return
	await clicar_teste(tela.get_node("Encerrar"))
	while ocupado: await get_tree().process_frame
	if regras.s.ciclo!=2 or regras.s.vida[0]!=18 or regras.s.folego!=3 or regras.s.veneno!=4: 
		falhar_teste("fim do turno")
		return
	for c in regras.dados.cards:
		if arena.textura(c.arte)==null:
			falhar_teste("arte ausente")
			return
	for nome in PINTURAS:
		if arena.textura(nome)==null:
			falhar_teste("cômodo sem arte")
			return
	for numero in [1,2,4]:
		regras.s.noite=numero
		regras.s.hp=int(regras.bal.noites[numero].hp)
		mostrar()
		await capturar("noite-%d" % (numero+1))
	var dir := DirAccess.open(arquivos.pasta)
	for nome in dir.get_files(): dir.remove(nome)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivos.pasta))
	print("FAROL_TESTE_OK")
	get_tree().quit(0)

func falhar_teste(msg: String) -> void:
	printerr("FALHA ",msg)
	get_tree().quit(2)
