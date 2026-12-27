extends RefCounted
# Regras da noite (tarefa N4). Mesmo mundo plano do teste dos animais, sem o lago.

const MEIO := Vector3(64.5, 34, 64.5)
var fauna: Fauna

func _montar(tempo: float) -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = tempo
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.jogador = Jogador.new()
	Jogo.jogador.montar(m)
	Jogo.jogador.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0  # só lobos

func _limpar() -> void:
	fauna.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _passar(segundos: float, a_cada: Callable = Callable()) -> void:
	for i in int(segundos * 20):
		Jogo.tempo += 0.05
		fauna._physics_process(0.05)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(0.05)
		if a_cada.is_valid():
			a_cada.call()

func _lobos() -> Array:
	return fauna.bichos.filter(func(a: Animal) -> bool: return a is Lobo)

func test_so_de_noite_e_cada_dia_mais() -> bool:
	var certo := true
	for caso: Array in [[60.0, 0], [160.0, 2], [240.0 * 2 + 160.0, 4], [240.0 * 20 + 160.0, 6]]:  # [hora, lobos em 45 s]
		_montar(caso[0])
		_passar(45.0, func() -> void: Jogo.jogador.status.vida = 100.0)
		if _lobos().size() != caso[1]:
			print("no tempo ", caso[0], " apareceram ", _lobos().size(), ", esperado ", caso[1])
			certo = false
		_limpar()
	return certo

func test_ataca_quem_esta_no_escuro() -> bool:
	_montar(160.0)
	# de noite ele não tem paciência: viu, encara, e vem mesmo em quem está parado
	fauna.criar("lobo", MEIO + Vector3(8, 0, 0))._modelo.rotation.y = -PI / 2.0
	fauna._lobo_em = 99999.0
	var mordidas := []
	var antes := [100.0]
	_passar(18.0, func() -> void:
		var v: float = Jogo.jogador.status.vida
		if v < antes[0]:
			mordidas.append(antes[0] - v)
		antes[0] = v)
	var certo := mordidas.size() >= 3 and mordidas.size() <= 8 and mordidas.all(func(d: float) -> bool: return is_equal_approx(d, 9.0))
	if not certo:
		print("mordidas: ", mordidas)
	_limpar()
	return certo

# O contrato da fogueira: quem fica do lado dela passa a noite inteira sem levar uma mordida.
func test_fogueira_protege_a_noite_toda() -> bool:
	_montar(240.0 * 9 + 157.0)
	Jogo.construcao.colocar(&"fogueira", Vector3i(65, 34, 64), 0)
	var fogo: Vector3 = Jogo.construcao.fogueiras()[0]
	var perto := [99.0]
	_passar(75.0, func() -> void:
		for a: Animal in _lobos():
			perto[0] = minf(perto[0], Fauna._distancia(a.corpo.position, fogo)))
	var certo: bool = _lobos().size() >= 3 and perto[0] >= 5.0 and Jogo.jogador.status.vida == 100.0
	if not certo:
		print(_lobos().size(), " lobos, o mais perto chegou a ", perto[0], " m; vida ", Jogo.jogador.status.vida)
	_limpar()
	return certo

# Longe de gente ele cuida da vida, e não vem atrás de ninguém: nem da pessoa, nem do coelho (tarefa J2).
func test_longe_da_pessoa_fica_na_dele() -> bool:
	_montar(160.0)
	var morreu := [false]
	fauna.criar("coelho", MEIO + Vector3(27, 0, 0)).morreu.connect(func(_a: Animal) -> void: morreu[0] = true)
	fauna.criar("lobo", MEIO + Vector3(21, 0, 0))
	fauna._lobo_em = 99999.0
	_passar(30.0)
	var certo: bool = Jogo.jogador.status.vida == 100.0 and not morreu[0] and _lobos().size() == 1
	if not certo:
		print("morreu ", morreu[0], ", sobraram ", fauna.bichos.map(func(a: Animal) -> String: return a.especie))
	_limpar()
	return certo

func test_some_quando_amanhece() -> bool:
	_montar(240.0 + 200.0)
	_passar(20.0, func() -> void: Jogo.jogador.status.vida = 100.0)
	var de_noite := _lobos().size()
	Jogo.tempo = 480.0
	_passar(25.0)
	var certo := de_noite >= 2 and _lobos().is_empty()
	if not certo:
		print("de noite ", de_noite, ", de dia ", _lobos().size())
	_limpar()
	return certo

# Passa um coelho do lado no meio da briga: ninguém larga a pessoa (tarefa L12).
func test_brigando_nao_larga_a_pessoa() -> bool:
	_montar(160.0)
	fauna._lobo_em = 99999.0
	var a := fauna.criar("lobo", MEIO + Vector3(6, 0, 0))
	var b := fauna.criar("lobo", MEIO + Vector3(6, 0, 3))
	a.atencao.enfurecer()
	b.atencao.enfurecer()
	_passar(3.0)
	for i in 4:
		fauna.criar("coelho", MEIO + Vector3(7 + i * 0.5, 0, 7))
	var antes := a.ataque.acertos + b.ataque.acertos
	var longe := [0.0]
	_passar(12.0, func() -> void:
		Jogo.jogador.status.vida = 100.0
		for l: Animal in [a, b]:
			longe[0] = maxf(longe[0], Fauna._distancia(l.corpo.position, MEIO)))
	var mordidas := a.ataque.acertos + b.ataque.acertos - antes
	_limpar()
	if longe[0] > 9.0 or mordidas < 5:
		print("o lobo foi até ", longe[0], " m; mordidas ", mordidas)
		return false
	return true

# O que está calmo, longe, não prende a vez de quem está brigando.
func test_quem_esta_longe_nao_segura_a_vez() -> bool:
	_montar(160.0)
	fauna._lobo_em = 99999.0
	var caca := fauna.criar("lobo", MEIO + Vector3(12.5, 0, 0))
	fauna.criar("coelho", MEIO + Vector3(16, 0, 0)).vida = 1000.0
	caca._avanca = true
	var briga := fauna.criar("lobo", MEIO + Vector3(4, 0, 0))
	briga.atencao.enfurecer()
	_passar(1.0)
	var certo: bool = not caca._avanca and (briga._avanca or briga.ataque.ativo())
	if not certo:
		print("o de longe com a vez: ", caca._avanca, "; quem briga: ", briga._avanca, " ", briga.ataque.fase)
	_limpar()
	return certo
