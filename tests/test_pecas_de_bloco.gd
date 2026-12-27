extends RefCounted
# W5: vidro, janela, porta, tronco, pilar, viga e arco. Como entram no mundo, pra que lado, e o desenho que se vira conforme o vizinho.

const Q := Vector3i(70, 45, 70)

func _jogo() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	var m := Jogo.mundo
	for x in range(-8, 16):
		for z in range(-8, 16):
			for y in range(0, 10):
				m.blocos[Mundo.indice(Q + Vector3i(x, y, z))] = Mundo.Bloco.AR
			m.blocos[Mundo.indice(Q + Vector3i(x, -1, z))] = Mundo.Bloco.TERRA
	p.jogador.set_physics_process(false)
	return p

func _certo(nome: String, vale: bool, extra: Variant = "") -> bool:
	if not vale:
		print("   ", nome, " ", extra)
	return vale

func _poe(j: Jogador, item: StringName, de: Vector3, pra: Vector3) -> String:
	j.inventario.slots[0] = {"id": item, "n": 5}
	j.selecionar(0)
	j.corpo.position = Vector3(Q) + de
	var olho := j.corpo.position + Jogador.OLHOS
	j.raio = {"origem": olho, "dir": (Vector3(Q) + pra - olho).normalized(), "ate": 9.0}
	var mira := Mira.new()
	mira.mundo = Jogo.mundo
	return j.acoes.colocar(mira.raio(olho, j.raio["dir"], 9.0), j)

# Quatro paredes de 7 × 7 com um buraco em cada uma.
func _casa(telhado: bool) -> void:
	for x in 7:
		for z in 7:
			for y in 3:
				if x in [0, 6] or z in [0, 6]:
					Jogo.mundo.definir_bloco(Q + Vector3i(x, y, z), Mundo.Bloco.TABUA)
			if telhado:
				Jogo.mundo.definir_bloco(Q + Vector3i(x, 3, z), Formas.TELHA)
	for c: Vector3i in [Vector3i(3, 1, 0), Vector3i(3, 1, 6), Vector3i(0, 1, 3), Vector3i(6, 1, 3)]:
		Jogo.mundo.definir_bloco(Q + c, Mundo.Bloco.AR)

# A folha de madeira da janela vai sempre pra rua, com ou sem telhado, posta de dentro ou de fora.
func test_a_janela_sabe_onde_e_a_rua() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	var certo := true
	for telhado: bool in [true, false]:
		_casa(telhado)
		for caso: Array in [[Vector3i(3, 1, 0), 3], [Vector3i(3, 1, 6), 2], [Vector3i(0, 1, 3), 1], [Vector3i(6, 1, 3), 0]]:
			var fora := Vector3(Telhas.LADOS[caso[1]])
			for lado: float in [2.4, -2.4]:  # da rua e de dentro
				m.definir_bloco(Q + caso[0], Mundo.Bloco.AR)
				var pe: Vector3 = Vector3(caso[0]) * Vector3(1, 0, 1) + Vector3(0.5, 0, 0.5) + fora * lado
				var problema := _poe(j, &"janela", pe, Vector3(caso[0]) + Vector3(0.5, 0.01, 0.5))
				certo = _certo("janela", problema == "" and m.bloco(Q + caso[0]) == Formas.JANELA + int(caso[1]), [telhado, caso, lado, problema, m.bloco(Q + caso[0])]) and certo
	certo = _certo("quebra", Acoes.quebra(Formas.JANELA + 3) == ["tabua", &"janela", 1]) and certo
	p.free()
	return certo

func test_porta_no_vao_abre_fecha_e_faz_par() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	for z in range(0, 5):
		for y in 3:
			m.definir_bloco(Q + Vector3i(4, y, z), Mundo.Bloco.TIJOLO)
	for z: int in [1, 2]:
		for y in 2:
			m.definir_bloco(Q + Vector3i(4, y, z), Mundo.Bloco.AR)
	var certo := true
	for z: int in [1, 2]:
		var problema := _poe(j, &"porta", Vector3(7, 0, z + 0.5), Vector3(4.5, 0, z + 0.5))
		certo = _certo("pôs", problema == "", problema) and certo
	var a := Jogo.construcao.em(Q + Vector3i(4, 0, 1)) as Porta
	var b := Jogo.construcao.em(Q + Vector3i(4, 1, 2)) as Porta
	certo = _certo("atravessada no vão", a != null and b != null and a.giro == 1 and b.giro == 1 and a.avessa != b.avessa, [a, b]) and certo
	var c := CorpoVoxel.new()
	c.mundo = m
	c.position = Vector3(Q) + Vector3(6.5, 0, 1.5)
	for i in 60:
		c.mover(Vector3(-4.2, 0, 0), 1 / 60.0)
	certo = _certo("fechada segura", c.position.x > Q.x + 5.0 and m.firme(Q + Vector3i(4, 1, 1)) and not m.apoia(Q + Vector3i(4, 1, 1)), c.position) and certo
	a.interagir(j)
	certo = _certo("as duas abrem juntas", a.aberta and b.aberta and a.texto_acao() == "Fechar a porta") and certo
	for i in 60:
		c.mover(Vector3(-4.2, 0, 0), 1 / 60.0)
	certo = _certo("aberta passa", c.position.x < Q.x + 4.0, c.position) and certo
	var guardado: Variant = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	Jogo.construcao.carregar(guardado)
	a = Jogo.construcao.em(Q + Vector3i(4, 0, 1)) as Porta
	certo = _certo("aberta no save", a != null and a.aberta and not a.tapa(a.celula)) and certo
	c.free()
	p.free()
	return certo

