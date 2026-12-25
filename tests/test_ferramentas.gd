extends RefCounted
# L1: cada picareta nova quebra pedra mais rápido, e a receita da ferramenta que já se tem sai da lista.

const P := Vector3i(64, 30, 64)
var p: Principal

# Um jogador de verdade batendo no bloco até quebrar (99 = não quebrou).
func _golpes(bloco: int, mao: StringName) -> int:
	var m := Mundo.new()
	m.definir_bloco(P, bloco)
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(P) + Vector3(-1.5, 1, 0.5)
	Jogo.mundo = m
	Jogo.jogador = j
	Jogo.drops = Drops.new()
	Jogo.inventario = j.inventario
	if mao != &"":
		j.inventario.adicionar(mao, 1)
	var n := 99
	for i in range(1, 99):
		j.acoes.golpear({"bloco": P, "normal": Vector3i.UP, "objeto": null})
		if not m.solido(P):
			n = i
			break
	Jogo.drops.free()
	j.free()
	Jogo.jogador = null
	m.free()
	return n

func _confere(casos: Array) -> bool:
	var certo := true
	for caso: Array in casos:
		var n := _golpes(caso[0], caso[1])
		if n != caso[2]:
			print(caso, " levou ", n)
			certo = false
	return certo

func test_pedra_e_ruina_por_picareta() -> bool:
	var pedra := Mundo.Bloco.PEDRA
	var ruina := Mundo.Bloco.RUINA
	return _confere([
		[pedra, &"", 12], [pedra, &"picareta1", 8], [pedra, &"picareta2", 5], [pedra, &"picareta3", 3], [pedra, &"picareta4", 2],
		[pedra, &"machado4", 12],
		[ruina, &"", 99], [ruina, &"picareta1", 10], [ruina, &"picareta2", 7], [ruina, &"picareta3", 4], [ruina, &"picareta4", 3],
	])

func test_o_resto_fica_como_estava() -> bool:
	var certo := _confere([
		[Mundo.Bloco.GRAMA, &"", 3], [Mundo.Bloco.TERRA, &"", 3], [Mundo.Bloco.TERRA, &"picareta1", 2],
		[Mundo.Bloco.LAMA, &"", 3], [Mundo.Bloco.NEVE, &"", 2],
		[Mundo.Bloco.COBRE, &"picareta2", 6], [Mundo.Bloco.ESTANHO, &"picareta2", 7], [Mundo.Bloco.FERRO, &"picareta3", 5],
	])
	return certo and ObjetoMundo.DANO == [1, 2, 4, 6, 10]  # árvore, pedra solta e veio

func _abrir_mochila() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for i in 3:
		await Engine.get_main_loop().process_frame
	Jogo.concluidos = Dados.objetivos().map(func(o: Dictionary) -> String: return o["id"])
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1

func _cartao(id: String) -> CartaoReceita:
	for c in p.mochila.cartoes:
		if c.receita["id"] == id:
			return c
	return null

# Quais das receitas pedidas estão na lista, na ordem.
func _lista(ids: Array) -> Array:
	return ids.filter(func(id: String) -> bool: return _cartao(id) != null and _cartao(id).visible)

func _espera(tem: Array, ids: Array, quando: String) -> bool:
	if _lista(ids) == tem:
		return true
	print(quando, ": apareceu ", _lista(ids), ", era ", tem)
	return false

const PICARETAS := ["picareta1", "picareta2", "picareta3", "picareta4"]

func test_nao_tem_tem_e_tem_uma_melhor() -> bool:
	await _abrir_mochila()
	var inv := p.jogador.inventario
	var certo := _espera(PICARETAS, PICARETAS, "sem picareta")
	inv.adicionar(&"picareta1", 1)
	certo = _espera(["picareta2", "picareta3", "picareta4"], PICARETAS, "com a primitiva") and certo
	certo = _espera(["machado1"], ["machado1"], "picareta não esconde machado") and certo
	inv.remover(&"picareta1", 1)
	inv.adicionar(&"picareta3", 1)
	certo = _espera(["picareta4"], PICARETAS, "com a de cobre") and certo
	inv.remover(&"picareta3", 1)
	certo = _espera(PICARETAS, PICARETAS, "depois de perder") and certo
	var bau := Inventario.new()
	bau.adicionar(&"picareta4", 1)
	certo = _espera(PICARETAS, PICARETAS, "a que está no baú") and certo
	inv.adicionar(&"lanca", 1)
	inv.adicionar(&"enxada", 1)
	certo = _espera([], ["lanca", "enxada"], "lança e enxada na mochila") and certo
	p.free()
	return certo

func test_na_ponta_do_mouse_ainda_e_dele() -> bool:
	await _abrir_mochila()
	p.jogador.inventario.adicionar(&"picareta2", 1)
	p.mochila.slots[0].clicado.emit(false, false)
	var certo: bool = p.jogador.inventario.preso != null
	certo = _espera(["picareta3", "picareta4"], PICARETAS, "presa no mouse") and certo
	p.free()
	return certo

func test_fabricou_a_receita_some_na_hora() -> bool:
	await _abrir_mochila()
	var inv := p.jogador.inventario
	for par: Array in [[&"graveto", 3], [&"cipo", 2], [&"pedra", 2]]:
		inv.adicionar(par[0], par[1])
	var certo := _espera(["machado1", "machado2"], ["machado1", "machado2"], "antes de fabricar")
	_cartao("machado1").botao.pressed.emit()
	certo = certo and inv.contar(&"machado1") == 1
	certo = _espera(["machado2"], ["machado1", "machado2"], "depois de fabricar") and certo
	p.free()
	return certo
