extends RefCounted
# A raposa (tarefa H16): só pega carne do chão, larga quando se chega nela, e nunca mexe na mochila.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 30.0

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe: float) -> Raposa:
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
	return fauna.criar("raposa", MEIO)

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

func _ate(r: Raposa, condicao: Callable, limite: float) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		r._physics_process(DT)
		Jogo.tempo += DT
	return condicao.call()

func _no_chao(id: StringName) -> int:
	return Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.id == id).reduce(func(soma: int, d: Drop) -> int: return soma + d.n, 0)

func test_pega_uma_do_chao_e_foge() -> bool:
	var r := _montar(14.0)
	Jogo.drops.soltar(&"carne", 3, MEIO + Vector3(4, 0.5, 5))
	Jogo.drops.soltar(&"pedra", 5, MEIO + Vector3(1, 0.5, 1))
	j.inventario.adicionar(&"carne", 7)
	var certo := [_ate(r, func() -> bool: return r.na_boca != &"", 14.0)]
	certo.append_array([r.na_boca == &"carne", _no_chao(&"carne") == 2, _no_chao(&"pedra") == 5])
	var antes := Fauna._distancia(r.corpo.position, j.corpo.position)
	_ate(r, func() -> bool: return false, 3.0)
	certo.append(Fauna._distancia(r.corpo.position, j.corpo.position) > antes + 6.0)
	certo.append_array([_ate(r, func() -> bool: return r.na_boca == &"", 40.0), _no_chao(&"carne") == 2, j.inventario.contar(&"carne") == 7])   # comeu a dela, em paz
	_ate(r, func() -> bool: return false, 15.0)
	certo.append(_no_chao(&"carne") == 2)   # e por um tempo não volta
	_limpar()
	return _deu(certo)

func test_larga_quando_se_chega_nela() -> bool:
	var r := _montar(14.0)
	Jogo.drops.soltar(&"assada", 1, MEIO + Vector3(4, 0.5, 5))
	var certo := [_ate(r, func() -> bool: return r.na_boca == &"assada", 14.0), _no_chao(&"assada") == 0]
	j.corpo.position = r.corpo.position + Vector3(2.0, 0, 0)
	r._physics_process(DT)
	certo.append_array([r.na_boca == &"", _no_chao(&"assada") == 1])
	_limpar()
	r = _montar(14.0)   # flechada ou pancada de longe também
	Jogo.drops.soltar(&"carne", 1, MEIO + Vector3(4, 0.5, 5))
	certo.append(_ate(r, func() -> bool: return r.na_boca != &"", 14.0))
	r.apanhar(1.0, j.corpo.position)
	certo.append_array([r.na_boca == &"", _no_chao(&"carne") == 1])
	_limpar()
	return _deu(certo)

func test_com_gente_do_lado_ela_nao_vem() -> bool:
	var r := _montar(9.0)
	Jogo.drops.soltar(&"carne", 1, MEIO + Vector3(7, 0.5, 0))
	var certo := [not _ate(r, func() -> bool: return r.na_boca != &"", 8.0), _no_chao(&"carne") == 1]
	_limpar()
	r = _montar(4.0)   # e foge de quem chega perto
	_ate(r, func() -> bool: return false, 3.0)
	certo.append(Fauna._distancia(r.corpo.position, j.corpo.position) > 9.0)
	_limpar()
	return _deu(certo)

func test_as_poses_nao_quebram() -> bool:
	var r := _montar(40.0)
	var certo := []
	r._vivo.plantar(r.no_mundo(), r._chao_em)
	for qual: String in ["", "pasta", "alerta", "espreita", "leva", "come", "mergulha", "enrolado"]:
		for k in 90:
			r._vivo.posar(qual, r.ataque, 0.0, DT)
			r._vivo.passar(DT, r.no_mundo(), Vector3.ZERO, r._chao_em)
		certo.append(r._vivo._g.all(func(t: Transform3D) -> bool: return t.is_finite()))
	_limpar()
	return _deu(certo)
