extends RefCounted
# W1 e J7: o bloco de construção tem uma borda fina que só corre no contorno do grupo. A quina de parede alta ganha pilar, e tirar um bloco acerta tudo de novo.

const Y := 20
const FRENTE := Vector3(0, 0, 1)
const TETO := 1610  # triângulos

# A malha dos pedaços (0, 0) e (1, 0) com estes blocos: só os triângulos da madeira e da pedra que nascem sozinhas. [a, b, c, normal]
func _pecas(postos: Dictionary, onde := [Vector3i.ZERO, Vector3i(1, 0, 0)]) -> Array:
	var m := Mundo.new()
	for p: Vector3i in postos:
		m.definir_bloco(p, postos[p])
	var achadas := []
	for c: Vector3i in onde:
		var mesh := MalhaChunk.construir(m, c)
		if mesh == null:
			continue
		var arr := mesh.surface_get_arrays(0)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			if (arr[Mesh.ARRAY_COLOR] as PackedColorArray)[idx[i]].a8 == Vigamento.PELE:
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				achadas.append([v[idx[i]], v[idx[i + 1]], v[idx[i + 2]], (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[idx[i]]])
	m.free()
	return achadas

# Tem peça virada pra n na frente do ponto p?
func _tem(pecas: Array, p: Vector3, n: Vector3) -> bool:
	for t: Array in pecas:
		if (t[3] as Vector3).dot(n) > 0.99 and Geometry3D.segment_intersects_triangle(p + n * 0.3, p - n * 0.01, t[0], t[1], t[2]) != null:
			return true
	return false

func _confere(nome: String, pecas: Array, com: Array, sem: Array, n := FRENTE) -> bool:
	for p: Vector3 in com:
		if not _tem(pecas, p, n):
			print("   ", nome, ": falta peça em ", p)
			return false
	for p: Vector3 in sem:
		if _tem(pecas, p, n):
			print("   ", nome, ": sobra peça em ", p)
			return false
	return true

# Parede ao longo do x, no z = 8, com a frente em z = 9.
func _muro(de: int, ate: int, id := Mundo.Bloco.TABUA, alto := 3) -> Dictionary:
	var postos := {}
	for x in range(de, ate + 1):
		for y in alto:
			postos[Vector3i(x, Y + y, 8)] = id
	return postos

const PALMO := 0.12  # daqui pra dentro da face a borda fina já não chega

# Sozinho ele é uma caixa emoldurada: nas seis faces a borda corre em volta, fina, e o meio é todo do desenho.
func test_bloco_sozinho_tem_borda_fina_em_toda_face() -> bool:
	var certo := true
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO]:
		var pecas := _pecas({Vector3i(7, Y, 8): id})
		for f: Dictionary in MalhaChunk.FACES:
			var n: Vector3 = f["normal"]
			var u := Vector3(n.y, n.z, n.x).abs()
			var v := Vector3(n.z, n.x, n.y).abs()
			var meio := Vector3(7.5, Y + 0.5, 8.5) + n * 0.5
			var com := []
			var sem := [meio]
			for s: float in [-1.0, 1.0]:
				com.append_array([meio + u * s * 0.47, meio + v * s * 0.47, meio + (u + v) * s * 0.47, meio + (u - v) * s * 0.47])
				sem.append_array([meio + u * s * (0.5 - PALMO), meio + v * s * (0.5 - PALMO)])
			certo = _confere("sozinho %d %s" % [id, n], pecas, com, sem, n) and certo
	return certo

