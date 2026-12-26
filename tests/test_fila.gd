extends RefCounted
# W4: segurar põe em fila, a telha sobe de degrau sozinha, e a sombra mostra exatamente o que vai ficar.

const Q := Vector3i(70, 45, 70)

func _jogo() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	var m := Jogo.mundo
	for x in range(-6, 14):
		for z in range(-6, 14):
			for y in range(0, 12):
				m.blocos[Mundo.indice(Q + Vector3i(x, y, z))] = Mundo.Bloco.AR
			m.blocos[Mundo.indice(Q + Vector3i(x, -1, z))] = Mundo.Bloco.TERRA
	p.jogador.set_physics_process(false)
	return p

func _olha(j: Jogador, de: Vector3, pra: Vector3) -> void:
	j.corpo.position = Vector3(Q) + de
	var olho := j.corpo.position + Jogador.OLHOS
	j.raio = {"origem": olho, "dir": (Vector3(Q) + pra - olho).normalized(), "ate": 9.0}
	var mira := Mira.new()
	mira.mundo = Jogo.mundo
	j.alvo = mira.raio(olho, j.raio["dir"], 9.0)
	if not j.alvo.is_empty() and (Vector3(j.alvo["bloco"]) + Vector3.ONE * 0.5).distance_to(j.corpo.position + Vector3.UP) > Jogador.ALCANCE:
		j.alvo = {}

func _na_mao(j: Jogador, item: StringName, n := 30) -> void:
	j.inventario.slots[0] = {"id": item, "n": n}
	j.selecionar(0)

# Aperta e segura, levando a mira por estes pontos, com uns passos em cada um.
func _segura(j: Jogador, de: Vector3, pontos: Array, passos := 6) -> void:
	_olha(j, de, pontos[0])
	Input.action_press("colocar")
	j._espera_bloco = 0.0
	j._agir(0.0)
	for p: Vector3 in pontos:
		for i in passos:
			_olha(j, de, p)
			j._agir(0.11)
	Input.action_release("colocar")
	j._agir(0.3)

func _postos(id: int) -> Array:
	var lista := []
	for x in range(-6, 14):
		for y in range(0, 12):
			for z in range(-6, 14):
				if Jogo.mundo.bloco(Q + Vector3i(x, y, z)) == id:
					lista.append(Vector3i(x, y, z))
	return lista

func _certo(nome: String, vale: bool, extra: Variant = "") -> bool:
	if not vale:
		print("   ", nome, " ", extra)
	return vale

func test_segura_e_sai_uma_fila() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var certo := true
	_na_mao(j, &"bloco_tabua")
	_segura(j, Vector3(3, 0, 5), [Vector3(1.5, 0, 1.5), Vector3(3.5, 0.5, 1.5), Vector3(5.4, 0.7, 1.9)])  # pro lado, com a mão tremendo
	certo = _certo("pro lado", _postos(Mundo.Bloco.TABUA) == [Vector3i(1, 0, 1), Vector3i(2, 0, 1), Vector3i(3, 0, 1), Vector3i(4, 0, 1), Vector3i(5, 0, 1)], _postos(Mundo.Bloco.TABUA)) and certo
	certo = _certo("gastou o que pôs", j.inventario.contar(&"bloco_tabua") == 25) and certo
	certo = _certo("a dica já serviu", Jogo.progressao.feito("dica:fila")) and certo
	_na_mao(j, &"tijolo_pedra")
	_segura(j, Vector3(7, 0, 5), [Vector3(8.5, 0, 1.5), Vector3(8.5, 3.6, 1.5)], 8)  # pra cima
	certo = _certo("pra cima", _postos(Mundo.Bloco.TIJOLO) == [Vector3i(8, 0, 1), Vector3i(8, 1, 1), Vector3i(8, 2, 1), Vector3i(8, 3, 1)], _postos(Mundo.Bloco.TIJOLO)) and certo
	_na_mao(j, &"tijolo_barro", 3)
	_segura(j, Vector3(-3.5, 0, 9), [Vector3(-3.5, 0, 6.5), Vector3(-3.5, 0.5, 0.5)], 12)  # pra frente, e acaba o que tem na mão
	certo = _certo("pra frente", _postos(Mundo.Bloco.BARRO) == [Vector3i(-4, 0, 4), Vector3i(-4, 0, 5), Vector3i(-4, 0, 6)], _postos(Mundo.Bloco.BARRO)) and certo
	p.free()
	return certo

