extends RefCounted
# O corpo inteiro do ogro (tarefa H7): o pé que planta, o porrete nas duas mãos, o barulho no pé que bate, o ponto fraco, e a queda. A luta é do test_ogro.gd.

const DT := 1.0 / 60.0
const PE := 34

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	m = Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 160.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = Vector3(20.5, PE, 20.5)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	Jogo.fauna = fauna

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _ogro(onde := Vector3(40.5, PE, 40.5)) -> Ogro:
	var o: Ogro = fauna.criar("ogro", onde)
	o._modelo.rotation.y = 0.0
	return o

func _junta(o: Ogro, nome: String) -> Vector3:
	return o.no_mundo() * o._vivo.corpo.agora(nome).origin

func _golpear(o: Ogro, qual: String, fase: int, p: float, quadros := 60) -> void:
	o.ataque.golpe = o.dados()["golpes"][qual]
	for i in quadros:
		o.ataque.fase = fase as Ataque.Fase
		o.ataque.p = p
		o._animar_vivo(DT)

func _ponta(o: Ogro) -> Vector3:
	return o._vivo.corpo.agora("porrete") * Vector3(0, 1.6, 0)

# Passeando, correndo na fúria, na investida, e com o quadro comprido do celular.
func test_o_pe_preso_nao_escorrega() -> bool:
	_montar()
	var certo := []
	for caso: Array in [[1.3, 0.0, DT], [2.6, 0.5, DT], [4.0, 0.0, DT], [4.0, 0.6, 1.0 / 25.0], [10.6, 0.0, DT]]:
		var o := _ogro(Vector3(40.5, PE, 30.5))
		var preso := {}
		var desliza := 0.0
		var afunda := 0.0
		var passos := 0
		var dt: float = caso[2]
		for k in int(4.0 / dt):
			var quer := Vector3(0, 0, caso[0]).rotated(Vector3.UP, k * dt * caso[1])
			o.corpo.mover(quer, dt)
			o._virar(quer, dt)
			o.position = o.corpo.position
			o._animar_vivo(dt)
			for i in 2:
				var q: CorpoVivo.Perna = o._vivo.pernas[i]
				var bola := _junta(o, o._vivo.corpo.nomes()[q.ossos[3]])
				if not q.no_chao():
					passos += int(preso.has(i))
					preso.erase(i)
				elif preso.has(i):
					desliza = maxf(desliza, Vector2(bola.x - preso[i].x, bola.z - preso[i].z).length())
				else:
					preso[i] = bola
				if q.no_chao():
					afunda = maxf(afunda, PE - bola.y)
		certo.append(desliza < 0.02 and afunda < 0.03 and passos >= 4 and (o._vivo as CorpoDeOgro).toques >= passos - 2)
		if not certo[-1]:
			print(caso, " desliza ", desliza, " afunda ", afunda, " passos ", passos, " toques ", (o._vivo as CorpoDeOgro).toques)
		fauna.sumir(o)
	_limpar()
	return _deu(certo)

# O aviso de cada golpe se lê de longe: um vai pro alto, o outro abre pro lado, no terceiro o corpo abaixa.
func test_cada_aviso_e_um() -> bool:
	_montar()
	var o := _ogro()
	for i in 60:
		o._animar_vivo(DT)
	var cabeca: float = o._vivo.corpo.agora("cabeca").origin.y
	_golpear(o, "porretada", Ataque.Fase.AVISA, 0.95)
	var duas := o._vivo.corpo.agora("mao_e").origin.distance_to(o._vivo.corpo.agora("porrete").origin)
	var certo := [_ponta(o).y > 3.6, duas < 0.62]
	_golpear(o, "porretada", Ataque.Fase.BATE, 1.0, 20)
	certo.append_array([_ponta(o).y < 0.7, _ponta(o).z > 1.8])
	_golpear(o, "varrida", Ataque.Fase.AVISA, 0.95)
	certo.append_array([_ponta(o).x < -0.8, _ponta(o).z < -0.5, _ponta(o).y < 2.6])
	_golpear(o, "varrida", Ataque.Fase.BATE, 1.0, 20)
	certo.append(_ponta(o).z > 1.0)
	_golpear(o, "investida", Ataque.Fase.AVISA, 0.95)
	certo.append(o._vivo.corpo.agora("cabeca").origin.y < cabeca - 0.35)
	if certo.has(false):
		print("mão ", duas, " ponta ", _ponta(o), " cabeça ", o._vivo.corpo.agora("cabeca").origin.y, " de ", cabeca)
	_limpar()
	return _deu(certo)

# O guarda da ruína é o mesmo corpo: o olho dele fica na pele da barriga, e vai junto quando ele se curva.
func test_o_ponto_fraco_fica_na_pele() -> bool:
	_montar()
	var o := _ogro()
	var no := o._junta("corpo")
	for i in 40:
		o._animar_vivo(DT)
	var no_corpo: Vector3 = Vector3(0, 1.72, 0.74) - o._pivo("corpo")
	var de_pe := no.transform * no_corpo
	var pele := o._vivo.corpo.encostar(Vector3(0, de_pe.y, 4.0), Vector3(0, 0, -1))
	_golpear(o, "porretada", Ataque.Fase.DESCANSA, 0.3)
	var curvado := no.transform * no_corpo
	var certo := [not pele.is_empty() and absf((pele[1] as Vector3).z - de_pe.z) < 0.08, curvado.y < de_pe.y - 0.2]
	if certo.has(false):
		print("de pé ", de_pe, " pele ", pele, " curvado ", curvado)
	_limpar()
	return _deu(certo)

# Cambaleia, cai de joelhos, e de cara: nada dele fica embaixo da terra.
func test_a_queda() -> bool:
	_montar()
	var o := _ogro()
	o._animar_vivo(DT)
	var v := o._vivo
	var altos := []
	v.derrubar(1.0)
	for i in int(3.0 / DT):
		v.posar("", null, 0.0, DT)
		v.passar(DT, o.no_mundo(), Vector3.ZERO, o._chao_em)
		if i in [6, 84, 170]:
			altos.append(v.corpo.agora("cabeca").origin.y)
	var certo := [altos[0] > 2.0, altos[1] < altos[0] - 0.4, altos[1] > 1.2, altos[2] < 0.9]
	for nome: String in ["cabeca", "peito", "quadril", "mao_e", "mao_d", "dedos_e", "dedos_d"]:
		certo.append(v.corpo.agora(nome).origin.y > 0.0)
	if certo.has(false):
		print("cabeça ", altos)
	_limpar()
	return _deu(certo)