func test_a_viga_sai_da_parede_em_que_se_clica() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	for y in 3:
		m.definir_bloco(Q + Vector3i(2, y, 2), Mundo.Bloco.TABUA)
	var certo := true
	for caso: Array in [[Vector3(5, 0, 2.5), Vector3(3, 1.5, 2.5), Vector3i(3, 1, 2), 72], [Vector3(2.5, 0, 5), Vector3(2.5, 1.5, 3), Vector3i(2, 1, 3), 73], [Vector3(6.5, 0, 6), Vector3(6.5, 0, 4.5), Vector3i(6, 0, 4), 73], [Vector3(9, 0, 6.5), Vector3(7.5, 0, 6.5), Vector3i(7, 0, 6), 72]]:
		var problema := _poe(j, &"viga", caso[0], caso[1])
		certo = _certo("viga", problema == "" and m.bloco(Q + caso[2]) == caso[3], [caso, problema, m.bloco(Q + caso[2])]) and certo
	p.free()
	return certo

# O desenho e as caixas de cada um, sozinho e no meio dos seus.
func _volta(meio: int, em_volta := {}) -> PackedByteArray:
	var v := PackedByteArray()
	v.resize(27)
	v[13] = meio
	for d: Vector3i in em_volta:
		v[13 + d.x + d.z * 3 + d.y * 9] = em_volta[d]
	return v

func _largura(m: Molde) -> AABB:
	var caixa := AABB(m.pontos[0], Vector3.ZERO)
	for q in m.pontos:
		caixa = caixa.expand(q)
	return caixa

func test_o_vidro_se_junta() -> bool:
	var parede := Mundo.Bloco.TABUA
	var certo := _certo("sozinho", Vidraca.bracos(_volta(Formas.VIDRO)) == [0, 1])
	certo = _certo("no z", Vidraca.bracos(_volta(Formas.VIDRO, {Vector3i(0, 0, 1): parede, Vector3i(0, 0, -1): parede})) == [2, 3]) and certo
	certo = _certo("quina de vidro", Vidraca.bracos(_volta(Formas.VIDRO, {Vector3i(1, 0, 0): Formas.VIDRO, Vector3i(0, 0, 1): Formas.VIDRO})) == [0, 2]) and certo
	certo = _certo("parede atrás não puxa", Vidraca.bracos(_volta(Formas.VIDRO, {Vector3i(1, 0, 0): parede, Vector3i(-1, 0, 0): parede, Vector3i(0, 0, 1): parede})) == [0, 1]) and certo
	var so := Formas.molde(_volta(Formas.VIDRO)).pontos.size()
	var junto := Formas.molde(_volta(Formas.VIDRO, {Vector3i(1, 0, 0): Formas.VIDRO, Vector3i(-1, 0, 0): Formas.VIDRO})).pontos.size()
	return _certo("sem caixilho entre dois", junto < so, [junto, so]) and certo

func test_o_arco_faz_a_volta_conforme_o_vao() -> bool:
	var parede := Mundo.Bloco.TIJOLO
	var x := Vector3i(1, 0, 0)
	var de_um := _volta(Formas.ARCO, {x: parede, -x: parede})
	var ponta := _volta(Formas.ARCO, {x: Formas.ARCO, -x: parede})
	var meio := _volta(Formas.ARCO, {x: Formas.ARCO, -x: Formas.ARCO})
	var certo := _certo("pés", Arcos.pes(de_um) == [0, 1] and Arcos.pes(ponta) == [1] and Arcos.pes(meio) == [], [Arcos.pes(de_um), Arcos.pes(ponta), Arcos.pes(meio)])
	certo = _certo("no z", Arcos.rumo(_volta(Formas.ARCO, {Vector3i(0, 0, 1): parede, Vector3i(0, 0, -1): parede})) == [2, 3]) and certo
	# duas meias voltas se encontram na mesma altura, e a volta nasce no pé
	certo = _certo("emenda", absf(Arcos._volta(1.0, true, false) - Arcos._volta(0.0, false, true)) < 0.001 and Arcos._volta(0.0, true, false) == 0.0 and Arcos._volta(0.5, true, true) == Arcos.ALTURA) and certo
	return certo

