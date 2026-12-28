extends RefCounted
# O colocador (tarefa A13): o que ele põe, onde, e em cima de quem nunca põe.

const Campo := preload("res://tests/campo_da_farm.gd")
const EU := Vector3i(5, 0, 5)
const FRENTE := Vector3i(5, 0, 6)

var campo: Campo

func _novo(tem: Dictionary) -> Colocador:
	var k := Colocador.new(Campo.Q + EU, 0)
	for id: StringName in tem:
		k.inserir(id, tem[id])
	return k

func test_fala_a_lingua_das_maquinas() -> bool:
	var k := Colocador.new(Vector3i.ZERO, 0)
	var certo := [k.aceita(&"muda_arvore"), k.aceita(&"semente_milho"), k.aceita(&"terra"), k.aceita(&"bloco_tabua"),
		not k.aceita(&"madeira"), not k.aceita(&"machado1"), not k.aceita(&"telha"), not k.aceita(&"janela"), not k.aceita(&"bau")]
	certo.append(k.inserir(&"muda_arvore", 50) == 50 - Colocador.CABE and not k.aceita(&"muda_arvore"))
	k.inserir(&"terra", 1)
	k.inserir(&"pedra", 1)
	k.inserir(&"semente_milho", 1)
	certo.append(not k.aceita(&"areia") and k.aceita(&"terra"))
	var outro := Colocador.new(Vector3i.ZERO, 0)
	outro.carregar(JSON.parse_string(JSON.stringify(k.salvar())))
	certo.append(outro.conteudo() == k.conteudo())
	certo.append(k.tirar(&"terra", 5) == 1 and not k.conteudo().has(&"terra"))
	return Campo.certo(certo)

func test_so_o_que_sobra_segue_pela_esteira() -> bool:
	var k := _novo({&"muda_arvore": Colocador.GUARDA})
	var certo := [k.proximo() == &""]
	k.inserir(&"muda_arvore", 1)
	certo.append(k.proximo() == &"muda_arvore" and k.tirar(&"muda_arvore", 1) == 1 and k.proximo() == &"")
	return Campo.certo(certo)

func test_planta_muda_uma_vez_so() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var k := _novo({&"muda_arvore": 3})
	campo.andar(k, Colocador.POE_S + Braco.OLHA_S + 0.2)
	var certo := [Jogo.pomar.em(Campo.Q + FRENTE) != null, k.conteudo() == {&"muda_arvore": 2}]
	campo.andar(k, 20.0)
	certo.append(k.conteudo() == {&"muda_arvore": 2} and not k.trabalhando and k.motivo(true) != "")
	campo.fechar()
	return Campo.certo(certo)

func test_semente_no_canteiro_vazio() -> bool:
	campo = Campo.new()
	await campo.abrir()
	Jogo.construcao.colocar(&"canteiro", Campo.Q + FRENTE, 0)
	var k := _novo({&"muda_arvore": 1, &"semente_batata": 2})  # a muda não cabe ali: vai a que cabe
	campo.andar(k, 20.0)
	var certo := [Jogo.construcao.em(Campo.Q + FRENTE).cultura == "batata", k.conteudo() == {&"muda_arvore": 1, &"semente_batata": 1}]
	campo.fechar()
	return Campo.certo(certo)

func test_bloco_no_ar() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var k := _novo({&"tijolo_pedra": 2})
	campo.andar(k, 20.0)
	var certo := [campo.m.bloco(Campo.Q + FRENTE) == Mundo.Bloco.TIJOLO, k.conteudo() == {&"tijolo_pedra": 1}]
	campo.fechar()
	return Campo.certo(certo)

func test_nunca_em_cima_de_gente_nem_de_bicho() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var c := Campo.Q + FRENTE
	var meio := Vector3(c) + Vector3(0.5, 0, 0.5)
	campo.p.jogador.corpo.position = meio
	var certo := []
	for tem: Dictionary in [{&"terra": 1}, {&"muda_arvore": 1}]:
		var k := _novo(tem)
		campo.andar(k, 10.0)
		certo.append(k.conteudo() == tem and k.motivo(true) != "")
	campo.p.jogador.corpo.position = meio + Vector3(9, 0, 9)
	var coelho: Animal = Jogo.fauna.criar("coelho", meio)
	for tem: Dictionary in [{&"terra": 1}, {&"muda_arvore": 1}]:
		var k := _novo(tem)
		campo.andar(k, 10.0)
		certo.append(k.conteudo() == tem)
	Jogo.fauna.sumir(coelho)
	var livre := _novo({&"terra": 1})
	campo.andar(livre, 10.0)
	certo.append(livre.conteudo().is_empty() and campo.m.bloco(c) == Mundo.Bloco.TERRA)
	campo.fechar()
	return Campo.certo(certo)

func test_respeita_o_selo_e_o_que_ja_esta_la() -> bool:
	campo = Campo.new()
	await campo.abrir()
	var antes := campo.m.selo
	campo.m.selo = func(_p: Vector3i) -> bool: return true
	var k := _novo({&"terra": 1, &"muda_arvore": 1})
	campo.andar(k, 10.0)
	var certo := [k.conteudo() == {&"terra": 1, &"muda_arvore": 1}]
	campo.m.selo = antes
	Jogo.construcao.colocar(&"bau", Campo.Q + FRENTE, 0)
	campo.andar(k, 10.0)
	certo.append(k.conteudo() == {&"terra": 1, &"muda_arvore": 1} and Jogo.construcao.em(Campo.Q + FRENTE).tipo == "bau")
	campo.fechar()
	return Campo.certo(certo)
