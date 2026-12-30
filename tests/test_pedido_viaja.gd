extends RefCounted
# O que quem visita faz vai pra quem hospeda, que confere e responde. O que vem de fora torto, longe ou repetido não faz nada.

const Dois := preload("res://tests/dois_jogos.gd")

var _valiam := Pedidos.viaja.duplicate()

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	Pedidos.viaja.assign(_valiam)
	Jogo.em_rede = false
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _amigo(p: Principal, onde: Vector3) -> Amigo:
	var a := Amigo.new()
	a.montar(Jogo.mundo)
	p.add_child(a)
	a.set_process(false)
	a._pular_pra(onde)
	a.vestir_como({"mao": "tocha", "segunda": "", "casaco": false, "veste": {}})
	Jogo.pessoas.append(a)
	Jogo.em_rede = true
	return a

# Todo tipo vai e volta com o que precisa, e nada que falte ou venha trocado passa.
func test_cada_tipo_vai_e_volta() -> bool:
	const DE_CADA := {TYPE_VECTOR3I: Vector3i(128, 40, 128), TYPE_STRING_NAME: &"pedra", TYPE_INT: 2, TYPE_FLOAT: 1.5, TYPE_BOOL: true, TYPE_STRING: "x", TYPE_DICTIONARY: {"slot": 1}, TYPE_VECTOR3: Vector3.ONE}
	var p := _abrir()
	var j := Jogo.jogador
	var onde := Vector3i(131, Jogo.mundo.altura(131, 126), 126)
	Jogo.construcao.achado(&"bau", onde, 0)
	var bau := Jogo.construcao.em(onde)
	var ruins := []
	for tipo: StringName in Traducao.PRECISA:
		var pedido := {"tipo": tipo, "item": &"tocha", "quem": j, "alvo": {"objeto": bau}, "celula": bau.celula}
		var campos := Traducao._campos(tipo)
		for campo: String in campos:
			pedido[campo] = DE_CADA[campos[campo]]
		if tipo in Traducao.COM_COISA:
			pedido["celula"] = bau.celula
		var d: Dictionary = bytes_to_var(var_to_bytes(Traducao.pra_rede(pedido)))
		var volta := Traducao.da_rede(d, j)
		if volta.is_empty() or campos.keys().any(func(c: String) -> bool: return volta.get(c) != pedido[c]) or tipo in Traducao.COM_COISA and volta["alvo"]["objeto"] != bau:
			ruins.append(tipo)
		for campo: String in Traducao.PRECISA[tipo]:
			if campo == "celula" and tipo in Traducao.COM_COISA:
				continue
			var sem := d.duplicate()
			sem.erase(campo)
			if not Traducao.da_rede(sem, j).is_empty() or not Traducao.da_rede(d.merged({campo: [1]}, true), j).is_empty():
				ruins.append([tipo, campo])
	var certo := [ruins.is_empty(), Traducao.PRECISA.size() == 28]
	for torto: Dictionary in [{}, {"tipo": 3, "item": "x"}, {"tipo": "voar", "item": "x"}, {"tipo": "interagir", "item": "x", "coisa": ["coisa", Vector3i(1, 1, 1)]}, {"tipo": "interagir", "item": "x", "coisa": ["barco", 99]},
			{"tipo": "interagir", "item": "x", "coisa": 4}, {"tipo": "atirar", "item": "x", "flecha": "f", "de": Vector3(NAN, 0, 0), "dir": Vector3.ONE, "forca": 1.0}]:
		certo.append(Traducao.da_rede(torto, j).is_empty())
	if certo.has(false):
		print("tradução: ", certo, ruins)
	_fechar(p)
	return not certo.has(false)

func test_quem_hospeda_confere() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var a := _amigo(p, j.corpo.position + Vector3(0, 0, 1))
	var chao := Vector3i(j.corpo.position.floor()) + Vector3i(2, -1, 0)
	var d := {"tipo": "quebrar", "item": "tocha", "celula": chao, "face": Vector3i.UP}
	var era := Jogo.mundo.bloco(chao)
	Pedidos.viaja.clear()
	var certo := [Junto.pedidos.atender(d, a) == Pedidos.SO_PASSEIO and a.acoes.rachado() == 0.0]
	Pedidos.viaja.assign([&"quebrar"])
	certo.append(Junto.pedidos.atender(d.merged({"item": "espada_ferro"}, true), a) == "Item errado")
	# 1 m de folga pra ele, porque se vê com atraso; pra quem joga aqui, nenhum
	a._pular_pra(Vector3(chao) + Vector3(0.5, 0.5, 0.5) + Vector3(0, -1.0, Jogador.ALCANCE + 0.8))
	certo.append(Junto.pedidos.atender(d, a) == "" and a.acoes.rachado() > 0.0)
	a._pular_pra(Vector3(chao) + Vector3(0.5, 0.5, 0.5) + Vector3(0, -1.0, Jogador.ALCANCE + 1.2))
	certo.append(Junto.pedidos.atender(d, a) == "Longe demais")
	# ele diz de onde pediu: um pouco adiante do que se sabe, vale; do outro lado da ilha, não. E o boneco não sai do lugar por isso
	var agora := Time.get_ticks_msec()
	var sabido := a.corpo.position
	a.chegou({"t": agora, "p": sabido, "g": 0.0, "b": 0, "v": 100, "q": 0, "m": Vector2(0.5, 0.0)}, agora)
	var ali := Vector3(chao) + Vector3(0.5, 0.5, 0.5) + Vector3(0, -1.0, Jogador.ALCANCE - 0.5)
	var racha := a.acoes.rachado()
	certo.append(Junto.pedidos.atender(d.merged({"onde": ali, "olha": Vector2(2.0, 0.1)}), a) == "" and a.acoes.rachado() > racha and a.corpo.position == sabido and a.onde_esta() == sabido)
	a.chegou({"t": agora + 1, "p": sabido + Vector3(0, 0, 40), "g": 0.0, "b": 0, "v": 100, "q": 0, "m": Vector2(0.5, 0.0)}, agora)
	racha = a.acoes.rachado()
	certo.append(Junto.pedidos.atender(d.merged({"onde": ali}), a) == "Longe demais" and a.acoes.rachado() == racha)
	certo.append(Jogo.mundo.bloco(chao) == era and j.acoes.rachado() == 0.0)  # e a rachadura dele não é a minha
	if certo.has(false):
		print("confere: ", certo)
	_fechar(p)
	return not certo.has(false)

