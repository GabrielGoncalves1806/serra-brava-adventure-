extends RefCounted
# A composteira (tarefa X8), só a conta: planta que sobra vira composto, devagar e sem energia.

const Campo := preload("res://tests/campo_da_farm.gd")
const Farm := preload("res://tests/test_farm_sozinha.gd")
const X := 1  # giros
const MENOS_Z := 2
const MENOS_X := 3

func _passar(c: Composteira, segundos: float, passo := 0.05) -> void:
	for i in roundi(segundos / passo):
		c.processar(passo, false)

func test_fala_a_lingua_das_maquinas() -> bool:
	var c := Composteira.new()
	var certo := []
	for id: StringName in Pomar.MUDAS.keys() + [&"cipo", &"semente_cenoura", &"semente_batata", &"semente_milho"]:
		certo.append(c.aceita(id))
	for id: StringName in [&"madeira", &"flor_brejo", &"cogumelo", &"fruta", &"adubo", &"composto", &"graveto"]:
		certo.append(not c.aceita(id) and c.inserir(id, 3) == 3)
	certo.append(c.inserir(&"cipo", 15) == 0 and c.inserir(&"muda_arvore", 15) == 10)  # vinte somando tudo
	certo.append(c.conteudo() == {&"cipo": 15, &"muda_arvore": 5} and c.proximo() == &"")
	certo.append(c.tirar(&"cipo", 20) == 15 and c.conteudo() == {&"muda_arvore": 5})
	for id: StringName in [&"muda_mata", &"muda_bordo", &"cipo", &"semente_milho"]:
		c.inserir(id, 1)
	certo.append(not c.aceita(&"muda_brejo") and c.aceita(&"cipo"))  # cinco tipos
	return Campo.certo(certo)

func test_uma_planta_um_composto_em_meio_dia() -> bool:
	var certo := [is_equal_approx(Composteira.LEVA_S * 2.0, Dados.const_("dia_segundos"))]
	for passo: float in [0.05, Sono.PASSO, 300.0]:  # o passo grande não perde nem ganha
		var c := Composteira.new()
		c.inserir(&"cipo", 2)
		c.inserir(&"muda_arvore", 1)
		if passo < 100.0:
			_passar(c, 60.0, passo)
			certo.append(c.trabalhando and is_equal_approx(snappedf(c.feito(), 0.01), 0.5) and c.proximo() == &"" and c.conteudo() == {&"cipo": 2, &"muda_arvore": 1})
			_passar(c, 64.0, passo)
			certo.append(c.conteudo() == {&"cipo": 1, &"muda_arvore": 1, &"composto": 1} and c.proximo() == &"composto")
		_passar(c, 600.0, passo)
		certo.append(c.conteudo() == {&"composto": 3} and not c.trabalhando and c.feito() == 0.0 and c.motivo(false) != "")
		certo.append(c.tirar(&"composto", 5) == 3 and c.proximo() == &"")
	return Campo.certo(certo)

func test_cheia_de_composto_ela_espera() -> bool:
	var c := Composteira.new()
	c.inserir(&"cipo", 20)
	_passar(c, 20 * Composteira.LEVA_S + 10.0, 1.0)
	c.inserir(&"cipo", 2)
	_passar(c, 500.0, 1.0)
	var certo := [c.conteudo() == {&"cipo": 2, &"composto": Composteira.CABE_PRONTO} and not c.trabalhando and c.motivo(false).contains("omposto")]
	c.tirar(&"composto", 1)
	_passar(c, 125.0, 1.0)
	certo.append(c.conteudo() == {&"cipo": 1, &"composto": Composteira.CABE_PRONTO})
	return Campo.certo(certo)

