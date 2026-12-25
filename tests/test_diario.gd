extends RefCounted
# As páginas do diário (tarefa E2).

func test_texto_de_todas_as_paginas() -> bool:
	var certo := Dados.diario().size() == 6
	for p: Dictionary in Dados.diario():
		var palavras := String(p["texto"]).split(" ", false).size()
		if p["titulo"] == "" or palavras < 35 or palavras > 130 or String(p["texto"]).to_lower().contains("portal"):
			print(p["titulo"], ": ", palavras, " palavras")
			certo = false
	return certo

func test_ler_guardar_e_reler() -> bool:
	Salvar.caminho = "user://save_diario_%d.json" % OS.get_process_id()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	p.objetos.terminar()
	var pagina: ObjetoMundo = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == "pagina_3")[0]
	var onde := pagina.celula
	var certo := pagina.texto_acao() == "Ler a página"
	pagina.interagir(p.jogador)
	certo = certo and p.tela_diario.visible and Jogo.pausado and Jogo.progressao.feito("pagina:3") and p.objetos.em(onde) == null
	certo = certo and p.tela_diario.texto.text == Dados.diario()[2]["texto"]
	p.tela_diario.fechar()
	certo = certo and not Jogo.pausado
	# fica guardada na mochila, e só ela
	p.mochila.abrir()
	p.mochila.abas.current_tab = 3
	certo = certo and p.mochila.paginas.get_children().filter(func(c: Node) -> bool: return c is Button).size() == 1
	p.mochila.fechar()
	p.free()
	Salvar.caminho = Salvar.antigo
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return certo
