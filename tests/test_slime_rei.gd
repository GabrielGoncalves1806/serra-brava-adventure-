extends RefCounted
# O slime rei (tarefa H15): o pulão cai onde o círculo mostra, quem sai dele escapa, ele encolhe e solta filhotes, e só ele dá o trampolim. Onde mora: test_redutos.gd.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe := 6.0) -> SlimeRei:
	m = Mundo.new()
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
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(longe, 0, 0)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._matilha_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)
	var r: SlimeRei = fauna.criar("slime_rei", MEIO)
	r.casa = MEIO
	return r

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _bravo(r: SlimeRei) -> void:
	r.atencao.ultimo = j.corpo.position
	r.atencao.enfurecer()

func _passo(anda := Vector3.ZERO) -> void:
	j.corpo.mover(anda, DT)
	for a: Animal in fauna.bichos.duplicate():
		a._physics_process(DT)
	Jogo.tempo += DT

func _ate(condicao: Callable, limite := 12.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		_passo()
	return false

func test_o_pulao_cai_no_circulo_e_joga_pra_fora() -> bool:
	var certo := []
	for longe: float in [3.0, 5.5, 8.5]:
		var r := _montar(longe)
		_bravo(r)
		certo.append(_ate(func() -> bool: return r.ataque.fase == Ataque.Fase.AVISA and r.ataque.golpe["jeito"] == "pulao"))
		var avisou := 0.0
		while r.ataque.fase == Ataque.Fase.AVISA:
			certo.append(j.status.vida == 100.0)
			_passo()
			avisou += DT
		var circulo: Vector3 = r.corpo.position + r.ataque.rumo * r.ataque.golpe["longe"]
		_ate(func() -> bool: return r.ataque.fase == Ataque.Fase.DESCANSA, 2.0)
		certo.append_array([avisou > 1.1, Fauna._distancia(r.corpo.position, circulo) < 0.5, is_equal_approx(j.status.vida, 100.0 - r.dados()["golpes"]["pulao"]["dano"])])
		for i in 40:
			_passo()
		certo.append(Fauna._distancia(r.corpo.position, j.corpo.position) > 1.3)   # não fica dentro dele
		_limpar()
	return _deu(certo)

# Quem vê o círculo e sai andando, sem rolar, escapa sempre; e sobra tempo pra bater.
func test_sair_do_circulo_basta() -> bool:
	var certo := []
	for k in 6:
		var r := _montar(5.0)
		_bravo(r)
		certo.append(_ate(func() -> bool: return r.ataque.fase == Ataque.Fase.AVISA and r.ataque.golpe["jeito"] == "pulao"))
		_ate(func() -> bool: return r.ataque.preso(), 2.0)
		var pra := r.ataque.rumo.rotated(Vector3.UP, [1.57, -1.57, 1.0, -1.0, 2.2, -2.2][k]) * 4.2
		while r.ataque.armado():
			_passo(pra)
		var falta: float = r.ataque.golpe["descansa"]
		# de onde a pessoa parou, dá pra voltar andando e ainda bater um segundo inteiro
		certo.append_array([j.status.vida == 100.0, _longe_da_beira(r) / 4.2 < falta - 0.95])
		_limpar()
	return _deu(certo)

func _longe_da_beira(r: SlimeRei) -> float:
	return Fauna._distancia(r.corpo.position, j.corpo.position) - r.caixa().size.x / 2.0

func test_encolhe_e_solta_filhotes() -> bool:
	var r := _montar(3.0)
	_bravo(r)
	var certo := []
	var cheio := r.caixa().size.x
	var filhos := func() -> int: return fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == "slimezinho").size()
	r.apanhar(r.vida_cheia() * 0.1, j.corpo.position)
	certo.append(filhos.call() == 0)
	r.apanhar(r.vida_cheia() * 0.15, j.corpo.position)
	certo.append(filhos.call() == SlimeRei.FILHOS)
	for i in 6:
		r.apanhar(r.vida_cheia() * 0.11, j.corpo.position)
	certo.append(filhos.call() == SlimeRei.FILHOS_MAX)   # nunca vira enxame
	for i in 90:
		r._process(DT)
	certo.append_array([r.vida > 0, r.furia, r.caixa().size.x < cheio * 0.75, r.corpo.largura < 1.9])
	_limpar()
	return _deu(certo)

func test_so_ele_da_o_trampolim() -> bool:
	var certo := []
	var r := _montar(3.0)
	r.apanhar(9999.0, j.corpo.position)
	var tem := func() -> int: return Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.id == &"trampolim").size()
	certo.append(tem.call() == 1)
	Jogo.progressao.marcar("matou:slime_rei")
	for i in 60:
		var outro: SlimeRei = fauna.criar("slime_rei", MEIO)
		outro.apanhar(9999.0, j.corpo.position)
		outro.free()
	certo.append(tem.call() > 8 and tem.call() < 40)
	for especie: String in Animal.ESPECIES:
		certo.append(especie == "slime_rei" or not JSON.stringify(Animal.ESPECIES[especie]).contains("trampolim"))
	certo.append(not Dados.receitas().any(func(q: Dictionary) -> bool: return q["saida"] == "trampolim"))
	_limpar()
	return _deu(certo)

func test_longe_de_casa_desiste_e_sara() -> bool:
	var r := _montar(4.0)
	_bravo(r)
	r.vida = 100.0
	j.corpo.position = MEIO + Vector3(40, 0, 0)
	_ate(func() -> bool: return r.atencao.fase == Atencao.Fase.CALMO, 15.0)
	for i in int(24.0 / DT):
		_passo()
	var certo := [r.atencao.fase == Atencao.Fase.CALMO, r.vida == r.vida_cheia(), Fauna._distancia(r.corpo.position, MEIO) < 9.0]
	_limpar()
	return _deu(certo)

func test_o_trampolim_joga_pra_cima() -> bool:
	_montar(20.0)
	var c := Vector3i(80, 34, 64)
	Jogo.construcao.colocar(&"trampolim", c, 0)
	var e := Jogo.construcao.em(c)
	var mola := Mola.new(e)
	Jogo.pessoas = [j]
	j.corpo.position = Vector3(80.5, 34, 64.5)
	var alto := 0.0
	var certo := []
	for i in int(4.0 / DT):
		j.corpo.mover(Vector3.ZERO, DT)
		mola._physics_process(DT)
		alto = maxf(alto, j.corpo.position.y - 34.0)
	certo.append(alto > 3.6 and alto < 6.2)
	j.corpo.position = Vector3(83.5, 34, 64.5)
	j.corpo.velocidade_y = 0.0
	for i in 60:
		j.corpo.mover(Vector3.ZERO, DT)
		mola._physics_process(DT)
		certo.append(j.corpo.position.y < 34.1)
	mola.free()
	Jogo.pessoas.clear()
	_limpar()
	return _deu(certo, "subiu %.1f" % alto)
