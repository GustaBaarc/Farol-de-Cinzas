extends SceneTree

const Regras = preload("res://regras.gd")
const SALAS := ["Estufa","Oficina","Fornalha","Observatório","Cisterna","Refúgio"]
var jogo := Regras.new()
var previsao := Regras.new()
var politica := RandomNumberGenerator.new()
var inicio := 600001
var amostra := 1000
var destino := ""
var resultados := {}
var cartas := {}
var salas := {}
var turno_total := 0
var luz_total := 0
var vitorias := 0
var derrotas := {}
var noites := [0,0,0,0,0]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--inicio="): inicio = int(arg.trim_prefix("--inicio="))
		if arg.begins_with("--n="): amostra = int(arg.trim_prefix("--n="))
		if arg.begins_with("--saida="): destino = arg.trim_prefix("--saida=")
	call_deferred("executar")

func executar() -> void:
	if amostra<1:
		quit(1)
		return
	for c in jogo.dados.cards: cartas[c.name] = {"uso":0,"queima":0,"recebidas":0}
	for nome in SALAS: salas[nome] = {"compras":0}
	for indice in amostra:
		var semente := inicio+indice
		if not expedicao(semente):
			printerr("Simulação interrompida na semente ",semente)
			quit(2)
			return
	resultados={"inicio":inicio,"fim":inicio+amostra-1,"expedicoes":amostra,"vitorias":vitorias,
		"taxa":100.0*vitorias/amostra,"ciclos_medios":float(turno_total)/amostra,
		"chama_media":float(luz_total)/turno_total,"ciclos":turno_total,"noites_vencidas":noites,
		"derrotas":derrotas,"cartas":cartas,"salas":salas}
	if not destino.is_empty():
		var f := FileAccess.open(destino,FileAccess.WRITE)
		if not f:
			quit(3)
			return
		f.store_string(JSON.stringify(resultados,"  "))
		f.close()
	print("SIM_OK %d/%d = %.1f%% · %.2f ciclos · %.2f Chama" % [vitorias,amostra,resultados.taxa,resultados.ciclos_medios,resultados.chama_media])
	quit(0)

func expedicao(semente: int) -> bool:
	jogo.nova(semente)
	politica.seed=semente^0x54AC
	var prioridade:=politica.randi_range(0,5)
	for turno in 100:
		for dono in 2:
			if jogo.pode_reacender(dono) and jogo.s.chama>jogo.bal.reacender and jogo.s.mao[dono].size()<2:
				jogo.reacender(dono)
		while jogo.s.fase=="combate" and jogo.s.folego>0:
			var acao:=escolher()
			if acao.is_empty(): break
			var c:=jogo.carta(acao.uid)
			if not jogo.jogar(acao.uid,acao.fogo,acao.alvo): return false
			cartas[c.name]["queima" if acao.fogo else "uso"]+=1
		if jogo.s.fase=="combate": jogo.terminar_turno()
		turno_total+=1
		luz_total+=int(jogo.s.chama)
		if jogo.s.fase=="recompensa":
			noites[jogo.s.noite]+=1
			var tipo:=escolher_recompensa()
			cartas[jogo.dados.cards[tipo].name].recebidas+=1
			jogo.receber(tipo)
			if jogo.s.fase=="farol":
				vitorias+=1
				return true
			investir(prioridade)
			jogo.anoitecer()
		if jogo.s.fase=="derrota":
			var causa:=str(jogo.s.motivo)
			derrotas[causa]=int(derrotas.get(causa,0))+1
			return true
	return false

func pontos(r: Regras) -> float:
	var s:=r.s
	var v: float = -s.hp + 0.75*(s.vida[0]+s.vida[1]) + 0.55*minf(s.vida[0],s.vida[1])
	v+=1.55*minf(s.chama,6)+0.16*s.chama+0.16*s.cinzas-3.5*s.queimadas.size()+0.8*s.sangue+0.65*s.veneno
	if s.brecha: v+=0.7
	if s.fase=="recompensa": v+=65
	if s.fase=="derrota": v-=300
	return v

func escolher() -> Dictionary:
	var foto:=jogo.fotografia()
	previsao.restaurar(foto)
	previsao.terminar_turno()
	var base:=pontos(previsao)
	var melhor: Dictionary={}
	var ganho:=-INF
	for uid in jogo.s.mao[0]+jogo.s.mao[1]:
		for alvo in 4:
			var fogo: bool=alvo==3
			if not jogo.pode_jogar(uid,fogo,alvo): continue
			previsao.restaurar(foto)
			previsao.jogar(uid,fogo,alvo)
			if previsao.s.fase=="combate": previsao.terminar_turno()
			var valor: float=(pontos(previsao)-base)/float(jogo.custo(uid))
			if valor>ganho:
				ganho=valor
				melhor={"uid":uid,"alvo":alvo,"fogo":fogo}
	return melhor if ganho>=0.0 else {}

func escolher_recompensa() -> int:
	var melhor := -INF
	var escolha := int(jogo.s.ofertas[0])
	for tipo in jogo.s.ofertas:
		var c: Dictionary = jogo.dados.cards[tipo]
		var p: Dictionary = c.basic
		var v := politica.randf_range(0,5)+int(p.get("hit",0))*0.55+int(p.get("light",0))*0.8
		if jogo.s.vida.min()<10: v+=int(p.get("heal",0))
		if p.has("block"): v+=1
		if v>melhor:
			melhor=v
			escolha=tipo
	return escolha

func investir(prioridade: int) -> void:
	# Cada viagem tem uma preferência de construção, mas reage a feridas e luz.
	for compra in 6:
		var escolha := -1
		var melhor := -INF
		for i in 6:
			var preco := jogo.preco(i)
			if preco<0 or preco>jogo.s.cinzas: continue
			var v := politica.randf_range(0,3)-int(jogo.s.salas[i])*0.9
			if i==prioridade: v+=3
			if i==4 and (jogo.s.vida.min()<10 or jogo.s.chama<=3): v+=4
			if v>melhor:
				melhor=v
				escolha=i
		if escolha<0 or not jogo.investir(escolha): break
		salas[SALAS[escolha]].compras+=1
	if jogo.s.salas[2]>0 and jogo.s.cinzas>=jogo.bal.forja:
		var tipos := jogo.elegiveis()
		jogo.forjar(tipos[politica.randi_range(0,tipos.size()-1)])