func test_tudo_dentro_da_celula_e_do_lado_certo() -> bool:
	for id: int in [Formas.VIDRO, Formas.JANELA, Formas.JANELA + 2, Formas.PILAR, Formas.COLUNA, Formas.VIGA, Formas.VIGA + 1, Formas.ARCO, Formas.ARCO + 1, Formas.PARAPEITO]:
		for em_volta: Dictionary in [{}, {Vector3i(1, 0, 0): Mundo.Bloco.TIJOLO, Vector3i(-1, 0, 0): Mundo.Bloco.TIJOLO}, {Vector3i(0, 0, 1): id, Vector3i(0, 1, 0): id, Vector3i(0, -1, 0): id}, {Vector3i(1, 0, 0): Formas.PILAR, Vector3i(0, -1, 0): Formas.COLUNA}]:
			var m := Formas.molde(_volta(id, em_volta))
			var caixa := _largura(m)
			if m.pontos.is_empty() or caixa.position.x < -0.55 or caixa.position.z < -0.55 or caixa.end.x > 1.55 or caixa.end.z > 1.55 or caixa.position.y < -0.05 or caixa.end.y > 1.05:
				print("   o ", id, " passa da célula: ", caixa)
				return false
			for t in range(0, m.pontos.size(), 3):
				if (m.pontos[t + 2] - m.pontos[t]).cross(m.pontos[t + 1] - m.pontos[t]).dot(m.normais[t]) <= 0.0:
					print("   o ", id, " tem face do avesso")
					return false
			for q in Formas._quem(id).caixas(_volta(id, em_volta)):
				if not AABB(Vector3.ZERO, Vector3.ONE).grow(0.001).encloses(q) or q.size.x <= 0 or q.size.y <= 0 or q.size.z <= 0:
					print("   o ", id, " tem caixa fora da célula: ", q)
					return false
	return true

# A parede de toras: vista de fora não tem fresta, nem na quina, nem no vão, nem na ponta.
func test_toras_sem_fresta() -> bool:
	var m := Mundo.new()
	for x in range(4, 10):
		for z in range(4, 9):
			for y in 3:
				if (x in [4, 9] or z in [4, 8]) and not (x == 6 and z == 8 and y == 1):
					m.definir_bloco(Vector3i(x, 20 + y, z), Mundo.Bloco.TRONCO)
	for z in range(10, 13):
		m.definir_bloco(Vector3i(4, 20, z), Mundo.Bloco.TRONCO)
	var arr := MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)
	m.free()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tri := []
	for i in range(0, idx.size(), 3):
		tri.append([arr[Mesh.ARRAY_VERTEX][idx[i]], arr[Mesh.ARRAY_VERTEX][idx[i + 1]], arr[Mesh.ARRAY_VERTEX][idx[i + 2]], arr[Mesh.ARRAY_NORMAL][idx[i]]])
	for alvo: Vector3 in [Vector3(9.02, 21.3, 8.02), Vector3(9.1, 20.75, 8.1), Vector3(9.12, 20.24, 7.9), Vector3(5.9, 21.4, 8.04), Vector3(7.02, 21.6, 7.9), Vector3(4.05, 20.3, 12.98), Vector3(4.9, 20.8, 13.0), Vector3(6.5, 22.4, 8.05)]:
		for rumo: Vector3 in [Vector3(3, 0.6, 4), Vector3(4, 1.4, 2.4), Vector3(-1.2, 0.9, 4), Vector3(0.7, 0.2, 5)]:
			var perto := INF
			var por_dentro := false
			for t: Array in tri:
				var p: Variant = Geometry3D.segment_intersects_triangle(alvo + rumo, alvo - rumo * 0.4, t[0], t[1], t[2])
				if p != null and (alvo + rumo).distance_to(p) < perto - 0.0005:
					perto = (alvo + rumo).distance_to(p)
					por_dentro = (t[3] as Vector3).dot(rumo) < -0.02
			if por_dentro:
				print("   fresta na tora, em ", alvo, " olhando de ", rumo)
				return false
	return true

func test_todo_item_tem_desenho_e_volta() -> bool:
	for id: StringName in Acoes.SOLTOS:
		var dele := Acoes.quebra(Acoes.SOLTOS[id])
		if not _certo("volta", id in [&"terra", &"pedra"] or dele[1] == id, [id, dele]) or not _certo("tem nome", Dados.itens.has(String(id)), id) or not _certo("tem desenho", Modelos.item(id).get_faces().size() > 0, id):
			return false
	return _certo("porta", Modelos.item(&"porta").get_faces().size() > 0 and Toque.se_coloca(&"porta"))