# Em fila vira um painel só: nada entre um bloco e o outro, nem do lado nem em cima.
func test_em_fila_a_borda_corre_so_no_contorno() -> bool:
	var fila := _pecas(_muro(5, 7, Mundo.Bloco.TABUA, 1))
	var certo := _confere("fila", fila, [Vector3(5.03, Y + 0.5, 9), Vector3(7.97, Y + 0.5, 9), Vector3(6.5, Y + 0.97, 9), Vector3(6.0, Y + 0.03, 9)],
		[Vector3(5.97, Y + 0.5, 9), Vector3(6.03, Y + 0.5, 9), Vector3(6.97, Y + 0.5, 9), Vector3(6.5, Y + 0.5, 9)])
	certo = _confere("fila, em cima", fila, [Vector3(6.5, Y + 1, 8.03), Vector3(6.5, Y + 1, 8.97), Vector3(5.03, Y + 1, 8.5)], [Vector3(6.0, Y + 1, 8.5), Vector3(6.97, Y + 1, 8.5)], Vector3.UP) and certo
	return certo

# O canto da moldura é reforçado no bloco sozinho e na ponta da fila, e em mais lugar nenhum. Com parede alta de outra coisa atrás, também não quebra.
func test_canto_reforcado_so_no_bloco_solto() -> bool:
	var certo := _confere("canto sozinho", _pecas(_muro(7, 7, Mundo.Bloco.TABUA, 1)), [Vector3(7.09, Y + 0.09, 9), Vector3(7.91, Y + 0.91, 9)], [Vector3(7.2, Y + 0.2, 9)])
	certo = _confere("canto da fila", _pecas(_muro(5, 9, Mundo.Bloco.TABUA, 1)), [Vector3(5.09, Y + 0.91, 9), Vector3(9.91, Y + 0.09, 9)], [Vector3(6.09, Y + 0.91, 9), Vector3(8.91, Y + 0.91, 9)]) and certo
	certo = _confere("canto da parede", _pecas(_muro(5, 7)), [], [Vector3(5.09, Y + 0.09, 9), Vector3(7.91, Y + 2.91, 9)]) and certo
	certo = _confere("canto do tijolo", _pecas(_muro(7, 7, Mundo.Bloco.TIJOLO, 1)), [], [Vector3(7.09, Y + 0.09, 9)]) and certo
	var encostado := _muro(7, 7)
	for y in 3:
		encostado[Vector3i(7, Y + y, 7)] = Mundo.Bloco.TIJOLO
	return _confere("coluna encostada", _pecas(encostado), [Vector3(7.03, Y + 1.5, 9)], [Vector3(7.5, Y + 1.5, 9)]) and certo

func test_ponta_alto_e_pe() -> bool:
	var certo := true
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO]:
		certo = _confere("ponta %d" % id, _pecas(_muro(4, 10, id)),
			[Vector3(4.03, Y + 1.5, 9), Vector3(10.97, Y + 1.5, 9), Vector3(7.5, Y + 2.97, 9), Vector3(7.5, Y + 0.03, 9), Vector3(4.03, Y + 2.97, 9)],
			[Vector3(7.5, Y + 1.5, 9), Vector3(6.02, Y + 1.5, 9), Vector3(7.5, Y + 0.97, 9), Vector3(7.5, Y + 2.03, 9), Vector3(4.0 + PALMO, Y + 1.5, 9), Vector3(7.5, Y + 3.0 - PALMO, 9)]) and certo
	return certo

func test_quina_e_encontro() -> bool:
	var pecas := _pecas(_quina(3))
	var certo := _confere("por dentro da quina", pecas, [Vector3(9.97, Y + 1.5, 9)], [Vector3(8.5, Y + 1.5, 9), Vector3(9.8, Y + 1.5, 9)])
	certo = _confere("por fora", pecas, [Vector3(11, Y + 1.5, 8.03), Vector3(11, Y + 1.5, 8.17)], [Vector3(11, Y + 1.5, 9.5)], Vector3.RIGHT) and certo
	# a peça de uma face dá a volta e cobre a grossura da outra: na quina não sobra fresta
	certo = _confere("a volta", pecas, [Vector3(11.04, Y + 1.5, 8)], [], Vector3(0, 0, -1)) and certo
	var encontro := _muro(4, 10)
	for z in range(9, 12):
		for y in 3:
			encontro[Vector3i(7, Y + y, z)] = Mundo.Bloco.TABUA
	return _confere("encontro", _pecas(encontro), [Vector3(6.97, Y + 1.5, 9), Vector3(8.03, Y + 1.5, 9)], [Vector3(5.5, Y + 1.5, 9), Vector3(6.85, Y + 1.5, 9)]) and certo

