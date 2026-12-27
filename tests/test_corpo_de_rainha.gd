extends RefCounted
# O corpo da Aranha-rainha (tarefa W36): os oito pés que plantam e não escorregam, a onda do passo, pendurada nos fios, de costas no chão sem afundar, e nenhum pulo de uma pose pra outra.

const DT := 1.0 / 60.0

var quieto := Ataque.new(null)

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _nova(alto := false) -> CorpoDeRainha:
	var c := CorpoDeRainha.new()
	c.pendurada = alto
	c.segura = (func(p: Vector3) -> Vector3: return Vector3(p.x, PoseDeRainha.ALTO, p.z)) if alto else (func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
	c.montar(Node3D.new())
	return c

func _soltar(c: CorpoDeRainha) -> void:
	c.corpo.pele.get_parent().free()

# A ponta da perna, contada do pé dela.
func _ponta(c: CorpoDeRainha, q: CorpoDeRainha.Perna) -> Vector3:
	return c.corpo.agora(q.ossos[2]) * q.ponta

# Andando em curva: pé apoiado não sai do lugar, dois vizinhos nunca estão no ar juntos, no máximo quatro no ar, e todos dão passo.
func test_o_pe_planta_e_anda_em_onda() -> bool:
	var c := _nova()
	var escorrega := 0.0
	var juntos := 0
	var no_ar := 0
	var passos := {}
	var longe := 0.0
	for k in 60 * 6:
		var anda := Vector3(sin(k / 90.0), 0, cos(k / 90.0)) * (1.2 if k < 180 else 3.2)
		c.onde = Transform3D(Basis(Vector3.UP, atan2(anda.x, anda.z)), c.onde.origin + anda * DT)
		var antes := {}
		for q in c._pernas:
			antes[q] = [q.p, q.planta]
		c.passar(quieto, "", anda, Vector3.ZERO, DT)
		c.vestir(0.0, 0.0)
		var ar := 0
		for n in c._pernas.size():
			var q := c._pernas[n]
			if k > 0 and q.p >= 1.0 and antes[q][0] >= 1.0:
				escorrega = maxf(escorrega, q.planta.distance_to(antes[q][1]))
				longe = maxf(longe, (c.onde * _ponta(c, q)).distance_to(q.planta))
			if q.p < 1.0:
				ar += 1
				passos[n] = true
				if n + 2 < c._pernas.size() and minf(q.p, c._pernas[n + 2].p) < 0.6 and maxf(q.p, c._pernas[n + 2].p) < 0.6:
					juntos += 1
		no_ar = maxi(no_ar, ar)
	_soltar(c)
	return _deu([escorrega < 0.0001, longe < 0.06, juntos == 0, no_ar in [2, 3, 4], passos.size() == 8], "escorrega %f, longe da planta %f, juntos %d, no ar %d, pernas %d" % [escorrega, longe, juntos, no_ar, passos.size()])

# Parada, os pés param de andar.
func test_parada_ela_sossega() -> bool:
	var c := _nova()
	for k in 40:
		c.onde.origin.z += 3.0 * DT
		c.passar(quieto, "", Vector3(0, 0, 3), Vector3.ZERO, DT)
	for k in 90:
		c.passar(quieto, "", Vector3.ZERO, Vector3.ZERO, DT)
	var antes := c.pisou
	for k in 240:
		c.passar(quieto, "", Vector3.ZERO, Vector3.ZERO, DT)
	var certo := [c.pisou == antes]
	_soltar(c)
	return _deu(certo)

# Pendurada: as oito pontas nos fios, o corpo embaixo delas e de barriga pra cima. A cabeça é a ponta mais baixa.
func test_pendurada_nos_fios() -> bool:
	var c := _nova(true)
	c.saltar("", 0, 0.0, 1.0)
	c.vestir(0.0, 0.0)
	var pior := 0.0
	for q in c._pernas:
		pior = maxf(pior, absf(_ponta(c, q).y - PoseDeRainha.ALTO))
	var peito := c.corpo.agora("peito")
	var certo := [pior < 0.06, peito.basis.y.y < -0.8, peito.origin.y < PoseDeRainha.ALTO - 0.9, c.corpo.agora("cabeca").origin.y < c.corpo.agora("rabicho").origin.y]
	_soltar(c)
	return _deu(certo, "%f" % pior)

# Nem o corpo nem a perna entram no chão, em pose nenhuma, e de costas ela encosta nele.
func test_nao_afunda_no_chao() -> bool:
	var c := _nova()
	var certo := []
	for caso: Array in [["", 0, 0.0], ["ameaca", 0, 0.0], ["bote", 1, 1.0], ["bote", 3, 0.0], ["cuspe", 1, 1.0], ["varrida", 2, 0.5], ["queda", 3, 0.03], ["queda", 3, 0.3], ["queda", 3, 0.7], ["queda", 3, 0.92], ["morta", 0, 0.0]]:
		for t: float in [0.7, 2.0]:
			c.saltar(caso[0], caso[1], caso[2], t)
			c.vestir(0.0, 0.0)
			var y := _mais_baixo(c.corpo)
			if y < -0.16 or caso[0] in ["queda", "morta"] and caso[2] < 0.8 and y > 0.1:
				certo.append("%s %d %.2f t %.1f: %.2f" % [caso[0], caso[1], caso[2], t, y])
	_soltar(c)
	return _deu([certo.is_empty()], str(certo))

func _mais_baixo(e: Esqueleto) -> float:
	var tudo := e.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var pior := INF
	for v in range(0, pontos.size(), 3):
		var y := 0.0
		var p := Vector4(pontos[v].x, pontos[v].y, pontos[v].z, 1.0)
		for k in 4:
			y += e._linhas[int(dela[v * 4 + k]) * 3 + 1].dot(p) * fposmod(dela[v * 4 + k], 1.0) / 0.998
		pior = minf(pior, y)
	return pior

# Cai, se debate, se vira e volta a andar: osso nenhum dá um salto de um quadro pro outro, e ela acaba de pé.
func test_da_queda_ate_ficar_de_pe_sem_pulo() -> bool:
	var c := _nova(true)
	c.onde.origin.y = 3.0
	c.segura = Callable()
	var pior := 0.0
	var qual := ""
	var antes := {}
	var golpe := Ataque.new(null)
	golpe.golpe = {"jeito": "queda"}
	for k in 60 * 8:
		var jeito := ""
		if k == 30:
			c.pendurada = false
		if k >= 30 and k < 60:
			jeito = "cai"
			c.onde.origin.y = maxf(0.0, c.onde.origin.y - 0.1)
		golpe.fase = Ataque.Fase.DESCANSA if k >= 60 and k < 360 else Ataque.Fase.NADA
		golpe.p = clampf((k - 60) / 300.0, 0.0, 1.0)
		c.passar(golpe, jeito, Vector3.ZERO, Vector3.ZERO, DT)
		c.vestir(0.0, 0.0)
		for nome: String in ["peito", "bunda", "cabeca", "canela_1_e", "pe_4_d"]:
			var agora := c.corpo.agora(nome).basis.get_rotation_quaternion()
			if antes.has(nome) and k > 1:
				var giro: float = antes[nome].angle_to(agora)
				if giro > pior:
					pior = giro
					qual = "%s no quadro %d" % [nome, k]
			antes[nome] = agora
	var certo := [pior < 0.8, c.corpo.agora("peito").basis.y.y > 0.95]
	_soltar(c)
	return _deu(certo, "%.2f rad: %s" % [pior, qual])
