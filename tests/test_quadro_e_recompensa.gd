extends RefCounted
# O quadro da tela do jogo diz sempre o que fazer agora, e cada nó dá uma recompensa pequena, uma vez (tarefa L84).

var p: Principal
var q: PainelObjetivo

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.tempo = 60.0
	for i in 3:
		await Engine.get_main_loop().process_frame
	q = p.barra.painel

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Jogo.pausar(false)
	Jogo.concluidos = []
	Jogo.tempo = 0.0

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _texto() -> String:
	return "\n".join(q.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))

func _fazer(id: String) -> void:
	for c: String in Caminhos.no(id)["condicoes"]:
		Jogo.progressao.marcar(c.get_slice("|", 0).get_slice("*", 0), int(c.get_slice("*", 1)) if c.contains("*") else 1)

func test_diz_o_passo_e_quanto_ja_tem() -> bool:
	await _abrir()
	var inv := p.jogador.inventario
	q._process(0.1)
	var certo := [_texto().contains("Primeiras ferramentas") and _texto().contains("Fabricar um machado primitivo") and _texto().contains("0/3")]
	inv.adicionar(&"graveto", 2)
	q._process(0.1)
	certo.append(_texto().contains("2/3") and _texto().contains("0/2"))
	q._process(PainelObjetivo.ABERTO_S)
	q._process(0.1)
	certo.append(_texto() == "Fabricar um machado primitivo\n2/3")  # recolhido: o passo e o primeiro que falta
	for par: Array in [[&"graveto", 1], [&"cipo", 2], [&"pedra", 2]]:
		inv.adicionar(par[0], par[1])
	q._process(0.1)
	certo.append(_texto() == "Fabricar um machado primitivo\njá dá pra fazer")
	Eventos.item_fabricado.emit(&"machado1")
	q._process(0.1)
	certo.append(_texto().contains("Fabricar uma picareta primitiva") and _texto().contains("Primeiras ferramentas"))  # cumpriu um passo: abre
	_fazer("ferramentas")
	inv.adicionar(&"fogueira", 1)
	Jogo.progressao.marcar("fabricou:fogueira")
	q._process(PainelObjetivo.FESTA_S + 0.1)
	q._process(PainelObjetivo.ABERTO_S)
	q._process(0.1)
	certo.append(_texto() == "Colocar a fogueira no chão")  # já está na mochila: não pede material
	# antes de colocar, tem que fabricar: é isso que ele lê, e onde se faz
	for caso: Array in [["cobre", &"fornalha", "Fabricar fornalha", "já dá pra fazer"], ["casa", &"bloco_tabua", "Fabricar bloco de tábua", "já dá pra fazer na mesa de pedreiro"], ["cobre", &"", "Fundir um lingote de cobre", "já dá pra fazer na fornalha"]]:
		Jogo.concluidos = Caminhos.no(caso[0])["pede"].duplicate()
		Jogo.progressao.seguir(caso[0])
		if caso[1] == &"":
			Jogo.progressao.marcar("construiu:fornalha")
			Jogo.progressao.marcar("extraiu:cobre")
		for id: String in Jogo.progressao.receita_de_agora(Caminhos.no(caso[0]))["custo"]:
			inv.adicionar(StringName(id), 20)
		q._refazer()
		certo.append(_texto().contains(caso[2]))
		q._process(PainelObjetivo.ABERTO_S)
		q._process(0.1)
		certo.append(_texto() == caso[2] + "\n" + caso[3])
	_fechar()
	return _certo(certo)

# O quadro diz de que aba da Jornada é a quest, pelo nome e pela cor (L99).
func test_diz_de_que_aba_e() -> bool:
	await _abrir()
	for id: String in ["ferramentas", "fogo"]:
		_fazer(id)
	q._process(PainelObjetivo.FESTA_S + 0.1)
	q._process(0.1)
	var certo := [_texto().contains("Aba Principal")]
	Jogo.progressao.seguir("lanca")
	q._process(0.1)
	var beira: Color = (q.get_theme_stylebox("panel") as StyleBoxFlat).border_color
	certo.append(_texto().contains("Aba Luta") and Color(beira, 1.0) == Caminhos.RAMOS["luta"]["cor"])
	q._process(PainelObjetivo.ABERTO_S)
	q._process(0.1)
	certo.append(not _texto().contains("Aba"))  # recolhido, só a cor
	_fechar()
	return _certo(certo)

