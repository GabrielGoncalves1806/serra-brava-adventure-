extends RefCounted
# A cabra-montesa (tarefa H17): a marrada joga longe, o escudo segura metade, a parede para a pessoa, e quem não provoca passa em paz.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe: float) -> Cabra:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(longe, 0, 0)
	fauna = Fauna.new()
	fauna.sorte.seed = 5
	fauna.montar(m)
	Jogo.fauna = fauna
	return fauna.criar("cabra", MEIO)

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

func _ate(c: Cabra, condicao: Callable, limite := 8.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		j.corpo.mover(Vector3.ZERO, DT)
		c._physics_process(DT)
		Jogo.tempo += DT
	return condicao.call()

func _provocar(c: Cabra) -> void:
	c.atencao.ultimo = j.corpo.position
	c.atencao.enfurecer()

func test_a_marrada_joga_longe() -> bool:
	var certo := []
	var c := _montar(4.0)
	_provocar(c)
	certo.append(_ate(c, func() -> bool: return j.status.vida < 100.0))
	var onde := j.corpo.position
	_ate(c, func() -> bool: return false, 0.6)
	certo.append_array([is_equal_approx(j.status.vida, 100.0 - c.dados()["golpe"]["dano"]), Fauna._distancia(onde, j.corpo.position) > 2.5, Fauna._distancia(onde, j.corpo.position) < 4.5])
	_limpar()
	c = _montar(4.0)   # com parede atrás, para nela
	for z in range(60, 70):
		for y in 3:
			Jogo.mundo.definir_bloco(Vector3i(70, 34 + y, z), Mundo.Bloco.PEDRA)
	_provocar(c)
	certo.append(_ate(c, func() -> bool: return j.status.vida < 100.0))
	_ate(c, func() -> bool: return false, 0.6)
	certo.append(j.corpo.position.x < 70.0)
	_limpar()
	return _deu(certo)

func test_quem_passa_ao_largo_nao_leva() -> bool:
	var c := _montar(7.0)
	_ate(c, func() -> bool: return false, 8.0)
	var certo := [j.status.vida == 100.0, c.atencao.fase != Atencao.Fase.BRAVO]
	_limpar()
	return _deu(certo)

func test_as_poses_nao_quebram() -> bool:
	var c := _montar(40.0)
	var certo := []
	c._vivo.plantar(c.no_mundo(), c._chao_em)
	for qual: String in ["", "pasta", "alerta", "ameaca", "procura", "enrolado"]:
		for k in 60:
			c._vivo.posar(qual, c.ataque, 1.0, DT)
			c._vivo.passar(DT, c.no_mundo(), Vector3.ZERO, c._chao_em)
		certo.append(c._vivo._g.all(func(t: Transform3D) -> bool: return t.is_finite()))
	_limpar()
	return _deu(certo)
