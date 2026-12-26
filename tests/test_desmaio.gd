extends RefCounted
# Decisão do dono (24/12/2026): metade de cada pilha fica onde desmaiou, ferramenta nunca. Desde a L72 ela fica no corpo dele.

func test_metade_cai_e_da_pra_buscar() -> bool:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.caidos = Caidos.new()
	Jogo.caidos.montar(m)
	var j := Jogador.new()
	j.montar(m)
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	for par: Array in [[&"madeira", 10], [&"pedra", 7], [&"fruta", 1], [&"machado2", 1], [&"lanca", 1], [&"cobre", 99]]:
		j.inventario.adicionar(par[0], par[1])
	var onde := Vector3(30.5, 34, 90.5)
	j.corpo.position = onde
	j.status.vida = 0.0
	j.renascer()
	var certo := true
	for par: Array in [[&"madeira", 5], [&"pedra", 4], [&"fruta", 1], [&"machado2", 1], [&"lanca", 1], [&"cobre", 50]]:
		if j.inventario.contar(par[0]) != par[1]:
			print("ficou com ", j.inventario.contar(par[0]), " de ", par[0], ", esperado ", par[1])
			certo = false
	var caiu := {}
	for c in Jogo.caidos.lista:
		for d: Dictionary in c.tem:
			caiu[String(d["id"])] = d["n"]
		if Vector2(c.position.x - onde.x, c.position.z - onde.z).length() > 1.5:
			print("caiu longe: ", c.position)
			certo = false
	if caiu != {"madeira": 5, "pedra": 3, "cobre": 49}:
		print("caiu ", caiu)
		certo = false
	certo = certo and j.corpo.position.distance_to(onde) > 20.0 and j.status.vida == 100.0 and j.status.fome == 50.0
	Jogo.jogador = null
	j.free()
	Jogo.caidos.free()
	Jogo.caidos = null
	m.free()
	return certo