func test_comemora_e_diz_o_que_vem_agora() -> bool:
	await _abrir()
	_fazer("ferramentas")
	var certo := [_texto().contains("Feito!") and _texto().contains("Primeiras ferramentas") and _texto().contains("2 × madeira") and _texto().contains("Caminho novo: Terra") and _texto().contains("Agora: Fogo pra noite")]
	q._process(1.0)
	_fazer("fogo")  # outro no meio da festa: os dois aparecem
	certo.append(_texto().contains("Primeiras ferramentas") and _texto().contains("Fogo pra noite") and _texto().contains("Caminhos novos: Luta, Terra") and _texto().contains("2 × tocha"))
	q._process(PainelObjetivo.FESTA_S + 0.1)
	certo.append(not _texto().contains("Feito!") and _texto().contains("Ferramentas de pedra"))
	_fechar()
	return _certo(certo)

# Beco sem saída não pode ter: a ferramenta de antes que a receita pede conta como material, e a que ele achou pronta vale como feita (L85).
func test_ferramenta_que_falta_e_ferramenta_achada() -> bool:
	await _abrir()
	var inv := p.jogador.inventario
	for id: String in ["ferramentas", "fogo"]:
		_fazer(id)
	Jogo.progressao.marcar("fabricou:picareta2")
	for id: StringName in [&"madeira", &"pedra", &"cipo"]:
		inv.adicionar(id, 30)
	q._process(PainelObjetivo.FESTA_S + 0.1)
	q._process(PainelObjetivo.ABERTO_S)
	q._process(0.1)
	var certo := [_texto() == "Fabricar um machado de pedra\n0/1"]  # falta o primitivo
	inv.adicionar(&"machado1", 1)
	q._process(0.1)
	certo.append(_texto() == "Fabricar um machado de pedra\njá dá pra fazer")
	for id: String in ["pedra", "cobre", "lanca", "lobo"]:
		_fazer(id)
	Jogo.progressao.seguir("espada_cobre")
	inv.adicionar(&"espada_cobre", 1)  # de um baú
	await Engine.get_main_loop().process_frame
	certo.append(Jogo.concluidos.has("espada_cobre"))
	inv.adicionar(&"lingote_ferro", 1)  # material achado não vale: este ele ainda pode fundir
	certo.append(not Jogo.progressao.feito("fabricou:lingote_ferro"))
	_fechar()
	return _certo(certo)

func test_a_tecla_do_quadro_acompanha_o_controle() -> bool:
	await _abrir()
	q._process(0.1)
	var no_teclado := _texto()
	Controle.usando = true
	q._process(0.1)
	var certo := [no_teclado.contains(Teclas.dizer(PainelObjetivo.COMO) % "Principal") == false and no_teclado.contains("J mostra"), _texto().contains(Teclas.dizer(PainelObjetivo.COMO) % "Principal") and not _texto().contains("J mostra")]
	Controle.usando = false
	q._process(0.1)
	certo.append(_texto() == no_teclado)
	_fechar()
	return _certo(certo)

func test_nunca_fica_vazio() -> bool:
	await _abrir()
	for n: Dictionary in Dados.objetivos():
		if not Caminhos.repete(n):
			_fazer(n["id"])
	q._process(PainelObjetivo.FESTA_S + 0.1)
	var certo := [_texto().contains("0 de 8"), not _texto().contains("Tudo feito")]
	Jogo.progressao.marcar("venceu", 3)
	q._process(0.1)
	certo.append(_texto().contains("3 de 8"))
	_fechar()
	return _certo(certo)

