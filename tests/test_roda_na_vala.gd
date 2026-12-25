extends RefCounted
# A roda d'água e a bomba na vala cavada (tarefa G5). O mesmo rio reto do test_agua, em x = 50, sem correnteza própria.

const N := Mundo.NIVEL_AGUA
const Z := 60

var m: Mundo
var a: Agua
var f: Fabrica
var c: Construcao

func _montar() -> void:
	m = Mundo.new()
	for x in range(30, 90):
		for z in range(40, 80):
			for y in range(20, N):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AGUA if x == 50 else Mundo.Bloco.TERRA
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
	for x in range(57, 50, -1):
		m.definir_bloco(Vector3i(x, N, Z), Mundo.Bloco.AR)
	_assentar()

func _limpar() -> void:
	a.free()
	Jogo.fabrica = null
	f.free()
	Jogo.construcao = null
	c.free()
	Jogo.drops.free()
	m.free()
	Jogo.mundo = null

func _assentar() -> void:
	for k in 200:
		if a.parada():
			break
		a.passo()
	f.passo(0.1)

func _igual(nome: String, tem: Variant, quer: Variant) -> bool:
	if tem != quer:
		print(nome, ": ", tem, " em vez de ", quer)
	return tem == quer

func _tampar(sim: bool) -> void:
	m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.TERRA if sim else Mundo.Bloco.AR)
	_assentar()

func _roda() -> Estrutura:
	var e := c.encaixe(&"roda_agua", Vector3i(54, N, Z), 0, Vector3(54, N + 1, Z + 3))
	var certo := _igual("virada pra corrente", e, {"p": Vector3i(53, N, Z), "dir": 0})
	certo = _igual("pode", c.pode_colocar(&"roda_agua", e["p"], e["dir"]), "") and certo
	c.colocar(&"roda_agua", e["p"], e["dir"])
	f.passo(0.1)
	return c.em(Vector3i(54, N, Z)) if certo else null

func test_correnteza_na_vala() -> bool:
	_montar()
	var certo := _igual("vala", m.correnteza(Vector3i(54, N, Z)), Vector3i.RIGHT)
	certo = _igual("ponta", m.correnteza(Vector3i(57, N, Z)), Vector3i.RIGHT) and certo
	certo = _igual("rio parado", m.correnteza(Vector3i(50, N, Z - 9)), Vector3i.ZERO) and certo
	certo = _igual("terra", m.correnteza(Vector3i(54, N, Z + 1)), Vector3i.ZERO) and certo
	certo = _igual("roda na água parada", c.pode_colocar(&"roda_agua", Vector3i(50, N, 45), 1) != "", true) and certo
	_limpar()
	return certo

func test_gira_na_vala_para_no_seco_e_volta() -> bool:
	_montar()
	var antes := range(51, 58).map(func(x: int) -> int: return m.agua(Vector3i(x, N, Z)))
	var roda := _roda()
	var certo := roda != null
	if certo:
		certo = _igual("gira", [f.trabalhando(roda), f.energia.energizado(roda)], [true, true])
		_assentar()
		certo = _igual("a água passa por ela", range(51, 58).map(func(x: int) -> int: return m.agua(Vector3i(x, N, Z))), antes) and certo
		_tampar(true)
		certo = _igual("secou", m.agua(Vector3i(54, N, Z)), 0) and certo
		certo = _igual("parou", [f.trabalhando(roda), f.energia.energizado(roda)], [false, false]) and certo
		_tampar(false)
		certo = _igual("voltou a água", m.agua(Vector3i(57, N, Z)), 1) and certo
		certo = _igual("voltou a girar", [f.trabalhando(roda), f.energia.energizado(roda)], [true, true]) and certo
		certo = _igual("ninguém levou a roda", c.em(Vector3i(54, N, Z)) == roda, true) and certo
	_limpar()
	return certo

# Seca, mas ligada por fio numa que gira: tem energia, e parada continua.
func test_roda_seca_nao_gira_com_energia_dos_outros() -> bool:
	_montar()
	var roda := _roda()
	var certo := roda != null
	if certo:
		c.colocar(&"gerador", Vector3i(53, N + 1, Z + 3), 0)
		f.peca(c.em(Vector3i(53, N + 1, Z + 3))).trabalhando = true
		f.ligar(roda, c.em(Vector3i(53, N + 1, Z + 3)))
		m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.TERRA)
		while not a.parada():
			a.passo()
		f.energia.recalcular(c.todas(), [c.em(Vector3i(53, N + 1, Z + 3))])
		certo = _igual("tem energia e não gira", [f.energia.energizado(roda), f.trabalhando(roda)], [true, false])
	_limpar()
	return certo

func test_bomba_so_puxa_com_agua_do_lado() -> bool:
	_montar()
	var roda := _roda()
	var certo := roda != null
	if certo:
		var onde := Vector3i(56, N + 1, Z + 1)
		certo = _igual("bomba na beira da vala", c.pode_colocar(&"bomba", onde, 0), "")
		c.colocar(&"bomba", onde, 0)
		c.colocar(&"calha", onde + Vector3i.BACK, 0)
		f.ligar(roda, c.em(onde))
		f.passo(0.1)
		var calha := c.em(onde + Vector3i.BACK)
		certo = _igual("rega", f.energia.molhado(calha), true) and certo
		_tampar(true)
		certo = _igual("no seco não rega", f.energia.molhado(calha), false) and certo
	_limpar()
	return certo