func test_o_save_guarda_o_meio_do_caminho() -> bool:
	var c := Composteira.new()
	c.inserir(&"cipo", 3)
	_passar(c, 180.0)
	var d := Composteira.new()
	d.carregar(JSON.parse_string(JSON.stringify(c.salvar())))
	var certo := [d.conteudo() == c.conteudo() and is_equal_approx(d.feito(), c.feito()) and d.feito() > 0.4]
	d.carregar({})
	certo.append(d.conteudo().is_empty() and d.feito() == 0.0)
	# tirou tudo no meio: a próxima começa do zero
	c.tirar(&"cipo", 5)
	_passar(c, 1.0)
	c.inserir(&"cipo", 1)
	certo.append(c.feito() == 0.0)
	return Campo.certo(certo)

func test_o_composto_e_o_adubo_mais_fraco() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.pomar.set_process(false)
	var frente := Campo.Q + Vector3i(5, 0, 6)
	Jogo.pomar.plantar(&"muda_arvore", frente)
	var k := Colocador.new(Campo.Q + Vector3i(5, 0, 5), 0)
	k.inserir(&"composto", 2)
	k.inserir(&"adubo", 1)
	campo.andar(k, 20.0)
	var certo := [is_equal_approx(Dados.item(&"composto")["aduba"], 0.25), k.conteudo() == {&"composto": 2}]
	var e := campo.construir(&"canteiro", Vector3i(12, 0, 6))
	e.plantar("milho", Jogo.tempo)
	certo.append(e.adubar(&"composto") == "" and is_equal_approx(e.crescimento(), 0.25))
	campo.fechar()
	return Campo.certo(certo)

# baú de cipó -> esteira -> composteira -> esteira -> baú; e um funil entregando direto. Ela não tem fio.
func test_entra_por_um_lado_e_sai_pelo_outro() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var f := Jogo.fabrica
	f.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED
	f.peca(campo.construir(&"bau", Vector3i(3, 0, 8))).inserir(&"cipo", 2)
	campo.construir(&"esteira", Vector3i(4, 0, 8), X)
	var c := campo.construir(&"composteira", Vector3i(5, 0, 8))
	var depois := campo.construir(&"esteira", Vector3i(6, 0, 8), X)
	var bau := campo.construir(&"bau", Vector3i(7, 0, 8))
	var so := campo.construir(&"composteira", Vector3i(5, 0, 14))
	campo.construir(&"funil", Vector3i(5, 0, 13), MENOS_Z)
	Jogo.drops.soltar(&"cipo", 1, Vector3(Campo.Q + Vector3i(5, 0, 11)) + Vector3(0.5, 0.5, 0.5))
	campo.ligar_tudo()
	for i in 270:
		f.passo(1.0)
	var certo := [f.peca(bau).conteudo() == {&"composto": 2}, f.peca(c).conteudo().is_empty(), f.peca(so).conteudo() == {&"composto": 1}]
	certo.append(f.energia.pode_ligar(c, depois) != "" and not f.energia.energizado(so) and Jogo.progressao.feito("compostou"))
	Jogo.construcao.quebrar(Campo.Q + Vector3i(5, 0, 14))
	certo.append(campo.no_chao(&"composto") == 1 and campo.no_chao(&"composteira") == 1)
	campo.fechar()
	return Campo.certo(certo)

