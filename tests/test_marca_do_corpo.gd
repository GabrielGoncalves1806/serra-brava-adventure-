extends RefCounted
# O lugar do corpo aparece no minimapa, no mapa grande e no mundo, separado dos marcadores que a pessoa faz (tarefa L73).

func test_a_marca_vem_e_vai_com_o_corpo() -> bool:
	Jogo.semente = 777
	Jogo.tempo = 60.0
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	var j := p.jogador
	for no: Node in [j, Jogo.fauna]:
		no.set_process(false)
		no.set_physics_process(false)
	var mini := Minimapa.new(j)
	p.add_child(mini)
	Jogo.mapa.criar(j, Vector3(140.5, 40, 128.5), "Casa", 1)
	j.inventario.adicionar(&"madeira", 10)
	j._pular_pra(Vector3(128.5, Jogo.mundo.altura(128, 28), 28.5))
	j.renascer()
	var c: Caido = Jogo.caidos.lista[0]
	var marca: Dictionary = Jogo.caidos.marcas()[0]
	var ponto: Dictionary = mini.coisas()[0]
	var certo := [Jogo.mapa.marcadores.size() == 1, mini.pontos().size() == 1, marca["lugar"] == c.position, marca["nome"] != "",
		p.fachos._nos.size() == 2, mini.coisas().size() == 1, ponto["longe"], ponto["onde"].y < mini.size.y / 2.0, absi(ponto["metros"] - 100) < 5]
	j._pular_pra(c.position + Vector3(0, 0, 10))
	certo.append(not mini.coisas()[0]["longe"])
	var guardado: Dictionary = Jogo.mapa.salvar()
	certo.append(guardado["marcadores"].size() == 1)  # o do corpo não vira marcador dele
	c.interagir(j)
	certo.append_array([mini.coisas().is_empty(), p.fachos._nos.size() == 1])
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		print("   ", certo, ponto)
	return not certo.has(false)
