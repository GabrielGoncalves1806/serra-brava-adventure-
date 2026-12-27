extends RefCounted
# O corpo do Rei da mina (tarefa H12): ele e o carrinho numa pele só. A luta é do test_rei_da_mina.gd.

const DT := 1.0 / 60.0

var pai: Node3D
var v: CorpoDoRei
var onde := Transform3D()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	pai = Node3D.new()
	v = CorpoDoRei.new()
	v.montar(pai)
	v.sorte.seed = 5
	onde = Transform3D()
	v.plantar(onde, Callable())

func _passo(jeito := "", g: Ataque = null, vel := Vector3.ZERO) -> void:
	onde.origin += vel * DT
	v.posar(jeito, g, 0.5, DT)
	v.passar(DT, onde, vel, Callable())

# Passa um golpe inteiro; a cada quadro chama `ve` com a fase e o quanto dela já foi.
func _golpe(qual: String, ve: Callable, bateu := false) -> void:
	var g := Ataque.new(null)
	g.golpe = Animal.ESPECIES["rei_da_mina"]["golpes"][qual]
	for f in 3:
		g.fase = (f + 1) as Ataque.Fase
		var dura: float = g.golpe[["avisa", "bate", "descansa"][f]]
		for k in int(dura / DT):
			g.p = k * DT / dura
			v.bateu = bateu and f == 2
			_passo("", g)
			ve.call(f + 1, g.p)

func _osso(nome: String) -> Transform3D:
	return v.corpo.agora(nome)

# A lanterna se prende no carrinho: em golpe nenhum ela sai de perto de onde a pessoa mira.
func test_a_lanterna_nao_sai_do_lugar() -> bool:
	_montar()
	var lugar := Vector3(0, 0.82, 1.24)
	var pior := [0.0]
	var ve := func(_f: int, _p: float) -> void:
		pior[0] = maxf(pior[0], (_osso("corpo") * (lugar - v.corpo.casa("corpo"))).distance_to(lugar))
	for qual: String in ["picaretada", "disparada", "dinamite"]:
		_golpe(qual, ve, qual == "disparada")
	pai.free()
	return _deu([pior[0] < 0.28], "saiu %.2f m" % pior[0])

# Correndo, virando, rindo e batendo, o pé dele está no fundo do carrinho, e a barriga pra dentro da beira.
func test_ele_nao_sai_do_carrinho() -> bool:
	_montar()
	var pior := [0.0, 0.0]
	var ve := func(_f: int, _p: float) -> void:
		var dentro := _osso("corpo").affine_inverse()
		for l: String in ["_e", "_d"]:
			pior[0] = maxf(pior[0], absf((dentro * _osso("dedos" + l).origin).y - (v.corpo.casa("dedos" + l) - v.corpo.casa("corpo")).y))
		var barriga := dentro * _osso("barriga").origin
		pior[1] = maxf(pior[1], maxf(absf(barriga.x) / 0.85, absf(barriga.z) / 1.1))
	for k in 150:
		onde.basis = Basis(Vector3.UP, sin(k * 0.05))
		_passo("", null, onde.basis.z * (5.0 if k < 100 else 0.0))
		ve.call(0, 0.0)
	for qual: String in ["picaretada", "disparada", "dinamite"]:
		_golpe(qual, ve, true)
	pai.free()
	return _deu([pior[0] < 0.10, pior[1] < 0.6], "pé %.2f m, barriga %.2f" % pior)

func test_a_roda_gira_o_que_andou() -> bool:
	_montar()
	for k in 120:
		_passo("", null, Vector3(0, 0, 3.0))
	var certo := [is_equal_approx(v._rolou, 6.0 / CorpoDoRei.RODA)]
	for k in 4:
		certo.append(absf(_osso("roda_%d" % (k + 1)).origin.y - 0.3) < 0.01)
	pai.free()
	return _deu(certo)

# A dinamite aparece na mão antes de voar, e só aí; a que voa é a mesma, tirada da pele.
func test_a_dinamite_na_mao() -> bool:
	_montar()
	var viu := {}
	_golpe("dinamite", func(f: int, p: float) -> void:
		if p > 0.1: viu[f] = viu.get(f, 0.0) + _osso("banana").basis.get_scale().y)
	var certo := [viu[1] > 10.0, viu[2] < 1.0, viu[3] < 1.0]
	v.jogou()
	_passo()
	certo.append(_osso("banana").basis.get_scale().y > 0.9)
	var solta := Esqueleto.peca("rei_da_mina", ["banana"]).get_aabb()
	certo.append_array([solta.size.y > 0.4, solta.size.y < 0.9, solta.has_point(Vector3.ZERO)])
	pai.free()
	return _deu(certo)

# De frente na pedra, a coroa cai no olho, e antes do próximo golpe já está no lugar.
func test_a_coroa_escorrega_e_volta() -> bool:
	_montar()
	var torta := [0.0, 0.0]
	_golpe("disparada", func(f: int, p: float) -> void:
		var fora := (_osso("cabeca").basis.inverse() * _osso("coroa").basis).get_rotation_quaternion().get_angle()
		if f == 3 and p > 0.3 and p < 0.6: torta[0] = maxf(torta[0], fora)
		torta[1] = fora, true)
	pai.free()
	return _deu([torta[0] > 0.35, torta[1] < 0.12], "%.2f e %.2f" % torta)

# Vencido: ele cai fora do carrinho, a coroa para longe da cabeça, nada entra no chão, e a queda acaba sozinha.
func test_vencido_cada_um_cai_pro_seu_lado() -> bool:
	_montar()
	var q := QuedaDoRei.new()
	q._corpo = v
	v.derrubar(1.0)
	for k in int(QuedaDoRei.PARA_S / DT) + 5:
		q._process(DT)
	var cabeca := _osso("cabeca").origin
	var coroa := _osso("coroa").origin
	var certo := [_osso("barriga").origin.x < -1.8, _osso("corpo").basis.x.y > 0.9, coroa.distance_to(cabeca) > 0.9, absf(coroa.y - 0.04) < 0.03, coroa.x < -1.5]
	for nome: String in v.corpo.nomes():
		if not nome.begins_with("manto") and nome != "picareta":
			certo.append(_osso(nome).origin.y > -0.05)
	for k in int((QuedaDoRei.ACABA_S - QuedaDoRei.PARA_S) / DT) + 5:
		q._process(DT)
	certo.append(q.is_queued_for_deletion())
	q.free()
	pai.free()
	return _deu(certo, "coroa %s cabeça %s" % [coroa, cabeca])