# Encostada numa rede em falta, ou desligada no quadro de força, ela anda igual: não é da conta da energia.
func test_a_energia_nao_mexe_com_ela() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var f := Jogo.fabrica
	f.set_physics_process(false)
	var quadro := campo.construir(&"quadro_forca", Vector3i(12, 0, 3))
	var gera := campo.construir(&"gerador", Vector3i(6, 0, 2))
	f.peca(gera).inserir(&"madeira", 9)
	var esteira := campo.construir(&"esteira", Vector3i(9, 0, 9), X)
	var presas := [gera, esteira]
	for x: int in [8, 12, 16]:
		var serra := campo.construir(&"serraria", Vector3i(x, 0, 6))
		f.peca(serra).inserir(&"madeira", 30)
		presas.append(serra)
	for e: Estrutura in presas:
		f.ligar(quadro, e)
	var sozinha := campo.construir(&"composteira", Vector3i(2, 0, 14))
	var ela := campo.construir(&"composteira", Vector3i(10, 0, 9))  # na ponta da esteira
	for e: Estrutura in [sozinha, ela]:
		f.peca(e).inserir(&"cipo", 5)
	var ate := func(segundos: int) -> void:
		for i in segundos * 10:
			f.passo(0.1)
	ate.call(30)
	var rede := f.energia.rede(quadro)
	var certo := [rede.falta() and rede.passo() < 1.0 and rede.usa == 9, f.energia.rede(ela) == null, f.quanto(ela) == 1.0]
	certo.append(is_equal_approx(snappedf(f.peca(ela).feito(), 0.01), 0.25) and f.trabalhando(ela) and f.motivo(ela) == "")
	certo.append(not rede.grupos().any(func(g: Dictionary) -> bool: return g["tipo"] == "composteira"))
	# a chave de cada tipo, e depois a rede inteira às escuras
	campo.p.jogador.corpo.position = quadro.position + Vector3(0, 0, 2)
	for tipo: String in ["composteira", "esteira", "serraria", "gerador"]:
		campo.p.jogador.interacao.desligar(quadro, tipo, true)
	ate.call(30)
	certo.append(gera.desligada and not ela.desligada and not f.energia.energizado(esteira))
	certo.append(is_equal_approx(snappedf(f.peca(ela).feito(), 0.01), 0.5) and is_equal_approx(f.peca(ela).feito(), f.peca(sozinha).feito()))
	campo.fechar()
	return Campo.certo(certo)

# A farm da A14, e no caminho do baú um filtro que manda o cipó pra composteira; o composto volta pra gruazinha.
func _farm(com_ela: bool, dias: float) -> Array:
	var farm := Farm.new()
	await farm._abrir()
	var bau := farm._montar(&"machado3", &"muda_arvore", 6)
	var campo: Campo = farm.campo
	if com_ela:
		Jogo.construcao.quebrar(Campo.Q + Vector3i(9, 0, 11))
		for d: Drop in Jogo.drops.lista():
			d.free()
		campo.construir(&"esteira", Vector3i(9, 0, 11), 0)
		campo.construir(&"esteira", Vector3i(9, 0, 12), 0)
		var filtro := Filtro.new(0)
		filtro.escolhido = &"cipo"
		campo.peca(filtro, Vector3i(9, 0, 12), true)
		bau = campo.construir(&"bau", Vector3i(8, 0, 12))
		campo.construir(&"composteira", Vector3i(9, 0, 13))
		for c: Array in [[10, 13, X], [11, 13, MENOS_Z], [11, 12, MENOS_Z], [11, 11, MENOS_Z], [11, 10, MENOS_Z], [11, 9, MENOS_Z], [11, 8, MENOS_X]]:
			campo.construir(&"esteira", Vector3i(c[0], 0, c[1]), c[2])
	farm._passar(dias, Sono.PASSO)
	var k: Colocador = farm.f._pecas[Campo.Q + Vector3i(6, 0, 8)]
	var fim := [farm.f.peca(bau).conteudo().get(&"madeira", 0), k.conteudo().get(&"muda_arvore", 0), k.conteudo().get(&"composto", 0), campo.no_chao(&"madeira")]
	campo.fechar()
	return fim

func test_a_farm_se_aduba_sozinha() -> bool:
	var sem: Array = await _farm(false, 12.5)
	var com: Array = await _farm(true, 12.5)
	print("    12 dias e meio de farm: sem composteira ", sem, ", com ela ", com, " (madeira, mudas, compostos sobrando, madeira no chão)")
	return Campo.certo([com[0] > sem[0], com[0] <= 5 * 6, com[1] > 0, com[3] == 0])  # 3 dias, e depois uma a cada 2,25: nunca mais que isto
