extends RefCounted
# A aba Dungeons (tarefa L137): fechada até se achar a primeira entrada, com as quests da mina que já foram feitas, na tecla 7, e com lugar pra mais uma aba do lado.

var p: Principal

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)
	Jogo.concluidos = []

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _a_vista() -> bool:
	return Caminhos.ramo_a_vista("dungeons", Jogo.concluidos)

# Com o tronco e a Exploração inteiros ela continua fechada: quem abre é chegar perto de uma boca.
func test_abre_quando_se_acha_a_primeira_entrada() -> bool:
	await _abrir()
	var lugar := Jogo.masmorras.lote(Rect2i(20, 20, 216, 216)).achar(Planta.gerar("prova", 5), func(_l: Dictionary) -> float: return 0.0, -1.0)
	var d := Jogo.masmorras.por(Planta.gerar("prova", 5), lugar)
	var boca := Vector3(d.porta_de_fora())
	var pegadas: Pegadas = p.find_children("*", "Pegadas", true, false)[0]
	for id: String in ["ferramentas", "fogo", "pedra", "marcador", "barco", "biomas"]:
		for c: String in Caminhos.no(id)["condicoes"]:
			Jogo.progressao.marcar(c.get_slice("|", 0).get_slice("*", 0))
	p.jogador._pular_pra(boca + Vector3(Pegadas.ENTRADA + 30.0, 0, 0))
	pegadas.olhar()
	var certo := [not _a_vista(), Caminhos.abre_com("dungeons")["id"] == "entrada", Caminhos.estado(Caminhos.no("entrada"), Jogo.concluidos) == Caminhos.Estado.ABERTO]
	p.jogador._pular_pra(boca + Vector3(Pegadas.ENTRADA - 4.0, 1, 0))
	pegadas.olhar()
	certo.append_array([_a_vista(), Jogo.concluidos.has("entrada"), Caminhos.estado(Caminhos.no("mina"), Jogo.concluidos) == Caminhos.Estado.ABERTO])
	_fechar()
	return _certo(certo)

# Partida de antes da aba: as da mina que já foram continuam feitas, a aba abre, e não cai prêmio de novo na mochila.
func test_partida_antiga_abre_com_as_da_mina_feitas() -> bool:
	await _abrir()
	var antes := JSON.stringify(p.jogador.inventario.slots)
	Jogo.progressao.carregar({"feitos": ["marcou", "masmorra:mina", "porta_grande:mina", "matou:chefe_mina"], "conta": {}, "concluidos": ["ferramentas", "fogo", "pedra", "marcador", "mina", "mina_porta", "mina_rei"], "seguindo": "mina_de_novo", "ramo": "exploracao"})
	var certo := [_a_vista(), ["mina", "mina_porta", "mina_rei", "entrada"].all(Jogo.concluidos.has), Jogo.progressao.atual()["id"] == "mina_de_novo", Caminhos.quantos("dungeons", Jogo.concluidos).x == 3]
	certo.append(JSON.stringify(p.jogador.inventario.slots) == antes)
	# e quem nunca viu uma continua com ela fechada
	Jogo.progressao.carregar({"feitos": ["marcou"], "conta": {}, "concluidos": ["ferramentas", "fogo", "pedra", "marcador"]})
	certo.append(not _a_vista())
	_fechar()
	return _certo(certo, Jogo.concluidos)

# Sete abas hoje, e a História um dia: o nome inteiro em todas, com letra que não fica menor que a de baixo, na largura do PC e na do celular.
func test_o_nome_cabe_ate_com_oito_abas() -> bool:
	var ruins := []
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		var tela: Vector2i = Engine.get_main_loop().root.size
		if dedo:
			Engine.get_main_loop().root.size = Vector2i(1600, 720)
		await _abrir()
		p.mochila.abrir()
		p.mochila.abas.current_tab = Jornada.ABA
		await _quadros(3)
		var abas: AbasDaJornada = p.mochila._jornada.abas
		for quantas: int in [7, 8]:
			var largo := (abas.size.x - 5.0 * (quantas - 1)) / quantas
			var medida := AbasDaJornada.medidas(largo)
			for e: Dictionary in Caminhos.RAMOS.values():
				var usa: float = AbasDaJornada.DO_LADO + medida[0] + AbasDaJornada.ENTRE + ThemeDB.fallback_font.get_string_size(e["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, medida[1]).x
				if usa > largo or medida[1] < Tamanhos.letra(12):
					ruins.append([dedo, quantas, e["nome"], largo, usa, medida])
		_fechar()
		Engine.get_main_loop().root.size = tela
		Toque.usando = false
		await _quadros(1)
	return _certo([ruins.is_empty()], ruins)
