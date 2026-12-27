extends RefCounted
# O mímico (tarefa H17): engana a mão, mas não de graça: respira, espia, e a dentada tem aviso inteiro. Onde fica: as salas vazias e as ruínas.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0
const ILHAS := [12345, 777, 4242]

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe := 1.8) -> Mimico:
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
	return fauna.criar("mimico", MEIO)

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

func _ate(m: Mimico, condicao: Callable, limite := 8.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		j.corpo.mover(Vector3.ZERO, DT)
		m._physics_process(DT)
		Jogo.tempo += DT
	return condicao.call()

func test_a_mao_acha_que_e_bau_e_leva_susto_com_aviso() -> bool:
	var m := _montar()
	j.alvo = {"bicho": m, "bloco": Vector3i(MEIO.floor()), "normal": Vector3i.ZERO, "objeto": null}
	var no := j.interacao.alvo()
	var certo := [m.disfarcado(), no != null and no.texto_acao() == "Abrir baú"]
	_ate(m, func() -> bool: return false, 5.0)
	certo.append_array([m.fechado, m.corpo.position == MEIO, j.status.vida == 100.0])   # sozinho não faz nada
	j.interacao.interagir()
	certo.append_array([not m.fechado, m.ataque.fase == Ataque.Fase.AVISA, j.interacao.alvo() == null])
	var avisou := 0.0
	while m.ataque.fase == Ataque.Fase.AVISA:
		certo.append(j.status.vida == 100.0)
		m._physics_process(DT)
		avisou += DT
	_ate(m, func() -> bool: return not m.ataque.armado(), 1.0)
	certo.append_array([avisou > 0.8, is_equal_approx(j.status.vida, 100.0 - m.dados()["golpe"]["dano"])])
	_limpar()
	return _deu(certo, "avisou %.2f" % avisou)

func test_quem_recua_no_susto_escapa_e_bater_tambem_acorda() -> bool:
	var m := _montar()
	m.acordar(j)
	var certo := []
	for i in int(0.4 / DT):   # o tempo de gente ver
		m._physics_process(DT)
	while m.ataque.armado():
		j.corpo.mover(Vector3(4.2, 0, 0), DT)
		m._physics_process(DT)
	certo.append(j.status.vida == 100.0)
	_limpar()
	m = _montar()
	m.apanhar(4.0, j.corpo.position)
	certo.append_array([not m.fechado, m.vida < m.vida_cheia(), m.atencao.fase == Atencao.Fase.BRAVO])
	_limpar()
	return _deu(certo)

# O que entrega ele: a tampa respira, pouco, e com alguém colado nele ela abre uma fresta.
func test_a_tampa_respira_e_a_fresta_espia() -> bool:
	var m := _montar(9.0)
	var b := m._boca()
	var certo := []
	for caso: Array in [["finge", 0.02, 0.08], ["espia", 0.08, 0.22]]:
		var menos := INF
		var mais := 0.0
		b.plantar(m.no_mundo(), m._chao_em)
		for i in 600:
			b.posar(caso[0], m.ataque, 0.0, DT)
			b.passar(DT, m.no_mundo(), Vector3.ZERO, m._chao_em)
			if i > 120:
				menos = minf(menos, b.abertura())
				mais = maxf(mais, b.abertura())
		certo.append(mais > caso[1] and mais < caso[2])
		if caso[0] == "finge":
			certo.append(menos < 0.005)   # e fecha de todo
	for qual: String in ["", "alerta", "ameaca", "procura", "enrolado"]:
		for i in 60:
			b.posar(qual, m.ataque, 1.0, DT)
			b.passar(DT, m.no_mundo(), Vector3(1, 0, 0), m._chao_em)
		certo.append(b._g.all(func(t: Transform3D) -> bool: return t.is_finite()))
	_limpar()
	return _deu(certo)

func test_perdeu_a_pessoa_volta_pro_canto_e_fecha() -> bool:
	var m := _montar(3.0)
	m.virar_pra(PI / 2.0)
	m.acordar(j)
	_ate(m, func() -> bool: return false, 2.0)
	j.corpo.position = MEIO + Vector3(50, 0, 0)
	var certo := [_ate(m, func() -> bool: return m.fechado, 40.0), Fauna._distancia(m.corpo.position, MEIO) < 0.5, m.vida == m.vida_cheia(), is_equal_approx(m._modelo.rotation.y, PI / 2.0)]
	_limpar()
	return _deu(certo)

# De costas pra pedra, como todos ficam: fechado está onde um baú estaria, e aberta a tampa não entra na parede, nem se ele vira pra quem está de lado.
func test_a_tampa_nao_entra_na_parede() -> bool:
	var m := _montar(9.0)
	for z in range(60, 70):
		for y in range(34, 38):
			Jogo.mundo.definir_bloco(Vector3i(63, y, z), Mundo.Bloco.PEDRA)
	var b := m._boca()
	var osso_de: PackedFloat32Array = b.corpo.pele.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	var pontos: PackedVector3Array = b.corpo.pele.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var tampa: int = b.osso["tampa"]
	var certo := []
	var pior := 0.0
	for giro: float in [0.0, 0.5, -0.5, 1.1, -1.1]:
		m.virar_pra(PI / 2.0 + giro)
		for caso: Array in [["finge", 0, 0.0], ["espia", 0, 0.0], ["", 0, 0.0], ["ameaca", 0, 0.0], ["dentada", Ataque.Fase.AVISA, 0.6], ["dentada", Ataque.Fase.DESCANSA, 0.9]]:
			if giro != 0.0 and caso[0] in ["finge", "espia"]:   # fechado está sempre reto
				continue
			m.ataque.golpe = m.dados()["golpe"]
			m.ataque.fase = caso[1]
			m.ataque.p = caso[2]
			b.plantar(m.no_mundo(), m._chao_em)
			for i in 60:
				b.folga = m._folga_atras()
				b.posar(caso[0], m.ataque, 1.0, DT)
				b.passar(DT, m.no_mundo(), Vector3.ZERO, m._chao_em)
			for i in pontos.size():
				if int(osso_de[i * 4]) == tampa:
					var p: Vector3 = m.no_mundo() * (b._g[tampa] * (pontos[i] - b._piv[tampa]))
					pior = maxf(pior, 64.0 - p.x)
			if caso[0] in ["finge", "espia"]:
				certo.append(b._g[b.osso["caixa"]].origin.is_zero_approx())   # nem um dedo fora do lugar do baú
	m.ataque.fase = Ataque.Fase.NADA
	certo.append(pior < 0.03)
	_limpar()
	return _deu(certo, "entrou %.2f m" % pior)

# Dourado, fechado ele continua sendo um baú qualquer: só brilha depois que abre.
func test_fingindo_nao_brilha() -> bool:
	var m := _montar(9.0)
	m.dourar()
	var certo := [m.dourado != null, not m.dourado.visible]
	m.dourado._process(DT)
	certo.append(not m.dourado.visible)
	m.acordar(j)
	m.dourado._process(DT)
	certo.append(m.dourado.visible)
	_limpar()
	return _deu(certo)

# Toda ilha tem algum, nunca em sala de goblin, de golem ou de morcego, e sempre nos mesmos lugares; e nasce de costas pra uma parede.
func test_onde_ficam() -> bool:
	var certo := []
	for semente: int in ILHAS:
		Jogo.semente = semente
		Jogo.tempo = 5.0
		var p := Principal.new()
		Engine.get_main_loop().root.add_child(p)
		var t := Jogo.tocas
		t.set_physics_process(false)
		Jogo.fauna.set_physics_process(false)
		p.objetos.terminar()
		for a: Animal in Jogo.fauna.bichos.duplicate():
			Jogo.fauna.sumir(a)
		certo.append(t.falsos.lista.size() >= 2)
		for x in t.falsos.lista:
			certo.append(not (t.lista + t.breu.lista).any(func(y: Tocas.Toca) -> bool: return y.lugar == x.lugar))
		var nasceram := 0
		for x in t.falsos.lista:
			Jogo.jogador._pular_pra(x.lugar + Vector3(0, 400, 0))   # longe da vista
			t.falsos._povoar(x)
			if x.bichos.is_empty():
				continue
			nasceram += 1
			var c := Vector3i(x.bichos[0].corpo.position.floor())
			certo.append(Trilha.LADOS.any(func(d: Vector3i) -> bool: return Jogo.mundo.barra(c + d)) and not Jogo.mundo.barra(c))
			x.bichos[0].apanhar(9999.0, Vector3.ZERO)
			certo.append(x.vivos == 0 and t.salvar()["faltando"].size() > 0)
			t.carregar(JSON.parse_string(JSON.stringify(t.salvar())))
			certo.append(x.vivos == 0)
		certo.append(nasceram >= 1)
		p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return _deu(certo)
