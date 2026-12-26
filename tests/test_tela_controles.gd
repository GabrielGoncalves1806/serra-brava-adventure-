extends RefCounted
# A tela de controles, com aperto de verdade: trocar, conflito, recusa, Esc, padrão, controle, e o que fica guardado (tarefa L77).

var p: Principal
var t: TelaControles

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _tecla(k: Key) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

func _mouse(b: MouseButton) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

func _botao(b: JoyButton) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

func _abrir() -> void:
	Controle.usando = false
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(3)
	Jogo.fauna.set_physics_process(false)
	await _tecla(KEY_ESCAPE)
	p.pausa._abrir_opcoes()
	for b: Button in p.pausa.opcoes.find_children("*", "Button", true, false):
		if b.text == "Ver e trocar":
			b.pressed.emit()
	t = p.pausa.opcoes.controles
	await _quadros(2)

func _fechar() -> void:
	Controle.usando = false
	p.free()
	Teclas.voltar_ao_padrao()
	Teclas.voltar_ao_padrao(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func test_troca_conflito_recusa_e_esc() -> bool:
	await _abrir()
	var certo := [t.is_visible_in_tree(), t.linhas["rolar"].text == "C", t.linhas["quebrar"].text == "Clique esquerdo", t.linhas["defender"].text == "Clique direito"]
	t.linhas["rolar"].pressed.emit()
	certo.append(t.linhas["rolar"].text == "Aperte...")
	await _tecla(KEY_F)
	certo.append_array([t.linhas["rolar"].text == "F", t.aviso.text.contains("F")])
	t.linhas["rolar"].pressed.emit()
	await _tecla(KEY_E)
	certo.append_array([t.linhas["rolar"].text == "E", t.linhas["interagir"].text == "F", t.aviso.text.contains("Pegar e mexer")])
	t.linhas["rolar"].pressed.emit()
	await _mouse(MOUSE_BUTTON_XBUTTON2)
	certo.append(t.linhas["rolar"].text == "Botão lateral 2")
	t.linhas["inventario"].pressed.emit()
	await _mouse(MOUSE_BUTTON_LEFT)
	certo.append_array([t.linhas["inventario"].text == "Tab", t.aviso.text != "", t.esperando == ""])
	t.linhas["mapa"].pressed.emit()
	await _tecla(KEY_ESCAPE)
	certo.append_array([t.linhas["mapa"].text == "M", t.is_visible_in_tree(), t.esperando == ""])
	t.linhas["pular"].pressed.emit()
	await _tecla(KEY_SPACE)
	await _tecla(KEY_ENTER)
	certo.append_array([t.linhas["pular"].text == "Espaço", t.esperando == ""])
	_fechar()
	return _certo(certo)

func test_fecha_um_de_cada_vez_e_fica_guardado() -> bool:
	await _abrir()
	t.linhas["rolar"].pressed.emit()
	await _tecla(KEY_F)
	await _tecla(KEY_ESCAPE)
	var certo := [not t.visible, p.pausa.opcoes.visible, p.pausa.visible]
	Teclas._de.clear()
	Opcoes._valores.clear()
	certo.append(Opcoes.pegar("teclas") == {"rolar": KEY_F})
	Teclas.aplicar()
	certo.append(Teclas.da("rolar") == KEY_F)
	await _tecla(KEY_ESCAPE)
	certo.append_array([not p.pausa.opcoes.visible, p.pausa.visible])
	await _tecla(KEY_ESCAPE)
	certo.append_array([not p.pausa.visible, not Jogo.pausado])
	_fechar()
	return _certo(certo)

func test_voltar_ao_padrao_pede_certeza() -> bool:
	await _abrir()
	t.linhas["rolar"].pressed.emit()
	await _tecla(KEY_F)
	t.volta.pressed.emit()
	var certo := [Teclas.da("rolar") == KEY_F, t.volta.text == TelaControles.CERTEZA]
	t.volta.pressed.emit()
	certo.append_array([Teclas.da("rolar") == KEY_C, t.linhas["rolar"].text == "C", t.volta.text != TelaControles.CERTEZA])
	_fechar()
	return _certo(certo)

func test_o_lado_do_controle() -> bool:
	await _abrir()
	t.lados[1].pressed.emit()
	var certo := [t.linhas["rolar"].text == "X", t.linhas["quebrar"].text == "RT"]
	t.linhas["rolar"].pressed.emit()
	await _botao(JOY_BUTTON_B)
	certo.append_array([t.linhas["rolar"].text == "B", t.linhas["largar"].text == "X", t.is_visible_in_tree()])
	t.linhas["rolar"].pressed.emit()
	var gatilho := InputEventJoypadMotion.new()
	gatilho.axis = JOY_AXIS_TRIGGER_RIGHT
	for quanto: float in [0.8, 1.0, 0.0]:
		gatilho.axis_value = quanto
		Input.parse_input_event(gatilho.duplicate())
		await _quadros(2)
	certo.append_array([t.linhas["rolar"].text == "RT", t.linhas["quebrar"].text == "B"])
	t.linhas["mapa"].pressed.emit()
	await _botao(JOY_BUTTON_START)
	certo.append_array([t.linhas["mapa"].text == "Direcional ←", t.is_visible_in_tree(), t.esperando == ""])
	# do lado do teclado, um botão do controle só cancela: não vira clique
	t.lados[0].pressed.emit()
	t.linhas["rolar"].pressed.emit()
	await _botao(JOY_BUTTON_A)
	certo.append_array([t.linhas["rolar"].text == "C", t.esperando == ""])
	# e parou de escutar: B fecha a tela
	await _botao(JOY_BUTTON_B)
	certo.append(not t.visible)
	_fechar()
	return _certo(certo)

func test_no_celular_nao_aparece() -> bool:
	Toque.usando = true
	var o := TelaOpcoes.new()
	var tem := o.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Ver e trocar")
	o.free()
	Toque.usando = false
	return not tem
