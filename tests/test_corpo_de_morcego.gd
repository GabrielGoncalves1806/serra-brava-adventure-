extends RefCounted
# O corpo inteiro do morcego (tarefa H21): dorme embrulhado e agarrado no teto, bate a asa pra baixo aberta e pra cima recolhida, e no aviso abre tudo de frente. A luta e o voo são do test_morcego.gd.

const DT := 1.0 / 60.0
const ALTURA := 0.55

var c: CorpoDeMorcego
var em: Node3D
var g: Ataque

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _chao(_x: float, _z: float, _y: float) -> float:
	return 0.0

func _montar(pendurado := false) -> void:
	em = Node3D.new()
	c = CorpoDeMorcego.new()
	c.montar(em)
	c.sorte.seed = 5
	c.pendurado = pendurado
	c.altura = ALTURA
	c.plantar(Transform3D(), _chao)
	g = Ataque.new(null)

func _passar(s: float, jeito := "", raiva := 0.0, cada := Callable()) -> void:
	for i in roundi(s / DT):
		c.posar(jeito, g, raiva, DT)
		c.passar(DT, Transform3D(), Vector3.ZERO, _chao)
		if cada.is_valid():
			cada.call()

# A caixa da pele como está dobrada agora. ossos = só o que é mais deles.
func _caixa(ossos := []) -> AABB:
	var tudo := c.corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var casas := c.corpo.casas()
	var caixa := AABB()
	var achou := false
	for i in pontos.size():
		if not ossos.is_empty() and not c.corpo.nomes()[int(dela[i * 4])] in ossos:
			continue
		var p := Vector3.ZERO
		var soma := 0.0
		for k in range(i * 4, i * 4 + 4):
			var peso := fposmod(dela[k], 1.0)
			p += c._g[int(dela[k])] * (pontos[i] - casas[int(dela[k])]) * peso
			soma += peso
		caixa = caixa.expand(p / soma) if achou else AABB(p / soma, Vector3.ZERO)
		achou = true
	return caixa

func test_uma_pele_so() -> bool:
	_montar()
	var malhas := em.find_children("*", "MeshInstance3D", true, false)
	var faces: int = (malhas[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	em.free()
	return _deu([malhas.size() == 1, faces < 1300], "malhas %d faces %d" % [malhas.size(), faces])

# Agarrado no teto, sem entrar nele, embrulhado e de olho fechado. Desconfiou, o olho abre; encarando, abre as asas ainda pendurado.
func test_dorme_embrulhado_no_teto() -> bool:
	_montar(true)
	c._t = 0.0
	_passar(1.0, "dorme")
	var dorme := _caixa()
	var fechado := c._pisca
	_passar(0.8, "alerta")
	c._pisca_em = 1.0
	_passar(0.4, "alerta")
	var aberto := c._pisca
	_passar(1.0, "ameaca", 1.0)
	var abre := _caixa()
	em.free()
	return _deu([dorme.end.y < ALTURA + 0.03, dorme.end.y > ALTURA - 0.06, dorme.size.x < 0.75, fechado > 0.95, aberto < 0.05, abre.size.x > dorme.size.x + 0.5, abre.end.y < ALTURA + 0.25],
		"dorme %s abre %s olho %.2f %.2f" % [dorme, abre, fechado, aberto])

# Numa batida a ponta da asa anda bem mais de meio metro; e descendo a asa é mais comprida do que subindo: é o que empurra o ar.
func test_a_asa_desce_aberta_e_sobe_recolhida() -> bool:
	_montar()
	_passar(1.0)
	var alto := [INF, -INF]
	var larga := {"desce": [], "sobe": []}
	_passar(1.0, "", 0.0, func() -> void:
		var ponta := c._g[c.osso["mao_e"]] * Vector3(0.50, -0.03, 0.01)
		alto[0] = minf(alto[0], ponta.y)
		alto[1] = maxf(alto[1], ponta.y)
		var ombro := c._g[c.osso["braco_e"]].origin
		if absf(sin(c._bate_em)) < 0.5:
			larga["desce" if cos(c._bate_em) < 0.0 else "sobe"].append(ponta.distance_to(ombro)))
	var media := func(v: Array) -> float: return v.reduce(func(a: float, x: float) -> float: return a + x, 0.0) / v.size()
	var desce: float = media.call(larga["desce"])
	var sobe: float = media.call(larga["sobe"])
	em.free()
	return _deu([alto[1] - alto[0] > 0.6, desce > sobe + 0.08], "ponta de %.2f a %.2f, comprida %.2f descendo e %.2f subindo" % [alto[0], alto[1], desce, sobe])

# O aviso se lê de longe: as asas abertas de frente, mais largas que altas, e a boca aberta. No mergulho elas vão pra trás.
func test_o_aviso_abre_e_o_mergulho_fecha() -> bool:
	_montar()
	_passar(0.5)
	g.golpe = Animal.ESPECIES["morcego"]["golpe"]
	g.fase = Ataque.Fase.AVISA
	g.p = 0.7
	_passar(0.4)
	var aviso := _caixa()
	var boca := c._g[c.osso["mandibula"]].basis.get_euler().x - c._g[c.osso["cabeca"]].basis.get_euler().x
	g.fase = Ataque.Fase.BATE
	g.p = 0.6
	_passar(0.3)
	var mergulho := _caixa()
	em.free()
	return _deu([aviso.size.x > 1.1, aviso.size.y > 0.8, absf(boca) > 0.3, mergulho.size.x < aviso.size.x - 0.3], "aviso %s mergulho %s boca %.2f" % [aviso, mergulho, boca])
