extends RefCounted
# A tela do mapa e os marcadores (tarefa L16).

var p: Principal
var j: Jogador
var t: TelaMapa

func _abrir(toque := false) -> void:
	Toque.usando = toque
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("botoes", {})
	j = p.jogador
	t = p.tela_mapa
	Jogo.fauna.set_physics_process(false)
	await _quadros(4)

func _fechar() -> void:
	Jogo.pausar(false)
	p.free()
	Toque.usando = false
	Controle.usando = false

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _tecla(k: Key) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apertou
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

func _clica(onde: Vector2) -> void:
	await _mouse(onde, 1)
	await _mouse(onde, -1)

func _dedo(qual: int, onde: Vector2, como: int) -> void:  # 1 encosta, 0 arrasta, -1 solta
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e: InputEvent
	if como == 0:
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = como == 1
	e.index = qual
	e.position = tela * onde
	Input.parse_input_event(e)
	await _quadros(2)

# Onde um lugar do mundo está na tela.
func _na_tela(x: float, z: float) -> Vector2:
	return t.desenho.get_global_transform_with_canvas() * t.desenho.na_tela(Vector2(x, z))

func _botao(texto: String, onde: Node = null) -> Button:
	var achados := (onde if onde != null else t).find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == texto)
	return achados[0] if not achados.is_empty() else null

func test_abre_e_fecha_de_todo_jeito() -> bool:
	await _abrir()
	var certo := []
	for fecha: Key in [KEY_M, KEY_ESCAPE]:
		await _tecla(KEY_M)
		certo.append(t.visible and Jogo.pausado)
		await _tecla(fecha)
		certo.append(not t.visible and not Jogo.pausado and not p.pausa.visible)
	await _tecla(KEY_TAB)
	await _tecla(KEY_M)  # com a mochila aberta, M não faz nada
	certo.append(not t.visible and p.mochila.visible)
	_botao("Mapa", p.mochila).pressed.emit()
	await _quadros(2)
	certo.append(t.visible and not p.mochila.visible and Jogo.pausado)
	_botao("Fechar").pressed.emit()
	await _quadros(2)
	certo.append(not t.visible and not Jogo.pausado)
	_fechar()
	return _certo(certo)

func test_controle_abre_e_fecha() -> bool:
	await _abrir()
	var certo := []
	for espera: bool in [true, false]:
		for apertou: bool in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_DPAD_LEFT if espera else JOY_BUTTON_B
			e.pressed = apertou
			Input.parse_input_event(e)
			await _quadros(3)
		certo.append(t.visible == espera)
	j.camera_rig.usar(CameraRig.Modo.CIMA)  # lá o direcional gira a câmera
	for apertou: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_DPAD_LEFT
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(3)
	certo.append(not t.visible)
	_fechar()
	return _certo(certo)

func test_dedo_no_minimapa_abre() -> bool:
	await _abrir(true)
	await _dedo(0, p.toque.centro("mapa"), 1)
	await _dedo(0, p.toque.centro("mapa"), -1)
	await _quadros(3)
	var certo := [t.visible, Jogo.pausado]
	t.fechar()
	_fechar()
	return _certo(certo)

func test_clicar_cria_e_arrastar_nao() -> bool:
	await _abrir()
	await _tecla(KEY_M)
	await _quadros(3)
	var aqui := Vector2(j.corpo.position.x, j.corpo.position.z)
	var certo := [t.desenho.centro.distance_to(aqui) < 1.0]
	var de := _na_tela(aqui.x - 10, aqui.y + 5)
	await _mouse(de, 1)
	await _mouse(de + Vector2(40, 0), 0)
	await _mouse(de + Vector2(80, 0), 0)
	await _mouse(de + Vector2(80, 0), -1)
	certo.append(not t.ficha.visible and t.desenho.centro.x < aqui.x - 5.0)
	t.ir_pra_mim()
	await _quadros(2)
	certo.append(t.desenho.centro.distance_to(aqui) < 1.0)
	await _clica(_na_tela(aqui.x - 10, aqui.y + 5))
	certo.append(t.ficha.visible and Jogo.mapa.marcadores.is_empty())  # só vale depois do Guardar
	_botao("Caverna").pressed.emit()
	_botao("Guardar").pressed.emit()
	await _quadros(2)
	certo.append(Jogo.mapa.marcadores.size() == 1 and not t.ficha.visible)
	var m: Dictionary = Jogo.mapa.marcadores[0]
	certo.append(m["nome"] == "Caverna" and Vector2(m["lugar"].x, m["lugar"].z).distance_to(aqui + Vector2(-10, 5)) < 1.5)
	certo.append(m["lugar"].y == Jogo.mundo.altura(floori(m["lugar"].x), floori(m["lugar"].z)))
	_fechar()
	return _certo(certo)

