extends RefCounted
# A tela de verdade, com teclas de verdade.

var p: Principal

func _abrir_jogo() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(3)

func _liberar_tudo() -> void:
	Jogo.receitas = Descobertas.todas()

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _tecla(codigo: Key, letra := "") -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = codigo
		e.keycode = codigo
		e.unicode = letra.unicode_at(0) if letra != "" and apertada else 0
		e.pressed = apertada
		Input.parse_input_event(e)
		await _quadros(2)

func _cartao(id: String) -> CartaoReceita:
	for c in p.mochila.cartoes:
		if c.receita["id"] == id:
			return c
	return null

func test_tab_abre_pausa_e_fecha() -> bool:
	await _abrir_jogo()
	await _tecla(KEY_TAB)
	var certo := p.mochila.visible and Jogo.pausado and p.mochila.abas.current_tab == 0
	await _tecla(KEY_TAB)
	certo = certo and not p.mochila.visible and not Jogo.pausado
	await _tecla(KEY_ESCAPE)
	certo = certo and p.pausa.visible and Jogo.pausado
	await _tecla(KEY_TAB)
	certo = certo and not p.mochila.visible  # não abre por cima da pausa
	await _tecla(KEY_ESCAPE)
	certo = certo and not p.pausa.visible and not Jogo.pausado
	p.free()
	return certo

func test_clicar_pega_e_clicar_larga() -> bool:
	await _abrir_jogo()
	p.jogador.inventario.adicionar(&"pedra", 5)
	p.mochila.abrir()
	p.mochila.slots[0].clicado.emit(false, false)
	var preso: Variant = p.jogador.inventario.preso
	if preso == null or preso["n"] != 5 or p.jogador.inventario.slots[0] != null:
		print("não ficou preso no mouse: ", preso)
	p.mochila.slots[9].clicado.emit(false, false)
	var s := p.jogador.inventario.slots
	var certo: bool = s[0] == null and s[9]["id"] == &"pedra" and s[9]["n"] == 5
	p.free()
	return certo

func test_digitar_na_busca_nao_dispara_atalho() -> bool:
	await _abrir_jogo()
	for id: StringName in [&"pedra", &"graveto", &"cipo"]:
		p.jogador.inventario.adicionar(id, 5)
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	p.mochila.busca.grab_focus()
	var modo := p.jogador.camera_rig.modo
	for letra in "picareta":
		await _tecla(OS.find_keycode_from_string(letra.to_upper()), letra)
	for letra in "qvr1":
		await _tecla(OS.find_keycode_from_string(letra.to_upper()), letra)
	var certo := p.mochila.busca.text == "picaretaqvr1" and p.mochila.visible and p.jogador.camera_rig.modo == modo
	certo = certo and p.jogador.inventario.contar(&"pedra") == 5 and Jogo.construcao.giro == 0
	p.mochila.busca.text = "picareta"
	p.mochila.oficina.refazer()
	certo = certo and p.mochila.cartoes.size() == 1  # só a primitiva: das outras ele ainda não viu o material
	_liberar_tudo()
	p.mochila.oficina.refazer()
	certo = certo and p.mochila.cartoes.size() == 4
	if not certo:
		print("busca='", p.mochila.busca.text, "' cartoes=", p.mochila.cartoes.size())
	p.free()
	return certo

func test_fabricar_mantem_a_rolagem_e_atualiza_contas() -> bool:
	await _abrir_jogo()
	p.jogador.inventario.adicionar(&"madeira", 5)
	_liberar_tudo()
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	await _quadros(3)
	p.mochila.rolagem.scroll_vertical = 300
	await _quadros(2)
	var rolou := p.mochila.rolagem.scroll_vertical
	_cartao("graveto").botao.pressed.emit()
	await _quadros(3)
	var c := _cartao("graveto")
	var certo := rolou == 300 and p.mochila.rolagem.scroll_vertical == 300
	certo = certo and p.jogador.inventario.contar(&"graveto") == 4 and c._materiais["madeira"].text == "4/1 Madeira"
	certo = certo and _cartao("machado1").botao.disabled and _cartao("machado1").motivo.text != ""
	if not certo:
		print("rolou=", rolou, " depois=", p.mochila.rolagem.scroll_vertical, " texto=", c._materiais["madeira"].text)
	p.free()
	return certo

func test_estacao_mostra_so_as_receitas_dela() -> bool:
	await _abrir_jogo()
	var perto := Vector3i(128, Jogo.mundo.altura(128, 126), 126)
	Jogo.construcao.colocar(&"fogueira", perto, 0)
	p.jogador.inventario.adicionar(&"carne", 1)
	Jogo.construcao.em(perto).interagir(p.jogador)
	var certo := p.mochila.visible and p.mochila.abas.current_tab == 1 and p.mochila.cartoes.size() == 1 and p.mochila.oficina.faltam.visible  # o remédio, que ele ainda não conhece
	_cartao("assada").botao.pressed.emit()
	certo = certo and p.jogador.inventario.contar(&"assada") == 1
	p.mochila.fechar()
	_liberar_tudo()
	p.mochila.abrir()
	certo = certo and p.mochila.cartoes.size() > 15 and _cartao("motor") != null and _cartao("gerador") != null
	p.free()
	return certo