# Duas paredes em L, com a quina em (10, 8).
func _quina(alto: int, id := Mundo.Bloco.TABUA) -> Dictionary:
	var postos := _muro(4, 10, id, alto)
	for z in range(9, 12):
		for y in alto:
			postos[Vector3i(10, Y + y, z)] = id
	return postos

# O pilar grosso é da casa: mureta, muro solto e bloco sozinho ficam só com a borda fina.
func test_so_a_quina_de_parede_alta_ganha_pilar() -> bool:
	var certo := true
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO]:
		var grosso := [Vector3(11, Y + 0.5, 8.17), Vector3(11, Y + 1.5, 8.17)]
		certo = _confere("casa %d" % id, _pecas(_quina(3, id)), grosso, [], Vector3.RIGHT) and certo
		certo = _confere("mureta %d" % id, _pecas(_quina(2, id)), [Vector3(11, Y + 0.5, 8.03)], grosso, Vector3.RIGHT) and certo
		certo = _confere("ponta do muro %d" % id, _pecas(_muro(4, 10, id)), [Vector3(11, Y + 1.5, 8.03)], [Vector3(11, Y + 1.5, 8.17), Vector3(11, Y + 1.5, 8.83)], Vector3.RIGHT) and certo
	return certo

# J17: a janela ou a porta do lado da quina não come um pedaço do pilar: ele é o mesmo de cima a baixo, nas duas faces.
func test_o_pilar_segue_inteiro_ao_lado_da_janela_e_da_porta() -> bool:
	var certo := true
	var pilar_da_frente := [Vector3(10.83, Y + 0.5, 9), Vector3(10.83, Y + 1.5, 9), Vector3(10.83, Y + 2.5, 9)]
	var pilar_do_lado := [Vector3(11, Y + 0.5, 8.83), Vector3(11, Y + 1.5, 8.83), Vector3(11, Y + 2.5, 8.83)]
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO]:
		for caso: Array in [["janela na frente", [Vector3i(9, Y + 1, 8)], Formas.JANELA + 2], ["janela do lado", [Vector3i(10, Y + 1, 7)], Formas.JANELA], ["vão dos dois lados", [Vector3i(9, Y + 1, 8), Vector3i(10, Y + 1, 7)], Mundo.Bloco.AR],
				["porta na frente", [Vector3i(9, Y, 8), Vector3i(9, Y + 1, 8)], Mundo.Bloco.AR], ["porta do lado", [Vector3i(10, Y, 7), Vector3i(10, Y + 1, 7)], Mundo.Bloco.AR]]:
			var casa := _muro(4, 10, id)
			for z in range(4, 8):
				for y in 3:
					casa[Vector3i(10, Y + y, z)] = id
			for p: Vector3i in caso[1]:
				casa[p] = caso[2]
			var pecas := _pecas(casa)
			certo = _confere("%s, a frente, %d" % [caso[0], id], pecas, pilar_da_frente, []) and certo
			certo = _confere("%s, o lado, %d" % [caso[0], id], pecas, pilar_do_lado, [], Vector3.RIGHT) and certo
	# e o batente de um vão no meio da parede reta segue fino, com ou sem coisa atrás dela
	var reta := _muro(4, 10)
	reta[Vector3i(7, Y + 1, 8)] = Mundo.Bloco.AR
	for y in 3:
		reta[Vector3i(6, Y + y, 7)] = Mundo.Bloco.TABUA
	return _confere("batente", _pecas(reta), [Vector3(6.97, Y + 1.5, 9)], [Vector3(6.83, Y + 0.5, 9), Vector3(6.83, Y + 1.5, 9), Vector3(6.83, Y + 2.5, 9), Vector3(8.17, Y + 1.5, 9)]) and certo

