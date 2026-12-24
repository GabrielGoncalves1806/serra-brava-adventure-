extends RefCounted
# Decisão do dono (24/12/2026): metade de cada pilha cai onde desmaiou, ferramenta nunca.

func test_metade_cai_e_da_pra_buscar() -> bool:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.drops = Drops.new()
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
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(Jogo.drops.salvar()))
	var outro := Drops.new()
	outro.carregar(salvo)
	var caiu := {}
	for d in outro.lista():
		caiu[String(d.id)] = d.n
		if Vector2(d.position.x - onde.x, d.position.z - onde.z).length() > 1.5:
			print(d.id, " caiu longe: ", d.position)
			certo = false
	if caiu != {"madeira": 5, "pedra": 3, "cobre": 49}:
		print("caiu ", caiu)
		certo = false
	certo = certo and j.corpo.position.distance_to(onde) > 20.0 and j.status.vida == 100.0 and j.status.fome == 50.0
	outro.free()
	Jogo.jogador = null
	j.free()
	Jogo.drops.free()
	m.free()
	return certo
