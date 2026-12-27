extends RefCounted
# O prato na tela, no Diário, na Jornada e na dica (tarefa X4).

var p: Principal
var j: Jogador
var _tela: Vector2i

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _abrir(toque: bool) -> void:
	_tela = Engine.get_main_loop().root.size
	if toque:
		Engine.get_main_loop().root.size = Vector2i(1600, 720)
		Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)

func _fechar() -> void:
	Input.action_release("quebrar")
	p.free()
	Toque.usando = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func test_come_de_verdade_e_o_prato_aparece_embaixo_das_barras() -> bool:
	var certo := []
	for toque: bool in [false, true]:
		await _abrir(toque)
		var na_tela: PratoNaTela = p.find_children("*", "PratoNaTela", true, false)[0]
		await _quadros(2)
		certo.append(not na_tela.visible)
		j.inventario.slots[0] = {"id": &"ensopado", "n": 2}
		j.selecionar(0)
		var avisos := []
		var ouve := func(t: String) -> void: avisos.append(t)
		Eventos.aviso.connect(ouve)
		j.status.fome = 40.0
		Input.action_press("quebrar")
		for k in 4:
			await Engine.get_main_loop().physics_frame
		Input.action_release("quebrar")
		await _quadros(3)
		Eventos.aviso.disconnect(ouve)
		certo.append_array([j.inventario.contar(&"ensopado") == 1, j.status.prato == &"ensopado", avisos.has(Pratos.frase(&"ensopado")), na_tela.visible])
		# inteiro na tela, e sem cobrir nenhuma das outras barras
		var dele := na_tela.ocupa()
		certo.append(p.get_viewport().get_visible_rect().encloses(dele))
		j.status.calor = 50.0
		await _quadros(2)
		for m: Medidor in p.barra.find_children("*", "Medidor", false, false):
			if m != na_tela and m.visible:
				certo.append(not m.get_global_rect().intersects(na_tela.ocupa()))
		if toque:
			var t: Toque = p.find_children("*", "Toque", true, false)[0]
			for nome: String in ["mapa", "direcional", "camera"]:
				certo.append(not t.lugar(nome).intersects(na_tela.ocupa()))
		certo.append(p.get_viewport().get_visible_rect().encloses(na_tela.ocupa()))
		certo.append(is_equal_approx(na_tela.value, j.status.prato_por / Pratos.PRATOS["ensopado"]["dura"]) or absf(na_tela.value - j.status.prato_por / Pratos.PRATOS["ensopado"]["dura"]) < 0.01)
		j.status.prato = &""
		await _quadros(2)
		certo.append(not na_tela.visible)
		_fechar()
	return _certo(certo)

func test_no_diario_ele_sai_da_sombra_quando_se_cozinha() -> bool:
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()
	var c := CadernoDePratos.new()
	c.atualizar()
	var textos := func() -> Array: return c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var antes: Array = textos.call()
	var certo := [antes.count("???") == 5, not antes.has("Ensopado"), antes.any(func(t: String) -> bool: return t.contains("0 de 5"))]
	Jogo.progressao.marcar("fabricou:ensopado")
	c.atualizar()
	var depois: Array = textos.call()
	certo.append_array([depois.count("???") == 4, depois.has("Ensopado"), depois.any(func(t: String) -> bool: return t.contains("1 de 5"))])
	c.free()
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.concluidos = []
	return _certo(certo, depois)

func test_a_quest_pede_cozinhar_e_comer_qualquer_um() -> bool:
	var n := Caminhos.no("panela")
	var certo := [n["ramo"] == "casa", n["condicoes"].size() == 2, n["condicoes"][1] == "comeu_prato"]
	for id: String in Pratos.PRATOS:
		certo.append(n["condicoes"][0].split("|").has("fabricou:" + id))
	return _certo(certo)

func test_a_dica_so_perto_do_fogo_com_o_que_cozinhar() -> bool:
	await _abrir(false)
	var d: Dicas = p.find_children("*", "Dicas", true, false)[0]
	var certo := [not d._falta_cozinhar()]
	j.inventario.adicionar(&"carne", 1)
	j.inventario.adicionar(&"batata", 1)
	j.inventario.adicionar(&"cenoura", 1)
	certo.append(not d._falta_cozinhar())  # longe do fogo
	var celula := Vector3i(j.corpo.position.floor()) + Vector3i(2, 0, 0)
	Jogo.construcao.colocar(&"fogueira", celula, 0)
	certo.append(d._falta_cozinhar())
	Jogo.progressao.marcar("fabricou:ensopado")
	certo.append(not d._falta_cozinhar())
	_fechar()
	return _certo(certo)