func test_moldura_do_vao() -> bool:
	var muro := _muro(3, 12, Mundo.Bloco.TABUA, 4)
	for x: int in [6, 7]:  # janela de dois de largo
		muro.erase(Vector3i(x, Y + 1, 8))
	for y in 2:  # e uma porta
		muro.erase(Vector3i(10, Y + y, 8))
	var com := [Vector3(5.97, Y + 1.5, 9), Vector3(8.03, Y + 1.5, 9), Vector3(6.5, Y + 0.97, 9), Vector3(7.5, Y + 0.97, 9), Vector3(6.5, Y + 2.03, 9), Vector3(7.5, Y + 2.03, 9)]
	com.append_array([Vector3(5.97, Y + 0.97, 9), Vector3(8.03, Y + 0.97, 9), Vector3(5.97, Y + 2.03, 9), Vector3(8.03, Y + 2.03, 9)])  # os quatro cantos da moldura fecham
	com.append_array([Vector3(9.97, Y + 0.5, 9), Vector3(9.97, Y + 1.5, 9), Vector3(11.03, Y + 1.5, 9), Vector3(10.5, Y + 2.03, 9), Vector3(11.03, Y + 2.03, 9)])
	return _confere("vão", _pecas(muro), com, [Vector3(5.4, Y + 1.5, 9), Vector3(6.5, Y + 2.6, 9), Vector3(8.5, Y + 1.5, 9), Vector3(5.85, Y + 1.5, 9)])

# O piso de cima, encostado na parede por dentro, aparece na rua como duas vigas. Num monte cheio de tábua não aparece nada no meio.
func test_viga_do_andar() -> bool:
	var casa := {}
	for x in range(3, 10):
		for z in range(4, 9):
			for y in 7:
				if x in [3, 9] or z in [4, 8] or y == 3:
					casa[Vector3i(x, Y + y, z)] = Mundo.Bloco.TABUA
	var certo := _confere("andar", _pecas(casa), [Vector3(6.5, Y + 3.03, 9), Vector3(6.5, Y + 3.97, 9), Vector3(3.5, Y + 3.03, 9), Vector3(9.5, Y + 3.97, 9)],
		[Vector3(6.5, Y + 3.5, 9), Vector3(6.5, Y + 2.9, 9), Vector3(6.5, Y + 4.1, 9), Vector3(9.5, Y + 1.9, 9), Vector3(3.5, Y + 5.1, 9)])
	var monte := {}
	for x in range(3, 6):
		for z in range(6, 9):
			for y in 3:
				monte[Vector3i(x, Y + y, z)] = Mundo.Bloco.TABUA
	return _confere("monte", _pecas(monte), [Vector3(4.5, Y + 2.97, 9)], [Vector3(4.5, Y + 0.97, 9), Vector3(4.5, Y + 1.03, 9), Vector3(4.5, Y + 1.97, 9), Vector3(4.5, Y + 2.03, 9)]) and certo

# Pôr e tirar dá no mesmo que ter montado assim desde o começo, e nada depende da emenda entre dois pedaços do mapa.
func test_remendo_e_divisa() -> bool:
	var m := Mundo.new()
	var muro := _muro(12, 20)
	for p: Vector3i in muro:
		m.definir_bloco(p, muro[p])
	var inteira := str(MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0))
	m.definir_bloco(Vector3i(15, Y + 1, 8), Mundo.Bloco.AR)
	var furada := str(MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0))
	m.definir_bloco(Vector3i(15, Y + 1, 8), Mundo.Bloco.TABUA)
	var certo := inteira != furada and str(MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)) == inteira
	m.free()
	if not certo:
		print("   o remendo não ficou igual")
	var no_meio := _pecas(_muro(3, 11), [Vector3i.ZERO])
	var na_divisa := _pecas(muro)
	if no_meio.size() != na_divisa.size():
		print("   na divisa são %d triângulos, no meio %d" % [na_divisa.size(), no_meio.size()])
		certo = false
	return _confere("divisa", na_divisa, [Vector3(15.95, Y + 2.97, 9), Vector3(16.05, Y + 2.97, 9)], [Vector3(15.95, Y + 1.5, 9), Vector3(16.05, Y + 1.5, 9)]) and certo

