extends RefCounted
# W3: meio bloco e escada. Como se põem, como se completam, como o corpo sobe, e o desenho sem buraco.

const Q := Vector3i(70, 45, 70)
const MEIOS := [&"meio_tabua", &"meio_pedra", &"meio_tijolo", &"meio_barro"]
const ESCADAS := [&"escada_tabua", &"escada_pedra", &"escada_tijolo", &"escada_barro"]
const INTEIROS := [&"bloco_tabua", &"pedra", &"tijolo_pedra", &"tijolo_barro"]

func _jogo() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	var m := Jogo.mundo
	for x in range(-4, 10):
		for z in range(-4, 10):
			for y in range(0, 8):
				m.blocos[Mundo.indice(Q + Vector3i(x, y, z))] = Mundo.Bloco.AR
			m.blocos[Mundo.indice(Q + Vector3i(x, -1, z))] = Mundo.Bloco.TERRA
	return p

# Aperta com este item, mirando no ponto `pra`, em pé em `de`.
func _poe(j: Jogador, item: StringName, de: Vector3, pra: Vector3) -> String:
	j.inventario.slots[0] = {"id": item, "n": 5}
	j.selecionar(0)
	j.corpo.position = Vector3(Q) + de
	var olho := j.corpo.position + Jogador.OLHOS
	j.raio = {"origem": olho, "dir": (Vector3(Q) + pra - olho).normalized(), "ate": 9.0}
	var mira := Mira.new()
	mira.mundo = Jogo.mundo
	var alvo := mira.raio(olho, j.raio["dir"], 9.0)
	return j.acoes.colocar(alvo, j) if not alvo.is_empty() else "não mirou em nada"

func _certo(nome: String, vale: bool, extra: Variant = "") -> bool:
	if not vale:
		print("   ", nome, " ", extra)
	return vale

func test_meio_bloco_de_cima_e_de_baixo_e_completa() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	var certo := true
	for n in 4:
		var c := Q + Vector3i(0, 0, n * 2)
		var z := n * 2.0 + 0.5
		var problema := _poe(j, MEIOS[n], Vector3(3, 0, z), Vector3(0.5, 0, z))
		var baixo := Cortes.numero(Cortes.DE_QUE[n], 0)
		certo = _certo("no chão fica embaixo", problema == "" and m.bloco(c) == baixo, [MEIOS[n], problema, m.bloco(c)]) and certo
		problema = _poe(j, MEIOS[n], Vector3(3, 0, z), Vector3(0.5, 0.5, z))
		certo = _certo("o de cima completa", problema == "" and m.bloco(c) == Cortes.DE_QUE[n] and j.inventario.contar(MEIOS[n]) == 4, [MEIOS[n], problema, m.bloco(c)]) and certo
		problema = _poe(j, MEIOS[n], Vector3(4, 0, z), Vector3(1, 0.8, z))
		certo = _certo("na metade de cima da parede", problema == "" and m.bloco(c + Vector3i(1, 0, 0)) == baixo + 1, [problema, m.bloco(c + Vector3i(1, 0, 0))]) and certo
	p.free()
	return certo

func test_a_escada_sobe_pra_onde_se_olha() -> bool:
	var p := _jogo()
	await Engine.get_main_loop().process_frame
	var j := p.jogador
	var m := Jogo.mundo
	var certo := true
	for n in 4:
		for s in 4:
			var d := Vector3(Telhas.LADOS[s])
			m.definir_bloco(Q + Vector3i(2, 0, 2), Mundo.Bloco.AR)
			var problema := _poe(j, ESCADAS[n], Vector3(2.5, 0, 2.5) - d * 2.0, Vector3(2.5, 0, 2.5))
			var esperado := Cortes.numero(Cortes.DE_QUE[n], Cortes.ESCADA + s)
			certo = _certo("escada", problema == "" and m.bloco(Q + Vector3i(2, 0, 2)) == esperado, [ESCADAS[n], s, problema, m.bloco(Q + Vector3i(2, 0, 2))]) and certo
	m.definir_bloco(Q + Vector3i(2, 0, 2), Mundo.Bloco.AR)
	m.definir_bloco(Q + Vector3i(2, 2, 2), Mundo.Bloco.TABUA)
	var embaixo := _poe(j, &"escada_tabua", Vector3(2.5, 0, 0.6), Vector3(2.5, 2.0, 2.5))
	certo = _certo("no teto ela vira", embaixo == "" and m.bloco(Q + Vector3i(2, 1, 2)) == Cortes.numero(Mundo.Bloco.TABUA, Cortes.VIRADA + 2), [embaixo, m.bloco(Q + Vector3i(2, 1, 2))]) and certo
	p.free()
	return certo

