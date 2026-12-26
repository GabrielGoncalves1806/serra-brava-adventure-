extends RefCounted
# Minimapa (tarefa L15).

const TELAS := [Vector2(1280, 960), Vector2(1280, 720), Vector2(1440, 720), Vector2(1600, 720)]
var p: Principal
var j: Jogador

func _abrir(toque := false) -> void:
	Toque.usando = toque
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("botoes", {})
	Opcoes.mudar("minimapa", true)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	await _quadros(4)

func _fechar() -> void:
	Opcoes.mudar("minimapa", true)
	Opcoes.mudar("modo_toque", 0)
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

func _minimapa() -> Minimapa:
	return p.find_children("*", "Minimapa", true, false)[0]

func test_norte_em_cima_e_boneco_no_meio() -> bool:
	await _abrir()
	var m := _minimapa()
	var aqui := Vector2(j.corpo.position.x, j.corpo.position.z)
	var meio := m.size / 2.0
	var certo := [m.na_tela(aqui).distance_to(meio) < 1.0,
		m.na_tela(aqui + Vector2(10, 0)).x > meio.x + 5.0, m.na_tela(aqui + Vector2(0, -10)).y < meio.y - 5.0,
		m.na_tela(aqui + Vector2(38, 0)).x < m.size.x and m.na_tela(aqui + Vector2(48, 0)).x > m.size.x]
	j.camera_rig._yaw = 0.0  # olha pra -z, que é o norte
	certo.append(m.olhar().is_equal_approx(Vector2.UP))
	j.camera_rig._yaw = -PI / 2.0
	certo.append(m.olhar().is_equal_approx(Vector2.RIGHT))
	_fechar()
	return _certo(certo)

func test_marcador_longe_fica_na_borda() -> bool:
	await _abrir()
	var m := _minimapa()
	var aqui := j.corpo.position
	Jogo.mapa.criar(j, aqui + Vector3(12, 0, 0), "Casa", 0)
	Jogo.mapa.criar(j, aqui + Vector3(0, 0, -100), "Mina", 1)
	Jogo.mapa.criar(j, aqui + Vector3(-12, 0, 0), "Lago", 2)
	Jogo.mapa.mudar(j, Jogo.mapa.marcadores[2]["id"], {"a_vista": false})
	var pontos := m.pontos()  # id -> {onde, longe}
	var meio := m.size / 2.0
	var ids := Jogo.mapa.marcadores.map(func(x: Dictionary) -> int: return x["id"])
	var certo := [pontos.size() == 2, not pontos.has(ids[2])]
	var mina: Vector2 = pontos[ids[1]]["onde"]
	certo.append(pontos[ids[1]]["longe"] and not pontos[ids[0]]["longe"])
	certo.append(absf(mina.x - meio.x) < 1.0 and mina.y < meio.y and mina.distance_to(meio) <= m.size.x / 2.0)
	_fechar()
	return _certo(certo)

func test_no_pc_o_objetivo_desce_e_volta() -> bool:
	await _abrir()
	var m := _minimapa()
	await _quadros(3)
	var mapa := m.get_global_rect()
	var painel := p.barra.painel
	var certo := [m.is_visible_in_tree(), not mapa.intersects(painel.get_global_rect()), mapa.end.x <= 1280.0 and mapa.position.x > 640.0]
	var embaixo := painel.position.y
	Opcoes.mudar("minimapa", false)
	await _quadros(3)
	certo.append_array([not m.is_visible_in_tree(), painel.position.y < embaixo - 100.0])
	Opcoes.mudar("minimapa", true)
	p.pausa.alternar()
	await _quadros(3)
	certo.append(not m.is_visible_in_tree())
	_fechar()
	return _certo(certo)

func test_no_celular_nao_tapa_nada() -> bool:
	await _abrir(true)
	var certo := []
	for modo in 2:
		Opcoes.mudar("modo_toque", modo)
		await _quadros(3)
		p.jogador.status.calor = 40.0  # a barra do frio aparece
		await _quadros(2)
		p.jogador.status.calor = 40.0
		var barra := p.barra
		for tela: Vector2 in TELAS:
			p.toque.arrumar(tela)
			var mapa := p.toque.lugar("mapa")
			for m: Control in [barra._dia, barra._barra_vida, barra._barra_fome, barra._barra_calor]:
				if mapa.intersects(m.get_global_rect()):
					print(modo, " ", tela, ": encosta em ", m)
					certo.append(false)
			certo.append(mapa.size.x > 130.0 and not LugaresToque.bate("mapa", tela, modo) and Rect2(Vector2.ZERO, tela).encloses(mapa))
	certo.append(p.toque.a_vista("mapa"))
	Opcoes.mudar("minimapa", false)
	await _quadros(2)
	certo.append(not p.toque.a_vista("mapa"))
	certo.append(p.find_children("*", "Minimapa", true, false).size() == 1)
	_fechar()
	return _certo(certo)

func test_muda_de_lugar_no_editor() -> bool:
	await _abrir(true)
	var antes := p.toque.centro("mapa")
	LugaresToque.arrumar(0, "mapa", Vector2(260, 20), 1.3)
	p.toque._ajeitar()
	var certo := [p.toque.centro("mapa").is_equal_approx(antes + Vector2(260, 20)), _minimapa().size.x > 180.0]
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	p.pausa.opcoes.arrumar.emit()
	await _quadros(4)
	certo.append(p.pausa.editor._nos.has("mapa"))
	p.pausa.editor.fechar()
	Opcoes.mudar("botoes", {})
	Opcoes.guardar()
	_fechar()
	return _certo(certo)

func test_as_opcoes_cabem_na_tela() -> bool:
	var certo := []
	for toque: bool in [false, true]:
		await _abrir(toque)
		p.pausa.alternar()
		p.pausa._abrir_opcoes()
		await _quadros(6)
		var tela := p.get_viewport().get_visible_rect()
		var r := p.pausa.opcoes.get_global_rect()
		if not tela.encloses(r):
			print("toque=", toque, ": opções ", r, " na tela ", tela)
			certo.append(false)
		certo.append(p.pausa.opcoes.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Minimapa"))
		_fechar()
	return _certo(certo)