# Morro, ruína, caverna e tábua lisa continuam como eram.
func test_so_a_parede_se_emenda() -> bool:
	for id: int in [Mundo.Bloco.PEDRA, Mundo.Bloco.TERRA, Mundo.Bloco.RUINA, Mundo.Bloco.LISA, Mundo.Bloco.CARVAO, Mundo.Bloco.NEVE]:
		if not _pecas(_muro(4, 10, id)).is_empty():
			print("   o bloco ", id, " ganhou viga")
			return false
	return true

# Encaixe: nada passa de um palmo da parede, e nenhuma peça está do avesso.
func test_rente_e_viradas_pra_fora() -> bool:
	for id: int in [Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO]:
		var muro := _muro(4, 10, id)
		muro.erase(Vector3i(7, Y + 1, 8))
		for t: Array in _pecas(muro):
			if (t[2] - t[0]).cross(t[1] - t[0]).dot(t[3]) <= 0.0:
				print("   peça do avesso em ", t)
				return false
			for q: Vector3 in t.slice(0, 3):
				if q.x < 3.9 or q.x > 11.1 or q.z < 7.9 or q.z > 9.1 or q.y < Y - 0.03 or q.y > Y + 3.03:
					print("   peça longe da parede: ", q)
					return false
	return true

# O celular é fraco: uma casa de 8 x 7 com três de alto não passa do que custava com a viga grossa.
func test_uma_casa_custa_pouco() -> bool:
	var casa := {}
	for x in range(3, 11):
		for z in range(3, 10):
			for y in 3:
				if x in [3, 10] or z in [3, 9]:
					casa[Vector3i(x, Y + y, z)] = Mundo.Bloco.TABUA
	for v: Vector3i in [Vector3i(5, Y, 9), Vector3i(5, Y + 1, 9), Vector3i(8, Y + 1, 9), Vector3i(3, Y + 1, 6), Vector3i(10, Y + 1, 6), Vector3i(6, Y + 1, 3)]:
		casa.erase(v)
	var quantos := _pecas(casa).size()
	if quantos > TETO or quantos < 200:
		print("   são ", quantos, " triângulos de borda")
	return quantos >= 200 and quantos <= TETO

# O navio afundado é tábua velha, e não casa.
func test_o_naufragio_fica_liso() -> bool:
	for semente: int in [777, 12345]:
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "partida")[0]
		var blocos := Ilha.new(info, semente).levantar().trecho.blocos
		if blocos.count(Mundo.Bloco.TABUA) > 0 or blocos.count(Mundo.Bloco.LISA) < 10:
			print("   o naufrágio tem ", blocos.count(Mundo.Bloco.TABUA), " de parede e ", blocos.count(Mundo.Bloco.LISA), " lisos")
			return false
	return true

# Casa não é caverna: dentro de uma torre alta o sol ainda conta, e a rocha de verdade continua valendo.
func test_dentro_da_casa_nao_e_caverna() -> bool:
	var m := Mundo.new()
	for x in range(40, 47):
		for z in range(40, 47):
			for y in 12:
				if y == 0 or y == 11 or x in [40, 46] or z in [40, 46]:
					m.definir_bloco(Vector3i(x, 10 + y, z), Mundo.Bloco.PEDRA if y == 0 else Mundo.Bloco.TABUA)
	var dentro := Vector3(43.5, 11.5, 43.5)
	var certo: bool = m.camada(dentro) == 1 and m.fundo(dentro) > 0.0
	for x in range(40, 47):
		for z in range(40, 47):
			m.definir_bloco(Vector3i(x, 22, z), Mundo.Bloco.PEDRA)
	certo = certo and m.camada(dentro) == Mundo.SEM_SOL
	m.free()
	return certo