# Quebrou, volta o mesmo item, depressa como o resto da obra, seja qual for o jeito em que estava.
func test_quebra_e_volta_inteiro() -> bool:
	var certo := true
	for n in 4:
		for v in 10:
			var d := Acoes.quebra(Cortes.numero(Cortes.DE_QUE[n], v))
			certo = _certo("quebra", d[1] == (MEIOS[n] if v < 2 else ESCADAS[n]) and d[2] == 1 and Regua.golpes(d[0], &"picareta2") in [1, 2, 3], d) and certo
		certo = _certo("inteiro", Acoes.quebra(Cortes.DE_QUE[n])[1] == INTEIROS[n]) and certo
		for id: StringName in [MEIOS[n], ESCADAS[n], INTEIROS[n]]:
			certo = _certo("item", Dados.itens.has(String(id)) and Toque.se_coloca(id) and Modelos.item(id).get_faces().size() > 0, id) and certo
	return certo

func _corpo(m: Mundo, onde: Vector3) -> CorpoVoxel:
	var c := CorpoVoxel.new()
	c.mundo = m
	c.position = onde
	return c

# Uma escada de quatro degraus num corredor de teto baixo: sobe e desce sem pular, sem prender.
func test_sobe_a_escada_andando() -> bool:
	var m := Mundo.new()
	for z in range(0, 24):
		m.definir_bloco(Vector3i(8, 9, z), Mundo.Bloco.TERRA)
	for n in 4:
		m.definir_bloco(Vector3i(8, 10 + n, 8 + n), Cortes.numero(Mundo.Bloco.TABUA, Cortes.ESCADA + 2))
		m.definir_bloco(Vector3i(8, 14 + n, 8 + n), Mundo.Bloco.TABUA)
	for z in range(12, 20):
		m.definir_bloco(Vector3i(8, 13, z), Mundo.Bloco.TABUA)
	var c := _corpo(m, Vector3(8.5, 10, 5.5))
	var salto := 0.0
	for i in 150:
		var era := c.position.y
		c.mover(Vector3(0, 0, 4.2), 1 / 60.0)
		salto = maxf(salto, c.position.y - era)
	var certo := _certo("subiu", absf(c.position.y - 14.0) < 0.01 and salto <= 0.501, [c.position, salto])
	for i in 200:
		c.mover(Vector3(0, 0, -4.2), 1 / 60.0)
	certo = _certo("desceu", absf(c.position.y - 10.0) < 0.01 and c.position.z < 6.0, c.position) and certo
	c.free()
	m.free()
	return certo

func test_meio_bloco_no_caminho() -> bool:
	var m := Mundo.new()
	for x in range(0, 16):
		m.definir_bloco(Vector3i(x, 9, 8), Mundo.Bloco.TERRA)
	m.definir_bloco(Vector3i(5, 10, 8), Cortes.numero(Mundo.Bloco.TIJOLO, 0))
	var c := _corpo(m, Vector3(3.5, 10, 8.5))
	var alto := 0.0
	for i in 60:
		c.mover(Vector3(4.2, 0, 0), 1 / 60.0)
		alto = maxf(alto, c.position.y)
	var certo := _certo("passou por cima", absf(alto - 10.5) < 0.01 and c.position.x > 7.0, [alto, c.position])
	m.definir_bloco(Vector3i(9, 11, 8), Cortes.numero(Mundo.Bloco.TIJOLO, 1))  # o de cima deixa 1,5 m de vão: não passa
	c.position = Vector3(7.5, 10, 8.5)
	for i in 60:
		c.mover(Vector3(4.2, 0, 0), 1 / 60.0)
	certo = _certo("bateu a cabeça", c.position.x < 8.8 and c.position.y < 10.01, c.position) and certo
	c.free()
	m.free()
	return certo

# Fechado por fora: cada corte sozinho tem a área certa em cada direção, e nenhuma face do avesso.
func test_desenho_fechado() -> bool:
	for v in 10:
		var volta := PackedByteArray()
		volta.resize(27)
		volta[13] = Cortes.numero(Mundo.Bloco.PEDRA, v)
		var m := Cortes.molde(volta)
		var area := {}
		for t in range(0, m.pontos.size(), 3):
			var cruz := (m.pontos[t + 2] - m.pontos[t]).cross(m.pontos[t + 1] - m.pontos[t])
			if cruz.dot(m.normais[t]) <= 0.0:
				print("   do avesso no jeito ", v)
				return false
			if m.cores[t].a8 != Vigamento.PELE:
				var n := Vector3i(m.normais[t].round())
				area[n] = area.get(n, 0.0) + cruz.length() / 2.0
		var certo := absf(area[Vector3i.UP] - 1.0) < 0.001 and absf(area[Vector3i.DOWN] - 1.0) < 0.001
		if v < 2:
			for n: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.BACK, Vector3i.FORWARD]:
				certo = certo and absf(area[n] - 0.5) < 0.001
		else:
			var d: Vector3i = Telhas.LADOS[(v - 2) % 4]
			for n: Vector3i in [d, -d]:
				certo = certo and absf(area[n] - 1.0) < 0.001
			for n: Vector3i in [Vector3i(d.z, 0, d.x), Vector3i(-d.z, 0, -d.x)]:
				certo = certo and absf(area[n] - 0.75) < 0.001
		if not certo:
			print("   jeito ", v, " com área ", area)
			return false
	return true

