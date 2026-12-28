extends RefCounted
# O adubo na árvore e na gruazinha (tarefa X7).

const Campo := preload("res://tests/campo_da_farm.gd")
const Farm := preload("res://tests/test_farm_sozinha.gd")
const DIA := 240.0
const EU := Vector3i(5, 0, 5)
const FRENTE := Vector3i(5, 0, 6)
const AQUI := Campo.Q + FRENTE
const FRACO := &"adubo_de_teste"

var campo: Campo

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	Jogo.pomar.set_process(false)  # só cresce quando o teste manda
	Dados.itens[FRACO] = {"n": "Adubo de teste", "aduba": 0.25}

func _fechar() -> void:
	Dados.itens.erase(FRACO)
	campo.fechar()

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _passar(dias: float) -> void:
	Jogo.tempo += dias * DIA
	Jogo.pomar.crescer()

func _tipo(c := AQUI) -> String:
	var o := Jogo.pomar.em(c)
	return o.tipo if o != null else ""

func _grua(tem: Dictionary) -> Colocador:
	var k := Colocador.new(Campo.Q + EU, 0)
	for id: StringName in tem:
		k.inserir(id, tem[id])
	return k

func test_a_muda_adubada_cresce_na_metade() -> bool:
	await _abrir()
	var outra := AQUI + Vector3i(6, 0, 0)
	Jogo.pomar.plantar(&"muda_arvore", AQUI)
	Jogo.pomar.plantar(&"muda_arvore", outra)
	var certo := [not Jogo.pomar.adubada(AQUI), Jogo.pomar.adubar(AQUI, &"adubo") == "", Jogo.pomar.adubada(AQUI), not Jogo.pomar.adubada(outra)]
	_passar(1.4)
	certo.append(_tipo() == "meia_arvore" and _tipo(outra) == "meia_arvore")
	_passar(0.15)
	certo.append(_tipo() == "arvore" and _tipo(outra) == "meia_arvore")
	# a árvore nova também, e o arbusto
	certo.append(Jogo.pomar.adubar(outra, &"adubo") == "")
	_passar(0.0)
	certo.append(_tipo(outra) == "arvore")
	var pe := AQUI + Vector3i(0, 0, 6)
	Jogo.pomar.plantar(&"muda_arbusto", pe)
	certo.append(Jogo.pomar.adubar(pe, &"adubo") == "")
	_passar(1.55)
	certo.append(_tipo(pe) == "arbusto")
	_fechar()
	return Campo.certo(certo)

func test_o_quanto_vem_do_item() -> bool:
	await _abrir()
	Jogo.pomar.plantar(&"muda_arvore", AQUI)
	var certo := [is_equal_approx(Dados.item(&"adubo")["aduba"], 0.5), Jogo.pomar.adubar(AQUI, FRACO) == ""]
	_passar(2.2)
	certo.append(_tipo() == "meia_arvore")
	_passar(0.1)
	certo.append(_tipo() == "arvore")
	var e := campo.construir(&"canteiro", Vector3i(12, 0, 6))
	e.plantar("milho", Jogo.tempo)
	certo.append(e.adubar(FRACO) == "" and is_equal_approx(e.crescimento(), 0.25))
	certo.append(e.adubar(&"adubo") == "" and is_equal_approx(e.crescimento(), 0.75))
	_fechar()
	return Campo.certo(certo)

func test_quando_nao_vale_diz_por_que() -> bool:
	await _abrir()
	var certo := [Jogo.pomar.adubar(AQUI, &"adubo") != ""]  # nada plantado
	var da_ilha := campo.objeto("arvore", FRENTE + Vector3i(9, 0, 0))
	certo.append(Jogo.pomar.adubar(da_ilha.celula, &"adubo") != "")
	Jogo.pomar.plantar(&"muda_arvore", AQUI)
	var antes := campo.m.selo
	campo.m.selo = func(_p: Vector3i) -> bool: return true
	certo.append(Jogo.pomar.adubar(AQUI, &"adubo") == Selo.AVISO and not Jogo.pomar.adubada(AQUI))
	campo.m.selo = antes
	# o tempo passou, e ela só espera a pessoa sair de perto
	campo.p.jogador.corpo.position = Vector3(AQUI) + Vector3(1.5, 0, 0.5)
	_passar(3.1)
	certo.append(_tipo() == "meia_arvore" and Jogo.pomar.adubar(AQUI, &"adubo") != "")
	campo.p.jogador.corpo.position += Vector3(9, 0, 0)
	_passar(0.0)
	certo.append(_tipo() == "arvore" and Jogo.pomar.adubar(AQUI, &"adubo") != "" and not Jogo.pomar.adubada(AQUI))
	_fechar()
	return Campo.certo(certo)

