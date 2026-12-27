extends RefCounted
# Resolução, sombra e distância separadas, com a Qualidade continuando a ser o jeito fácil (tarefa Z4).

const MEXIDAS := ["resolucao", "sombra_do_sol", "sombra_das_tochas", "distancia"]

var p: Principal

func _raiz() -> Window:
	return (Engine.get_main_loop() as SceneTree).root

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func _limpar() -> void:
	Qualidade.escolher(-1)
	TelaOpcoes.ultima = TelaOpcoes.SOM
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))

func _abrir(toque := false) -> void:
	Toque.usando = toque
	Controle.usando = false
	p = load("res://scenes/principal.tscn").instantiate()
	_raiz().add_child(p)
	await _quadros(2)
	Jogo.fauna.set_physics_process(false)
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	p.pausa.opcoes.mostrar(TelaOpcoes.VIDEO)
	await _quadros(3)

func _fechar() -> void:
	Jogo.pausar(false)
	p.free()
	Toque.usando = false
	Controle.usando = false
	_raiz().content_scale_factor = 1.0
	_limpar()

func _botao(de: Node, texto: String) -> Button:
	for b: Button in de.find_children("*", "Button", true, false):
		if b.text == texto and b.is_visible_in_tree():
			return b
	return null

func _visto(de: Node, texto: String) -> bool:
	return de.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == texto and l.is_visible_in_tree())

func test_vem_seguindo_o_nivel_e_quem_ja_tinha_nivel_guardado_nao_muda() -> bool:
	_limpar()
	var certo := []
	for chave: String in MEXIDAS:
		certo.append(float(Opcoes.PADRAO[chave]) == -1.0)
	var c := ConfigFile.new()
	c.set_value("opcoes", "qualidade", Qualidade.MEDIA)
	c.save(Opcoes.arquivo)
	Opcoes._valores.clear()
	certo.append_array([Qualidade.nivel() == Qualidade.MEDIA, not Qualidade.personalizada()])
	for chave: String in ["escala", "vista", "miudo", "fundo", "relva", "mato", "sombra", "tocha", "pintura_leve"]:
		certo.append(Qualidade.agora()[chave] == Qualidade.NIVEIS[Qualidade.MEDIA][chave])
	_limpar()
	return _certo(certo)

# O padrão das tochas (D188): todas na Alta, só a mais perto na Média, nenhuma na Leve.
func test_o_nivel_poe_as_quatro_no_lugar() -> bool:
	_limpar()
	var certo := []
	for par: Array in [[Qualidade.LEVE, 0.6, 0, 68.0], [Qualidade.MEDIA, 0.8, 1, 110.0], [Qualidade.ALTA, 1.0, 2, INF]]:
		Qualidade.escolher(par[0])
		certo.append_array([Qualidade.resolucao() == par[1], Qualidade.sombra_do_sol(), Qualidade.tochas() == par[2],
			Qualidade.distancia() == par[0], Qualidade.agora()["vista"] == par[3], Qualidade.agora()["tocha"] == par[2]])
	_limpar()
	return _certo(certo)

func test_mexer_numa_personaliza_e_o_nivel_desfaz() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.ALTA)
	Qualidade.mexer("resolucao", 0.7)
	var q := Qualidade.agora()
	var certo := [Qualidade.personalizada(), q["escala"] == 0.7, q["vista"] == INF, q["sombra"] == 70.0, q["tocha"] == Fogo.Sombras.TODAS, not q["pintura_leve"]]
	Qualidade.mexer("resolucao", 1.0)  # voltou pro que o nível pede: não é mais mexida
	certo.append(not Qualidade.personalizada())
	Qualidade.mexer("sombra_do_sol", 0)
	Qualidade.mexer("sombra_das_tochas", 1)
	Qualidade.mexer("distancia", Qualidade.LEVE)
	q = Qualidade.agora()
	certo.append_array([Qualidade.personalizada(), q["sombra_so_embaixo"], q["tocha"] == Fogo.Sombras.PERTO, q["vista"] == 68.0, q["relva"] == 24.0, q["mato"] == 0.6, q["escala"] == 1.0])
	Qualidade.escolher(Qualidade.ALTA)
	certo.append_array([not Qualidade.personalizada(), Qualidade.agora()["sombra"] == 70.0, Qualidade.agora()["vista"] == INF])
	_limpar()
	return _certo(certo)