func test_vai_pro_save() -> bool:
	var m := Mundo.new()
	var postos := {}
	for n in 40:
		postos[Vector3i(n, 20, 3)] = Cortes.numero(Cortes.DE_QUE[n / 10], n % 10)
	for p: Vector3i in postos:
		m.definir_bloco(p, postos[p])
	var guardado: Variant = JSON.parse_string(JSON.stringify(m.salvar()))
	m.carregar({})
	m.carregar(guardado)
	var certo := postos.keys().all(func(p: Vector3i) -> bool: return m.bloco(p) == postos[p])
	m.free()
	return certo

# A malha dos blocos postos em volta de (7, 20, 7): tem tira da borda na frente do ponto p, virada pra n?
func _tira(postos: Dictionary, p: Vector3, n: Vector3) -> bool:
	var m := Mundo.new()
	for c: Vector3i in postos:
		m.definir_bloco(Vector3i(7, 20, 7) + c, postos[c])
	var arr := MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)
	m.free()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	p += Vector3(7, 20, 7)
	for i in range(0, idx.size(), 3):
		if (arr[Mesh.ARRAY_COLOR] as PackedColorArray)[idx[i]].a8 == Vigamento.PELE and (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[idx[i]].dot(n) > 0.99 \
				and Geometry3D.segment_intersects_triangle(p + n * 0.1, p + n * 0.005, v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]) != null:
			return true
	return false

# J8: o corte tem a mesma borda fina do bloco inteiro, e em fila ela também só corre no contorno.
func test_o_corte_tem_a_borda_do_bloco() -> bool:
	var certo := true
	var meio := Formas.CORTE
	var escada := Formas.CORTE + Cortes.ESCADA + 3  # sobe pro -z
	var frente := Vector3.BACK
	for caso: Array in [
			["meio: em cima, na beira", {Vector3i.ZERO: meio}, Vector3(0.5, 0.5, 0.97), Vector3.UP, true],
			["meio: em cima, no centro", {Vector3i.ZERO: meio}, Vector3(0.5, 0.5, 0.5), Vector3.UP, false],
			["meio: de frente, no alto", {Vector3i.ZERO: meio}, Vector3(0.5, 0.47, 1.0), frente, true],
			["dois meios: na emenda", {Vector3i.ZERO: meio, Vector3i.RIGHT: meio}, Vector3(0.97, 0.25, 1.0), frente, false],
			["dois meios: na ponta", {Vector3i.ZERO: meio, Vector3i.RIGHT: meio}, Vector3(1.97, 0.25, 1.0), frente, true],
			["escada: na beira do degrau", {Vector3i.ZERO: escada}, Vector3(0.5, 0.5, 0.97), Vector3.UP, true],
			["escada: no pé do segundo", {Vector3i.ZERO: escada}, Vector3(0.5, 0.53, 0.5), frente, true],
			["escada: de lado, onde as duas partes se juntam", {Vector3i.ZERO: escada}, Vector3(1.0, 0.5, 0.25), Vector3.RIGHT, false],
			["duas escadas: na emenda", {Vector3i.ZERO: escada, Vector3i.RIGHT: escada}, Vector3(0.97, 0.25, 1.0), frente, false]]:
		if _tira(caso[1], caso[2], caso[3]) != caso[4]:
			print("   ", caso[0], ": ", "falta a borda" if caso[4] else "sobra borda")
			certo = false
	return certo

# J8: a tora sozinha mostra o corte dos dois lados do x, e a casca dos outros dois; em fila, só nas pontas.
func test_a_tora_sozinha_mostra_o_corte() -> bool:
	var claro := func(postos: Dictionary, onde: Vector3i, k: int) -> bool:
		var blocos := MalhaChunk.vazia()
		for c: Vector3i in postos:
			blocos[MalhaChunk.MEIO + Vigamento._anda(c)] = Mundo.Bloco.TRONCO
		var malha := Malha.new()
		Toras.por(malha, blocos, MalhaChunk.MEIO + Vigamento._anda(onde), Vector3i.ZERO, k)
		return Array(malha._cores).any(func(c: Color) -> bool: return c.is_equal_approx(Toras._tinta(Color(Toras.ANEL), 1.0)))
	var so := {Vector3i.ZERO: true}
	var tres := {Vector3i.LEFT: true, Vector3i.ZERO: true, Vector3i.RIGHT: true}
	var certo: bool = claro.call(so, Vector3i.ZERO, 2) and claro.call(so, Vector3i.ZERO, 3) and not claro.call(so, Vector3i.ZERO, 4) and not claro.call(so, Vector3i.ZERO, 5)
	certo = certo and claro.call(tres, Vector3i.RIGHT, 2) and not claro.call(tres, Vector3i.ZERO, 4)
	if not certo:
		print("   o corte da tora está no lado errado")
	return certo
