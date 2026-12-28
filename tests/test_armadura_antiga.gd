extends RefCounted
# A armadura inteira de partida antiga vira as três peças (tarefa L155): no corpo, na mochila, na das costas, em baú, no chão e no corpo de quem desmaiou. Sem lugar, fica inteira e vale o mesmo.

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _ida_e_volta(x: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(x))

# Abre como o Jogador abre.
func _abrir(era: Inventario) -> Inventario:
	var inv := Inventario.do_jogador()
	inv.carregar(_ida_e_volta(era.salvar()), _ida_e_volta(era.salvar_barra()))
	inv.carregar_corpo(_ida_e_volta(era.salvar_lugares()))
	inv.carregar_bolso(_ida_e_volta(era.salvar_bolso()))
	return inv

# Quanto há de cada coisa, contando a inteira como as três dela.
func _tem(inv: Inventario) -> Dictionary:
	var d := {}
	for s: Variant in inv.slots + [inv.preso]:
		if s != null:
			for id in Armadura.repartida(s["id"]):
				d[id] = d.get(id, 0) + s["n"]
	return d

func _inteiras(inv: Inventario) -> int:
	return inv.slots.filter(func(s: Variant) -> bool: return s != null and Armadura.inteira(s["id"])).size()

func test_vestida_vira_as_tres_no_corpo() -> bool:
	var certo := []
	for qual: String in Armadura.CONJUNTOS:
		var era := Inventario.do_jogador()
		era.slots[Inventario.ARMADURA] = {"id": StringName("armadura_" + qual), "n": 1}
		var segurava := era.defesa()
		var inv := _abrir(era)
		certo.append_array([inv.no(Inventario.CABECA) == StringName("capacete_" + qual), inv.no(Inventario.ARMADURA) == StringName("colete_" + qual), inv.no(Inventario.CALCA) == StringName("calca_" + qual), is_equal_approx(inv.defesa(), segurava), inv.conjunto() == qual])
	return _certo(certo)

func test_de_chapeu_o_capacete_vai_pra_mochila() -> bool:
	var era := Inventario.do_jogador()
	era.slots[Inventario.ARMADURA] = {"id": &"armadura_ferro", "n": 1}
	era.slots[Inventario.CABECA] = {"id": &"chapeu_de_pena", "n": 1}
	var inv := _abrir(era)
	return _certo([inv.no(Inventario.CABECA) == &"chapeu_de_pena", inv.contar(&"capacete_ferro") == 1, inv.no(Inventario.ARMADURA) == &"colete_ferro", inv.no(Inventario.CALCA) == &"calca_ferro"])

# Cheia, com o chapéu: não cabe, e ela segue inteira, vestida e valendo. Abriu lugar e fechou a mochila: reparte.
func test_sem_lugar_ela_espera_inteira() -> bool:
	var era := Inventario.do_jogador()
	for i in Inventario.TAMANHO:
		era.slots[i] = {"id": &"pedra", "n": 99}
	era.slots[Inventario.ARMADURA] = {"id": &"armadura_ogro", "n": 1}
	era.slots[Inventario.CABECA] = {"id": &"chapeu_de_pena", "n": 1}
	var inv := _abrir(era)
	var certo := [inv.no(Inventario.ARMADURA) == &"armadura_ogro", is_equal_approx(inv.defesa(), 0.5), inv.pecas_de("ogro") == 3, _tem(inv) == _tem(era)]
	inv.slots[12] = null
	inv.devolver_preso()
	certo.append_array([_inteiras(inv) == 0, inv.no(12) == &"capacete_ogro", inv.no(Inventario.ARMADURA) == &"colete_ogro", inv.no(Inventario.CALCA) == &"calca_ogro"])
	return _certo(certo, inv.slots)

# Mil mochilas ao acaso, com e sem a das costas, quase vazias e lotadas: nada some, nada aparece, e só fica inteira a que não coube.
func test_nada_se_perde_em_mochila_nenhuma() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 40
	var ruins := []
	for vez in 1000:
		var era := Inventario.do_jogador()
		var cheia := sorte.randf()
		if sorte.randf() < 0.5:
			era.slots[Inventario.COSTAS] = {"id": Inventario.DAS_COSTAS, "n": 1}
		if sorte.randf() < 0.5:
			era.slots[Inventario.CABECA] = {"id": &"chapeu_de_pena", "n": 1}
		for i: int in era.guardam():
			if sorte.randf() < cheia:
				era.slots[i] = {"id": &"pedra", "n": 1 + sorte.randi() % 99}
		for k in 1 + sorte.randi() % 4:
			era.slots[(era.guardam() + [Inventario.ARMADURA]).pick_random()] = {"id": StringName("armadura_" + Armadura.CONJUNTOS[sorte.randi() % 4]), "n": 1}
		if sorte.randf() < 0.3:
			era.preso = {"id": &"armadura_couro", "n": 1}
		var inv := _abrir(era)
		var vagos: int = inv.guardam().filter(func(i: int) -> bool: return inv.slots[i] == null).size()
		if _tem(inv) != _tem(era) or _inteiras(inv) > 0 and vagos >= 2:
			ruins.append([vez, era.slots, inv.slots])
	return _certo([ruins.is_empty()], ruins.slice(0, 1))