func test_recompensa_vem_uma_vez_e_nao_se_perde() -> bool:
	await _abrir()
	var inv := p.jogador.inventario
	_fazer("ferramentas")
	var certo := [inv.contar(&"madeira") == 2]
	_fazer("ferramentas")
	certo.append(inv.contar(&"madeira") == 2)
	# mochila cheia: cai no pé dele, inteira
	for i in Inventario.TAMANHO:
		inv.slots[i] = {"id": &"terra", "n": 99}
	var antes := Jogo.drops.lista().size()
	_fazer("fogo")
	var caiu := Jogo.drops.lista().slice(antes)
	certo.append(caiu.size() == 1 and caiu[0].id == &"tocha" and caiu[0].n == 2 and caiu[0].position.distance_to(p.jogador.corpo.position) < 2.0)
	# salvar e abrir não dá de novo
	for i in Inventario.TAMANHO:
		inv.slots[i] = null
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(Jogo.progressao.salvar()))
	Jogo.progressao.carregar(salvo)
	certo.append(inv.slots.all(func(s: Variant) -> bool: return s == null))
	# o que não acaba dá a cada volta
	for id: String in ["horta", "colheita", "mudas", "pomar"]:
		_fazer(id)
	var tinha := inv.contar(&"semente_milho")
	Jogo.progressao.marcar("colheu", 20)
	Jogo.progressao.marcar("colheu", 20)
	certo.append(inv.contar(&"semente_milho") == tinha + 6)
	_fechar()
	return _certo(certo)

# No celular, vários de uma vez não cobrem os botões, e a dica não fica por cima do quadro.
func test_festa_grande_e_dica_nao_se_atropelam() -> bool:
	var tela := Engine.get_main_loop().root.size as Vector2i
	Engine.get_main_loop().root.size = Vector2i(1600, 720)
	Toque.usando = true
	await _abrir()
	for d: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + d[0])
	for id: String in ["ferramentas", "fogo", "pedra", "horta", "lanca", "mesa"]:
		_fazer(id)
	q._process(0.0)
	var certo := [q.size.y * q.scale.y < 345.0 and _texto().contains("e mais 4") and _texto().contains("Caminhos novos")]
	var dica: Dicas = p.barra.find_children("*", "Dicas", true, false)[0]
	for vez in 2:  # com a festa, e com o quadro aberto no nó mais comprido
		for i in 30:
			await Engine.get_main_loop().process_frame
		certo.append(dica.visible and q.visible and not dica.get_global_rect().intersects(q.get_global_rect()) and dica.get_global_rect().position.x > 180.0)
		q._process(PainelObjetivo.FESTA_S + 0.1)
	_fechar()
	Engine.get_main_loop().root.size = tela
	return _certo(certo)

# Todo nó cabe no quadro, aberto e recolhido, no PC e no celular.
func test_cabe_na_tela() -> bool:
	var ruins := []
	for dedo: bool in [false, true]:
		var tela := Engine.get_main_loop().root.size as Vector2i
		if dedo:
			Engine.get_main_loop().root.size = Vector2i(1600, 720)
			Toque.usando = true
		await _abrir()
		for n: Dictionary in Dados.objetivos():
			for i in n["passos"].size():
				Jogo.concluidos = n["pede"].duplicate()
				Jogo.progressao._feitos.clear()
				for k in i:
					Jogo.progressao._feitos[n["condicoes"][k].get_slice("|", 0)] = true
				Jogo.progressao.seguir(n["id"])
				for aberto: bool in [true, false]:
					q._refazer()
					q._recolhe_em = 0.0
					q._aberto = aberto
					q._refazer()
					q._process(0.0)
					var r := Vector2(q.size) * q.scale
					var livre := q.get_viewport_rect().size.x + q.offset_right - r.x  # o que sobra da esquerda
					if r.x > (620.0 if aberto == false else 400.0) or r.y > 345.0 or livre < 300.0:
						ruins.append([n["id"], i, aberto, dedo, r, livre])
		_fechar()
		Engine.get_main_loop().root.size = tela
	return _certo([ruins.is_empty()], ruins)