func test_fica_guardado_e_valor_estranho_nao_quebra() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.MEDIA)
	Qualidade.mexer("distancia", Qualidade.ALTA)
	Opcoes.guardar()
	Opcoes._valores.clear()
	var certo := [Qualidade.distancia() == Qualidade.ALTA, Qualidade.personalizada()]
	Opcoes.mudar("resolucao", 9.0)
	Opcoes.mudar("sombra_das_tochas", 7)
	Opcoes.mudar("distancia", 12)
	certo.append_array([Qualidade.resolucao() == 1.0, Qualidade.tochas() == 2, Qualidade.distancia() == Qualidade.ALTA])
	_limpar()
	return _certo(certo)

func test_vale_na_hora_na_partida() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.ALTA)
	await _abrir()
	var certo := [_raiz().scaling_3d_scale == 1.0, p._sol.shadow_enabled, Fogo.sombra == Fogo.Sombras.TODAS]
	for par: Array in [["resolucao", 0.5], ["sombra_do_sol", 0], ["sombra_das_tochas", 0], ["distancia", Qualidade.LEVE]]:
		Qualidade.mexer(par[0], par[1])
		Eventos.qualidade_mudou.emit()
	await _quadros(3)
	certo.append_array([is_equal_approx(_raiz().scaling_3d_scale, 0.5), not p._sol.shadow_enabled, Fogo.sombra == Fogo.Sombras.SEM, p.jogador.camera_rig.camera.far == 74.0])
	Qualidade.escolher(Qualidade.ALTA)
	Eventos.qualidade_mudou.emit()
	await _quadros(3)
	certo.append_array([_raiz().scaling_3d_scale == 1.0, p._sol.shadow_enabled, Fogo.sombra == Fogo.Sombras.TODAS, p.jogador.camera_rig.camera.far == CameraRig.LONGE])
	_fechar()
	return _certo(certo)

# Caverna rasa só é escura por causa da sombra do sol: desligada, ela volta enquanto houver rocha em cima de quem joga.
func test_sem_sombra_do_sol_a_caverna_continua_escura() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.ALTA)
	await _abrir()
	p.pausa.opcoes.fechar()
	p.pausa.alternar()
	Qualidade.mexer("sombra_do_sol", 0)
	Eventos.qualidade_mudou.emit()
	await _quadros(3)
	var j := p.jogador
	var fora := j.corpo.position
	var certo := [not p._sol.shadow_enabled]
	var dentro := Vector3.INF
	for c: Vector3i in Terreno.da(Jogo.semente).cavernas.pisos:
		var o := Vector3(c) + Vector3(0.5, 0.1, 0.5)
		if Jogo.mundo.fundo(o + Vector3.UP) > 2.0:
			dentro = o
			break
	certo.append(dentro != Vector3.INF)
	j._pular_pra(dentro)
	await _quadros(5)
	certo.append(p._sol.shadow_enabled)
	p.pausa.alternar()  # ligando e desligando no menu, lá embaixo, com o jogo parado
	Qualidade.mexer("sombra_do_sol", 1)
	Eventos.qualidade_mudou.emit()
	Qualidade.mexer("sombra_do_sol", 0)
	Eventos.qualidade_mudou.emit()
	certo.append(p._sol.shadow_enabled)
	p.pausa.alternar()
	j._pular_pra(fora)
	await _quadros(5)
	certo.append(not p._sol.shadow_enabled)
	_fechar()
	return _certo(certo)

