extends RefCounted
# Esticar o fio com a mão (tarefa A4): um clique em cada ponta. Só gasta quando prende.

const Y := Mundo.NIVEL_AGUA + 1

var j: Jogador
var a: Estrutura
var b: Estrutura
var longe: Estrutura

func _montar(rolos := 3) -> void:
	var m := Mundo.new()
	for x in range(40, 90):
		for z in range(40, 90):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.fabrica = Fabrica.new()
	Jogo.fabrica.montar(Jogo.construcao)
	j = Jogador.new()
	j.montar(m)
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	j._pular_pra(Vector3(60.5, Y, 60.5))
	j.inventario.adicionar(&"fio_cobre", rolos)
	a = _poste(Vector3i(62, Y, 60))
	b = _poste(Vector3i(62, Y, 63))
	longe = _poste(Vector3i(80, Y, 60))

func _poste(p: Vector3i) -> Estrutura:
	Jogo.construcao.colocar(&"poste", p, 0)
	return Jogo.construcao.em(p)

func _limpar() -> void:
	Jogo.fabrica.free()
	Jogo.fabrica = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.jogador = null
	var m := Jogo.mundo
	j.free()
	m.free()

func _clicar(e: ObjetoMundo) -> String:
	j.alvo = {"bloco": e.celula, "normal": Vector3i.ZERO, "objeto": e}
	return j.fiacao.clicar()

func _rolos() -> int:
	return j.inventario.contar(&"fio_cobre")

func test_dois_cliques_prendem_e_gastam_um() -> bool:
	_montar()
	var certo := _clicar(a) == "" and _rolos() == 3 and j.fiacao.de == a
	certo = certo and _clicar(b) == "" and _rolos() == 2 and j.fiacao.de == null and Jogo.fabrica.energia.ligados(a, b)
	_limpar()
	return certo

func test_de_novo_solta_e_devolve() -> bool:
	_montar()
	for k in 2:
		_clicar(a)
		_clicar(b)
	var certo := _rolos() == 3 and not Jogo.fabrica.energia.ligados(a, b)
	_limpar()
	return certo

func test_a_mesma_ponta_desiste() -> bool:
	_montar()
	_clicar(a)
	var certo := _clicar(a) == "" and j.fiacao.de == null and _rolos() == 3
	_limpar()
	return certo

# Longe demais avisa, não gasta e deixa tentar outra ponta.
func test_nao_deu_nao_gasta() -> bool:
	_montar()
	_clicar(a)
	j._pular_pra(Vector3(78.5, Y, 60.5))
	var certo := _clicar(longe) != "" and _rolos() == 3 and j.fiacao.de == a
	Jogo.construcao.colocar(&"cerca", Vector3i(77, Y, 62), 0)
	certo = certo and _clicar(Jogo.construcao.em(Vector3i(77, Y, 62))) != "" and _rolos() == 3
	_limpar()
	return certo

func test_trocar_de_item_larga_o_fio() -> bool:
	_montar()
	_clicar(a)
	j.inventario.adicionar(&"pedra", 1)
	j.selecionar(1)
	j.fiacao.acompanhar()
	var certo := j.fiacao.de == null
	_limpar()
	return certo

# A ponta sumiu entre um clique e outro.
func test_quebraram_a_primeira_ponta() -> bool:
	_montar()
	_clicar(a)
	Jogo.construcao.quebrar(a.celula)
	await Engine.get_main_loop().process_frame
	j.fiacao.acompanhar()
	var certo := j.fiacao.de == null and _clicar(b) == "" and _rolos() == 3 and j.fiacao.de == b
	_limpar()
	return certo

# O pedido é conferido como os outros: sem fio na mão ou longe da ponta, não.
func test_pedido_invalido_e_recusado() -> bool:
	_montar()
	var e := Jogo.fabrica.energia
	var pedido := {"tipo": &"ligar", "quem": j, "item": &"fio_cobre", "celula": a.celula, "ate": b.celula}
	j._pular_pra(Vector3(45.5, Y, 45.5))
	var certo := Pedidos.aplicar(pedido, j.fiacao.atender) != "" and not e.ligados(a, b)
	j._pular_pra(Vector3(60.5, Y, 60.5))
	j.inventario.remover(&"fio_cobre", 3)
	certo = certo and Pedidos.aplicar(pedido, j.fiacao.atender) != "" and not e.ligados(a, b)
	_limpar()
	return certo