func test_no_bau() -> bool:
	var bau := Bau.new()
	bau.carregar(_ida_e_volta({"slots": [["pedra", 5], ["armadura_escama", 1], null, ["pele", 3]]}))
	var tem := bau.conteudo()
	var certo := [tem == {&"pedra": 5, &"capacete_escama": 1, &"colete_escama": 1, &"calca_escama": 1, &"pele": 3}, bau.slots.no(1) == &"capacete_escama"]
	var lotado := []
	for i in Inventario.BAU:
		lotado.append(["pedra", 99])
	lotado[4] = ["armadura_ferro", 1]
	bau.carregar(_ida_e_volta({"slots": lotado}))
	certo.append(bau.slots.no(4) == &"armadura_ferro" and bau.conteudo()[&"pedra"] == 99 * 23)
	# tirou um pouco e abriu a partida de novo
	bau.slots.slots[0] = null
	bau.slots.slots[1] = null
	bau.carregar(_ida_e_volta(bau.salvar()))
	return _certo(certo + [bau.conteudo() == {&"pedra": 99 * 21, &"capacete_ferro": 1, &"colete_ferro": 1, &"calca_ferro": 1}], bau.conteudo())

func test_no_chao_no_corpo_caido_e_na_partida_inteira() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var j := p.jogador
	for i in j.inventario.slots.size():
		j.inventario.slots[i] = null
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_couro", "n": 1}
	j.inventario.slots[5] = {"id": &"armadura_ferro", "n": 1}
	var d: Dictionary = _ida_e_volta(j.salvar())
	j.carregar(d)
	var certo := [j.inventario.conjunto() == "couro", _inteiras(j.inventario) == 0, j.inventario.contar(&"colete_ferro") == 1, j.boneco.vestes.id == &"colete_couro"]
	Jogo.drops.carregar(_ida_e_volta({"itens": [["armadura_ogro", 1, 130.0, 60.0, 130.0], ["pedra", 3, 130.0, 60.0, 131.0]]}))
	var no_chao := Jogo.drops.lista().map(func(x: Drop) -> String: return x.id)
	no_chao.sort()
	certo.append(no_chao == ["calca_ogro", "capacete_ogro", "colete_ogro", "pedra"])
	Jogo.caidos.carregar(_ida_e_volta({"lista": [[3.0, 40.0, 3.0, 0.0, true, [["armadura_escama", 1], ["madeira", 5]], {"armadura": "armadura_escama"}]]}))
	var c: Caido = Jogo.caidos.lista[0]
	certo.append(c.tem == [{"id": &"capacete_escama", "n": 1}, {"id": &"colete_escama", "n": 1}, {"id": &"calca_escama", "n": 1}, {"id": &"madeira", "n": 5}] and c._boneco.vestes.id == &"armadura_escama")
	p.free()
	Jogo.pausar(false)
	return _certo(certo, [no_chao, c])

# A de quem já visitou a ilha também, na partida de quem hospeda: vestida, e guardada na mochila das costas.
func test_na_mochila_de_quem_visitou() -> bool:
	var era := Inventario.do_jogador()
	era.slots[Inventario.ARMADURA] = {"id": &"armadura_ogro", "n": 1}
	era.slots[Inventario.COSTAS] = {"id": Inventario.DAS_COSTAS, "n": 1}
	era.slots[Inventario.BOLSO[2]] = {"id": &"armadura_couro", "n": 1}
	var v := Visitantes.new()
	v.carregar(_ida_e_volta({"lista": [{"numero": "77", "nome": "Ana", "jogador": {"pos": [1.0, 2.0, 3.0], "olhar": [0.0, 0.0], "selecionado": 0, "estamina": 14.0,
		"inventario": era.salvar(), "barra": era.salvar_barra(), "corpo": era.salvar_corpo(), "lugares": era.salvar_lugares(), "bolso": era.salvar_bolso()}}]}))
	var m: Inventario = v.gente["77"]["mochila"]
	var certo := [m.conjunto() == "ogro", _inteiras(m) == 0, _tem(m) == _tem(era), m.usa(Inventario.DAS_COSTAS), m.calada]
	v.free()
	return _certo(certo, m.slots)

# A ilha de um amigo chega como está nele. No chão: pedra, uma inteira, pele, e cada item com o mesmo número nos dois lados. Baú e corpo caído: cada coisa no mesmo lugar.
func test_a_ilha_do_amigo_chega_como_esta_nele() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	for d in Jogo.drops.lista():
		d.free()
	for id: StringName in [&"pedra", &"armadura_ferro", &"pele"]:
		Jogo.drops.soltar(id, 1, Vector3(130, 60, 130))
	var daqui := Jogo.drops.lista().map(func(d: Drop) -> Array: return [d.numero, String(d.id)])
	var veio: Dictionary = _ida_e_volta(Visita.retrato()["sistemas"]["drops"])
	Jogo.mando = false
	var la := Drops.new()
	la.carregar(veio)
	var lista := la.lista().map(func(d: Drop) -> Array: return [d.numero, String(d.id)])
	var certo := [daqui.size() == 3, lista == daqui]
	la.free()
	var bau := Bau.new()
	bau.carregar(_ida_e_volta({"slots": [["pedra", 5], ["armadura_escama", 1], null, null, ["pele", 3]]}))
	certo.append(bau.slots.no(1) == &"armadura_escama" and bau.slots.slots[2] == null and bau.slots.no(4) == &"pele")
	Jogo.caidos.carregar(_ida_e_volta({"lista": [[3.0, 40.0, 3.0, 0.0, true, [["armadura_escama", 1], ["madeira", 5]], {}]]}))
	certo.append(Jogo.caidos.lista[0].tem == [{"id": &"armadura_escama", "n": 1}, {"id": &"madeira", "n": 5}])
	Jogo.mando = true
	p.free()
	Jogo.pausar(false)
	return _certo(certo, [daqui, lista])
