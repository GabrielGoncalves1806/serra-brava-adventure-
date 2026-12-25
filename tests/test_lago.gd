extends RefCounted
# O lago enchido pela calha da bomba (tarefa G6). Rio em z = 65; bomba em (60, 63) e calha subindo o mapa até z = 58.

const N := Mundo.NIVEL_AGUA
const PONTA := Vector3i(60, N + 1, 58)

var m: Mundo
var a: Agua
var c: Construcao
var f: Fabrica
var l: Lago
var avisos: Array = []

func _anotar(texto: String) -> void:
	avisos.append(texto)

func _montar() -> void:
	m = Mundo.new()
	for x in range(30, 95):
		for z in range(30, 80):
			for y in range(15, N):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
			var molhado := absi(z - 65) <= 1
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	m._base = m.blocos.duplicate()
	Jogo.mundo = m
	Jogo.drops = Drops.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	f = Fabrica.new()
	f.montar(c)
	Jogo.fabrica = f
	a = Agua.new()
	a.montar(m)
	l = Lago.new()
	l.montar(m, a, c, f)
	avisos.clear()
	Eventos.aviso.connect(_anotar)

func _limpar() -> void:
	Eventos.aviso.disconnect(_anotar)
	l.free()
	a.free()
	Jogo.fabrica = null
	f.free()
	Jogo.construcao = null
	c.free()
	Jogo.drops.free()
	m.free()
	Jogo.mundo = null

func _bombear() -> void:
	c.colocar(&"roda_agua", Vector3i(65, N, 65), 0)
	c.colocar(&"bomba", Vector3i(60, N + 1, 63), 0)
	f.ligar(c.em(Vector3i(65, N, 65)), c.em(Vector3i(60, N + 1, 63)))
	for z in range(62, 57, -1):
		c.colocar(&"calha", Vector3i(60, N + 1, z), 0)

func _cavar(de: Vector3i, ate: Vector3i) -> void:
	for x in range(de.x, ate.x + 1):
		for y in range(de.y, ate.y + 1):
			for z in range(de.z, ate.z + 1):
				m.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)

func _andar(passos: int) -> void:
	for k in passos:
		f.passo(0.5)
		l.passo()
		a.passo()
		a.passo()

func _conta(forca: int, y := -1) -> int:
	var n := 0
	for i: int in m.corrente:
		var p := Mundo.lugar(i)
		n += 1 if m.agua(p) == forca and (y < 0 or p.y == y) else 0
	return n

func _igual(nome: String, tem: Variant, quer: Variant) -> bool:
	if tem != quer:
		print(nome, ": ", tem, " em vez de ", quer)
	return tem == quer

# 5 x 4, 3 de fundo, encostado na ponta da calha.
func _buraco() -> void:
	_cavar(Vector3i(58, N - 2, 54), Vector3i(62, N, 57))

func test_enche_ate_a_borda_e_fica_sem_a_bomba() -> bool:
	_montar()
	_buraco()
	_andar(4)
	var certo := _igual("sem bomba não enche", m.corrente.size(), 0)
	_bombear()
	_andar(3)
	certo = _igual("subindo", l.enchendo() and _conta(Mundo.LAGO) < 60, true) and certo
	_andar(60)
	certo = _igual("cheio", [_conta(Mundo.LAGO), m.corrente.size(), l.enchendo()], [60, 60, false]) and certo
	certo = _igual("aviso", avisos, ["O lago encheu"]) and certo
	c.quebrar(Vector3i(60, N + 1, 63))
	c.quebrar(PONTA)
	_andar(20)
	certo = _igual("fica", _conta(Mundo.LAGO), 60) and certo
	certo = _igual("parado", [a.parada(), m.correnteza(Vector3i(60, N, 56))], [true, Vector3i.ZERO]) and certo
	certo = _igual("não gira roda", c.pode_colocar(&"roda_agua", Vector3i(59, N - 2, 55), 0) != "", true) and certo
	_limpar()
	return certo

