extends RefCounted
# Dedo na tela (tarefa D1): vários ao mesmo tempo, e nada fica apertado depois que solta ou abre menu.

const ACOES := ["mover_frente", "mover_direita", "correr", "quebrar", "colocar", "pular"]

func _abrir() -> Principal:
	Toque.usando = true
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(3)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Toque.usando = false
	for acao: String in ACOES:
		Input.action_release(acao)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _dedo(qual: int, onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _arrasta(qual: int, de: Vector2, pra: Vector2) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e := InputEventScreenDrag.new()
	e.index = qual
	e.position = tela * pra
	e.relative = tela.basis_xform(pra - de)
	Input.parse_input_event(e)
	await _quadros(2)

func _apertadas() -> Array:
	return ACOES.filter(func(a: String) -> bool: return Input.is_action_pressed(a))

func test_anda_corre_e_bate_ao_mesmo_tempo() -> bool:
	var p := await _abrir()
	var t := p.toque
	p.jogador.inventario.slots[0] = {"id": &"machado1", "n": 1}
	p.jogador.selecionar(0)
	await _quadros(2)
	var c := t.centro("direcional")
	await _dedo(0, c, true)
	var parado := _apertadas()
	await _arrasta(0, c, c + Vector2(0, -60))
	var andando := _apertadas()
	await _arrasta(0, c + Vector2(0, -60), c + Vector2(0, -400))
	var correndo := _apertadas()
	await _dedo(1, t.centro("agir"), true)
	var tudo := _apertadas()
	await _dedo(0, c, false)
	var so_bate := _apertadas()
	await _dedo(1, t.centro("agir"), false)
	var nada := _apertadas()
	_fechar(p)
	var certo := parado == [] and andando == ["mover_frente"] and correndo == ["mover_frente", "correr"] \
		and tudo == ["mover_frente", "correr", "quebrar"] and so_bate == ["quebrar"] and nada == []
	if not certo:
		print([parado, andando, correndo, tudo, so_bate, nada])
	return certo

func test_o_botao_grande_muda_com_o_item() -> bool:
	var p := await _abrir()
	var t := p.toque
	var certo := true
	# item, ação do botão grande, aparece Quebrar?, aparece Girar?
	for caso: Array in [[&"machado1", "quebrar", false, false], [&"terra", "colocar", true, false], [&"bau", "colocar", true, true], [&"fio_cobre", "colocar", true, false], [&"assada", "quebrar", false, false]]:
		p.jogador.inventario.slots[0] = {"id": caso[0], "n": 5}
		p.jogador.selecionar(0)
		p.jogador.camera_rig._pitch = 1.4  # pro céu: aperta sem gastar nada
		await _quadros(3)
		await _dedo(0, t.centro("agir"), true)
		var foi := _apertadas()
		await _dedo(0, t.centro("agir"), false)
		if foi != [caso[1]] or t.a_vista("quebrar") != caso[2] or t.a_vista("girar") != caso[3] or _apertadas() != []:
			print(caso, " fez ", foi, " quebrar ", t.a_vista("quebrar"), " girar ", t.a_vista("girar"))
			certo = false
	_fechar(p)
	return certo

func test_abrir_menu_solta_tudo_e_o_dedo_vira_mouse() -> bool:
	var p := await _abrir()
	var t := p.toque
	var c := t.centro("direcional")
	var no_jogo := Input.emulate_mouse_from_touch
	await _dedo(0, c, true)
	await _arrasta(0, c, c + Vector2(200, 0))
	await _dedo(1, t.centro("mochila"), true)
	var abriu := p.mochila.visible
	var preso := _apertadas()
	var no_menu := Input.emulate_mouse_from_touch
	await _dedo(1, t.centro("mochila"), false)
	await _dedo(0, c, false)
	p.mochila.fechar()
	await _quadros(3)
	var voltou := Input.emulate_mouse_from_touch
	_fechar(p)
	var depois := Input.emulate_mouse_from_touch
	if not (abriu and preso == [] and no_menu and not no_jogo and not voltou and depois):
		print([abriu, preso, no_jogo, no_menu, voltou, depois])
		return false
	return true

func test_dedo_solto_olha_e_nao_bate() -> bool:
	var p := await _abrir()
	var antes := p.jogador.camera_rig._yaw
	var livre := Vector2(p.toque.centro("agir").x - 260, 300)
	await _dedo(0, livre, true)
	await _arrasta(0, livre, livre + Vector2(120, 0))
	var bateu := _apertadas()
	var girou := not is_equal_approx(antes, p.jogador.camera_rig._yaw)
	await _dedo(0, livre, false)
	_fechar(p)
	return girou and bateu == []

# Nenhum botão em cima de outro, da tela mais quadrada à mais comprida.
func test_botoes_nao_se_encostam() -> bool:
	var p := await _abrir()
	var t := p.toque
	p.jogador.inventario.slots[0] = {"id": &"bau", "n": 1}  # mostra Quebrar e Girar
	p.jogador.selecionar(0)
	await _quadros(2)
	var certo := true
	for tela: Vector2 in [Vector2(1280, 960), Vector2(1280, 720), Vector2(1440, 720), Vector2(1600, 720)]:
		t.arrumar(tela)
		var nomes := ["direcional", "agir", "quebrar", "girar", "pular", "mochila", "camera", "pausa"]
		for i in nomes.size():
			var a := t.lugar(nomes[i])
			if not Rect2(Vector2.ZERO, tela).encloses(a):
				print(tela, " fora: ", nomes[i], a)
				certo = false
			for k in range(i + 1, nomes.size()):
				var b := t.lugar(nomes[k])
				if a.get_center().distance_to(b.get_center()) < (a.size.x + b.size.x) / 2.0:
					print(tela, " ", nomes[i], " encosta em ", nomes[k])
					certo = false
			var barra := Rect2(tela.x / 2.0 - 270.0, tela.y - 118.0, 540.0, 102.0)
			if a.intersects(barra):
				print(tela, " ", nomes[i], " em cima da barra")
				certo = false
	_fechar(p)
	return certo

# Recolhido, ele se refaz a cada passo da jornada, e não pode ir parar embaixo dos botões do canto.
func test_objetivo_recolhido_fica_no_lugar_e_abre_no_toque() -> bool:
	var p := await _abrir()
	var t := p.toque
	await _quadros(4)
	var aberto := t.lugar("objetivo")
	await _dedo(0, t.centro("objetivo"), true)
	await _dedo(0, t.centro("objetivo"), false)
	await _quadros(4)
	var fechado := t.lugar("objetivo")
	for k in 3:
		Eventos.jornada_mudou.emit()
		await _quadros(4)
	var depois := t.lugar("objetivo")
	await _dedo(0, t.centro("objetivo"), true)
	await _dedo(0, t.centro("objetivo"), false)
	await _quadros(4)
	var reaberto := t.lugar("objetivo")
	var livre := t.lugar("camera").position.x
	_fechar(p)
	var certo := fechado.size.y < aberto.size.y * 0.6 and depois.is_equal_approx(fechado) and depois.end.x < livre and reaberto.is_equal_approx(aberto)
	if not certo:
		print([aberto, fechado, depois, reaberto, livre])
	return certo
