extends RefCounted
# As opções em quatro abas: cada coisa no seu lugar, trocar nos quatro jeitos, lembrar a última e caber na tela (tarefa Z1).

const NOMES := [
	["Volume geral", "Efeitos", "Música"],
	["Qualidade", "Campo de visão", "Quadros por segundo"],
	["Minimapa", "Número do golpe", "Câmera inclina ao rolar"],
	["Sensibilidade", "Inverter Y", "Controles"],
]

var p: Principal

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func _abrir(toque := false) -> void:
	Toque.usando = toque
	Controle.usando = false
	TelaOpcoes.ultima = 0
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	Jogo.fauna.set_physics_process(false)
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	await _quadros(4)

func _fechar() -> void:
	Jogo.pausar(false)
	p.free()
	Toque.usando = false
	Controle.usando = false
	Engine.get_main_loop().root.content_scale_factor = 1.0
	TelaOpcoes.ultima = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))

func _menu() -> Menu:
	var menu: Menu = load("res://scenes/menu.tscn").instantiate()
	Engine.get_main_loop().root.add_child(menu)
	menu._mostrar(menu.opcoes)
	return menu

# Os nomes que a pessoa vê na aba aberta.
func _vistos(o: TelaOpcoes) -> Array:
	var vistos := []
	for l: Label in o.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			vistos.append(l.text)
	return vistos

func _botao_de(o: TelaOpcoes, texto: String) -> Button:
	for b: Button in o.find_children("*", "Button", true, false):
		if b.text == texto:
			return b
	return null

func _controle(b: JoyButton) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

func _tecla(k: Key) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

func test_cada_opcao_na_sua_aba() -> bool:
	await _abrir()
	var o := p.pausa.opcoes
	var certo := [o.abas.get_child_count() > 0, TelaOpcoes.ABAS == ["Som", "Vídeo", "Jogo", "Controles"]]
	for i in 4:
		o.abas.botao(i).pressed.emit()
		await _quadros(2)
		var vistos := _vistos(o)
		for k in 4:
			for nome: String in NOMES[k]:
				if vistos.has(nome) != (k == i):
					print("   aba ", i, ": ", nome, " visto=", vistos.has(nome))
					certo.append(false)
		certo.append(o.atual == i and _botao_de(o, "Voltar").is_visible_in_tree())
		certo.append(_botao_de(o, "Ver e trocar").is_visible_in_tree() == (i == 3))
	_fechar()
	return _certo(certo)

func test_medir_so_na_aba_video_e_dentro_da_partida() -> bool:
	await _abrir()
	var certo := []
	for i in 4:
		p.pausa.opcoes.mostrar(i)
		await _quadros(2)
		certo.append(_botao_de(p.pausa.opcoes, "Medir desempenho (uns 35 s)").is_visible_in_tree() == (i == 1))
	_fechar()
	var menu := _menu()
	menu.opcoes.mostrar(1)
	await _quadros(2)
	certo.append(not _botao_de(menu.opcoes, "Medir desempenho (uns 35 s)").is_visible_in_tree())
	menu.free()
	TelaOpcoes.ultima = 0
	return _certo(certo)

func test_abre_na_ultima_aba_usada() -> bool:
	await _abrir()
	var certo := [p.pausa.opcoes.atual == 0]
	p.pausa.opcoes.abas.botao(2).pressed.emit()
	p.pausa.opcoes.fechar()
	p.pausa._abrir_opcoes()
	await _quadros(2)
	certo.append(p.pausa.opcoes.atual == 2)
	p.pausa.opcoes.fechar()
	Jogo.pausar(false)
	p.free()
	var menu := _menu()
	await _quadros(2)
	certo.append_array([menu.opcoes.atual == 2, _vistos(menu.opcoes).has("Minimapa"), not _vistos(menu.opcoes).has("Música")])
	menu.free()
	TelaOpcoes.ultima = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))
	return _certo(certo)

func test_controle_e_teclado_trocam_de_aba() -> bool:
	await _abrir()
	var o := p.pausa.opcoes
	await _controle(JOY_BUTTON_RIGHT_SHOULDER)
	var certo := [o.atual == 1]
	await _controle(JOY_BUTTON_LEFT_SHOULDER)
	certo.append(o.atual == 0)
	await _controle(JOY_BUTTON_LEFT_SHOULDER)
	certo.append(o.atual == 3)  # dá a volta
	certo.append(o.abas.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text != ""))  # LB e RB na tela
	await _tecla(KEY_3)
	certo.append(o.atual == 2)
	await _tecla(KEY_4)
	_botao_de(o, "Ver e trocar").pressed.emit()
	await _quadros(2)
	await _controle(JOY_BUTTON_RIGHT_SHOULDER)
	await _tecla(KEY_1)
	certo.append_array([o.atual == 3, o.controles.visible])
	o.fechar()
	o.fechar()
	certo.append(not o.visible)
	var antes := p.jogador.selecionado  # fechadas, os botões voltam pro que faziam
	p.pausa.alternar()
	await _controle(JOY_BUTTON_RIGHT_SHOULDER)
	certo.append_array([o.atual == 3, p.jogador.selecionado != antes])
	_fechar()
	return _certo(certo)

func test_o_dedo_troca_de_aba() -> bool:
	Input.emulate_touch_from_mouse = true
	await _abrir(true)
	var o := p.pausa.opcoes
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	for encosta: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = tela * o.abas.botao(1).get_global_rect().get_center()
		e.pressed = encosta
		Input.parse_input_event(e)
		await _quadros(2)
	var certo := [o.atual == 1]
	for i in 4:
		certo.append(o.abas.botao(i).size.y >= Tamanhos.ALVO - 1.0)
	_fechar()
	Input.emulate_touch_from_mouse = false
	return _certo(certo)

# Na pausa e no menu, PC e celular: cabe na tela, o painel não muda de tamanho, e no celular nada rola.
func test_cabe_e_nao_rola() -> bool:
	var certo := []
	var janela: Vector2i = Engine.get_main_loop().root.size
	Engine.get_main_loop().root.size = Vector2i(1280, 720)  # sem janela ela nasce quadrada, e tudo caberia
	for toque: bool in [false, true]:
		for no_menu: bool in [false, true]:
			var menu: Menu
			var o: TelaOpcoes
			if no_menu:
				Toque.usando = toque
				menu = _menu()
				o = menu.opcoes
			else:
				await _abrir(toque)
				o = p.pausa.opcoes
			var tamanhos := []
			for i in 4:
				o.mostrar(i)
				await _quadros(4)
				var tela: Rect2 = Engine.get_main_loop().root.get_visible_rect()
				var cabe := tela.encloses(o.get_global_rect())
				var pede: float = o.grades[i].get_combined_minimum_size().y
				var tem: float = o._rolagem.size.y
				if not cabe or pede > tem + 0.5:
					print("   toque=", toque, " menu=", no_menu, " aba ", i, ": painel ", o.get_global_rect(), " na tela ", tela, ", pede ", pede, " tem ", tem)
					certo.append(false)
				tamanhos.append(o.size)
			if not tamanhos.all(func(t: Vector2) -> bool: return t.is_equal_approx(tamanhos[0])):
				print("   toque=", toque, " menu=", no_menu, " tamanhos ", tamanhos)
				certo.append(false)
			if no_menu:
				menu.free()
				Toque.usando = false
				TelaOpcoes.ultima = 0
			else:
				_fechar()
	Engine.get_main_loop().root.size = janela
	return _certo(certo)
