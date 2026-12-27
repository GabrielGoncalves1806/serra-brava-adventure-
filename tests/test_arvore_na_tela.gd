extends RefCounted
# A Jornada em abas (tarefas L83 e L98), com mouse, tecla, controle e dedo de mentira.

var p: Principal
var a: Arvore
var j: Jornada
var _tela: Vector2i

func _abrir(dedo := false, tela := Vector2i(1600, 720)) -> void:
	_tela = Engine.get_main_loop().root.size
	if dedo:
		Engine.get_main_loop().root.size = tela
		Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	if dedo:
		Input.emulate_touch_from_mouse = true
	await _quadros(3)
	j = p.mochila._jornada
	a = j.arvore
	_fazer(["ferramentas", "fogo", "pedra", "lanca"])

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Controle.usando = false
	Input.emulate_touch_from_mouse = false
	Jogo.pausar(false)
	Jogo.concluidos = []
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _fazer(ids: Array) -> void:
	for id: String in ids:
		for c: String in Caminhos.no(id)["condicoes"]:
			Jogo.progressao.marcar(c.get_slice("|", 0).get_slice("*", 0), 99 if c.contains("*") else 1)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _onde(id: String) -> Vector2:
	return a.get_global_transform_with_canvas() * a.na_tela(a.lugar(id))

func _mouse(onde: Vector2, botao := MOUSE_BUTTON_LEFT) -> void:
	for apertado: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = botao
		e.position = Engine.get_main_loop().root.get_final_transform() * onde
		e.global_position = e.position
		e.pressed = apertado
		Input.parse_input_event(e)
		await _quadros(2)

func _dedo(onde: Vector2, encosta: bool, qual := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _arrasta(de: Vector2, quanto: Vector2, qual := 0) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	for k in 5:
		var e := InputEventScreenDrag.new()
		e.index = qual
		e.position = tela * (de + quanto * (k + 1) / 5.0)
		e.relative = tela.basis_xform(quanto / 5.0)
		Input.parse_input_event(e)
		await _quadros(1)

func _jornada() -> void:
	p.mochila.abrir()
	p.mochila.abas.current_tab = Jornada.ABA
	await _quadros(3)

func _meio(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _escrito() -> String:
	return "\n".join(j.ficha.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) + j.ficha.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text))

func test_abre_na_aba_da_quest_de_agora() -> bool:
	await _abrir()
	await _jornada()
	var certo := [a.is_visible_in_tree(), j.abas.atual == "tronco" and a.ramo == "tronco" and j.ficha.id == "cobre", not j.ficha.seguir.visible and not j.ficha.voltar.visible, _escrito().contains("O de agora")]
	await _mouse(_meio(j.abas.botao("luta")))  # clicou na aba: só as quests dela, na próxima que dá pra fazer
	certo.append(j.abas.atual == "luta" and a.ramo == "luta" and j.ficha.id == "lobo" and a._onde.keys().all(func(id: String) -> bool: return Caminhos.no(id)["ramo"] == "luta"))
	certo.append(j.ficha.seguir.visible and j.ficha.voltar.visible)
	j.ficha.seguir.pressed.emit()
	certo.append(Jogo.progressao.seguindo() == "lobo" and j.ficha.seguir.text == "Deixar de seguir" and not j.ficha.voltar.visible)
	p.mochila.fechar()
	j.mudar_aba("terra")
	await _jornada()  # e abre de novo direto nela
	certo.append(j.abas.atual == "luta" and j.ficha.id == "lobo")
	_fazer(["lobo"])  # acabou enquanto a mochila estava na Oficina: a próxima da mesma aba
	p.mochila.abas.current_tab = 1
	p.mochila.abas.current_tab = Jornada.ABA
	await _quadros(2)
	certo.append(j.ficha.id == Jogo.progressao.atual()["id"] and j.abas.atual == Jogo.progressao.atual()["ramo"])
	Jogo.progressao.seguir("horta")
	j.mudar_aba("casa")
	j.ficha.voltar.pressed.emit()  # perdido? volta pra de agora
	await _quadros(2)
	certo.append(j.abas.atual == "terra" and j.ficha.id == "horta")
	_fechar()
	return _certo(certo)

