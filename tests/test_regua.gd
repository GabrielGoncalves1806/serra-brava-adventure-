extends RefCounted
# A régua da ferramenta (tarefa L88): quantos golpes cada coisa aguenta, contados com um jogador batendo de verdade.

const P := Vector3i(64, 30, 64)
const DE_HOJE := 4  # o ferro é o nível mais alto que se fabrica

func _montar(mao: StringName) -> Jogador:
	var m := Mundo.new()
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(P) + Vector3(-1.5, 1, 0.5)
	Jogo.mundo = m
	Jogo.jogador = j
	Jogo.drops = Drops.new()
	Jogo.inventario = j.inventario
	if mao != &"":
		j.inventario.adicionar(mao, 1)
	return j

func _limpar(j: Jogador) -> void:
	Jogo.mundo = null
	Jogo.drops.free()
	var m := j.acoes.mundo
	j.free()
	Jogo.jogador = null
	m.free()

# 0 = não dá com isto.
func _no_bloco(bloco: int, mao: StringName) -> int:
	var j := _montar(mao)
	Jogo.mundo.definir_bloco(P, bloco)
	var n := 0
	while Jogo.mundo.solido(P) and n < 60:
		n += 1
		if j.acoes.golpear({"bloco": P, "normal": Vector3i.UP, "objeto": null}) != "":
			n = 0
			break
	_limpar(j)
	return n

func _na_coisa(tipo: String, mao: StringName) -> int:
	var j := _montar(mao)
	var o := ObjetoMundo.new()
	o.configurar(tipo, P + Vector3i.UP)
	o.fincar(Jogo.mundo)
	var n := 0
	while o.vida > 0 and n < 60:
		n += 1
		if j.acoes.golpear({"bloco": o.celula, "normal": Vector3i.ZERO, "objeto": o}) != "":
			n = 0
			break
	if not o.is_queued_for_deletion():
		o.free()
	_limpar(j)
	return n

func _com(tipo: String, nivel: int) -> StringName:
	return StringName("%s%d" % [tipo, nivel]) if nivel > 0 else &""

func _confere(nome: String, veio: Array, era: Array) -> bool:
	if veio != era:
		print(nome, " levou ", veio, ", era ", era)
	return veio == era

func test_golpes_que_o_jogador_da() -> bool:
	var certo := true
	for caso: Array in [
		[Mundo.Bloco.PEDRA, [12, 9, 7, 6, 5]], [Mundo.Bloco.RUINA, [0, 12, 9, 8, 7]], [Mundo.Bloco.CARVAO, [0, 8, 6, 5, 4]],
		[Mundo.Bloco.COBRE, [0, 0, 9, 7, 6]], [Mundo.Bloco.ESTANHO, [0, 0, 10, 8, 7]], [Mundo.Bloco.FERRO, [0, 0, 0, 10, 8]],
		[Mundo.Bloco.TERRA, [3, 2, 1, 1, 1]], [Mundo.Bloco.NEVE, [2, 1, 1, 1, 1]], [Mundo.Bloco.TIJOLO, [12, 6, 3, 2, 2]]]:
		certo = _confere("bloco %d" % caso[0], range(5).map(func(t: int) -> int: return _no_bloco(caso[0], _com("picareta", t))), caso[1]) and certo
	for caso: Array in [["arvore", "machado", [24, 12, 9, 7, 6]], ["arvore_mata", "machado", [32, 16, 12, 9, 8]], ["tronco", "machado", [12, 6, 5, 4, 3]],
		["pedra", "picareta", [0, 12, 9, 8, 7]], ["veio_ferro", "picareta", [0, 0, 0, 10, 8]], ["veio_cobre_pobre", "picareta", [0, 0, 6, 5, 4]], ["veio_cobre_rico", "picareta", [0, 0, 17, 13, 11]]]:
		certo = _confere(caso[0], range(5).map(func(t: int) -> int: return _na_coisa(caso[0], _com(caso[1], t))), caso[2]) and certo
	return certo and _no_bloco(Mundo.Bloco.PEDRA, &"machado4") == 12 and _na_coisa("arvore", &"picareta4") == 24

# Cada degrau se sente: nenhum empata com o de antes, nem os três que ainda não existem, e sobra o que melhorar depois do ferro.
func test_nenhum_degrau_empata_e_sobra_lugar_depois_do_ferro() -> bool:
	var certo := true
	for d: String in Regua.DURAS:
		var lista: Array = Regua.GOLPES[d]
		for t in range(1, lista.size()):
			if lista[t - 1] > 0 and lista[t] >= lista[t - 1]:
				print(d, ": o nível ", t, " empata com o de antes")
				certo = false
		if lista.size() != DE_HOJE + 4 or lista[DE_HOJE] < 4 or lista[-1] < 1:
			print(d, ": ", lista)
			certo = false
	return certo

# O começo não vira castigo, e o ferro dói: os números do pedido de 26/12/2026.
func test_o_comeco_perto_do_que_era_e_o_ferro_no_meio() -> bool:
	return Regua.golpes("pedra", &"picareta1") <= 9 and Regua.golpes("arvore", &"machado1") <= 12 \
		and Regua.golpes("pedra", &"picareta4") in [5, 6] and Regua.GOLPES["pedra"][7] == 2

# Trocar de ferramenta no meio aproveita o que já se bateu.
func test_troca_de_picareta_no_meio() -> bool:
	var j := _montar(&"picareta1")
	j.inventario.adicionar(&"picareta4", 1)
	Jogo.mundo.definir_bloco(P, Mundo.Bloco.PEDRA)
	var alvo := {"bloco": P, "normal": Vector3i.UP, "objeto": null}
	for i in 3:
		j.acoes.golpear(alvo, j)
	var certo := is_equal_approx(j.acoes.vida_restante(alvo), 2.0 / 3.0)
	j.selecionar(1)
	for i in 3:
		j.acoes.golpear(alvo, j)
	certo = certo and Jogo.mundo.solido(P)
	j.acoes.golpear(alvo, j)
	certo = certo and not Jogo.mundo.solido(P)
	_limpar(j)
	return certo

func test_o_que_nao_da_conta_diz_qual_serve() -> bool:
	return Regua.precisa("pedra") == "Precisa de uma picareta na mão" and Regua.precisa("cobre") == "Precisa de picareta de pedra" and Regua.precisa("ferro") == "Precisa de picareta de cobre"