func test_ficha_muda_esconde_e_apaga() -> bool:
	await _abrir()
	var aqui := j.corpo.position
	Jogo.mapa.criar(j, aqui + Vector3(-15, 0, 0), "Casa", 0)
	Jogo.mapa.criar(j, aqui + Vector3(-15, 0, 20), "Lago", 1)
	t.abrir()
	await _quadros(3)
	await _clica(_na_tela(aqui.x - 15, aqui.z))
	var certo := [t.ficha.visible, t.ficha.nome.text == "Casa"]
	_botao("Horta").pressed.emit()
	certo.append(Jogo.mapa.marcadores[0]["nome"] == "Horta" and Jogo.mapa.marcadores[1]["nome"] == "Lago")
	t.ficha.escolher_cor(4)
	certo.append(Jogo.mapa.marcadores[0]["cor"] == 4)
	t.ficha.a_vista.button_pressed = false
	certo.append(not Jogo.mapa.marcadores[0]["a_vista"])
	await _tecla(KEY_ESCAPE)  # Esc fecha a ficha antes do mapa
	certo.append(t.visible and not t.ficha.visible)
	await _clica(_na_tela(aqui.x - 15, aqui.z))  # escondido, ainda se acha no mapa
	certo.append(t.ficha.visible and t.ficha.nome.text == "Horta" and not t.ficha.a_vista.button_pressed)
	_botao("Apagar").pressed.emit()
	await _quadros(2)
	certo.append(Jogo.mapa.marcadores.size() == 1 and Jogo.mapa.marcadores[0]["nome"] == "Lago" and not t.ficha.visible)
	_fechar()
	return _certo(certo)

# Digitando o nome, M é só uma letra.
func test_digitar_o_nome_nao_fecha_o_mapa() -> bool:
	await _abrir()
	t.abrir()
	await _quadros(2)
	_botao("Marcar aqui").pressed.emit()
	await _quadros(2)
	t.ficha.nome.grab_focus()
	await _tecla(KEY_M)
	var certo := [t.visible, t.ficha.visible]
	t.ficha.nome.text = "   "
	_botao("Guardar").pressed.emit()
	certo.append(Jogo.mapa.marcadores.is_empty() and t.ficha.visible)  # sem nome não guarda
	t.ficha.nome.text = "Minha mina"
	_botao("Guardar").pressed.emit()
	certo.append(Jogo.mapa.marcadores.size() == 1 and Jogo.mapa.marcadores[0]["nome"] == "Minha mina")
	certo.append(Jogo.mapa.marcadores[0]["lugar"].distance_to(j.corpo.position) < 1.0)
	_fechar()
	return _certo(certo)

func test_roda_e_pinca_aproximam_sem_criar() -> bool:
	await _abrir(true)
	t.abrir()
	await _quadros(4)
	var meio := t.desenho.get_global_transform_with_canvas() * (t.desenho.size / 2.0)
	var antes := t.desenho.escala
	await _dedo(0, meio + Vector2(-60, 0), 1)
	await _dedo(1, meio + Vector2(60, 0), 1)
	await _dedo(0, meio + Vector2(-120, 0), 0)
	await _dedo(1, meio + Vector2(120, 0), 0)
	var perto := t.desenho.escala
	await _dedo(1, meio + Vector2(120, 0), -1)
	await _dedo(0, meio + Vector2(-120, 0), -1)
	var certo := [perto > antes * 1.5, not t.ficha.visible]
	for i in 40:
		t.aproximar(0.8)
	certo.append(t.desenho.escala * Mundo.TAM.x <= t.desenho.size.x + 1.0 and t.desenho.escala > 0.4)
	for i in 60:
		t.aproximar(1.25)
	certo.append(t.desenho.escala <= 20.0)
	_fechar()
	return _certo(certo)

func test_tudo_cabe_na_tela() -> bool:
	var certo := []
	for toque: bool in [false, true]:
		await _abrir(toque)
		t.abrir()
		await _quadros(4)
		_botao("Marcar aqui").pressed.emit()
		await _quadros(4)
		var tela := p.get_viewport().get_visible_rect()
		for b: Control in t.find_children("*", "Button", true, false) + [t.ficha]:
			if b.is_visible_in_tree() and not tela.encloses(b.get_global_rect()):
				print("toque=", toque, " fora da tela: ", b, " ", b.get_global_rect())
				certo.append(false)
		certo.append(not t.ficha.get_global_rect().has_point(_na_tela(j.corpo.position.x, j.corpo.position.z)))  # a ficha não tapa o lugar
		t.fechar()
		_fechar()
	return _certo(certo)
