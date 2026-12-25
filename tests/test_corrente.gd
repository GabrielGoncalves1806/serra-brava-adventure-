extends RefCounted
# O que a corrente faz com o que encontra (tarefa G3). O mesmo rio reto do test_agua, em x = 50.

const N := Mundo.NIVEL_AGUA
const Z := 60

var m: Mundo
var a: Agua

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
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	a = Agua.new()
	a.montar(m)

func _limpar() -> void:
	a.free()
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	m.free()
	Jogo.mundo = null

func _vala(de: int, ate: int) -> void:
	for x in range(ate, de - 1, -1):
		m.definir_bloco(Vector3i(x, N, Z), Mundo.Bloco.AR)

func _assentar() -> void:
	for k in 200:
		if a.parada():
			return
		a.passo()

func _igual(nome: String, tem: Variant, quer: Variant) -> bool:
	if tem != quer:
		print(nome, ": ", tem, " em vez de ", quer)
	return tem == quer

func _caidos() -> Array:
	return Jogo.drops.lista().map(func(d: Drop) -> StringName: return d.id)

func test_leva_tocha_e_o_que_se_pega_com_a_mao() -> bool:
	_montar()
	_vala(52, 57)
	Jogo.construcao.colocar(&"tocha", Vector3i(52, N, Z), 0)
	Jogo.construcao.colocar(&"tocha", Vector3i(53, N, Z), 4 + Construcao.LADOS.find(Vector3i.FORWARD))
	var graveto := ObjetoMundo.new()
	graveto.configurar("graveto", Vector3i(54, N, Z))
	graveto.fincar(m)
	var avisou: Array[bool] = [false]
	graveto.destruido.connect(func(_o: ObjetoMundo) -> void: avisou[0] = true)
	m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.AR)
	_assentar()
	var certo := _igual("água", range(51, 58).map(func(x: int) -> int: return m.agua(Vector3i(x, N, Z))), [7, 6, 5, 4, 3, 2, 1])
	certo = _igual("caíram", _caidos(), [&"tocha", &"tocha", &"graveto"]) and certo
	certo = _igual("graveto avisou que saiu", avisou[0], true) and certo
	certo = _igual("ocupados", m.ocupados.size(), 0) and certo
	_limpar()
	return certo

func test_o_resto_segura_e_solta_quando_sai() -> bool:
	_montar()
	var certo := true
	for id: StringName in [&"bau", &"canteiro", &"esteira", &"calha", &"lampiao", &"cerca"]:
		_vala(52, 55)
		Jogo.construcao.colocar(id, Vector3i(52, N, Z), 0)
		m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.AR)
		_assentar()
		certo = _igual("com %s" % id, [m.agua(Vector3i(51, N, Z)), m.agua(Vector3i(52, N, Z))], [7, 0]) and certo
		certo = _igual("%s continua lá" % id, Jogo.construcao.em(Vector3i(52, N, Z)) != null, true) and certo
		Jogo.construcao.quebrar(Vector3i(52, N, Z))
		_assentar()
		certo = _igual("sem %s" % id, m.agua(Vector3i(52, N, Z)), 6) and certo
		m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.TERRA)
		_assentar()
	var pagina := ObjetoMundo.new()
	pagina.configurar("pagina_1", Vector3i(52, N, Z))
	pagina.fincar(m)
	m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.AR)
	_assentar()
	certo = _igual("com página", m.agua(Vector3i(52, N, Z)), 0) and certo
	pagina.free()
	_limpar()
	return certo

func _corpo(onde: Vector3) -> CorpoVoxel:
	var c := CorpoVoxel.new()
	c.mundo = m
	c.position = onde
	return c

func test_empurra_na_vala_e_nao_no_rio() -> bool:
	_montar()
	_vala(51, 60)
	_assentar()
	var na_vala := _corpo(Vector3(51.5, N, Z + 0.5))
	var no_rio := _corpo(Vector3(50.5, N, Z - 9.5))
	var fora := _corpo(Vector3(59.5, N, Z + 0.5))  # a vala continua, a água não
	for k in 60:
		for c: CorpoVoxel in [na_vala, no_rio, fora]:
			c.mover(Vector3.ZERO, 1 / 60.0)
	var andou := na_vala.position.x - 51.5
	var certo := andou > 0.8 and andou < 2.0 and absf(na_vala.position.z - Z - 0.5) < 0.05
	if not certo:
		print("na vala foi até ", na_vala.position)
	certo = _igual("no rio", Vector2(no_rio.position.x, no_rio.position.z), Vector2(50.5, Z - 9.5)) and certo
	certo = _igual("no seco", Vector2(fora.position.x, fora.position.z), Vector2(59.5, Z + 0.5)) and certo
	for c: CorpoVoxel in [na_vala, no_rio, fora]:
		c.free()
	_limpar()
	return certo

func test_nada_no_fundo_e_nao_na_rasa() -> bool:
	_montar()
	_vala(51, 60)
	_assentar()
	var certo := true
	for caso: Array in [[50.5, true], [51.5, true], [56.5, false], [57.5, false], [59.5, false]]:
		var c := _corpo(Vector3(caso[0], N, Z + 0.5))
		certo = _igual("nada em x = %s" % caso[0], c.na_agua(), caso[1]) and certo
		c.free()
	_limpar()
	return certo

func test_sobe_a_queda_nadando() -> bool:
	_montar()
	_vala(51, 53)
	for y in range(N - 6, N):
		m.definir_bloco(Vector3i(53, y, Z), Mundo.Bloco.AR)
	_assentar()
	var c := _corpo(Vector3(53.5, N - 6, Z + 0.5))
	for k in 240:
		c.pular()
		c.mover(Vector3.ZERO, 1 / 60.0)
	var certo := c.position.y > N - 1.0
	if not certo:
		print("subiu só até ", c.position.y)
	c.free()
	_limpar()
	return certo

func test_item_vai_junto_e_nao_entra_na_parede() -> bool:
	_montar()
	_vala(51, 55)
	_assentar()
	var d := Jogo.drops.soltar(&"madeira", 1, Vector3(51.5, N, Z + 0.5), 99.0)
	var parado := Jogo.drops.soltar(&"madeira", 1, Vector3(50.5, N, Z - 9.5), 99.0)
	for k in 600:
		d._physics_process(1 / 60.0)
		parado._physics_process(1 / 60.0)
	var certo := d.position.x > 54.5 and d.position.x < 56.0 and not m.solido(Vector3i(d.position.floor()))
	if not certo:
		print("item parou em ", d.position)
	certo = _igual("no rio fica", Vector2(parado.position.x, parado.position.z), Vector2(50.5, Z - 9.5)) and certo
	_limpar()
	return certo