func test_quest_de_outra_aba_diz_qual_e_e_leva_ate_la() -> bool:
	await _abrir()
	await _jornada()
	j.mudar_aba("luta")
	await _quadros(2)
	await _mouse(_onde("espada_bronze"))
	var certo := [j.ficha.id == "espada_bronze" and not j.ficha.seguir.visible]
	certo.append(_escrito().contains("Bronze\nna aba Principal") and _escrito().contains("Outro que ainda não abriu") and not _escrito().contains("Espada"))
	for b: Button in j.ficha.find_children("*", "Button", true, false):
		if b.text.begins_with("Bronze"):
			await _mouse(_meio(b))
			break
	await _quadros(2)
	certo.append(j.abas.atual == "tronco" and j.ficha.id == "bronze" and a.escolhido == "bronze")
	var porta: Rect2 = a.portas("fogo")["luta"]  # embaixo do nó do tronco, a aba que ele abre
	await _mouse(a.get_global_transform_with_canvas() * porta.get_center())
	certo.append(j.abas.atual == "luta" and a.portas("lanca").is_empty())
	# a aba fechada também se olha: diz com que abre, e leva até lá
	j.mudar_aba("automacao")
	await _quadros(2)
	certo.append(not Caminhos.ramo_a_vista("automacao", Jogo.concluidos) and _escrito().contains("Cobre\nna aba Principal") and a._fechada())
	_fechar()
	return _certo(certo)

func test_tecla_e_controle_trocam_de_aba() -> bool:
	await _abrir()
	await _jornada()
	var certo := []
	for i in 8:  # a sétima e a oitava não têm lugar na barra: é o 7 e o 8 mesmo
		var e := InputEventKey.new()
		e.physical_keycode = (Teclas.da("barra_%d" % (i + 1)) if i < 6 else KEY_1 + i) as Key
		e.pressed = true
		Input.parse_input_event(e)
		await _quadros(2)
		certo.append(j.abas.atual == Caminhos.abas()[i])
	for par: Array in [["item_depois", "tronco"], ["item_antes", "dungeons"], ["item_antes", "automacao"]]:  # da última volta pra primeira
		var e := InputEventJoypadButton.new()
		for apertado: bool in [true, false]:
			e = e.duplicate()
			e.button_index = Teclas.da(par[0], true)
			e.pressed = apertado
			Input.parse_input_event(e)
			await _quadros(2)
		certo.append(j.abas.atual == par[1])
	var na_mao := p.jogador.selecionado
	certo.append(na_mao == 0)  # e nada disso trocou o item da mão
	_fechar()
	return _certo(certo, na_mao)

func test_a_marca_de_novidade_some_quando_se_olha() -> bool:
	await _abrir()  # já fez ferramentas, fogo, pedra e lança
	var certo := [["tronco", "luta", "exploracao", "casa", "terra"].all(func(r: String) -> bool: return j.abas.novas.has(r)) and not j.abas.novas.has("automacao")]
	p.mochila.abrir()  # na mochila, sem olhar a Jornada, nada some
	await _quadros(2)
	certo.append(j.abas.novas.size() == 5)
	await _jornada()
	certo.append(not j.abas.novas.has("tronco") and j.abas.novas.size() == 4)
	j.mudar_aba("casa")
	certo.append(not j.abas.novas.has("casa"))
	_fazer(["cobre"])  # abre a Tecnologia, e dá prêmio na Principal
	certo.append(j.abas.novas.has("automacao") and j.abas.novas.has("tronco"))
	Jogo.progressao.carregar(Jogo.progressao.salvar())
	j.abas.novas.clear()
	Jogo.progressao.carregar(Jogo.progressao.salvar())  # abrir uma partida não marca nada
	certo.append(j.abas.novas.is_empty())
	_fechar()
	return _certo(certo)

# Toda aba se lê sem arrastar nem aproximar, no PC e no celular: nós inteiros, nome em duas linhas de letra que se lê, sem palavra partida.
func test_cada_aba_cabe_inteira() -> bool:
	var ruins := []
	for dedo: bool in [false, true]:
		await _abrir(dedo)
		await _jornada()
		for ramo: String in Caminhos.abas():
			j.mudar_aba(ramo)
			await _quadros(1)
			for n: Dictionary in Caminhos.do_ramo(ramo):
				var no := Rect2(a.na_tela(a.lugar(n["id"])) - Vector2.ONE * Arvore.LADO / 2.0, Vector2(Arvore.LADO, Arvore.LADO + 8.0 + Tamanhos.letra(13) * 2.7))
				if not Rect2(Vector2.ZERO, a.size).encloses(no):
					ruins.append([dedo, n["id"], no, a.size])
				if not Arvore.cabe(n["nome"], Tamanhos.letra(13) - 2, a.passo().x - 6.0):
					ruins.append([dedo, n["nome"], "não cabe embaixo do nó"])
			if j.abas.botao(ramo).size.y < (Tamanhos.ALVO if dedo else 40.0) or j.abas.botao(ramo).size.x < Tamanhos.ALVO:
				ruins.append([dedo, ramo, j.abas.botao(ramo).size])
		if a.zoom != 1.0:
			ruins.append("zoom")
		_fechar()
		await _quadros(1)
	return _certo([ruins.is_empty()], ruins)