func test_um_toque_e_um_bloco_so_e_a_fila_para_no_que_encontra() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	_na_mao(j, &"bloco_tabua")
	_segura(j, Vector3(3, 0, 5), [Vector3(1.5, 0, 1.5)], 20)  # segurou parado
	var certo := _certo("parado", _postos(Mundo.Bloco.TABUA).size() == 1, _postos(Mundo.Bloco.TABUA))
	Jogo.mundo.definir_bloco(Q + Vector3i(4, 0, 3), Mundo.Bloco.PEDRA)
	_segura(j, Vector3(3, 0, 7), [Vector3(1.5, 0, 3.5), Vector3(7.5, 0.5, 3.5)], 20)
	certo = _certo("parou na pedra", _postos(Mundo.Bloco.TABUA).filter(func(c: Vector3i) -> bool: return c.z == 3) == [Vector3i(1, 0, 3), Vector3i(2, 0, 3), Vector3i(3, 0, 3)], _postos(Mundo.Bloco.TABUA)) and certo
	_na_mao(j, &"escada_tabua")
	_segura(j, Vector3(3.5, 0, 10), [Vector3(1.5, 0, 6.5), Vector3(4.4, 0.5, 6.5)])
	var iguais := range(1, 5).map(func(x: int) -> int: return Jogo.mundo.bloco(Q + Vector3i(x, 0, 6)))
	certo = _certo("todos do jeito do primeiro", iguais.all(func(b: int) -> bool: return b == iguais[0]) and Formas.base(iguais[0]) == Formas.CORTE + 2, iguais) and certo
	p.free()
	return certo

# Uma casinha 4 × 5: fileira na beira, depois clicar em cima de cada fileira. Cinco apertos de cada lado viram o telhado todo.
func test_telha_sobre_telha_sobe_um_degrau() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	for x in 5:
		for z in 4:
			if x in [0, 4] or z in [0, 3]:
				m.definir_bloco(Q + Vector3i(x, 0, z), Mundo.Bloco.TABUA)
	_na_mao(j, &"telha", 60)
	_segura(j, Vector3(2.5, 0.3, 7), [Vector3(0.5, 1, 3.6), Vector3(4.4, 1.4, 3.6)], 8)
	_segura(j, Vector3(2.5, 1.6, 7), [Vector3(0.5, 1.5, 3.8), Vector3(4.4, 2.4, 2.6)], 8)
	_segura(j, Vector3(2.5, 0.3, -3), [Vector3(0.5, 1, 0.4), Vector3(4.4, 1.4, 0.4)], 8)
	_segura(j, Vector3(2.5, 1.6, -3), [Vector3(0.5, 1.5, 0.2), Vector3(4.4, 2.4, 1.4)], 8)
	var queria := []
	for x in 5:
		for y in [1, 2]:
			for z: int in ([0, 3] if y == 1 else [1, 2]):
				queria.append(Vector3i(x, y, z))
	var certo := _certo("telhado", _postos(Formas.TELHA) == queria, _postos(Formas.TELHA))
	p.free()
	return certo

# De qualquer lugar, com qualquer coisa: o que a sombra mostra é o que fica.
func test_a_sombra_diz_a_verdade() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	var certo := true
	var postos := 0
	var itens := [&"bloco_tabua", &"tijolo_pedra", &"tijolo_barro", &"meio_tabua", &"meio_pedra", &"escada_tijolo", &"escada_barro", &"telha"]
	for vez in 260:
		var item: StringName = itens[sorte.randi() % itens.size()]
		_na_mao(j, item, 5)
		_olha(j, Vector3(sorte.randf_range(-1, 7), sorte.randi_range(0, 2), 9), Vector3(sorte.randf_range(0, 6), sorte.randf_range(0, 3), sorte.randf_range(3, 6)))
		j.sombra.mostrar(j)
		var onde := j.sombra._onde(j)
		var cabe: bool = not onde.is_empty() and j.sombra._tinta.albedo_color == Sombra.CABE
		var problema := j.acoes.colocar(j.alvo, j)
		if cabe != (j.inventario.contar(item) == 4) or cabe and m.bloco(onde["p"]) != onde["bloco"]:
			certo = _certo("a sombra mentiu", false, [item, onde, problema, m.bloco(onde["p"]) if not onde.is_empty() else -1])
			break
		postos += 1 if cabe else 0
	certo = _certo("pôs o bastante", postos > 60, postos) and certo
	_na_mao(j, &"terra")
	j.sombra.mostrar(j)
	certo = _certo("terra vai sem sombra", not j.sombra.visible) and certo
	p.free()
	return certo

# A sombra já vem com o pilar e a viga que o bloco vai ter ali.
func test_a_sombra_ja_vem_emendada() -> bool:
	var m := Mundo.new()
	var sozinho := MalhaChunk.um(m, Vector3i(8, 20, 8), Mundo.Bloco.TABUA).pontos().size()
	m.definir_bloco(Vector3i(7, 20, 8), Mundo.Bloco.TABUA)
	m.definir_bloco(Vector3i(9, 20, 8), Mundo.Bloco.TABUA)
	var no_meio := MalhaChunk.um(m, Vector3i(8, 20, 8), Mundo.Bloco.TABUA).pontos()
	m.definir_bloco(Vector3i(8, 20, 8), Mundo.Bloco.TABUA)
	var de_verdade: PackedVector3Array = MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var certo := _certo("no meio não tem pilar", no_meio.size() < sozinho, [no_meio.size(), sozinho])
	for q in no_meio:
		if not de_verdade.has(q):
			certo = _certo("ponto que não vai existir", false, q)
			break
	m.free()
	return certo
