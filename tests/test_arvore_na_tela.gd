extends RefCounted
# A tela da árvore de caminhos (tarefa L83), com mouse, controle e dedo de mentira.

var p: Principal
var a: Arvore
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
	a = p.mochila._jornada.arvore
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
	return a.get_global_transform_with_canvas() * a.na_tela(Arvore.lugar(Caminhos.no(id)))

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

func test_abre_no_de_agora_e_se_escolhe_com_o_mouse() -> bool:
	await _abrir()
	p.mochila.abrir()
	p.mochila.abas.current_tab = Jornada.ABA
	await _quadros(3)
	var ficha := p.mochila._jornada.ficha
	var certo := [a.is_visible_in_tree(), ficha.visible and ficha.id == "cobre", ficha.seguir.disabled]
	var meio := a.get_global_rect()
	certo.append(meio.has_point(_onde("cobre")) and _onde("cobre").x < ficha.get_global_rect().position.x)  # e não atrás da ficha
	a.ir_pra("lobo")
	await _mouse(_onde("lobo"))
	certo.append(ficha.id == "lobo" and not ficha.seguir.disabled and ficha.seguir.visible)
	ficha.seguir.pressed.emit()
	certo.append(Jogo.progressao.seguindo() == "lobo" and Jogo.progressao.atual()["id"] == "lobo" and ficha.seguir.text == "Deixar de seguir")
	ficha.seguir.pressed.emit()
	certo.append(Jogo.progressao.seguindo() == "" and Jogo.progressao.atual()["id"] == "cobre")
	a.ir_pra("espada_cobre")
	await _mouse(_onde("espada_cobre"))  # fechado: diz o que falta, e não se segue
	certo.append(ficha.id == "espada_cobre" and not ficha.seguir.visible)
	certo.append(ficha.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Cobre") and not ficha.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("Espada")))
	a.ir_pra("fogo")
	await _mouse(_onde("fogo") + Vector2(-60, 60))
	certo.append(not ficha.visible)
	_fechar()
	return _certo(certo)

func test_roda_aproxima_e_o_centro_nao_foge() -> bool:
	await _abrir()
	p.mochila.abrir()
	p.mochila.abas.current_tab = Jornada.ABA
	await _quadros(2)
	var antes := a.zoom
	await _mouse(_onde("pedra"), MOUSE_BUTTON_WHEEL_UP)
	var certo := [a.zoom > antes]
	for k in 20:
		a.aproximar(0.7)
	certo.append(a.zoom <= Arvore.LONGE and a.zoom > 0.3)
	p.mochila._jornada._mostrar("")
	a.aproximar(1.0)
	var tudo := Arvore.a_vista().all(func(n: Dictionary) -> bool: return Rect2(Vector2.ZERO, a.size).has_point(a.na_tela(Arvore.lugar(n))))
	certo.append(tudo)  # de longe, cabe inteira
	a.zoom = 1.0
	a._andar(Vector2(99999, -99999))
	var ainda := Arvore.a_vista().any(func(n: Dictionary) -> bool: return Rect2(Vector2.ZERO, a.size).has_point(a.na_tela(Arvore.lugar(n))))
	certo.append(ainda)  # arrastar até o fim não deixa a tela vazia
	_fechar()
	return _certo(certo)

func test_no_dedo_toca_arrasta_e_pinca() -> bool:
	await _abrir(true)
	p.mochila.abrir()
	p.mochila.abas.current_tab = Jornada.ABA
	await _quadros(4)
	var ficha := p.mochila._jornada.ficha
	a.ir_pra("lobo")
	await _quadros(1)
	var onde := _onde("lobo")
	await _dedo(onde, true)
	await _dedo(onde, false)
	var certo := [ficha.id == "lobo"]
	var antes := a.centro
	await _dedo(onde, true)
	await _arrasta(onde, Vector2(120, 0))
	await _dedo(onde + Vector2(120, 0), false)
	certo.append(a.centro.x < antes.x - 0.4 and ficha.id == "lobo")  # arrastou, não tocou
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
	a.ir_pra("lanca")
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
				if ficha.get_combined_minimum_size().x > FichaDoNo.largura() + 1.0 or ficha.get_global_rect().end.y > a.get_global_rect().end.y + 1.0:
					ruins.append([n["id"], feito, dedo, ficha.get_combined_minimum_size()])
		_fechar()
		await _quadros(1)
	return _certo([ruins.is_empty()], ruins)
