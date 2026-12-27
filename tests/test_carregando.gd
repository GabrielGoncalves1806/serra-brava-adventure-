extends RefCounted
# A tela de quem espera a ilha ficar pronta (tarefa K2-1).

func _abrir(dedo := false, primeira := false) -> Carregando:
	Toque.usando = dedo
	var tela := SubViewport.new()
	tela.size = Vector2i(1600 if dedo else 1280, 720)
	Engine.get_main_loop().root.add_child(tela)
	var c := Carregando.abrir(tela, primeira)
	c.set_process(false)  # aqui quem passa o tempo é o teste
	return c

func _fechar(c: Carregando) -> void:
	c.get_parent().free()
	Toque.usando = false

func _quadros(n: int) -> void:
	for k in n:
		await Engine.get_main_loop().process_frame

# Parte repetida, fora de ordem, ou com o quadro engasgado: ela nunca volta, e nunca enche antes da hora.
func test_a_barra_so_anda_pra_frente() -> bool:
	var c := _abrir()
	var antes := 0.0
	var certo := true
	for p: Array in [["terreno", 0.0, 0.3], ["mata", 0.3, 0.5], ["terreno", 0.1, 0.2], ["bichos", 0.5, 0.6], ["chao", 0.6, 0.95]]:
		c.parte(p[0], p[1], p[2])
		for dt: float in [0.016, 0.016, 2.5, 0.016, 0.3]:
			c.passar(dt)
			certo = certo and c.quanto >= antes and c.quanto < 0.95
			antes = c.quanto
	certo = certo and c.quanto > 0.6
	c.fechar()
	certo = certo and c.quanto == 1.0
	_fechar(c)
	return certo

# Numa parte só, comprida, a barra ainda se mexe a cada segundo.
func test_na_parte_comprida_a_barra_nao_para() -> bool:
	var c := _abrir()
	c.parte("terreno", 0.0, 0.5)
	var certo := true
	for s in 8:
		var era := c.quanto
		c.passar(1.0)
		certo = certo and c.quanto - era > 0.005
	_fechar(c)
	return certo

func test_a_frase_muda_com_o_que_esta_sendo_feito() -> bool:
	var c := _abrir()
	var certo := []
	for id: String in Carregando.FALAS:
		c.parte(id, 0.0, 0.1)
		c.passar(Carregando.MINIMO_S)
		certo.append(c._frase.text == Carregando.FALAS[id][0][1])
		var vistas := {}
		var era := ""
		for k in Carregando.FALAS[id].size() * 2:
			certo.append(c._frase.text != era)
			era = c._frase.text
			vistas[era] = true
			c.passar(Carregando.FICA_S)
		certo.append(vistas.size() == Carregando.FALAS[id].size())
	_fechar(c)
	return not certo.has(false)

# No PC metade das partes passa num piscar: a frase só troca quando deu pra ler a de antes.
func test_parte_que_voa_nao_pisca_frase() -> bool:
	var c := _abrir()
	var trocas := 0
	var era := c._frase.text
	var ids := Carregando.FALAS.keys()
	for k in 60:  # um segundo
		c.parte(ids[k % ids.size()], 0.0, 0.1)
		c.passar(1.0 / 60.0)
		trocas += int(c._frase.text != era)
		era = c._frase.text
	_fechar(c)
	return trocas == 1

func test_toda_frase_cabe_na_tela() -> bool:
	var certo := true
	for dedo: bool in [false, true]:
		var c := _abrir(dedo, true)
		await _quadros(3)
		var tela := Rect2(Vector2.ZERO, (c.get_parent() as SubViewport).size)
		var letra := c._frase.get_theme_font("font")
		for id: String in Carregando.FALAS:
			for par: Array in Carregando.FALAS[id]:
				var largura := letra.get_string_size(par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Tamanhos.letra(26)).x
				if largura > c._barra.size.x or not ResourceLoader.exists("res://assets/icones/%s.png" % par[0]):
					print("    não serve: ", par, " ", largura)
					certo = false
		for no: Control in c._barra.get_parent().get_children():
			certo = certo and tela.encloses(no.get_global_rect())
		_fechar(c)
	return certo

func test_a_linha_da_primeira_vez() -> bool:
	var era := Carregando.arquivo
	Carregando.arquivo = "user://preparado_teste_%d.txt" % OS.get_process_id()
	var certo := [Carregando.primeira_vez("abc", true), not Carregando.primeira_vez("abc", false), not Carregando.primeira_vez("", true)]
	Carregando.preparou("abc")
	certo.append(not Carregando.primeira_vez("abc", true))
	certo.append(Carregando.primeira_vez("abd", true))  # atualizou o jogo: prepara de novo
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Carregando.arquivo))
	Carregando.arquivo = era
	for primeira: bool in [false, true]:
		var c := _abrir(false, primeira)
		var textos := c._barra.get_parent().get_children().filter(func(n: Node) -> bool: return n is Label).map(func(l: Label) -> String: return l.text)
		certo.append(textos.has(Carregando.SO_NA_PRIMEIRA) == primeira)
		_fechar(c)
	return not certo.has(false)

# Enquanto ela está na frente, o que se aperta não chega no jogo. Fechou, chega.
func test_segura_o_que_se_aperta() -> bool:
	var c := _abrir()
	var tela := c.get_parent() as SubViewport
	var aperto := InputEventAction.new()
	aperto.action = "inventario"
	aperto.pressed = true
	tela.push_input(aperto)
	var certo := [tela.is_input_handled(), Carregando.atual == c]
	c.fechar()
	certo.append(Carregando.atual == null)
	await _quadros(1)
	tela.push_input(aperto)
	certo.append(not tela.is_input_handled())
	_fechar(c)
	return not certo.has(false)

# Quadro de meio segundo conta meio segundo: o tempo que o motor diz é cortado, e a frase ficava parada.
func test_quadro_comprido_conta_inteiro() -> bool:
	var c := _abrir()
	c._process(0.0)
	var antes := c._ha
	OS.delay_msec(500)
	c._process(0.13)
	var certo := c._ha - antes >= 0.5
	_fechar(c)
	return certo

# Uma tela de menu embaixo dela: com a de carregar na frente, nenhum clique chega; assim que ela começa a sumir, todos chegam, também na faixa do logo, da frase e da barra.
func test_sumindo_nao_engole_o_clique() -> bool:
	var certo := []
	for dedo: bool in [false, true]:
		var c := _abrir(dedo, true)
		var tela := c.get_parent() as SubViewport
		var menu := Control.new()
		menu.size = tela.size
		var chegou := [0]
		menu.gui_input.connect(func(e: InputEvent) -> void: chegou[0] += int(e is InputEventMouseButton and e.pressed))
		tela.add_child(menu)
		await _quadros(3)
		var pontos: Array[Vector2] = [Vector2(tela.size) / 2.0]
		for no: Control in c._barra.get_parent().get_children():
			pontos.append(no.get_global_rect().get_center())
		for fechou: bool in [false, true]:
			if fechou:
				c.fechar()
				await _quadros(1)
			chegou[0] = 0
			for onde in pontos:
				for aperta: bool in [true, false]:
					var clique := InputEventMouseButton.new()
					clique.button_index = MOUSE_BUTTON_LEFT
					clique.pressed = aperta
					clique.position = onde
					clique.global_position = onde
					tela.push_input(clique)
			certo.append(is_instance_valid(c) and chegou[0] == (pontos.size() if fechou else 0))
			if not certo.back():
				print("    dedo ", dedo, " fechou ", fechou, ": chegaram ", chegou[0], " de ", pontos.size())
		_fechar(c)
	return not certo.has(false)