func test_a_grua_planta_e_depois_aduba_uma_vez_so() -> bool:
	await _abrir()
	var certo := []
	for tem: Dictionary in [{&"muda_arvore": 2, &"adubo": 5}, {&"adubo": 5, &"muda_arvore": 2}]:  # a ordem de chegada não importa
		var k := _grua(tem)
		campo.andar(k, Colocador.POE_S + Braco.OLHA_S + 0.2)
		certo.append(_tipo() == "muda_arvore" and k.conteudo() == {&"muda_arvore": 1, &"adubo": 5} and k.na_pinca() == &"adubo")
		campo.andar(k, 20.0)
		certo.append(Jogo.pomar.adubada(AQUI) and k.conteudo() == {&"muda_arvore": 1, &"adubo": 4} and not k.trabalhando and k.motivo(true) != "")
		_passar(1.55)
		campo.andar(k, 20.0)  # crescida: agora é com o quebrador
		certo.append(_tipo() == "arvore" and k.conteudo() == {&"muda_arvore": 1, &"adubo": 4})
		var o := Jogo.pomar.em(AQUI)
		o.destruido.emit(o)
		o.arrancar()
		campo.andar(k, 20.0)  # outra planta, outro adubo
		certo.append(_tipo() == "muda_arvore" and k.conteudo() == {&"adubo": 3})
		o = Jogo.pomar.em(AQUI)
		o.destruido.emit(o)
		o.arrancar()
	_fechar()
	return Campo.certo(certo)

func test_a_grua_aduba_a_horta() -> bool:
	await _abrir()
	var e := campo.construir(&"canteiro", FRENTE)
	var k := _grua({&"adubo": 3})
	campo.andar(k, 10.0)
	var certo := [k.conteudo() == {&"adubo": 3}]  # vazio, não
	k.inserir(&"semente_milho", 2)
	campo.andar(k, 20.0)
	certo.append(e.cultura == "milho" and e.adubada and is_equal_approx(e.crescimento(), 0.5) and k.conteudo() == {&"adubo": 2, &"semente_milho": 1})
	Jogo.tempo += 1000.0
	campo.andar(k, 10.0)
	certo.append(e.crescimento() == 1.0 and k.conteudo() == {&"adubo": 2, &"semente_milho": 1})
	e.colher()
	campo.andar(k, 20.0)
	certo.append(e.adubada and k.conteudo() == {&"adubo": 1})
	# a que a pessoa já adubou conta como adubada
	e.plantar("milho", Jogo.tempo)
	certo.append(not e.adubada and e.adubar(&"adubo") == "")
	campo.andar(k, 20.0)
	certo.append(k.conteudo() == {&"adubo": 1})
	_fechar()
	return Campo.certo(certo)

func test_o_melhor_adubo_primeiro() -> bool:
	await _abrir()
	Jogo.pomar.plantar(&"muda_arvore", AQUI)
	var k := _grua({FRACO: 2, &"adubo": 1})
	campo.andar(k, 20.0)
	var certo := [k.conteudo() == {FRACO: 2}]
	Jogo.pomar.plantar(&"muda_arvore", AQUI + Vector3i(6, 0, 0))
	k = Colocador.new(Campo.Q + EU + Vector3i(6, 0, 0), 0)
	k.inserir(FRACO, 2)
	campo.andar(k, 20.0)
	certo.append(k.conteudo() == {FRACO: 1} and Jogo.pomar.adubada(AQUI + Vector3i(6, 0, 0)))
	_fechar()
	return Campo.certo(certo)

# Adubo e muda na mesma esteira: cheia de um, ela não tranca o outro.
func test_adubo_nao_tranca_a_muda() -> bool:
	await _abrir()
	var k := _grua({&"adubo": Colocador.CABE})
	var certo := [k.conteudo() == {&"adubo": Colocador.CABE}, k.inserir(&"adubo", 1) == 0]  # frente vazia e nada pra plantar: a muda pode estar atrás deste
	k.inserir(&"muda_arvore", 1)
	certo.append(k.inserir(&"adubo", 1) == 1)
	campo.andar(k, 20.0)
	certo.append(_tipo() == "muda_arvore" and Jogo.pomar.adubada(AQUI) and k.conteudo() == {&"adubo": Colocador.CABE})
	certo.append(k.inserir(&"adubo", 1) == 1)  # com planta na frente, o limite vale
	certo.append(k.inserir(&"muda_arvore", Colocador.CABE) == 0 and k.inserir(&"muda_arvore", 1) == 1)
	certo.append(k.proximo() == &"adubo" and k.tirar(&"adubo", 17) == 17 and k.inserir(&"adubo", 1) == 0)
	_fechar()
	return Campo.certo(certo)

