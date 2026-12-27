extends RefCounted
# Rolar com o dedo em qualquer lugar da lista (tarefa L27), com dedo de mentira.

var p: Principal

func _abrir(aba: int) -> void:
	Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Input.emulate_touch_from_mouse = true  # sem isso o Godot acha que o PC não tem tela de toque, e lista nenhuma rola
	p.jogador.inventario.adicionar(&"madeira", 20)
	Jogo.receitas = Descobertas.todas()
	p.mochila.abrir()
	p.mochila.abas.current_tab = aba
	await _quadros(4)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Input.emulate_touch_from_mouse = false
	Jogo.pausar(false)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _encosta(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _arrasta(de: Vector2, quanto: Vector2) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	await _encosta(de, true)
	for k in 5:
		var e := InputEventScreenDrag.new()
		e.position = tela * (de + quanto * (k + 1) / 5.0)
		e.relative = tela.basis_xform(quanto / 5.0)
		Input.parse_input_event(e)
		await _quadros(2)
	await _encosta(de + quanto, false)

func _cartao(id: String) -> CartaoReceita:
	for c in p.mochila.cartoes:
		if c.receita["id"] == id:
			return c
	return null

# Deixa a receita no meio da lista e diz quanto rolou ao arrastar de cima do nó pra cima.
func _rolou(lista: ScrollContainer, no: Control, quanto := Vector2(0, -90)) -> int:
	lista.scroll_vertical = 0
	await _quadros(2)
	lista.ensure_control_visible(no)
	await _quadros(3)
	var antes := lista.scroll_vertical
	await _arrasta(no.get_global_rect().get_center(), quanto)
	return lista.scroll_vertical - antes

func test_arrastar_no_cartao_e_no_fabricar_rola_e_nao_fabrica() -> bool:
	await _abrir(1)
	var c := _cartao("graveto")
	var no_cartao := await _rolou(p.mochila.rolagem, c)
	var no_botao := await _rolou(p.mochila.rolagem, c.botao)
	var madeira := p.jogador.inventario.contar(&"madeira")
	_fechar()
	print("   cartão ", no_cartao, ", botão ", no_botao, ", madeira ", madeira)
	return no_cartao > 40 and no_botao > 40 and madeira == 20

func test_toque_curto_fabrica_mesmo_com_o_dedo_tremendo() -> bool:
	await _abrir(1)
	var c := _cartao("graveto")
	p.mochila.rolagem.ensure_control_visible(c)
	await _quadros(3)
	var onde := c.botao.get_global_rect().get_center()
	await _encosta(onde, true)
	await _encosta(onde, false)
	var um := p.jogador.inventario.contar(&"madeira")
	await _arrasta(onde, Vector2(3, -6))
	var dois := p.jogador.inventario.contar(&"madeira")
	_fechar()
	if um != 19 or dois != 18:
		print([um, dois])
	return um == 19 and dois == 18

func test_ficha_da_jornada_e_diario_rolam() -> bool:
	await _abrir(2)
	var ficha := p.mochila._jornada.ficha
	for id: String in ["ferramentas", "fogo", "pedra"]:
		Jogo.concluidos.append(id)
	p.mochila._jornada._mostrar("cobre")
	await _quadros(3)
	ficha._rolagem.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # a janela do teste é alta: encolhe pra ter o que rolar
	ficha._rolagem.custom_minimum_size.y = 300
	await _quadros(3)
	var na_jornada := await _rolou(ficha._rolagem, ficha._coluna.get_child(3), Vector2(0, -60))
	for i in Dados.diario().size():
		Jogo.progressao.marcar("pagina:%d" % (i + 1))
	p.mochila.abrir()
	p.mochila.abas.current_tab = 3
	var diario := p.mochila.paginas.get_parent().get_parent() as ScrollContainer  # a folha tem os bichos em cima e as páginas embaixo
	p.mochila.paginas.add_theme_constant_override("separation", 120)  # seis páginas cabem na tela: espalha pra ter o que rolar
	await _quadros(4)
	var no_diario := await _rolou(diario, p.mochila.paginas.get_child(1))
	var nos_bichos := await _rolou(diario, p.mochila.caderno._grade.get_child(0))
	var leu := p.tela_diario.visible
	_fechar()
	print("   jornada ", na_jornada, ", diário ", no_diario, ", bichos ", nos_bichos)
	return na_jornada > 40 and no_diario > 40 and nos_bichos > 40 and not leu

func test_partidas_do_menu_rolam() -> bool:
	Input.emulate_touch_from_mouse = true
	var apertou := [0]
	var lista := ScrollContainer.new()
	lista.size = Vector2(400, 300)
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_child(coluna)
	for i in 12:
		coluna.add_child(Menu.botao("Ilha %d" % i, func() -> void: apertou[0] += 1))
	Engine.get_main_loop().root.add_child(lista)
	await _quadros(3)
	await _arrasta(Vector2(150, 200), Vector2(0, -90))
	var rolou := lista.scroll_vertical
	await _encosta(Vector2(150, 100), true)
	await _encosta(Vector2(150, 100), false)
	lista.free()
	Input.emulate_touch_from_mouse = false
	print("   partidas ", rolou, ", apertou ", apertou[0])
	return rolou > 40 and apertou[0] == 1

# Dedo de lado mexe no volume; dedo pra cima rola, e o volume fica.
func test_barra_de_volume_nao_muda_ao_rolar() -> bool:
	Toque.usando = true
	Input.emulate_touch_from_mouse = true
	var antes: float = Opcoes.pegar("geral")
	var o := TelaOpcoes.new()
	Engine.get_main_loop().root.add_child(o)
	o.mostrar(TelaOpcoes.SOM)
	o.set_process(false)  # é ele que estica a lista pra caber tudo
	o._rolagem.custom_minimum_size.y = 100  # três barras: a janela pequena é pra ter o que rolar
	await _quadros(4)
	var barra := o.grades[TelaOpcoes.SOM].get_children().filter(func(n: Node) -> bool: return n is HSlider)[0] as HSlider
	barra.value = 0.5
	var meio := barra.get_global_rect().get_center() + Vector2(30, 0)
	await _arrasta(meio, Vector2(2, -90))
	var rolou := o._rolagem.scroll_vertical
	var parado := barra.value
	o._rolagem.scroll_vertical = 0
	await _quadros(20)
	o._rolagem.scroll_vertical = 0
	await _quadros(2)
	await _arrasta(barra.get_global_rect().get_center(), Vector2(60, 25))
	var mudou := barra.value
	var ficou := o._rolagem.scroll_vertical
	o.free()
	Opcoes.mudar("geral", antes)
	Input.emulate_touch_from_mouse = false
	Toque.usando = false
	print("   rolou ", rolou, ", ficou ", parado, "; de lado foi pra ", mudou, " e rolou ", ficou)
	return rolou > 40 and is_equal_approx(parado, 0.5) and mudou > 0.6 and ficou == 0
