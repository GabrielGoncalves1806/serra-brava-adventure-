extends RefCounted
# O corpo inteiro do sapo gigante (tarefa H20): pula de perna esticada, o papo cheio não fura a boca, a língua sai de dentro dela, e no chão ele não afunda. A luta é do test_sapo.gd.

const DT := 1.0 / 60.0

var c: CorpoDeSapo
var em: Node3D
var onde := Transform3D()
var g := Ataque.new(null)

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	em = Node3D.new()
	c = CorpoDeSapo.new()
	c.montar(em)
	onde = Transform3D()
	c.plantar(onde, _chao)
	g = Ataque.new(null)

func _chao(_x: float, _z: float, _y: float) -> float:
	return 0.0

func _passar(s: float, jeito := "", raiva := 0.0, cada := Callable()) -> void:
	for i in roundi(s / DT):
		c.posar(jeito, g, raiva, DT)
		c.passar(DT, onde, Vector3.ZERO, _chao)
		if cada.is_valid():
			cada.call()

func _golpe(nome: String, fase: Ataque.Fase, p: float) -> void:
	g.golpe = Animal.ESPECIES["sapo"]["golpes"][nome]
	g.fase = fase
	g.p = p

# A pele como está dobrada agora: osso que manda em cada ponto -> pontos, contados do pé dele.
func _pele() -> Dictionary:
	var tudo := c.corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var casas := c.corpo.casas()
	var saida := {}
	for i in pontos.size():
		var p := Vector3.ZERO
		var soma := 0.0
		for k in range(i * 4, i * 4 + 4):
			var peso := fposmod(dela[k], 1.0)
			p += c._g[int(dela[k])] * (pontos[i] - casas[int(dela[k])]) * peso
			soma += peso
		saida.get_or_add(c.corpo.nomes()[int(dela[i * 4])], PackedVector3Array()).append(p / soma)
	return saida

func _mais(pele: Dictionary, eixo: int, alto: bool, ossos := []) -> float:
	var v := -INF if alto else INF
	for o: String in pele:
		if ossos.is_empty() or o in ossos:
			for p: Vector3 in pele[o]:
				v = maxf(v, p[eixo]) if alto else minf(v, p[eixo])
	return v

func test_uma_pele_so() -> bool:
	_montar()
	var malhas := em.find_children("*", "MeshInstance3D", true, false)
	var faces: int = (malhas[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	em.free()
	return _deu([malhas.size() == 1, faces < 2000], "malhas %d faces %d" % [malhas.size(), faces])

# Encarando ou coaxando, o papo enche pra baixo e pra frente: nunca aparece por cima do beiço, nem entra na boca aberta do bote da língua.
func test_o_papo_cheio_nao_fura_a_boca() -> bool:
	var certo := []
	for caso: String in ["ameaca", "coaxa", "lingua"]:
		_montar()
		if caso == "lingua":
			_golpe("lingua", Ataque.Fase.AVISA, 0.5)
		c.coaxa = 1.0 if caso == "coaxa" else 0.0
		_passar(1.0, "ameaca" if caso == "ameaca" else "", 1.0)
		var volta := c._g[c.osso["queixo"]].affine_inverse()   # visto do queixo: o beiço fica em y = 0
		var alto := -INF
		for p: Vector3 in _pele()["papo"]:
			alto = maxf(alto, (volta * p).y)
		certo.append(_deu([alto < 0.0, c._papo > 1.3], "%s: %.3f acima do beiço, papo %.2f" % [caso, alto, c._papo]))
		em.free()
	return _deu(certo)

# De boca fechada não aparece nada da cor de dentro dela: a garganta fica acima do queixo.
func test_a_garganta_nao_vaza_no_pescoco() -> bool:
	_montar()
	_passar(0.5)
	var tudo := c.corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = tudo[Mesh.ARRAY_COLOR]
	var baixo := INF
	var quantos := 0
	for i in pontos.size():
		var cor := cores[i]
		if cor.r > cor.g * 2.2 and cor.r < 0.72 and pontos[i].y < 1.0:   # vinho; a bochecha e a flor são mais claras
			baixo = minf(baixo, pontos[i].y)
			quantos += 1
	em.free()
	return _deu([quantos > 0, baixo > 0.55], "%d pontos, o mais baixo em %.2f" % [quantos, baixo])

# Agachado, esparramado ou encarando, nada dele entra no chão.
func test_nao_afunda_no_chao() -> bool:
	var certo := []
	for caso: Array in [["", 0, 0.0], ["ameaca", 0, 0.0], ["barrigada", Ataque.Fase.AVISA, 0.9], ["barrigada", Ataque.Fase.DESCANSA, 0.2], ["lingua", Ataque.Fase.AVISA, 0.9], ["lingua", Ataque.Fase.DESCANSA, 0.2]]:
		_montar()
		if caso[1] != 0:
			_golpe(caso[0], caso[1], caso[2])
		_passar(0.7, "" if caso[1] != 0 else caso[0], 1.0)
		var baixo := _mais(_pele(), Vector3.AXIS_Y, false)
		certo.append(_deu([baixo > -0.06], "%s: %.3f" % [caso, baixo]))
		em.free()
	return _deu(certo)

# No meio do pulo a perna de trás passa de duas vezes o que mede dobrada, as mãos vão pra frente, e o corpo todo sai do chão; pousado, tudo volta.
func test_o_pulo_estica_a_perna() -> bool:
	_montar()
	_passar(0.5)
	var parado := _mais(_pele(), Vector3.AXIS_Z, false)
	var comprido := {"atras": INF, "baixo": -INF}
	for i in roundi(Sapo.SALTO_S / DT):
		c.pulo = (i + 1) * DT / Sapo.SALTO_S
		c.posar("", g, 0.0, DT)
		c.passar(DT, onde, Vector3(0, 0, 2), _chao)
		if c.pulo > 0.18 and c.pulo < 0.42:
			comprido["atras"] = minf(comprido["atras"], _mais(_pele(), Vector3.AXIS_Z, false))
			comprido["baixo"] = maxf(comprido["baixo"], _mais(_pele(), Vector3.AXIS_Y, false))
	c.pulo = 0.0
	_passar(0.6)
	var depois := c.patas.map(func(q: CorpoDeSapo.Pata) -> float: return (c._g[q.ossos[2]].origin - q.casa).length())
	em.free()
	return _deu([comprido["atras"] < parado - 0.6, comprido["baixo"] > 0.15, depois.max() < 0.12], "parado %.2f pulo %s depois %s" % [parado, comprido, depois])

# A língua sai do meio da boca aberta, na frente dele, e não do olho nem do pescoço.
func test_a_lingua_sai_da_boca() -> bool:
	_montar()
	_golpe("lingua", Ataque.Fase.BATE, 0.5)
	_passar(0.4)
	var boca := c.boca()
	var cima := c._g[c.osso["cabeca"]] * Vector3(0, 0, 0.7)
	var baixo := c._g[c.osso["queixo"]] * Vector3(0, 0, 0.7)
	em.free()
	return _deu([boca.y < cima.y - 0.1, boca.y > baixo.y + 0.1, boca.z > 0.3, cima.y - baixo.y > 0.5], "boca %s entre %s e %s" % [boca, baixo, cima])