func test_para_no_lado_mais_baixo() -> bool:
	_montar()
	_buraco()
	for z in range(31, 54):  # um corredor a céu aberto, um bloco abaixo da borda, até a beira do mapa de teste
		for x in range(31, 90):
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AR
	_bombear()
	_andar(80)
	var certo := _igual("camadas", [_conta(Mundo.LAGO, N - 2), _conta(Mundo.LAGO, N - 1), _conta(Mundo.LAGO, N)], [20, 20, 0])
	certo = _igual("nada escorre", m.corrente.size(), 40) and certo
	certo = _igual("avisou", avisos.size(), 1) and certo
	_limpar()
	return certo

func test_sem_buraco_fechado_nao_despeja() -> bool:
	_montar()
	for z in range(31, 58):  # barranco: tudo um bloco mais baixo
		for x in range(31, 94):
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AR
	_bombear()
	_andar(20)
	var certo := _igual("barranco", [m.corrente.size(), avisos.size()], [0, 0])
	_limpar()
	_montar()
	_cavar(Vector3i(58, N - 2, 54), Vector3i(62, N, 57))
	_cavar(Vector3i(63, N, 57), Vector3i(63, N, 63))  # a borda dá no rio
	while not a.parada():
		a.passo()
	_bombear()
	_andar(60)
	certo = _igual("na camada do rio não vira lago", _conta(Mundo.LAGO, N), 0) and certo
	_limpar()
	return certo

func test_para_com_a_bomba_e_continua_depois() -> bool:
	_montar()
	_buraco()
	_bombear()
	_andar(14)
	var tinha := _conta(Mundo.LAGO)
	c.quebrar(Vector3i(60, N + 1, 63))
	_andar(30)
	var parou := _conta(Mundo.LAGO)
	var certo := _igual("parou no meio", tinha > 0 and parou < 60 and not l.enchendo(), true)
	certo = _igual("o jorro secou", _conta(Mundo.CAINDO), 0) and certo
	c.colocar(&"bomba", Vector3i(60, N + 1, 63), 0)
	f.ligar(c.em(Vector3i(65, N, 65)), c.em(Vector3i(60, N + 1, 63)))
	_andar(60)
	certo = _igual("terminou", _conta(Mundo.LAGO), 60) and certo
	_limpar()
	return certo

func test_aberto_escorre_e_nao_gira_roda() -> bool:
	_montar()
	_buraco()
	_bombear()
	_andar(70)
	_cavar(Vector3i(63, N, 55), Vector3i(72, N, 55))
	while not a.parada():
		a.passo()
	var certo := _igual("vala do lago", range(62, 71).map(func(x: int) -> int: return m.agua(Vector3i(x, N, 55))), [Mundo.LAGO, 7, 6, 5, 4, 3, 2, 1, 0])
	certo = _igual("empurra", m.rumo(Vector3i(65, N, 55)), Vector2.RIGHT) and certo
	certo = _igual("não gira", [m.da_bomba(Vector3i(65, N, 55)), m.correnteza(Vector3i(65, N, 55))], [true, Vector3i.ZERO]) and certo
	certo = _igual("roda não entra", c.pode_colocar(&"roda_agua", Vector3i(64, N, 55), 0) != "", true) and certo
	certo = _igual("o lago continua cheio", _conta(Mundo.LAGO), 60) and certo
	_limpar()
	return certo

func test_salva_o_lago() -> bool:
	_montar()
	_buraco()
	_bombear()
	_andar(14)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify({"mundo": m.salvar(), "agua": a.salvar()}))
	var tinha := m.corrente.duplicate()
	_limpar()
	_montar()
	m.carregar(salvo["mundo"])
	a.carregar(salvo["agua"])
	var certo := _igual("voltou igual", m.corrente, tinha)
	_bombear()
	_andar(60)
	certo = _igual("continua até encher", [_conta(Mundo.LAGO), m.corrente.size()], [60, 60]) and certo
	_limpar()
	return certo

func test_grande_demais_nao_enche() -> bool:
	_montar()
	_cavar(Vector3i(40, N, 32), Vector3i(80, N, 57))
	_bombear()
	_andar(20)
	var certo := _igual("41 x 26", m.corrente.size(), 0)
	_limpar()
	return certo
