extends RefCounted
# O cavaleiro esquecido (tarefa H18): de frente não passa nada, a guarda abre quando ele erra, e vencido ele não morre. Onde mora: test_redutos.gd.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe := 3.0) -> Cavaleiro:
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
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(0, 0, longe)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)
	var c: Cavaleiro = fauna.criar("cavaleiro", MEIO)
	c.casa = MEIO
	c.quintal = 1.0
	c.fogo = MEIO + Vector3(0, 0, 1.7)
	c._modelo.rotation.y = 0.0   # olhando pra pessoa
	return c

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

func _bravo(c: Cavaleiro) -> void:
	c.atencao.ultimo = j.corpo.position
	c.atencao.enfurecer()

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
	return condicao.call()

func test_de_frente_o_escudo_segura_e_pelas_costas_nao() -> bool:
	var c := _montar()
	_bravo(c)
	_passo()
	var certo := [c.guardando()]
	for giro: float in [0.0, 0.9, -0.9]:
		c.apanhar(10.0, c.corpo.position + c._frente().rotated(Vector3.UP, giro) * 2.0)
		certo.append(c.vida == c.vida_cheia())
	for giro: float in [PI, 1.7, -1.7]:
		var antes := c.vida
		c.apanhar(10.0, c.corpo.position + c._frente().rotated(Vector3.UP, giro) * 2.0)
		certo.append(is_equal_approx(c.vida, antes - 10.0))
	_limpar()
	return _deu(certo)

# Cada golpe avisa, e depois dele a guarda fica aberta tempo de voltar e bater duas vezes.
func test_a_guarda_abre_depois_do_golpe() -> bool:
	var certo := []
	for qual: String in ["corte", "trombada"]:
		var c := _montar(2.4)
		_bravo(c)
		certo.append(_ate(func() -> bool: return c.ataque.fase == Ataque.Fase.AVISA and c.ataque.golpe["jeito"] == qual, 20.0))
		var avisou := 0.0
		while c.ataque.fase == Ataque.Fase.AVISA:
			certo.append(c.guardando())
			_passo()
			avisou += DT
		j.corpo.position = c.corpo.position + c.ataque.rumo.rotated(Vector3.UP, PI / 2.0) * 3.0
		_ate(func() -> bool: return c.ataque.fase == Ataque.Fase.DESCANSA, 2.0)
		var aberta := 0.0
		while not c.guardando():
			_passo()
			aberta += DT
		certo.append_array([avisou > 0.75, aberta > 1.4])
		c.ataque.fase = Ataque.Fase.DESCANSA
		c.apanhar(10.0, c.corpo.position + c._frente() * 2.0)
		certo.append(c.vida < c.vida_cheia())
		_limpar()
	return _deu(certo)

# Parado do lado dele, o golpe pega e dói o que está escrito; quem recua rolando, escapa.
func test_quem_fica_leva_e_quem_sai_escapa() -> bool:
	var certo := []
	for sai: bool in [false, true]:
		var c := _montar(2.2)
		_bravo(c)
		certo.append(_ate(func() -> bool: return c.ataque.preso(), 12.0))
		var pra := c.ataque.rumo * 7.0   # pra longe dele, na pressa de quem rola
		while c.ataque.armado():
			_passo(pra if sai else Vector3.ZERO)
		certo.append(is_equal_approx(j.status.vida, 100.0 if sai else 100.0 - c.dados()["golpes"]["corte"]["dano"]))
		_limpar()
	return _deu(certo)

func test_da_o_escudo_uma_vez_e_so_ele() -> bool:
	var c := _montar()
	var tem := func() -> int: return Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.id == &"escudo_do_cavaleiro").size()
	c.apanhar(9999.0, j.corpo.position)
	var certo := [tem.call() == 1]
	Jogo.progressao.marcar("matou:cavaleiro")
	for i in 5:
		var outro: Cavaleiro = fauna.criar("cavaleiro", MEIO)
		outro.apanhar(9999.0, j.corpo.position)
		outro.free()
	certo.append(tem.call() == 1)
	for especie: String in Animal.ESPECIES:
		certo.append(especie == "cavaleiro" or not JSON.stringify(Animal.ESPECIES[especie]).contains("escudo_do_cavaleiro"))
	var dele := Dados.item(&"escudo_do_cavaleiro")
	certo.append_array([dele["apara"] > Escudo.APARA_S, dele["segura"] >= Dados.item(&"escudo_ferro")["segura"], not Dados.receitas().any(func(q: Dictionary) -> bool: return q["saida"] == "escudo_do_cavaleiro")])
	_limpar()
	return _deu(certo)

func test_rendido_levanta_volta_pro_fogo_e_senta() -> bool:
	var c := _montar()
	var certo := []
	var q := CavaleiroEmPaz.sentado(fauna, Jogo.mundo, MEIO, c.fogo)
	certo.append(q.no_lugar())
	q.position = MEIO + Vector3(6, 0, 2)
	q._ha = 0.0
	q._vivo.derrubar(1.0)
	var ajoelhou := INF
	for i in int(14.0 / DT):
		q.passar(DT)
		ajoelhou = minf(ajoelhou, q._vivo._g[q._vivo.osso["quadril"]].origin.y)
		certo.append(q._vivo._g.all(func(t: Transform3D) -> bool: return t.is_finite()))
	certo.append_array([ajoelhou < 0.6, q.no_lugar(), q._vivo.jeito == "senta"])
	_limpar()
	return _deu([not certo.has(false)], "quadril %.2f, longe %.2f" % [ajoelhou, 0.0])

# Longe dali ele desiste, volta e sara; calmo, senta.
func test_longe_de_casa_desiste() -> bool:
	var c := _montar(3.0)
	_bravo(c)
	c.vida = 50.0
	j.corpo.position = MEIO + Vector3(45, 0, 0)
	_ate(func() -> bool: return c.atencao.fase == Atencao.Fase.CALMO, 15.0)
	for i in int(32.0 / DT):
		_passo()
	var certo := [c.atencao.fase == Atencao.Fase.CALMO, c.vida == c.vida_cheia(), Fauna._distancia(c.corpo.position, MEIO) < 0.8, c.jeito in ["senta", "afia"]]
	_limpar()
	return _deu(certo)
