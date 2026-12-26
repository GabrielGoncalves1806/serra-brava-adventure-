extends RefCounted
# A tela do mapa e a ficha do marcador no celular: tudo do tamanho do dedo e dentro da tela (tarefa L30).

const ALVO := 84.0  # 9 mm no aparelho do dono

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _confere(t: TelaMapa, onde: String) -> bool:
	var certo := true
	var tela := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
	var botoes := t.find_children("*", "BaseButton", true, false).filter(func(b: Control) -> bool: return b.is_visible_in_tree())
	for i in botoes.size():
		var r: Rect2 = botoes[i].get_global_rect()
		if r.size.x < ALVO - 0.5 or r.size.y < ALVO - 0.5:
			print(onde, ": pequeno pro dedo ", botoes[i].get("text"), r)
			certo = false
		if not tela.encloses(r) or r.position.x < Toque.recuo() - 0.5 or r.end.x > tela.end.x - Toque.recuo() + 0.5:
			print(onde, ": vaza da tela ", botoes[i].get("text"), r, tela)
			certo = false
		for k in range(i + 1, botoes.size()):
			if r.grow(-1).intersects(botoes[k].get_global_rect()):
				print(onde, ": ", botoes[i].get("text"), " em cima de ", botoes[k].get("text"))
				certo = false
	return certo and not botoes.is_empty()

func test_tudo_do_tamanho_do_dedo() -> bool:
	var certo := true
	var antes: Vector2i = Engine.get_main_loop().root.size
	for tela: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720)]:
		Engine.get_main_loop().root.size = tela
		Toque.usando = true
		var p: Principal = load("res://scenes/principal.tscn").instantiate()
		Engine.get_main_loop().root.add_child(p)
		Jogo.fauna.set_physics_process(false)
		await _quadros(3)
		var t := p.tela_mapa
		t.abrir()
		await _quadros(3)
		certo = _confere(t, "mapa %s" % tela) and certo
		t._propor(p.jogador.corpo.position)
		await _quadros(4)
		certo = _confere(t, "marcador novo %s" % tela) and certo
		var aqui := t.desenho.get_global_transform_with_canvas() * t.desenho.na_tela(Vector2(p.jogador.corpo.position.x, p.jogador.corpo.position.z))
		if t.ficha.get_global_rect().has_point(aqui) or not t.desenho.get_global_rect().has_point(aqui):
			print("a ficha tapa o lugar em ", tela)
			certo = false
		Jogo.mapa.criar(p.jogador, p.jogador.corpo.position, "Casa", 0)
		t._largar()
		t._marcado = Jogo.mapa.marcadores[0]["id"]
		t._mostrar_ficha(Jogo.mapa.marcadores[0], false, p.jogador.corpo.position)
		await _quadros(4)
		certo = _confere(t, "marcador %s" % tela) and certo
		t.fechar()
		p.free()
	Toque.usando = false
	Engine.get_main_loop().root.size = antes
	return certo

func test_no_pc_nada_muda() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	p.tela_mapa.abrir()
	p.tela_mapa._propor(p.jogador.corpo.position)
	await _quadros(4)
	var certo := p.tela_mapa.ficha.size.x == 344.0
	for b: Button in p.tela_mapa.find_children("*", "Button", true, false):
		certo = certo and (not b.is_visible_in_tree() or b.size.y <= 50.0)
	p.tela_mapa.fechar()
	p.free()
	return certo