func test_o_save_lembra_quem_foi_adubado() -> bool:
	await _abrir()
	var outra := AQUI + Vector3i(6, 0, 0)
	for c: Vector3i in [AQUI, outra]:
		Jogo.pomar.plantar(&"muda_arvore", c)
	Jogo.pomar.adubar(AQUI, &"adubo")
	for z in [12, 14]:
		campo.construir(&"canteiro", Vector3i(5, 0, z)).plantar("milho", Jogo.tempo)
	Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 12)).adubar(&"adubo")
	var pomar := JSON.stringify(Jogo.pomar.salvar())
	var obras := JSON.stringify(Jogo.construcao.salvar())
	var certo := []
	Jogo.pomar.carregar({})
	Jogo.pomar.carregar(JSON.parse_string(pomar))
	Jogo.construcao.carregar(JSON.parse_string(obras))
	certo.append(Jogo.pomar.adubada(AQUI) and not Jogo.pomar.adubada(outra) and JSON.stringify(Jogo.pomar.salvar()) == pomar)
	certo.append(Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 12)).adubada and not Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 14)).adubada)
	certo.append(JSON.stringify(Jogo.construcao.salvar()) == obras)
	# partida de antes: sem o campo, ninguém foi adubado, e o que não foi se guarda como antes
	Jogo.pomar.carregar({"lista": [["muda_arvore", AQUI.x - Mundo.MEIO, AQUI.y, AQUI.z - Mundo.MEIO, Jogo.tempo, 0, 0.0]]})
	certo.append(_tipo() == "muda_arvore" and not Jogo.pomar.adubada(AQUI) and Jogo.pomar.salvar()["lista"][0].size() == 7)
	_fechar()
	return Campo.certo(certo)

# Mira neste ponto, de perto.
func _mirar(onde: Vector3) -> void:
	var j := campo.p.jogador
	j._pular_pra(Vector3(floorf(onde.x) + 0.5, Campo.Q.y, floorf(onde.z) + 2.3))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	var falta := onde - (j.corpo.position + Jogador.OLHOS)
	j.camera_rig._yaw = atan2(-falta.x, -falta.z)
	j.camera_rig._pitch = atan2(falta.y, Vector2(falta.x, falta.z).length())
	await _quadros(8)

func test_na_mao_o_botao_aduba() -> bool:
	Toque.usando = true
	await _abrir()
	var j := campo.p.jogador
	Jogo.pomar.plantar(&"muda_arvore", AQUI)
	j.inventario.slots[0] = {"id": &"adubo", "n": 5}
	j.selecionar(0)
	await _mirar(Vector3(AQUI) + Vector3(0.5, 0.3, 0.5))
	var certo := [j.alvo.get("objeto") == Jogo.pomar.em(AQUI), campo.p.toque._verbo(&"adubo") == "Adubar"]
	certo.append(campo.p.toque._direto._qual(j) == "quebrar")  # tocar nela aduba, e não a recolhe
	Input.action_press("quebrar")
	await _quadros(4)
	Input.action_release("quebrar")
	await _quadros(2)
	certo.append(Jogo.pomar.adubada(AQUI) and _tipo() == "muda_arvore" and j.inventario.contar(&"adubo") == 4)
	# na crescida diz por quê, e não gasta
	j._pular_pra(Vector3(AQUI) + Vector3(9.5, 0, 0.5))
	_passar(3.0)
	await _mirar(Vector3(AQUI) + Vector3(0.5, 0.9, 0.5))
	certo.append(_tipo() == "arvore" and j.interacao.semear() != "" and j.inventario.contar(&"adubo") == 4)
	# na da ilha nem se oferece
	var da_ilha := campo.objeto("arvore", Vector3i(14, 0, 6))
	await _mirar(Vector3(da_ilha.celula) + Vector3(0.5, 0.9, 0.5))
	certo.append(j.alvo.get("objeto") == da_ilha and campo.p.toque._verbo(&"adubo") != "Adubar" and j.interacao.semear() != "" and j.inventario.contar(&"adubo") == 4)
	_fechar()
	Toque.usando = false
	return Campo.certo(certo)

# Adubo à vontade por doze dias: rende mais, e no máximo uma árvore a cada dia e meio.
func test_a_farm_com_adubo_rende_mais() -> bool:
	var madeira: Array[int] = []
	var certo := []
	for adubos: int in [0, 20]:
		var farm := Farm.new()
		await farm._abrir()
		var bau := farm._montar(&"machado2", &"muda_arvore", 6)
		var k: Colocador = farm.f._pecas[Campo.Q + Vector3i(6, 0, 8)]
		if adubos > 0:
			k.inserir(&"adubo", adubos)
		farm._passar(12.5, Sono.PASSO)
		madeira.append(farm.f.peca(bau).conteudo().get(&"madeira", 0))
		certo.append(Jogo.pomar.em(Campo.Q + Vector3i(5, 0, 8)) != null and k.conteudo().get(&"muda_arvore", 0) > 0)
		if adubos > 0:
			certo.append(k.conteudo().get(&"adubo", 0) >= adubos - 9)
		farm.campo.fechar()
	print("    12 dias de farm: %d madeiras sem adubo, %d com" % madeira)
	certo.append(madeira[1] >= madeira[0] * 1.5 and madeira[1] <= 8 * 5)
	return Campo.certo(certo)
