extends RefCounted
# Bater em objeto e em bicho, pegar, colher, arar, semear e largar também são pedidos.
# De perto funciona como sempre; de longe é recusado, não muda o mundo nem gasta nada.

const PE := Vector3i(64, 34, 64)  # onde o jogador está
const PERTO := Vector3i(2, 0, 0)
const LONGE := Vector3i(9, 0, 0)

func _preparar(na_mao: StringName = &"") -> Jogador:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, PE.y - 1, z))] = Mundo.Bloco.TERRA
	Jogo.tempo = 60.0
	Jogo.mundo = m
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	var j := Jogador.new()
	j.montar(m)
	j._pular_pra(Vector3(PE) + Vector3(0.5, 0, 0.5))
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	Jogo.fauna = Fauna.new()
	Jogo.fauna.montar(m)
	if na_mao != &"":
		j.inventario.adicionar(na_mao, 1)
	return j

func _limpar(j: Jogador) -> void:
	var m := j.corpo.mundo
	Jogo.fauna.free()
	Jogo.fauna = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.jogador = null
	j.free()
	m.free()
	Jogo.tempo = 0.0

func _objeto(tipo: String, onde: Vector3i) -> ObjetoMundo:
	var o := ObjetoMundo.new()
	o.configurar(tipo, onde)
	o.fincar(Jogo.mundo)
	return o

func _mirar(j: Jogador, celula: Vector3i, objeto: ObjetoMundo, face := Vector3i.ZERO) -> Dictionary:
	j.alvo = {"bloco": celula, "normal": face, "objeto": objeto}
	return j.alvo

func test_bater_em_objeto() -> bool:
	var j := _preparar()
	var perto := _objeto("arvore", PE + PERTO)
	var longe := _objeto("arvore", PE + LONGE)
	var certo := j.acoes.golpear(_mirar(j, perto.celula, perto), j) == "" and perto.vida == 23
	if j.acoes.golpear(_mirar(j, longe.celula, longe), j) == "" or longe.vida != 24:
		print("bateu em árvore a 9 m")
		certo = false
	perto.free()
	longe.free()
	_limpar(j)
	return certo

# A árvore tem 4 células: mirando na copa, o pé pode estar fora do alcance. Sempre pôde bater.
func test_arvore_num_buraco_apanha_pela_copa() -> bool:
	var j := _preparar()
	var arvore := _objeto("arvore", PE + Vector3i(5, -3, 0))
	var problema := j.acoes.golpear(_mirar(j, PE + Vector3i(5, 0, 0), arvore), j)
	var certo := problema == "" and arvore.vida == 23
	if not certo:
		print("copa: ", problema)
	arvore.free()
	_limpar(j)
	return certo

func test_bater_em_bicho_tem_alcance_proprio() -> bool:
	var certo := true
	# mão até 2,3 m e lança até 3,1 m, contando da beirada do bicho (o javali tem 0,8 de largura)
	for caso: Array in [[&"", 2.5, true], [&"", 3.2, false], [&"lanca", 3.2, true], [&"lanca", 4.2, false]]:
		var j := _preparar(caso[0])
		var bicho := Jogo.fauna.criar("javali", Vector3(PE) + Vector3(0.5 + caso[1], 0, 0.5))
		var alvo := {"bloco": Vector3i(bicho.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": bicho}
		j.alvo = alvo
		var problema := j.acoes.golpear(alvo, j)
		if (problema == "") != caso[2] or (bicho.vida < bicho.vida_cheia()) != caso[2]:
			print("bicho a %.1f m com '%s': '%s', vida %.1f" % [caso[1], caso[0], problema, bicho.vida])
			certo = false
		_limpar(j)
	return certo

func test_pegar_ate_3_metros() -> bool:
	var j := _preparar()
	var longe := _objeto("graveto", PE + Vector3i(4, 0, 0))
	_mirar(j, longe.celula, longe)
	j.interacao.interagir(j)
	var certo := j.inventario.contar(&"graveto") == 0 and Jogo.mundo.ocupados.has(longe.celula)
	var perto := _objeto("graveto", PE + PERTO)
	_mirar(j, perto.celula, perto)
	j.interacao.interagir(j)
	certo = certo and j.inventario.contar(&"graveto") == 1 and not Jogo.mundo.ocupados.has(PE + PERTO)
	longe.free()
	_limpar(j)
	return certo

func test_arar_semear_e_colher() -> bool:
	var j := _preparar()
	_mirar(j, PE + PERTO + Vector3i.DOWN, null, Vector3i.UP)
	var certo := j.interacao.arar() == ""
	var canteiro: Estrutura = Jogo.construcao.em(PE + PERTO)
	certo = certo and canteiro != null and canteiro.tipo == "canteiro"
	j.inventario.adicionar(&"semente_cenoura", 2)
	_mirar(j, PE + PERTO, canteiro)
	certo = certo and j.interacao.semear() == "" and canteiro.cultura == "cenoura" and j.inventario.contar(&"semente_cenoura") == 1
	certo = certo and j.interacao.semear() != "" and j.inventario.contar(&"semente_cenoura") == 1  # já tem planta
	Jogo.tempo += 100.0
	j.interacao.interagir(j)
	certo = certo and canteiro.cultura == "" and Jogo.drops.lista().size() == 2
	_limpar(j)
	return certo

# Arar e semear vão até onde a mira alcança, não só até onde a mão pega.
func test_arar_e_semear_a_5_metros() -> bool:
	var j := _preparar(&"semente_milho")
	var onde := PE + Vector3i(5, 0, 0)
	_mirar(j, onde + Vector3i.DOWN, null, Vector3i.UP)
	var arou := j.interacao.arar()
	var canteiro: Estrutura = Jogo.construcao.em(onde)
	_mirar(j, onde, canteiro)
	var semeou := j.interacao.semear()
	var certo := arou == "" and semeou == "" and canteiro.cultura == "milho" and j.inventario.contar(&"semente_milho") == 0
	if not certo:
		print("a 5 m: arar '%s', semear '%s'" % [arou, semeou])
	_limpar(j)
	return certo

func test_arar_e_semear_longe_nao_gastam() -> bool:
	var j := _preparar(&"semente_milho")
	_mirar(j, PE + LONGE + Vector3i.DOWN, null, Vector3i.UP)
	var certo := true
	if j.interacao.arar() == "" or Jogo.construcao.em(PE + LONGE) != null:
		print("arou a 9 m")
		certo = false
	Jogo.construcao.colocar(&"canteiro", PE + LONGE + Vector3i(0, 0, 2), 0)
	var canteiro: Estrutura = Jogo.construcao.em(PE + LONGE + Vector3i(0, 0, 2))
	_mirar(j, canteiro.celula, canteiro)
	if j.interacao.semear() == "" or canteiro.cultura != "" or j.inventario.contar(&"semente_milho") != 1:
		print("semeou a 9 m")
		certo = false
	_limpar(j)
	return certo

func test_largar_tira_um_da_mao() -> bool:
	var j := _preparar()
	j.interacao.largar()  # mão vazia
	var certo := Jogo.drops.lista().is_empty()
	j.inventario.adicionar(&"madeira", 3)
	j.interacao.largar()
	certo = certo and j.inventario.contar(&"madeira") == 2 and Jogo.drops.lista().size() == 1 and Jogo.drops.lista()[0].n == 1
	_limpar(j)
	return certo
