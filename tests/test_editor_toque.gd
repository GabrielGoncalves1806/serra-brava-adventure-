extends RefCounted
# Editor dos botões do celular (tarefa L8).

const TELAS := [Vector2(1280, 960), Vector2(1280, 720), Vector2(1440, 720), Vector2(1600, 720)]
var p: Principal

func _abrir(modo := 0) -> void:
	Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", modo)
	Opcoes.mudar("botoes", {})
	Jogo.fauna.set_physics_process(false)
	await _quadros(4)

func _fechar() -> void:
	Opcoes.mudar("modo_toque", 0)
	Opcoes.mudar("botoes", {})
	Input.action_release("pular")
	Jogo.pausar(false)
	p.free()
	Toque.usando = false

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _dedo(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _mouse(onde: Vector2, botao: int) -> void:  # 1 aperta, 0 anda, -1 solta
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e: InputEventMouse
	if botao == 0:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = botao == 1
	e.position = tela * onde
	e.global_position = e.position
	Input.parse_input_event(e)
	await _quadros(2)

func _arrasta(de: Vector2, pra: Vector2) -> void:
	await _mouse(de, 1)
	await _mouse(de.lerp(pra, 0.5), 0)
	await _mouse(pra, 0)
	await _mouse(pra, -1)

func test_sem_arrumar_nada_muda() -> bool:
	Opcoes.mudar("botoes", {})
	var certo := []
	var split := LugaresToque.todos(Vector2(1280, 720), 0)
	var touch := LugaresToque.todos(Vector2(1280, 720), 1)
	for caso: Array in [[split, "agir", Vector2(1156, 584), 168], [split, "pular", Vector2(1006, 509), 112], [split, "rolar", Vector2(888, 474), 112],
			[split, "quebrar", Vector2(1121, 419), 112], [split, "girar", Vector2(991, 379), 112], [split, "direcional", Vector2(162, 556), 224],
			[split, "mochila", Vector2(1014, 653), 96], [split, "pausa", Vector2(1200, 56), 80], [split, "camera", Vector2(1108, 56), 80],
			[touch, "pular", Vector2(1156, 584), 112], [touch, "rolar", Vector2(1028, 566), 112], [touch, "girar", Vector2(1156, 449), 112]]:
		var r: Rect2 = caso[0][caso[1]]
		certo.append(r.get_center().is_equal_approx(caso[2]) and is_equal_approx(r.size.x, caso[3]))
	certo.append_array([not touch.has("agir"), not touch.has("quebrar")])
	for modo in 2:
		for tela: Vector2 in TELAS:
			for nome: String in LugaresToque.todos(tela, modo):
				if LugaresToque.bate(nome, tela, modo):
					print("modo ", modo, " ", tela, ": ", nome, " já nasce em cima de alguma coisa")
					certo.append(false)
	return _certo(certo)

func test_o_dedo_acha_o_botao_no_lugar_novo_e_so_naquele_modo() -> bool:
	await _abrir()
	var t := p.toque
	var velho := t.centro("pular")
	LugaresToque.arrumar(0, "pular", Vector2(-300, -160), 1.2)
	t._ajeitar()
	await _quadros(2)
	var novo := t.centro("pular")
	await _dedo(novo, true)
	var no_novo := Input.is_action_pressed("pular")
	await _dedo(novo, false)
	await _dedo(velho, true)
	var no_velho := Input.is_action_pressed("pular")
	await _dedo(velho, false)
	var tela := Vector2(1280, 720)
	var no_touch: Vector2 = LugaresToque.todos(tela, 1)["pular"].get_center()
	_fechar()
	return _certo([novo.is_equal_approx(velho + Vector2(-300, -160)), no_novo, not no_velho, no_touch.is_equal_approx(Vector2(1156, 584))])

func test_nunca_sai_da_tela_e_opcao_estragada_nao_quebra() -> bool:
	var certo := []
	LugaresToque.arrumar(0, "agir", Vector2(5000, 5000), 1.5)
	LugaresToque.arrumar(0, "direcional", Vector2(-5000, -5000), 9.0)
	for tela: Vector2 in TELAS:
		var l := LugaresToque.todos(tela, 0)
		certo.append(Rect2(Vector2.ZERO, tela).encloses(l["agir"]) and Rect2(Vector2.ZERO, tela).encloses(l["direcional"]))
		certo.append(l["direcional"].size.x <= 224 * 1.5 + 0.1)
	Opcoes.mudar("botoes", {"0:agir": "x", "0:pular": [1], "0:rolar": [NAN, 0.0, 1.0], "0:nada": [1.0, 1.0, 1.0], 7: null})
	var l := LugaresToque.todos(Vector2(1280, 720), 0)
	certo.append_array([l["agir"].get_center().is_equal_approx(Vector2(1156, 584)), l["pular"].get_center().is_equal_approx(Vector2(1006, 509)),
		l["rolar"].get_center().is_equal_approx(Vector2(888, 474)), not l.has("nada")])
	Opcoes.mudar("botoes", {})
	return _certo(certo)

func test_guarda_e_le_de_novo() -> bool:
	Opcoes.mudar("botoes", {})
	LugaresToque.arrumar(1, "rolar", Vector2(-40, -30), 0.8)
	Opcoes.guardar()
	Opcoes.mudar("botoes", {})
	Opcoes.carregar()
	var r: Rect2 = LugaresToque.todos(Vector2(1280, 720), 1)["rolar"]
	Opcoes.mudar("botoes", {})
	Opcoes.guardar()
	return _certo([r.get_center().is_equal_approx(Vector2(988, 536)), is_equal_approx(r.size.x, 112 * 0.8)])

func test_editor_arrasta_muda_tamanho_e_desfaz() -> bool:
	await _abrir()
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	await _quadros(3)
	p.pausa.opcoes.arrumar.emit()
	await _quadros(4)
	var e: EditorToque = p.pausa.editor
	var certo := [e != null, not p.pausa.visible, Jogo.pausado]
	var antes := e.lugar("rolar").get_center()
	await _arrasta(antes, antes + Vector2(-90, -120))
	certo.append(e.lugar("rolar").get_center().distance_to(antes + Vector2(-90, -120)) < 2.0)
	var pular := e.lugar("pular").get_center()
	await _arrasta(pular, e.lugar("agir").get_center() + Vector2(10, 0))  # em cima do outro: volta
	certo.append(e.lugar("pular").get_center().distance_to(pular) < 2.0)
	var tamanho := e.lugar("pular").size.x
	e.maior()
	certo.append(e.lugar("pular").size.x > tamanho)
	e.menor()
	e.menor()
	certo.append(e.lugar("pular").size.x < tamanho)
	e.fechar()
	await _quadros(4)
	certo.append_array([p.pausa.visible, p.pausa.opcoes.visible, p.pausa.editor == null])
	p.pausa.opcoes.fechar()
	p.pausa.alternar()
	await _quadros(4)
	var no_jogo := p.toque.centro("rolar")
	certo.append(no_jogo.distance_to(antes + Vector2(-90, -120)) < 2.0)
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	p.pausa.opcoes.arrumar.emit()
	await _quadros(4)
	p.pausa.editor.padrao()
	p.pausa.editor.fechar()
	certo.append(Opcoes.pegar("botoes").is_empty())
	Opcoes.guardar()
	_fechar()
	return _certo(certo)
