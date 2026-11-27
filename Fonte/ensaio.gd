extends SceneTree

const Regras=preload("res://regras.gd")
const Arquivos=preload("res://arquivos.gd")
var r:=Regras.new()
var total:=0
var erros:=0

func testar(ok: bool,nome: String) -> void:
	total+=1
	if not ok:
		erros+=1
		printerr("FALHA ",nome)

func _initialize() -> void:
	r.nova(17)
	r.s.mao=[[0,2,3],[5,7,8]]
	r.s.compra=[[1,4],[6,9]]
	var antes:=r.fotografia()
	testar(not r.jogar(5,false,0) and not r.jogar(5,true,2) and not r.jogar(99,true,3) and r.fotografia()==antes,"soltura inválida")
	testar(r.jogar(5,false,2) and r.s.folego==2 and r.s.hp==antes.hp-4 and r.s.brecha and r.s.descarte[1]==[5],"jogar e descartar")
	testar(not r.jogar(5,false,2),"mesma cópia não se repete")
	testar(r.jogar(0,true,3) and r.s.cinzas==1 and r.s.chama==8 and r.s.queimadas==[0] and r.s.veneno==5,"queima separada")
	testar(r.jogar(7,false,1) and r.s.protetor==1 and r.s.bloqueio[1]==5,"aliado escolhido")
	testar(not r.jogar(2,true,3) and r.s.cinzas==1,"fôlego insuficiente")
	r.terminar_turno()
	testar(r.s.vida==[18,22] and r.s.veneno==4 and r.s.sangue==0 and r.s.bloqueio==[0,0] and r.s.folego==3 and r.s.ciclo==2,"turno e proteção")
	r.s.vida=[5,9]
	testar(r.jogar(3,false,1) and r.s.vida==[5,13],"cura dirigida")
	var copias: int=r.s.tipos.size()
	r.s.hp=1
	r.jogar(2,false,2)
	testar(r.s.fase=="recompensa" and r.s.ofertas.size()==3 and r.s.tipos.size()==copias,"prêmio sem repor queimada")
	testar(r.receber(r.s.ofertas[0]) and r.investir(4) and r.anoitecer() and r.s.noite==1 and 0 not in r.s.mao[0]+r.s.compra[0],"nova noite")
	for c in r.dados.cards:
		testar(int(c.custo)>0 and not c.basic.has("urn") and not c.fire.has("seed"),c.name)
	saves()
	if erros==0: print("ENSAIO_OK ",total)
	quit(1 if erros else 0)

func saves() -> void:
	var a:=Arquivos.new()
	a.pasta="user://ensaio_regras07_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a.pasta))
	var antes:=r.fotografia()
	testar(a.gravar(0,antes),"checkpoint")
	r.s.cinzas+=2
	a.gravar(0,r.fotografia())
	a.carregar()
	testar(a.perfis[0].cinzas==r.s.cinzas and a.perfis[1].is_empty(),"retomar e isolar")
	var arquivo:=FileAccess.open(a.caminho(0,0),FileAccess.WRITE)
	arquivo.store_8(0)
	arquivo.close()
	a.carregar()
	testar(a.perfis[0]==antes,"cópia anterior válida")
	var antigo:=antes.duplicate(true)
	for chave in ["folego","protetor","bloqueio"]: antigo.erase(chave)
	antigo.urnas=[{},{}]
	antigo.fila=[]
	antigo.fase="resolucao"
	var bytes:=var_to_bytes({"versao":2,"geracao":1,"partida":antigo})
	var path:=a.pasta.path_join("farol06_2_1.sav")
	arquivo=FileAccess.open(path,FileAccess.WRITE)
	arquivo.store_32(a.MAGIC)
	arquivo.store_32(bytes.size())
	arquivo.store_buffer(bytes.hex_encode().sha256_buffer())
	arquivo.store_buffer(bytes)
	arquivo.close()
	var hash_antigo:=FileAccess.get_sha256(path)
	a.carregar()
	testar(a.perfis[1].fase=="combate" and a.perfis[1].folego==3 and a.perfis[1].tipos==antigo.tipos,"migração 0.6")
	testar(a.gravar(1,a.perfis[1]) and FileAccess.get_sha256(path)==hash_antigo,"preservar save 0.6")
	var dir:=DirAccess.open(a.pasta)
	for nome in dir.get_files(): dir.remove(nome)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.pasta))
