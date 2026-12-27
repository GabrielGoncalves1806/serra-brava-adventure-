extends RefCounted
# Os bichos de pele inteira presos na teia do Arco da rainha (tarefa H8): sem tranco, sem andar no lugar. Quanto prende e em quem pega é do test_premios_da_rainha.gd.

const DT := 1.0 / 60.0
const PE := 34
const TRANCO := 0.2    # m que uma junta anda de um quadro pro outro, contado do bicho: abaixo disto é gesto (o braço do goblin que sai correndo de medo chega a 0,19)
const SAIU := 8        # quadros depois de solto: daí em diante já é a corrida de sempre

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
	j.corpo.position = Vector3(40.5, PE, 43.0)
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

func _quadro(a: Animal) -> void:
	a._physics_process(DT)
	a.position = a.corpo.position
	a._animar_vivo(DT)

# Preso correndo, no salto do golpe, ou à toa; e a hora em que se solta.
func test_preso_nao_da_tranco_nem_anda_no_lugar() -> bool:
	_montar()
	var certo := []
	for caso: Array in [["lobo", "golpe"], ["javali", "golpe"], ["goblin", "golpe"], ["cervo", "corre"], ["coelho", "corre"], ["lobo", ""], ["goblin", ""], ["cervo", ""]]:
		var a := fauna.criar(caso[0], Vector3(40.5, PE, 40.5))
		a.vida = 500.0
		a._modelo.rotation.y = 0.0
		for k in 30:
			_quadro(a)
		if caso[1] == "golpe":
			a.ataque.comecar(a.dados()["golpe"] if a.dados().has("golpe") else a.dados()["golpes"]["faca"])
			for k in 200:
				_quadro(a)
				if a.ataque.fase == Ataque.Fase.BATE and a.ataque.p > 0.4:
					break
		elif caso[1] == "corre":
			a.assustar(Vector3(40.5, PE, 43.0))
			for k in 50:
				_quadro(a)
		certo.append(a.enrolar(2.6))
		var v := a._vivo
		var antes := {}
		var pior := 0.0
		var passos := 0
		var solto := 0
		for k in int(3.6 / DT):
			var preso := a.enrolado > 0
			solto += int(not preso)
			if solto > SAIU:
				break
			_quadro(a)
			for nome: String in v.corpo.nomes():
				var onde := v.corpo.agora(nome).origin
				if antes.has(nome):
					pior = maxf(pior, onde.distance_to(antes[nome]))
				antes[nome] = onde
			if a.enrolado > 0 and k > 36:
				passos += v.pernas.filter(func(q: CorpoVivo.Perna) -> bool: return not q.no_chao()).size()
		certo.append_array([pior < TRANCO, passos == 0])
		if not certo[-1] or not certo[-2]:
			print(caso, " tranco ", pior, " pé fora do chão ", passos)
		fauna.sumir(a)
	_limpar()
	return _deu(certo)

# Se debate, e não faz o que fazia à toa: a cabeça do cervo sai da grama, e o coelho se levanta das patas de trás.
func test_preso_se_debate() -> bool:
	_montar()
	var certo := []
	for especie: String in ["lobo", "javali", "cervo", "coelho", "goblin"]:
		var a := fauna.criar(especie, Vector3(40.5, PE, 40.5))
		a.vida = 500.0
		a.estado = Animal.Estado.PASTA
		a.enrolar(2.6)
		for k in 40:
			_quadro(a)
		var de := Vector3.INF
		var ate := -Vector3.INF
		for k in 60:
			_quadro(a)
			var p := a._vivo.corpo.agora("peito").origin
			de = de.min(p)
			ate = ate.max(p)
		certo.append_array([a._vivo.jeito == "enrolado", (ate - de).length() > 0.012, a._vivo.corpo.agora("cabeca").origin.y > a.dados()["caixa"].y * 0.32])
		if certo.has(false):
			print(especie, " ", a._vivo.jeito, " mexeu ", (ate - de).length(), " cabeça ", a._vivo.corpo.agora("cabeca").origin.y)
		fauna.sumir(a)
	_limpar()
	return _deu(certo)