func test_avancado_abre_a_parte_e_volta() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.ALTA)
	await _abrir()
	var o := p.pausa.opcoes
	var certo := [not _visto(o, "Resolução"), _botao(o, "Alta") != null]
	_botao(o, "Avançado").pressed.emit()
	await _quadros(2)
	for nome: String in ["Resolução", "Sombra do sol", "Sombra das tochas", "Distância"]:
		certo.append(_visto(o, nome))
	certo.append(not _visto(o, "Qualidade"))
	_botao(o, "Todas").pressed.emit()  # dá a volta: nenhuma, só a mais perto, todas
	certo.append_array([Qualidade.tochas() == 0, _botao(o, "Nenhuma") != null])
	_botao(o, "Longe").pressed.emit()
	certo.append_array([Qualidade.distancia() == Qualidade.LEVE, _botao(o, "Perto") != null])
	for apertou: bool in [true, false]:  # RB não troca de aba por baixo
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_RIGHT_SHOULDER
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)
	certo.append(o.atual == TelaOpcoes.VIDEO)
	o.fechar()  # Esc e B: volta pra aba, não sai das opções
	await _quadros(2)
	certo.append_array([o.visible, _visto(o, "Qualidade"), not _visto(o, "Resolução"), _botao(o, "Personalizada") != null])
	_botao(o, "Personalizada").pressed.emit()  # primeiro volta ao nível em que estava
	certo.append_array([_botao(o, "Alta") != null, not Qualidade.personalizada(), Qualidade.tochas() == 2])
	_botao(o, "Alta").pressed.emit()
	certo.append_array([_botao(o, "Leve") != null, Qualidade.tochas() == 0])
	_botao(o, "Avançado").pressed.emit()
	await _quadros(2)
	certo.append_array([_botao(o, "Nenhuma") != null, _botao(o, "Perto") != null])  # abre mostrando o de agora
	_botao(o, "Voltar").pressed.emit()
	await _quadros(2)
	certo.append_array([o.visible, _visto(o, "Qualidade")])
	o.fechar()
	certo.append(not o.visible)
	_fechar()
	return _certo(certo)

func _dedo(no: Control) -> void:
	var tela: Transform2D = _raiz().get_final_transform()
	for encosta: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = tela * no.get_global_rect().get_center()
		e.pressed = encosta
		Input.parse_input_event(e)
		await _quadros(2)

func test_avancado_vai_e_volta_no_dedo_e_no_controle() -> bool:
	_limpar()
	Qualidade.escolher(Qualidade.ALTA)
	Input.emulate_touch_from_mouse = true
	await _abrir(true)
	var o := p.pausa.opcoes
	await _dedo(_botao(o, "Avançado"))
	var certo := [_visto(o, "Resolução")]
	await _dedo(_botao(o, "Longe"))
	certo.append(Qualidade.distancia() == Qualidade.LEVE)
	await _dedo(_botao(o, "Voltar"))
	certo.append_array([o.visible, _visto(o, "Qualidade"), not _visto(o, "Resolução")])
	_botao(o, "Avançado").pressed.emit()
	await _quadros(2)
	for apertou: bool in [true, false]:  # o B do controle volta um passo
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_B
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)
	certo.append_array([o.visible, _visto(o, "Qualidade"), p.pausa.visible])
	_fechar()
	Input.emulate_touch_from_mouse = false
	return _certo(certo)

# No celular, na pausa e no menu, a parte avançada cabe inteira na tela.
func test_cabe_no_celular() -> bool:
	var certo := []
	var janela: Vector2i = _raiz().size
	_raiz().size = Vector2i(1280, 720)
	for no_menu: bool in [false, true]:
		_limpar()
		var menu: Menu
		var o: TelaOpcoes
		if no_menu:
			Toque.usando = true
			menu = load("res://scenes/menu.tscn").instantiate()
			_raiz().add_child(menu)
			menu._mostrar(menu.opcoes)
			o = menu.opcoes
			o.mostrar(TelaOpcoes.VIDEO)
		else:
			await _abrir(true)
			o = p.pausa.opcoes
		await _quadros(3)
		_botao(o, "Avançado").pressed.emit()
		await _quadros(4)
		var tela := _raiz().get_visible_rect()
		if not tela.encloses(o.get_global_rect()) or _botao(o, "Voltar") == null:
			print("   menu=", no_menu, ": ", o.get_global_rect(), " na tela ", tela)
			certo.append(false)
		if no_menu:
			menu.free()
			Toque.usando = false
		else:
			_fechar()
	_raiz().size = janela
	_limpar()
	return _certo(certo)
