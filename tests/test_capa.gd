extends RefCounted
# As três capas trocam sozinhas atrás do menu, e nem elas nem o logo atrapalham quem está usando os botões.

func _menu(dedo := false) -> Menu:
	Toque.usando = dedo
	var tela := SubViewport.new()
	tela.size = Vector2i(1600 if dedo else 1280, 720)
	Engine.get_main_loop().root.add_child(tela)
	var menu: Menu = load("res://scenes/menu.tscn").instantiate()
	tela.add_child(menu)
	return menu

func _fechar(menu: Menu) -> void:
	menu.get_parent().free()
	Toque.usando = false

func _quadros(n: int) -> void:
	for k in n:
		await Engine.get_main_loop().process_frame

# Adianta o relógio da capa até a troca acabar. A imagem é lida em paralelo, no tempo de verdade.
func _trocar(capa: Capa) -> void:
	var era := capa.vez
	var ate := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < ate:
		capa.passar(0.1)
		await _quadros(1)
		if capa.vez != era and not capa.trocando():
			return

func test_tudo_cabe_embaixo_do_logo() -> bool:
	var certo := true
	for dedo: bool in [false, true]:
		var menu := _menu(dedo)
		var folga := Rect2(Vector2.ZERO, (menu.get_parent() as SubViewport).size).grow(-8.0)
		for pagina: Control in [menu._inicio, menu._novo, menu._partidas, menu.opcoes]:
			menu._mostrar(pagina)
			if pagina == menu._inicio:
				while pagina.get_child_count() < 5:  # com partida guardada são cinco
					pagina.add_child(Menu.botao("Continuar · Um nome bem comprido, dia 123", Callable()))
			await _quadros(4)
			var logo: Rect2 = menu.capa.logo.get_global_rect()
			var dela := pagina.get_global_rect()
			if not folga.encloses(logo) or not folga.encloses(dela) or logo.intersects(dela):
				print("    não coube: dedo ", dedo, " logo ", logo, " página ", dela)
				certo = false
		_fechar(menu)
	return certo

func test_o_logo_se_le_e_os_botoes_ficam_do_tamanho() -> bool:
	var menu := _menu()
	await _quadros(3)
	var b: Control = menu._inicio.get_child(0)
	var certo := menu.capa.logo.size.x > 500.0 and is_equal_approx(b.size.x, Menu.LARGURA)
	_fechar(menu)
	return certo

func test_troca_na_ordem_do_dia_e_solta_a_que_passou() -> bool:
	var menu := _menu()
	await _quadros(2)
	var certo := true
	for k in 4:
		var era := menu.capa.vez
		await _trocar(menu.capa)
		if menu.capa.vez != (era + 1) % Capa.CENAS.size() or menu.capa.quantas_na_memoria() != 1:
			print("    de ", era, " foi pra ", menu.capa.vez, " com ", menu.capa.quantas_na_memoria())
			certo = false
	_fechar(menu)
	return certo

func test_quem_escreve_o_nome_nem_percebe() -> bool:
	var menu := _menu()
	menu._mostrar(menu._novo)
	menu._nome.text = "Ilha da vovó"
	menu._nome.caret_column = 4
	await _quadros(3)
	var onde := menu._nome.get_global_rect()
	await _trocar(menu.capa)
	var certo := menu._nome.has_focus() and menu._nome.text == "Ilha da vovó" and menu._nome.caret_column == 4 and menu._nome.get_global_rect() == onde
	_fechar(menu)
	return certo

func test_cada_vez_que_abre_comeca_por_outra() -> bool:
	var vistas := []
	for k in 3:
		var menu := _menu()
		await _quadros(1)
		vistas.append(menu.capa.vez)
		_fechar(menu)
	return vistas[0] != vistas[1] and vistas[1] != vistas[2] and vistas[0] != vistas[2]