# Até a tarefa de cada um, os bichos passam sem ele; a noite, desde a R16a, espera por ele; e ninguém constrói em cima dele.
func test_ele_ocupa_lugar_e_mais_nada() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	Jogo.fauna.set_physics_process(false)
	var longe := j.corpo.position + Vector3(9, 0, 0)
	longe.y = Jogo.mundo.altura(floori(longe.x), floori(longe.z))
	var a := _amigo(p, longe)
	var certo := [Jogo.mais_perto(longe) == j and Jogo.fauna._gente() == ([j] as Array[Pessoa])]
	j.dormindo = true
	certo.append(not Jogo.sono._todos_deitados())
	a.dormindo = true
	certo.append(Jogo.sono._todos_deitados())
	a.dormindo = false
	j.dormindo = false
	Jogo.drops.soltar(&"pedra", 1, longe + Vector3.UP * 0.5)
	for i in 90:
		await Engine.get_main_loop().physics_frame
	certo.append(Jogo.drops.get_child_count() == 0 and a.inventario.contar(&"pedra") == 1)  # o que está no chão ele já pega (R14b)
	certo.append(j.acoes.cabe(Vector3i(longe.floor()), Mundo.Bloco.TERRA, j) == "Tem alguém em cima")
	Jogo.fauna.a_vista(longe + Vector3(0, 0, 30))  # pergunta pra onde cada um olha, e ele não tem câmera na cena
	a.receber({"dano": 30.0, "mal": "fogo"}, j.corpo.position)
	certo.append(a.status.vida == 100.0 and not a.status.males.tem(&"fogo"))
	if certo.has(false):
		print("ocupa: ", certo)
	_fechar(p)
	return not certo.has(false)

func test_o_amigo_cava_de_verdade() -> bool:
	var dois := Dois.new()
	var p := _abrir()
	Jogo.fauna.set_physics_process(false)
	Pedidos.viaja.assign([&"quebrar"])
	var certo := [dois.hospedar()]
	var antes := Jogo.mundo.blocos.duplicate()
	var dela: Inventario = Jogo.visitantes.de("ana")["mochila"]  # ela já veio, e deixou isto aqui
	dela.slots[0] = {"id": &"espada_cobre", "n": 1}
	dela.slots[1] = {"id": &"tocha", "n": 1}
	dois.abrir("visita_e_cava", {"nome": "Ana", "numero": "ana", "viaja": "quebrar"})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	certo.append(Jogo.pessoas.size() == 2)
	var dele: Dictionary = await dois.contou()
	var c: Array = dele.get("chao", [0, 0, 0])
	var chao := Vector3i(int(c[0]), int(c[1]), int(c[2]))
	certo.append(antes[Mundo.indice(chao)] != Mundo.Bloco.AR and Jogo.mundo.bloco(chao) == Mundo.Bloco.AR)
	certo.append(Jogo.mundo.bloco(chao + Vector3i.DOWN) == antes[Mundo.indice(chao + Vector3i.DOWN)])  # os repetidos não cavaram o de baixo
	certo.append(dele.get("com_espada") == "" and dele.get("cavou", ["x"]).all(func(m: String) -> bool: return m == "") and dele.get("cavou", []).size() == dele.get("golpes", -1.0))
	certo.append(dele.get("longe") == "Longe demais" and dele.get("fechado") == Pedidos.SO_PASSEIO and dele.get("repetidos") == 0.0 and dele.get("torto") == "Pedido inválido")
	# e de novo na ilha, a conta dele recomeça junto com a de quem hospeda
	certo.append(dele.get("cedo") == PedidosNaRede.CHEGANDO and dele.get("pediu", 0.0) > 5.0 and dele.get("depois_de_sair") == 0.0)
	certo.append(await dois.ate(func() -> bool: return Jogo.pessoas.size() == 1))
	if certo.has(false):
		dele.erase("entrou")
		print("cava: ", certo, dele)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)
