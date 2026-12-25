extends RefCounted
# O jorro na ponta da calha (tarefa G7). Sem bomba nem roda: molha a calha direto na conta da energia.

const N := Mundo.NIVEL_AGUA
const PONTA := Vector3i(60, N + 1, 58)

var m: Mundo
var a: Agua
var c: Construcao
var f: Fabrica
var l: Lago

func _montar() -> void:
	m = Mundo.new()
	for x in range(40, 80):
		for z in range(40, 80):
			for y in range(20, N + 1):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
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
	for x in range(59, 62):
		for z in range(55, 58):
			for y in 3:
				m.definir_bloco(Vector3i(x, N - y, z), Mundo.Bloco.AR)
	c.colocar(&"calha", PONTA, 0)
	_molhar(true)

func _molhar(sim: bool) -> void:
	f.passo(0.0)
	f.energia._molhadas.clear()
	if sim:
		f.energia._molhadas[PONTA] = true
	f.rede_mudou.emit()

func _limpar() -> void:
	l.free()
	a.free()
	Jogo.fabrica = null
	f.free()
	Jogo.construcao = null
	c.free()
	Jogo.drops.free()
	m.free()
	Jogo.mundo = null

func _jorros() -> Array:
	return l.get_children().filter(func(n: Node) -> bool: return n is Jorro and not n.is_queued_for_deletion())

func _andar(passos: int) -> void:
	for k in passos:
		l.passo()
		for j: Jorro in _jorros():
			for q in 30:
				j._process(1 / 60.0)
		a.passo()
		a.passo()

func _igual(nome: String, tem: Variant, quer: Variant) -> bool:
	if tem != quer:
		print(nome, ": ", tem, " em vez de ", quer)
	return tem == quer

func test_abre_despeja_e_fecha() -> bool:
	_montar()
	_andar(2)
	var calha := c.em(PONTA)
	var certo := _igual("jorro e tampa", [_jorros().size(), calha.bicas], [1, [Vector3i.FORWARD]])
	certo = _igual("só desenho na ponta", m.agua(PONTA + Vector3i.FORWARD), 0) and certo
	var caixa: AABB = (_jorros()[0] as Jorro).filete.mesh.get_aabb()
	var y: float = caixa.position.y + (_jorros()[0] as Jorro).position.y
	certo = _igual("chega no fundo do buraco", y < N - 0.9 and y > N - 2.1, true) and certo
	certo = _igual("cai dentro do buraco", _jorros()[0].position.z + caixa.position.z > 57.0 and _jorros()[0].position.z + caixa.end.z < 58.1, true) and certo
	_andar(40)
	certo = _igual("cheio", [l.enchendo(), m.corrente.size()], [false, 27]) and certo
	certo = _igual("acabou e fechou", [_jorros().size(), calha.bicas], [0, []]) and certo
	_limpar()
	return certo

func test_bomba_parou_o_jorro_acaba() -> bool:
	_montar()
	_andar(3)
	_molhar(false)
	_andar(4)
	var certo := _igual("parou", [_jorros().size(), c.em(PONTA).bicas], [0, []])
	_molhar(true)
	_andar(2)
	certo = _igual("voltou", [_jorros().size(), c.em(PONTA).bicas], [1, [Vector3i.FORWARD]]) and certo
	c.quebrar(PONTA)
	_molhar(false)
	_andar(4)
	certo = _igual("calha quebrada", _jorros().size(), 0) and certo
	_limpar()
	return certo
