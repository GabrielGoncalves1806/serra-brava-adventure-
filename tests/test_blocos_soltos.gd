extends RefCounted
# Blocos soltos (L24): coloca, quebra, volta, e o save guarda.

const Q := Vector3i(70, 45, 70)

func test_numeros_de_antes_nao_mudam() -> bool:
	return [Mundo.Bloco.AR, Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.AGUA, Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO,
		Mundo.Bloco.FERRO, Mundo.Bloco.RUINA, Mundo.Bloco.NEVE, Mundo.Bloco.LAMA, Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO] == range(13) and Mundo.Bloco.size() <= 16

func test_coloca_quebra_e_volta() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var m := Jogo.mundo
	for x in range(-3, 9):
		for z in range(-3, 9):
			for y in range(0, 8):
				m.blocos[Mundo.indice(Q + Vector3i(x, y, z))] = Mundo.Bloco.AR
			m.blocos[Mundo.indice(Q + Vector3i(x, -1, z))] = Mundo.Bloco.TERRA
	Jogo.construcao.colocar(&"fundacao", Q + Vector3i(1, 0, 1), 0)
	var j := p.jogador
	j.corpo.position = Vector3(Q) + Vector3(2.5, 1, 3.5)
	var certo := true
	var x := 0
	for par: Array in [[&"bloco_tabua", Mundo.Bloco.TABUA], [&"pedra", Mundo.Bloco.PEDRA], [&"tijolo_pedra", Mundo.Bloco.TIJOLO], [&"terra", Mundo.Bloco.TERRA]]:
		j.inventario.slots[0] = {"id": par[0], "n": 2}
		j.selecionar(0)
		var onde := Q + Vector3i(x, 1, 1)  # em cima da fundação
		var alvo := {"bloco": onde + Vector3i.DOWN, "normal": Vector3i.UP, "objeto": m.ocupados[onde + Vector3i.DOWN]}
		var problema := j.acoes.colocar(alvo, j)
		certo = certo and problema == "" and m.bloco(onde) == par[1] and j.inventario.contar(par[0]) == 1
		if not certo:
			print("   ", par[0], ": ", problema, " virou ", m.bloco(onde))
			break
		certo = certo and Jogo.construcao.pode_colocar(&"tocha", onde + Vector3i.UP) == "" and Toque.se_coloca(par[0])
		var antes := Jogo.drops.lista().size()
		j.selecionar(3)
		j.inventario.slots[3] = {"id": &"picareta2", "n": 1}
		j.selecionar(3)
		var golpes := 0
		while m.bloco(onde) != Mundo.Bloco.AR and golpes < 20:
			j.acoes.golpear({"bloco": onde, "normal": Vector3i.UP, "objeto": null}, j)
			golpes += 1
		var caiu: Array = Jogo.drops.lista()
		certo = certo and golpes <= 6 and caiu.size() == antes + 1 and caiu[-1].id == par[0] and caiu[-1].n == 1
		if not certo:
			print("   ", par[0], " em ", golpes, " golpes não voltou inteiro")
			break
		x += 1
	m.definir_bloco(Q + Vector3i(0, 1, 0), Mundo.Bloco.TIJOLO)
	var guardado: Variant = JSON.parse_string(JSON.stringify(m.salvar()))
	m.definir_bloco(Q + Vector3i(0, 1, 0), Mundo.Bloco.AR)
	m.carregar(guardado)
	certo = certo and m.bloco(Q + Vector3i(0, 1, 0)) == Mundo.Bloco.TIJOLO
	p.free()
	return certo

func test_receitas() -> bool:
	var certo := 0
	for r: Dictionary in Dados.receitas():
		if r["id"] in ["bloco_tabua", "tijolo_pedra"]:
			certo += 1 if r["estacao"] == "mason" and r["requer_objetivo"] == "" and Mochila._tem_uso(r) and Mochila.categoria(r) == "Construções" else 0
	return certo == 2