# Uma aba que cresça além da tela se arrasta e se afasta, sem deixar a tela vazia.
func test_aba_que_nao_cabe_se_arrasta() -> bool:
	await _abrir()
	await _jornada()
	a._onde = {}
	for i in 10:
		a._onde["ferramentas" if i == 0 else "x%d" % i] = Vector2i(i, i % 5)
	a._tamanho = Vector2(10, 5)
	a._segurar()
	var tela := Rect2(Vector2.ZERO, a.size)
	var a_vista := func() -> int: return a._onde.keys().filter(func(id: String) -> bool: return tela.has_point(a.na_tela(a.lugar(id)))).size()
	var certo := [a_vista.call() < 10]
	a._andar(Vector2(99999, 99999))
	certo.append(tela.has_point(a.na_tela(a.lugar("x9"))))
	a._andar(Vector2(-99999, -99999))
	certo.append(tela.has_point(a.na_tela(a.lugar("ferramentas"))))
	for k in 20:
		a.aproximar(0.8)
	certo.append(a_vista.call() == 10 and a.zoom < 1.0)
	j.mudar_aba("luta")
	certo.append(a.zoom == 1.0)
	await _mouse(_onde("lobo"), MOUSE_BUTTON_WHEEL_UP)
	certo.append(a.zoom > 1.0)
	_fechar()
	return _certo(certo)

func test_no_dedo_toca_arrasta_e_pinca() -> bool:
	await _abrir(true)
	await _jornada()
	var ficha := j.ficha
	var aba := _meio(j.abas.botao("luta"))
	await _dedo(aba, true)
	await _dedo(aba, false)
	var trocou := j.abas.atual == "luta"
	a.aproximar(1.25)
	a.ir_pra("espada_cobre")
	await _mouse(_onde("espada_cobre"))
	await _quadros(1)
	var onde := _onde("lobo")
	await _dedo(onde, true)
	await _dedo(onde, false)
	var certo := [trocou, ficha.id == "lobo"]
	var antes := a.centro
	await _dedo(onde, true)
	await _arrasta(onde, Vector2(-120, 0))
	await _dedo(onde + Vector2(-120, 0), false)
	certo.append(a.centro.x > antes.x + 40.0 and ficha.id == "lobo")  # arrastou, não tocou
	var zoom := a.zoom
	await _dedo(onde + Vector2(-60, 0), true, 0)
	await _dedo(onde + Vector2(60, 0), true, 1)
	await _arrasta(onde + Vector2(60, 0), Vector2(90, 0), 1)
	await _dedo(onde + Vector2(150, 0), false, 1)
	await _dedo(onde + Vector2(-60, 0), false, 0)
	certo.append(a.zoom > zoom * 1.3 and ficha.id == "lobo")
	_fechar()
	return _certo(certo, [antes, a.centro if is_instance_valid(a) else null])

# No controle o analógico leva o cursor, A toca e o direito aproxima.
func test_no_controle() -> bool:
	await _abrir()
	Controle.usando = true
	var e := InputEventJoypadButton.new()
	e.button_index = Teclas.da("jornada", true)
	e.pressed = true
	Input.parse_input_event(e)
	await _quadros(3)
	var certo := [p.mochila.visible and p.mochila.abas.current_tab == Jornada.ABA]
	j.mudar_aba("luta")
	await _quadros(1)
	Engine.get_main_loop().root.warp_mouse(_onde("lanca"))
	await _mouse(_onde("lanca"))
	certo.append(p.mochila._jornada.ficha.id == "lanca" and not p.mochila._jornada.ficha.seguir.visible)
	_fechar()
	return _certo(certo)

# Tudo o que a ficha diz cabe na largura dela, em todo nó, nos dois tamanhos.
func test_nenhum_texto_estoura_a_ficha() -> bool:
	var ruins := []
	for dedo: bool in [false, true]:
		await _abrir(dedo)
		p.mochila.abrir()
		p.mochila.abas.current_tab = Jornada.ABA
		var ficha := p.mochila._jornada.ficha
		_fazer(Dados.objetivos().filter(func(n: Dictionary) -> bool: return not Caminhos.repete(n)).map(func(n: Dictionary) -> String: return n["id"]))
		var tudo := Jogo.concluidos.duplicate()
		for n: Dictionary in Dados.objetivos():
			for feito: bool in [false, true]:
				Jogo.concluidos = tudo if feito else n["pede"].duplicate()
				p.mochila._jornada._mostrar(n["id"])
				await _quadros(1)
				if ficha.get_combined_minimum_size().x > FichaDoNo.largura() + 1.0 or ficha.get_global_rect().end.y > j.get_global_rect().end.y + 1.0:
					ruins.append([n["id"], feito, dedo, ficha.get_combined_minimum_size()])
		_fechar()
		await _quadros(1)
	return _certo([ruins.is_empty()], ruins)
