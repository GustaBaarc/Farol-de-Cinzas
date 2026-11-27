extends RefCounted

var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cartas.json"))
var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://balance.json"))
var s: Dictionary
var rng := RandomNumberGenerator.new()

func nova(semente: int) -> void:
	rng.seed = semente
	s = {"fase":"combate", "chama":int(bal.chama), "cinzas":0, "queimadas":[], "tipos":[],
		"mao":[[],[]], "compra":[[],[]], "descarte":[[],[]], "vida":bal.vida.map(func(n): return int(n)),
		"salas":bal.salas.map(func(n): return int(n)), "noite":0, "ciclo":1,  "ofertas":[],
		"expedicoes":1, "vitorias":0, "registro":[], "motivo":"", "hp":int(bal.noites[0].hp), "bloqueio":[0,0], "protetor":-1, "folego":int(bal.folego), "brecha":false, "veneno":0, "sangue":0}
	for dono in 2:
		for tipo in dados.starter[dono]:
			adicionar(int(tipo))
		embaralhar(s.compra[dono])
		comprar(dono)

func adicionar(tipo: int) -> void:
	var uid: int = s.tipos.size()
	s.tipos.append(tipo)
	s.compra[int(dados.cards[tipo].owner)].append(uid)

func embaralhar(pilha: Array) -> void:
	for i in range(pilha.size()-1, 0, -1):
		var j := rng.randi_range(0,i)
		var anterior = pilha[i]
		pilha[i] = pilha[j]
		pilha[j] = anterior

func carta(uid: int) -> Dictionary:
	return dados.cards[s.tipos[uid]]

func comprar(dono: int) -> void:
	while s.mao[dono].size() < capacidade() and not s.compra[dono].is_empty():
		s.mao[dono].append(s.compra[dono].pop_back())

func capacidade() -> int:
	return int(bal.mao[s.salas[5]])

func luz(delta: int) -> void:
	s.chama = clampi(s.chama + delta, 0, int(bal.max_chama))
	if s.chama == 0:
		s.fase = "derrota"
		s.motivo = "A Chama se apagou."

func pode_reacender(dono: int) -> bool:
	return s.fase == "combate" and s.compra[dono].is_empty() and not s.descarte[dono].is_empty() and s.mao[dono].size() < capacidade()

func reacender(dono: int) -> bool:
	if not pode_reacender(dono):
		return false
	luz(-int(bal.reacender))
	if s.fase == "combate":
		s.compra[dono].assign(s.descarte[dono])
		s.descarte[dono].clear()
		embaralhar(s.compra[dono])
		comprar(dono)
	return true

func consumir(uid: int, fogo: bool) -> void:
	var dono := int(carta(uid).owner)
	s.mao[dono].erase(uid)
	if fogo:
		s.queimadas.append(uid)
		s.cinzas += int(bal.cinza_queima)
		luz(int(bal.luz_queima) + int(bal.luz_forno[s.salas[2]]))
	else:
		s.descarte[dono].append(uid)


func custo(uid: int) -> int:
	return int(carta(uid).custo)

func na_mao(uid: int) -> bool:
	return uid>=0 and uid<s.tipos.size() and uid in s.mao[int(carta(uid).owner)]

func ofensiva(p: Dictionary) -> bool:
	return p.has("hit") or p.has("poison") or p.has("bleed") or p.has("gap") or p.has("combo")

func mais_ferido() -> int:
	return int(bal.vida[1]-s.vida[1] > bal.vida[0]-s.vida[0])

func pode_jogar(uid: int, fogo: bool, alvo: int) -> bool:
	if s.fase!="combate" or not na_mao(uid) or custo(uid)>s.folego: return false
	if fogo: return alvo==3
	return alvo==2 if ofensiva(carta(uid).basic) else alvo in [0,1]

func jogar(uid: int, fogo: bool, alvo: int) -> bool:
	if not pode_jogar(uid,fogo,alvo): return false
	var c := carta(uid)
	var p: Dictionary = c.fire if fogo else c.basic
	s.registro=[]
	s.folego-=custo(uid)
	consumir(uid,fogo)
	var aliado := alvo
	if aliado>=2: aliado=mais_ferido() if p.has("heal") else int(c.owner)
	efeito_carta(c,p,aliado)
	verificar_inimigo()
	return true

func intencoes() -> Array:
	return padrao(s.noite,s.ciclo)

func padrao(noite: int, ciclo: int) -> Array:
	var padroes: Array = bal.noites[noite].padroes
	return padroes[(ciclo-1) % padroes.size()]

func terminar_turno() -> bool:
	if s.fase!="combate": return false
	s.registro=[]
	for e in intencoes():
		acao_inimiga(e)
		verificar_inimigo()
		if s.fase!="combate": return true
	fim_ciclo()
	return true

func fim_ciclo() -> void:
	if s.fase != "combate":
		return
	s.hp -= s.veneno
	s.veneno = maxi(0,s.veneno-1)
	verificar_inimigo()
	if s.fase != "combate":
		return
	var intervalo := int(bal.observatorio[s.salas[3]])
	if intervalo == 0 or s.ciclo % intervalo != 0:
		luz(-int(bal.desgaste))
	if s.fase == "derrota":
		return
	s.ciclo += 1
	s.folego=int(bal.folego)
	s.bloqueio=[0,0]
	s.protetor=-1
	s.fase = "combate"
	for dono in 2:
		comprar(dono)
	if s.mao[0].is_empty() and s.mao[1].is_empty() and not pode_reacender(0) and not pode_reacender(1):
		s.fase = "derrota"
		s.motivo = "A dupla ficou sem técnicas."


