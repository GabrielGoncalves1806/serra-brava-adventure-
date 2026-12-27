extends RefCounted
# Os troféus (tarefa X5): de quem vêm, onde se penduram, e o que o Diário mostra.

const P := Vector3i(128, 45, 128)
var p: Principal
var j: Jogador

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(P + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 or z == -3 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(P) + Vector3(0.5, 0, 2.5))

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)

func test_cada_um_e_item_construcao_e_desenho_e_e_leve() -> bool:
	var ruins := []
	for id: String in Trofeus.todos():
		var item := Dados.item(StringName(id))
		var m := Trofeus.malha(StringName(id))
		var caixa := m.get_aabb()
		var faces := 0
		for s in m.get_surface_count():
			faces += m.surface_get_array_index_len(s) / 3
		var dela: Dictionary = Estrutura.ESTRUTURAS.get(id, {})
		if not item.has("place") or not item.get("serve", "").contains("parede") or not Saque.COR.has(item.get("raridade", "")) or Dados.icone(StringName(id)) == null:
			ruins.append(id + ": item")
		if not dela.has("so_parede") or dela["solta"] != {id: 1}:
			ruins.append(id + ": construção")
		if faces > 2200 or m.get_surface_count() > 3 or maxf(caixa.size.x, caixa.size.y) > 1.4 or caixa.end.z > 1.3 or caixa.position.z < -0.6:
			ruins.append("%s: %d faces, %s" % [id, faces, caixa])
	for id: String in Trofeus.TROFEUS:
		if not Animal.ESPECIES.has(Trofeus.TROFEUS[id]["de"]):
			ruins.append(id + ": de quem?")
	return _certo([ruins.is_empty()], ruins)

func test_quem_da_e_quando() -> bool:
	var certo := [Trofeus.sai("lobo", true, true, 0.99) == &"trofeu_lobo", Trofeus.sai("lobo", false, false, 0.0) == &"",
		Trofeus.sai("ogro", false, false, 0.99) == &"trofeu_ogro", Trofeus.sai("ogro", false, true, 0.99) == &"", Trofeus.sai("ogro", false, true, 0.1) == &"trofeu_ogro",
		Trofeus.sai("bicho_sem_trofeu", true, false, 0.0) == &""]
	for e: String in ["rei_da_mina", "aranha_rainha", "dragao", "slime_rei"]:
		certo.append(Trofeus.sai(e, false, false, 0.99) != &"")
	return _certo(certo)

func test_o_bicho_dourado_solta_e_o_diario_anota() -> bool:
	await _abrir()
	var a := Jogo.fauna.criar("lobo", Vector3(P) + Vector3(0.5, 0, 0.5))
	a.dourar()
	a.apanhar(999.0, Vector3.ZERO)
	var caiu := Jogo.drops.get_children().filter(func(d: Node) -> bool: return d is Drop and d.id == &"trofeu_lobo")
	var certo := [caiu.size() == 1, Trofeus.ganhou("trofeu_lobo"), not Trofeus.ganhou("trofeu_cervo")]
	var c := CadernoDeTrofeus.new()
	c.atualizar()
	var textos := c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	certo.append_array([textos.has("Lobo de ouro"), not textos.has("Cervo de ouro"), textos.any(func(t: String) -> bool: return t.contains("1 de %d" % Trofeus.todos().size()))])
	c.free()
	_fechar()
	return _certo(certo, textos)

func test_o_chefe_deixa_o_dele_ao_cair() -> bool:
	await _abrir()
	var certo := []
	for e: String in ["ogro", "slime_rei"]:
		var a := Jogo.fauna.criar(e, Vector3(P) + Vector3(0.5, 0, 0.5))
		a.apanhar(99999.0, Vector3.ZERO)
		certo.append(Jogo.drops.get_children().any(func(d: Node) -> bool: return d is Drop and d.id == StringName("trofeu_" + e)) and Trofeus.ganhou("trofeu_" + e))
	_fechar()
	return _certo(certo)

func test_pendura_na_parede_olhando_pra_fora_e_so_nela() -> bool:
	await _abrir()
	var c := Jogo.construcao
	var certo := [c.pode_colocar(&"trofeu_ogro", P, 0) == "Pendure numa parede", c.pode_colocar(&"trofeu_ogro", P, 6) == "Precisa de uma parede"]
	var na_parede := P + Vector3i(0, 1, -2)
	for face: Vector3i in [Vector3i.BACK]:
		var onde := c.encaixe(&"trofeu_ogro", na_parede, 0, j.corpo.position, face)
		certo.append(onde == {"p": na_parede, "dir": 6} and c.pode_colocar(&"trofeu_ogro", onde["p"], onde["dir"]) == "")
	# pelo gesto de verdade: gasta um, conta pra quest
	j.inventario.slots[0] = {"id": &"trofeu_ogro", "n": 1}
	j.selecionar(0)
	j.acoes.colocar({"bloco": na_parede + Vector3i.FORWARD, "normal": Vector3i.BACK, "objeto": null}, j)
	var e := c.em(na_parede)
	certo.append_array([e != null and e.tipo == "trofeu_ogro", j.inventario.contar(&"trofeu_ogro") == 0, Jogo.progressao.feito("pendurou")])
	# nas quatro paredes ele fica de costas pra ela
	for d in 4:
		var t := Estrutura.pose(&"trofeu_ogro", 4 + d)
		certo.append((t.basis * Vector3.BACK).is_equal_approx(-Vector3(Construcao.LADOS[d])) and (t.origin * Vector3(1, 0, 1)).is_equal_approx(Vector3(Construcao.LADOS[d]) * 0.5) and t.basis.y == Vector3.UP)
	# vai no save, e volta pra mão
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar(salvo)
	e = c.em(na_parede)
	certo.append(e != null and e.tipo == "trofeu_ogro" and e.giro == 6 and e.texto_acao().begins_with("Pegar"))
	e.interagir(j)
	certo.append_array([c.em(na_parede) == null, j.inventario.contar(&"trofeu_ogro") == 1])
	# a parede caiu: ele cai junto
	j.acoes.colocar({"bloco": na_parede + Vector3i.FORWARD, "normal": Vector3i.BACK, "objeto": null}, j)
	Jogo.mundo.definir_bloco(na_parede + Vector3i.FORWARD, Mundo.Bloco.AR)
	certo.append(c.em(na_parede) == null)
	_fechar()
	return _certo(certo)

func test_a_dica_com_um_na_mao_ate_pendurar() -> bool:
	await _abrir()
	var d: Dicas = p.find_children("*", "Dicas", true, false)[0]
	for passo: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + passo[0])
	var certo := [d._qual() != d._nas_palavras_de(Dicas.TROFEU)]
	j.inventario.slots[0] = {"id": &"peixe_lua", "n": 1}
	j.selecionar(0)
	certo.append(d._qual() == d._nas_palavras_de(Dicas.TROFEU))
	Jogo.progressao.marcar("pendurou")
	certo.append(d._qual() != d._nas_palavras_de(Dicas.TROFEU))
	_fechar()
	return _certo(certo)

func test_a_quest_fica_na_casa() -> bool:
	var n := Caminhos.no("trofeu")
	return n["ramo"] == "casa" and n["condicoes"] == ["pendurou"]
