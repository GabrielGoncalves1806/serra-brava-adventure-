extends RefCounted
# Trocar tecla: nada fica sem função, nada fica repetido, e o jogo inteiro obedece (tarefa L75).

var p: Principal

func _tecla(k: Key, apertou := true, letra := 0) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.unicode = letra
	e.pressed = apertou
	return e

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _aperta(k: Key, letra := 0) -> void:
	for apertou: bool in [true, false]:
		Input.parse_input_event(_tecla(k, apertou, letra))
		await _quadros(2)

func _botao(b: JoyButton, apertou: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = apertou
	Input.parse_input_event(e)
	await _quadros(2)

func _gatilho(eixo: JoyAxis, quanto: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = eixo
	e.axis_value = quanto
	Input.parse_input_event(e)
	await _quadros(2)

func _limpar() -> void:
	Teclas.voltar_ao_padrao()
	Teclas.voltar_ao_padrao(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	Jogo.fauna.set_physics_process(false)

func _fechar() -> void:
	Controle.usando = false
	p.free()
	_limpar()

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

# Cada ação com a sua, sem repetir. Só defender pode não ter tecla própria: usa a de colocar.
func _inteiro() -> bool:
	for controle: bool in [false, true]:
		var usadas := {}
		for acao: String in Teclas.todas(controle):
			var c := Teclas.da(acao, controle)
			if c == Teclas.NENHUMA and acao != "defender" or c != Teclas.NENHUMA and usadas.has(c):
				print("   sem função ou repetida: ", acao, " ", c)
				return false
			usadas[c] = true
	return true

func test_o_padrao_e_o_de_sempre() -> bool:
	_limpar()
	var certo := [_inteiro(), Teclas.da("rolar") == KEY_C, Teclas.da("mapa") == KEY_M, Teclas.da("jornada") == KEY_J, Teclas.da("girar_peca") == KEY_R,
		Teclas.da("barra_6") == KEY_6 and Teclas.da("barra_7") == KEY_7 and Teclas.da("barra_8") == KEY_8, Teclas.da("quebrar") == -MOUSE_BUTTON_LEFT, Teclas.da("rolar", true) == JOY_BUTTON_X, Teclas.da("defender") == Teclas.NENHUMA]
	for acao: String in Teclas.todas():
		if acao != "defender":
			certo.append(InputMap.has_action(acao) and Teclas.da(acao) != Teclas.NENHUMA)
	return _certo(certo)

func test_troca_simples_e_volta() -> bool:
	_limpar()
	var aviso := Teclas.trocar("rolar", KEY_F)
	var certo := [aviso != "", InputMap.event_is_action(_tecla(KEY_F), "rolar"), not InputMap.event_is_action(_tecla(KEY_C), "rolar"), _inteiro()]
	Teclas.trocar("rolar", -MOUSE_BUTTON_XBUTTON1)
	var lado := InputEventMouseButton.new()
	lado.button_index = MOUSE_BUTTON_XBUTTON1
	lado.pressed = true
	certo.append_array([InputMap.event_is_action(lado, "rolar"), not InputMap.event_is_action(_tecla(KEY_F), "rolar")])
	Teclas.voltar_ao_padrao()
	certo.append_array([InputMap.event_is_action(_tecla(KEY_C), "rolar"), not InputMap.event_is_action(lado, "rolar"), _inteiro()])
	_limpar()
	return _certo(certo)

func test_ja_usada_troca_as_duas_e_avisa() -> bool:
	_limpar()
	var aviso := Teclas.trocar("rolar", KEY_E)
	var certo := [Teclas.da("rolar") == KEY_E, Teclas.da("interagir") == KEY_C, aviso.contains("C"), aviso.contains(Teclas.NOMES["interagir"]), _inteiro()]
	_limpar()
	return _certo(certo)

func test_o_que_nao_pode() -> bool:
	_limpar()
	var certo := []
	for caso: Array in [["rolar", KEY_ESCAPE], ["rolar", KEY_META], ["rolar", KEY_CAPSLOCK], ["rolar", -MOUSE_BUTTON_WHEEL_UP], ["rolar", 0],
			["inventario", -MOUSE_BUTTON_LEFT], ["mapa", -MOUSE_BUTTON_RIGHT],
			["quebrar", KEY_TAB],    # o clique iria pra mochila
			["defender", KEY_E]]:    # interagir ficaria sem nada
		var antes := Teclas.da(caso[0])
		var aviso := Teclas.trocar(caso[0], caso[1])
		certo.append(aviso != "" and Teclas.da(caso[0]) == antes)
	certo.append(_inteiro())
	Teclas.trocar("defender", KEY_F)
	certo.append(Teclas.da("defender") == KEY_F and _inteiro())
	Teclas.trocar("rolar", KEY_F)
	certo.append(Teclas.da("defender") == KEY_C and Teclas.da("rolar") == KEY_F)
	_limpar()
	return _certo(certo)

func test_mil_trocas_e_nada_se_perde() -> bool:
	_limpar()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	var teclas := [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_SPACE, KEY_SHIFT, -1, -2, -3, -4, -5, -8, -9, 0]
	for k in range(KEY_A, KEY_Z + 1):
		teclas.append(k)
	var certo := true
	for i in 1000:
		var controle := i % 3 == 0
		var acoes := Teclas.todas(controle)
		Teclas.trocar(acoes[sorte.randi() % acoes.size()], sorte.randi_range(0, 16) if controle else teclas[sorte.randi() % teclas.size()], controle)
		certo = certo and _inteiro()
	for acao: String in ["inventario", "interagir", "mapa", "jornada"]:
		certo = certo and Teclas.da(acao) not in [-1, -2]
	_limpar()
	return certo

# Apertar W pra virar a tecla de rolar não pode deixar o boneco andando sozinho.
func test_a_tecla_apertada_na_troca_nao_fica_presa() -> bool:
	_limpar()
	Input.parse_input_event(_tecla(KEY_W))
	await _quadros(2)
	var andava := Input.is_action_pressed("mover_frente")
	Teclas.trocar("rolar", KEY_W)
	Input.parse_input_event(_tecla(KEY_W, false))
	await _quadros(2)
	var certo := [andava, not Input.is_action_pressed("mover_frente"), not Input.is_action_pressed("rolar")]
	_limpar()
	return _certo(certo)

func test_guarda_e_reabre() -> bool:
	_limpar()
	Opcoes.mudar("campo_visao", 77.0)
	Teclas.trocar("rolar", KEY_E)
	Teclas.trocar("largar", JOY_BUTTON_X, true)
	Opcoes.guardar()
	Teclas.voltar_ao_padrao()
	Teclas.voltar_ao_padrao(true)
	Opcoes.carregar()
	var certo := [Teclas.da("rolar") == KEY_E, Teclas.da("interagir") == KEY_C, Teclas.da("largar", true) == JOY_BUTTON_X,
		Teclas.da("rolar", true) == JOY_BUTTON_B, InputMap.event_is_action(_tecla(KEY_E), "rolar"), Opcoes.pegar("campo_visao") == 77.0]
	Opcoes.mudar("campo_visao", 60.0)
	_limpar()
	return _certo(certo)

func test_opcao_antiga_e_opcao_estragada() -> bool:
	_limpar()
	var c := ConfigFile.new()
	c.set_value("opcoes", "geral", 0.3)
	c.set_value("opcoes", "botoes", {"split": {"pular": [0.5, 0.5, 1.0]}})
	c.save(Opcoes.arquivo)
	Opcoes.carregar()
	var certo := [Teclas.da("rolar") == KEY_C, _inteiro(), Opcoes.pegar("geral") == 0.3, Opcoes.pegar("botoes") == {"split": {"pular": [0.5, 0.5, 1.0]}}]
	c.set_value("opcoes", "teclas", {"rolar": KEY_ESCAPE, "mapa": "x", "jornada": KEY_W, "largar": KEY_W, "nada": 5, "inventario": -MOUSE_BUTTON_LEFT, 7: 7})
	c.set_value("opcoes", "botoes_do_controle", {"rolar": JOY_BUTTON_START, "largar": 999, "mapa": JOY_BUTTON_A})
	c.save(Opcoes.arquivo)
	Opcoes.carregar()
	certo.append_array([_inteiro(), Teclas.da("rolar") == KEY_C, Teclas.da("inventario") == KEY_TAB, Teclas.da("rolar", true) == JOY_BUTTON_X])
	Opcoes.mudar("geral", 0.8)
	Opcoes.mudar("botoes", {})
	_limpar()
	Opcoes.carregar()
	return _certo(certo)

func test_as_telas_obedecem() -> bool:
	_limpar()
	await _abrir()
	for par: Array in [["mapa", KEY_N], ["jornada", KEY_K], ["inventario", KEY_I], ["girar_peca", KEY_G], ["barra_3", KEY_P]]:
		Teclas.trocar(par[0], par[1])
	var certo := []
	await _aperta(KEY_M)
	certo.append(not p.tela_mapa.visible)
	await _aperta(KEY_N)
	certo.append(p.tela_mapa.visible)
	await _aperta(KEY_N)
	certo.append(not p.tela_mapa.visible)
	await _aperta(KEY_K)
	certo.append(p.mochila.visible and p.mochila.abas.current_tab == Jornada.ABA)
	await _aperta(KEY_K)
	certo.append(not p.mochila.visible)
	var giro: int = Jogo.construcao.giro
	await _aperta(KEY_R)
	certo.append(Jogo.construcao.giro == giro)
	await _aperta(KEY_G)
	certo.append(Jogo.construcao.giro != giro)
	await _aperta(KEY_3)
	certo.append(p.jogador.selecionado == 0)
	await _aperta(KEY_P)
	certo.append(p.jogador.selecionado == 2)
	await _aperta(KEY_I)
	certo.append(p.mochila.visible)
	p.mochila.abas.current_tab = 1
	p.mochila.busca.grab_focus()
	for letra: Array in [[KEY_I, "i"], [KEY_K, "k"], [KEY_N, "n"]]:
		await _aperta(letra[0], letra[1].unicode_at(0))
	certo.append(p.mochila.visible and p.mochila.busca.text == "ikn" and not p.tela_mapa.visible)
	p.mochila.busca.release_focus()
	await _aperta(KEY_I)
	certo.append(not p.mochila.visible)
	_fechar()
	return _certo(certo)

func test_o_controle_obedece_com_tecla_e_botao_trocados() -> bool:
	_limpar()
	await _abrir()
	Teclas.trocar("rolar", KEY_F)
	Teclas.trocar("inventario", KEY_I)
	var certo := []
	await _botao(JOY_BUTTON_X, true)
	certo.append(Input.is_action_pressed("rolar"))
	await _botao(JOY_BUTTON_X, false)
	certo.append(not Input.is_action_pressed("rolar"))
	await _botao(JOY_BUTTON_Y, true)
	await _botao(JOY_BUTTON_Y, false)
	certo.append(p.mochila.visible)
	await _botao(JOY_BUTTON_B, true)
	await _botao(JOY_BUTTON_B, false)
	certo.append(not p.mochila.visible)
	# rolar no gatilho direito, bater no X
	Teclas.trocar("rolar", Teclas.RT, true)
	certo.append(Teclas.da("quebrar", true) == JOY_BUTTON_X)
	await _gatilho(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	certo.append(Input.is_action_pressed("rolar") and not Input.is_action_pressed("quebrar"))
	await _gatilho(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	certo.append(not Input.is_action_pressed("rolar"))
	await _botao(JOY_BUTTON_X, true)
	certo.append(Input.is_action_pressed("quebrar") and not Input.is_action_pressed("rolar"))
	await _botao(JOY_BUTTON_X, false)
	certo.append(not Input.is_action_pressed("quebrar"))
	# com a mochila no A, dentro das telas o A continua sendo o clique
	Teclas.trocar("inventario", JOY_BUTTON_A, true)
	await _botao(JOY_BUTTON_A, true)
	await _botao(JOY_BUTTON_A, false)
	certo.append(p.mochila.visible)
	await _botao(JOY_BUTTON_A, true)
	await _botao(JOY_BUTTON_A, false)
	certo.append(p.mochila.visible)
	await _botao(JOY_BUTTON_START, true)
	await _botao(JOY_BUTTON_START, false)
	certo.append(not p.mochila.visible)
	_fechar()
	return _certo(certo)
