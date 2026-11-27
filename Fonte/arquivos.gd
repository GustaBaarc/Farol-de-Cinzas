extends RefCounted

# Cada arquivo físico é um checkpoint fechado. Uma gravação interrompida
# preserva o checkpoint anterior na outra cópia do mesmo perfil.
const CAMPOS := ["fase", "inimigo", "vida_inimigo", "turno", "energia", "veneno", "sangue",
	"intercepta", "aviso", "expedicoes", "vitorias", "visita", "bencao", "percurso",
	"baralhos", "compra", "descarte", "mao", "cinzas", "vida", "defesa", "ofertas"]
const MAGIC := 0x46415234
var pasta := "user://"
var quantidade_cartas: int = JSON.parse_string(FileAccess.get_file_as_string("res://cartas.json")).cards.size()
var geracoes := [0, 0, 0]
var perfis := [{}, {}, {}]

func caminho(slot: int, copia: int) -> String:
	return pasta.path_join("farol07_%d_%d.sav" % [slot + 1, copia])

func carregar() -> void:
	for slot in range(3):
		perfis[slot] = {}
		geracoes[slot] = 0
		for copia in range(2):
			var registro := ler(caminho(slot, copia))
			if int(registro.get("geracao", 0)) > int(geracoes[slot]):
				geracoes[slot] = registro.geracao
				perfis[slot] = registro.partida

		for prefixo in ["farol06","farol05","farol"]:
			if not perfis[slot].is_empty(): break
			for copia in 2:
				var legado := ler(pasta.path_join("%s_%d_%d.sav" % [prefixo,slot+1,copia]))
				if int(legado.get("geracao",0)) > int(geracoes[slot]):
					geracoes[slot] = legado.geracao
					perfis[slot] = legado.partida

func lista_ids(a: Variant, limite: int) -> bool:
	if not a is Array:
		return false
	for id in a:
		if not id is int or id < 0 or id >= limite:
			return false
	return true

func legado_valido(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(CAMPOS) or not d.has("sorte"):
		return false
	if d.fase not in ["combate", "rota", "visita", "recompensa", "derrota", "farol"]:
		return false
	for chave in ["turno", "energia", "inimigo", "vida_inimigo", "sangue", "veneno", "expedicoes", "vitorias", "visita", "sorte"]:
		if not d[chave] is int:
			return false
	if d.inimigo < 0 or d.inimigo > 3 or d.visita not in [-1, 4, 5] or (d.fase == "visita" and d.visita < 4):
		return false
	if not d.intercepta is bool or not d.aviso is String or d.bencao not in ["", "astro", "barro"]:
		return false
	for chave in ["baralhos", "compra", "descarte"]:
		if not d[chave] is Array or d[chave].size() != 2:
			return false
		for pilha in d[chave]:
			if not lista_ids(pilha, quantidade_cartas):
				return false
	for chave in ["cinzas", "mao", "ofertas"]:
		if not lista_ids(d[chave], quantidade_cartas):
			return false
	for chave in ["vida", "defesa"]:
		if not d[chave] is Array or d[chave].size() != 2 or not d[chave][0] is int or not d[chave][1] is int:
			return false
	return lista_ids(d.percurso, 6) and not d.percurso.is_empty()

func ler(arquivo: String) -> Dictionary:
	if not FileAccess.file_exists(arquivo):
		return {}
	var f := FileAccess.open(arquivo, FileAccess.READ)
	if not f or f.get_length() < 41 or f.get_32() != MAGIC:
		return {}
	var tamanho := f.get_32()
	if tamanho < 1 or tamanho > 2097152 or f.get_length() != 40 + tamanho:
		return {}
	var soma := f.get_buffer(32)
	var dados := f.get_buffer(tamanho)
	if soma != dados.hex_encode().sha256_buffer():
		return {}
	var registro = bytes_to_var(dados)
	if not registro is Dictionary or registro.get("versao") not in [1,2,3] or not registro.get("geracao") is int:
		return {}
	if registro.versao == 1:
		return registro if legado_valido(registro.get("partida")) else {}
	if registro.versao==2:
		var anterior=registro.get("partida")
		if anterior is Dictionary and anterior.has_all(["fase","noite","expedicoes","vitorias","tipos","urnas"]):
			var convertido: Dictionary=anterior.duplicate(true)
			for campo in ["fila","urnas","guarda","penumbra"]: convertido.erase(campo)
			if convertido.fase=="resolucao": convertido.fase="combate"
			convertido.folego=int(JSON.parse_string(FileAccess.get_file_as_string("res://balance.json")).folego)
			convertido.bloqueio=[0,0]
			convertido.protetor=-1
			if valido(convertido):
				registro.partida=convertido
				return registro
		return {}
	return registro if valido(registro.get("partida")) else {}

func gravar(slot: int, partida: Dictionary) -> bool:
	if not valido(partida):
		return false
	var geracao := int(geracoes[slot]) + 1
	var arquivo := caminho(slot, geracao % 2)
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	if not f:
		return false
	var dados := var_to_bytes({"versao": 3, "geracao": geracao, "partida": partida})
	f.store_32(MAGIC)
	f.store_32(dados.size())
	f.store_buffer(dados.hex_encode().sha256_buffer())
	f.store_buffer(dados)
	f.flush()
	f.close()
	var confirmado := ler(arquivo)
	if int(confirmado.get("geracao", 0)) != geracao:
		return false
	geracoes[slot] = geracao
	perfis[slot] = confirmado.partida
	return true


func valido(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["fase","noite","ciclo","chama","cinzas","tipos","mao","compra","descarte","queimadas","sorte","folego","salas","vida","ofertas","hp","bloqueio","protetor","brecha","veneno","sangue","expedicoes","vitorias","registro","motivo"]):
		return false
	if d.fase not in ["combate","recompensa","dia","farol","derrota"] or d.noite not in range(5) or d.protetor not in [-1,0,1]:
		return false
	for chave in ["ciclo","noite","chama","cinzas","sorte","hp","veneno","sangue","expedicoes","vitorias"]:
		if not d[chave] is int:
			return false
	if not d.folego is int or d.folego<0: return false
	if not lista_ids(d.tipos,quantidade_cartas) or not lista_ids(d.salas,4) or d.salas.size()!=6 or not lista_ids(d.ofertas,quantidade_cartas):
		return false
	if not d.vida is Array or d.vida.size()!=2 or not d.bloqueio is Array or d.bloqueio.size()!=2:
		return false
	var presentes := {}
	for chave in ["mao","compra","descarte","queimadas"]:
		var pilhas = [d.queimadas] if chave=="queimadas" else d[chave]
		if not pilhas is Array or (chave!="queimadas" and pilhas.size()!=2):
			return false
		for pilha in pilhas:
			if not lista_ids(pilha,d.tipos.size()):
				return false
			for uid in pilha:
				if presentes.has(uid):
					return false
				presentes[uid] = true
	return presentes.size()==d.tipos.size()