func verificar_inimigo() -> void:
	if s.fase == "combate" and s.hp <= 0:
		s.hp = 0
		s.fase = "recompensa"
		s.cinzas += int(bal.recompensa)
		s.ofertas = elegiveis()
		embaralhar(s.ofertas)
		s.ofertas.resize(mini(3,s.ofertas.size()))

func efeito_carta(c: Dictionary, poder: Dictionary, aliado: int) -> void:
	var bonus := int(bal.bonus[s.salas[int(c.owner)]])
	var msg: String = c.name
	if poder.has("light"):
		luz(int(poder.light))
		if s.fase=="derrota":
			s.registro.append(msg + " · a luz se apagou")
			return
	if poder.has("ash") and s.cinzas >= int(poder.ash):
		s.cinzas -= int(poder.ash)
		s.hp -= int(poder.get("extra_hit",0))
		s.veneno += int(poder.get("extra_poison",0))
		msg += " · Cinza consumida"
	if poder.has("hit"):
		s.hp -= int(poder.hit) + bonus
	s.veneno += int(poder.get("poison",0))
	s.sangue += int(poder.get("bleed",0))
	if poder.has("heal"):
		s.vida[aliado]=mini(int(bal.vida[aliado]),s.vida[aliado]+int(poder.heal)+bonus)
	if poder.has("gap"):
		s.brecha = true
	if poder.has("combo") and s.brecha:
		s.brecha = false
		s.hp -= int(poder.combo) + bonus
		msg += " · Brecha detonada"
	if poder.has("block"):
		s.bloqueio[aliado]+=int(poder.block)+bonus
	if poder.has("cover"):
		s.protetor=aliado
	s.registro.append(msg)

func acao_inimiga(e: Dictionary) -> void:
	s.hp -= s.sangue
	if s.hp <= 0:
		s.registro.append("Sangramento interrompeu a intenção.")
		return
	var dano := int(e.valor) + (int(bal.penumbra) if s.chama<=int(bal.limiar) else 0)
	if e.acao == "roubo":
		var perda := mini(int(s.cinzas),int(e.valor))
		s.cinzas -= perda
		s.registro.append("O sino levou %d Cinzas." % perda)
	elif e.acao == "extincao":
		luz(-int(e.valor))
		s.registro.append("A maré consumiu %d de Chama." % int(e.valor))
	elif e.acao == "golpe":
		var alvo := int(s.protetor if s.protetor>=0 else e.alvo)
		var absorvido := mini(dano,int(s.bloqueio[alvo]))
		s.bloqueio[alvo]-=absorvido
		s.vida[alvo]=maxi(0,s.vida[alvo]-(dano-absorvido))
		s.registro.append("%s recebeu %d de dano." % [dados.heroes[alvo],dano-absorvido])
		if s.vida[alvo]==0:
			s.fase="derrota"
			s.motivo="%s caiu." % dados.heroes[alvo]

func elegiveis() -> Array:
	var lista := []
	for tipo in dados.cards.size():
		var c: Dictionary = dados.cards[tipo]
		if int(c.nivel) <= s.salas[int(c.sala)]:
			lista.append(tipo)
	return lista

func receber(tipo: int) -> bool:
	if s.fase != "recompensa" or tipo not in s.ofertas:
		return false
	adicionar(tipo)
	s.ofertas.clear()
	s.fase = "dia"
	if s.noite == bal.noites.size()-1:
		s.fase = "farol"
		s.vitorias += 1
	return true

func preco(sala: int) -> int:
	var nivel := int(s.salas[sala])
	return -1 if nivel >= bal.precos.size() else int(bal.precos[nivel])

func investir(sala: int) -> bool:
	if s.fase != "dia" or sala < 0 or sala >= s.salas.size():
		return false
	var custo_sala := preco(sala)
	if custo_sala < 0 or s.cinzas < custo_sala:
		return false
	s.cinzas -= custo_sala
	s.salas[sala] += 1
	return true

func forjar(tipo: int) -> bool:
	if s.fase != "dia" or s.salas[2] == 0 or s.cinzas < int(bal.forja) or tipo not in elegiveis():
		return false
	s.cinzas -= int(bal.forja)
	adicionar(tipo)
	return true

func anoitecer() -> bool:
	if s.fase != "dia" or s.noite >= bal.noites.size()-1:
		return false
	s.noite += 1
	s.fase = "combate"
	s.ciclo = 1
	s.bloqueio=[0,0]
	s.protetor=-1
	s.folego=int(bal.folego)
	s.brecha = false
	s.veneno = 0
	s.sangue = 0
	s.registro = []
	s.hp = int(bal.noites[s.noite].hp)
	var cisterna := int(s.salas[4])
	s.chama = maxi(s.chama,int(bal.piso[cisterna]))
	for dono in 2:
		s.vida[dono] = mini(int(bal.vida[dono]),s.vida[dono] + int(bal.cura[cisterna]))
		s.compra[dono].append_array(s.mao[dono])
		s.compra[dono].append_array(s.descarte[dono])
		s.descarte[dono].clear()
		s.mao[dono].clear()
		embaralhar(s.compra[dono])
		comprar(dono)
	return true

func fotografia() -> Dictionary:
	var foto := s.duplicate(true)
	foto.sorte = rng.state
	return foto

func restaurar(foto: Dictionary) -> void:
	s = foto.duplicate(true)
	rng.state = s.sorte
	s.erase("sorte")
