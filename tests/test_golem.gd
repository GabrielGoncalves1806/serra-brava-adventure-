extends RefCounted
# O golem (tarefa L123): finge ser pedra com minério, dá sinal antes, avisa o soco e a pedrada, e só picareta machuca. Os passos da física são contados na mão.

const DT := 1.0 / 60.0
const REAGE := 0.4  # s de gente: vê o aviso e só então faz alguma coisa
const Y := 12       # o chão da sala
const MEIO := Vector3(64.5, Y, 64.5)

var fauna: Fauna
var j: Jogador
var m: Mundo

# Rocha maciça com uma sala no meio: largo e fundo em m pra cada lado, alto de ar.
func _montar(largo := 8, fundo := 8, alto := 5) -> void:
	m = Mundo.new()
	for y in range(1, 30):
		for x in range(20, 110):
			for z in range(20, 110):
				var ar := absi(x - 64) <= largo and absi(z - 64) <= fundo and y >= Y and y < Y + alto
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR if ar else Mundo.Bloco.PEDRA
	for i in m.topo.size():
		m.topo[i] = 29
	_gente()

func _gente() -> void:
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
	j.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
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

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _passo(anda := Vector3.ZERO) -> void:
	j.corpo.mover(anda, DT)
	for a: Animal in fauna.bichos.duplicate():
		a._physics_process(DT)
	Jogo.tempo += DT

func _ate(condicao: Callable, limite := 8.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		_passo()
	return false

func _passar(segundos: float) -> void:
	_ate(func() -> bool: return false, segundos)

func _criar(longe := 6.0, giro := 0.0) -> Golem:
	return fauna.criar("golem", MEIO + Vector3(longe, 0, 0).rotated(Vector3.UP, giro))

func _de_pe(longe := 2.2, giro := 0.0) -> Golem:
	var g := _criar(longe, giro)
	g.levantar()
	_ate(func() -> bool: return g.sono == Golem.Sono.DE_PE, 3.0)
	return g

func _avisa(g: Golem, jeito: String, limite := 12.0) -> bool:
	return _ate(func() -> bool: return g.ataque.fase == Ataque.Fase.AVISA and g.ataque.golpe["jeito"] == jeito, limite)

func test_e_pedra_ate_encostarem() -> bool:
	_montar()
	var g := _criar(7.5)
	_passar(8.0)
	var certo := [g.sono == Golem.Sono.DORME and g.vida == g.vida_cheia()]  # de longe, só respira
	j.corpo.position = g.corpo.position - Vector3(4.0, 0, 0)
	_passar(4.0)
	certo.append(g.sono == Golem.Sono.ESPIA)  # chegou perto: abre os olhos, e mais nada
	j.corpo.position = g.corpo.position - Vector3(8.0, 0, 0)
	_passar(2.0)
	certo.append(g.sono == Golem.Sono.DORME)  # foi embora: vira pedra de novo
	j.corpo.position = g.corpo.position - Vector3(1.6, 0, 0)
	var t := Jogo.tempo
	certo.append(_ate(func() -> bool: return g.sono == Golem.Sono.LEVANTA, 4.0) and Jogo.tempo - t >= Golem.PACIENCIA - 0.05)
	var levanta := Jogo.tempo
	certo.append(_ate(func() -> bool: return g.ataque.armado(), 5.0) and Jogo.tempo - levanta >= Golem.LEVANTA_S - 0.05 and j.status.vida == 100.0)
	_limpar()
	return _certo(certo)

func test_bater_nele_acorda() -> bool:
	_montar()
	var g := _criar(6.0)
	_passo()
	Acoes.acertar(g, 2.0, MEIO, 1.0, false, j, &"picareta1")
	var certo := [g.sono == Golem.Sono.LEVANTA, g.vida == g.vida_cheia() - 8.0]
	_limpar()
	return _certo(certo)

# A ferramenta também é arma: picareta machuca, espada e flecha quase não, e quem bate errado fica sabendo.
func test_so_picareta_machuca() -> bool:
	_montar()
	var g := _de_pe()
	var ditos := []
	var ouvir := func(texto: String) -> void: ditos.append(texto)
	Eventos.aviso.connect(ouvir)
	Golem._ensina_em = 0.0
	var tirou := {}
	for id: StringName in [&"", &"machado4", &"espada_ferro", &"lanca", &"picareta1", &"picareta2", &"picareta3", &"picareta4", &"flecha_cobre"]:
		g.vida = 100.0
		var dano := Flechas.dano(id, 1.0) if id == &"flecha_cobre" else Acoes.dano_em_bicho(id)
		Acoes.acertar(g, dano, MEIO, 1.0, false, j, id, id == &"flecha_cobre")
		tirou[id] = 100.0 - g.vida
	Eventos.aviso.disconnect(ouvir)
	var certo := [tirou[&"picareta1"] >= 8.0, tirou[&"picareta2"] > tirou[&"picareta1"], tirou[&"picareta3"] > tirou[&"picareta2"], tirou[&"picareta4"] > tirou[&"picareta3"]]
	for id: StringName in [&"", &"machado4", &"espada_ferro", &"lanca", &"flecha_cobre"]:
		certo.append(tirou[id] > 0.0 and tirou[id] < tirou[&"picareta1"] / 4.0)
	certo.append(ditos.size() == 1 and "picareta" in ditos[0])  # ensina uma vez, e não a cada golpe
	_limpar()
	return _certo(certo, tirou)

# O malho é martelo: a arma do Rei da mina serve pra pedra.
func test_malho_quebra_pedra() -> bool:
	var g := Golem.new()
	g.especie = "golem"
	var certo := [g.sofre(&"malho_da_mina") == 1.0, g.sofre(&"ferrao_de_cristal") < 0.3, g.sofre(&"espada_ferro") < 0.3, g.sofre(&"picareta4") > 1.0]
	g.free()
	return _certo(certo)

func test_o_soco_avisa_acerta_e_deixa_ele_aberto() -> bool:
	var certo := []
	for k in 6:
		_montar()
		var g := _de_pe(2.2, k * TAU / 6.0)
		certo.append(_avisa(g, "soco"))
		var t := 0.0
		while g.ataque.fase == Ataque.Fase.AVISA:
			certo.append(j.status.vida == 100.0)
			_passo()
			t += DT
		_ate(func() -> bool: return g.ataque.fase == Ataque.Fase.DESCANSA, 1.0)
		var aberto := 0.0
		while g.ataque.ativo():
			_passo()
			aberto += DT
		certo.append(t >= 1.2 and aberto >= 2.0 and j.status.vida == 100.0 - Animal.ESPECIES["golem"]["golpes"]["soco"]["dano"])
		_limpar()
	return _certo(certo)

func test_quem_reage_como_gente_escapa_dos_dois() -> bool:
	var certo := []
	for caso: Array in [["soco", 2.2], ["pedrada", 7.0]]:
		for lado: float in [-1.0, 1.0]:
			_montar(12, 12)
			var g := _de_pe(caso[1])
			g._pedrada_em = 0.0
			certo.append(_avisa(g, caso[0]))
			var t := 0.0
			while g.ataque.armado() and t < 4.0:
				var pra := (g.corpo.position - j.corpo.position).rotated(Vector3.UP, lado * PI / 2.0)
				_passo(Vector3(pra.x, 0, pra.z).normalized() * j.velocidade_andar if t > REAGE else Vector3.ZERO)
				t += DT
			certo.append(j.status.vida == 100.0)
			_limpar()
	return _certo(certo)

# De cima de um pilar ninguém vence de graça: vem pedra. E de longe, parado, também.
func test_pedrada_alcanca_quem_subiu_e_quem_ficou_longe() -> bool:
	var certo := []
	for alto: int in [0, 4]:
		_montar(12, 12, 9)
		for h in alto:
			m.blocos[Mundo.indice(Vector3i(64, Y + h, 64))] = Mundo.Bloco.PEDRA
		j.corpo.position = MEIO + Vector3.UP * alto
		var g := _de_pe(8.0)
		certo.append(_ate(func() -> bool: return j.status.vida < 100.0, 14.0))
		certo.append(j.status.vida == 100.0 - Animal.ESPECIES["golem"]["golpes"]["pedrada"]["dano"])
		_limpar()
	return _certo(certo)

func test_e_lento_e_quem_foge_escapa_e_ele_volta_pra_casa() -> bool:
	_montar(30, 5)
	j.corpo.position = MEIO + Vector3(-2.0, 0, 0)
	var g := _de_pe(0.0)
	var casa := g.casa
	for i in int(6.0 / DT):
		_passo(Vector3(-j.velocidade_andar, 0, 0))
	var certo := [Fauna._distancia(g.corpo.position, j.corpo.position) > 12.0]
	g.vida = 50.0
	certo.append(_ate(func() -> bool: return g.encolhido(), 25.0) and Fauna._distancia(g.corpo.position, casa) < 0.5)
	_passar(10.0)
	certo.append(g.vida > 100.0)
	_limpar()
	return _certo(certo)

# Sala que tranca só abre quando todos caem: lá ele não fica fingindo.
func test_numa_sala_de_dungeon_ele_se_levanta_sozinho() -> bool:
	_montar(12, 12)
	var g := _criar(9.0)
	g.cerca = AABB(MEIO - Vector3(4, 0, 10), Vector3(20, 5, 20))
	var certo := [_ate(func() -> bool: return g.sono == Golem.Sono.DE_PE, 8.0)]
	_limpar()
	return _certo(certo)

func test_mora_numa_sala_de_dungeon_e_nao_sai_dela() -> bool:
	_montar(12, 12)
	var sala := AABB(MEIO - Vector3(6, 0, 6), Vector3(12, 5, 12))
	var g := _de_pe(3.0)
	g.cerca = sala
	var fora := false
	for i in int(12.0 / DT):
		_passo(Vector3(3.0, 0, 0) if i > 120 else Vector3.ZERO)
		fora = fora or not sala.grow(0.01).has_point(g.corpo.position)
	_limpar()
	return _certo([not fora])

# O que ele solta: o minério de que se fingia, pedra e o coração.
func test_solta_o_minerio_de_que_se_fingia() -> bool:
	var certo := []
	for bloco: int in Golem.MINERIOS:
		_montar()
		var g := _criar(6.0)
		g.fingir(bloco, 0.0)
		_passo()
		g.apanhar(999.0, MEIO)
		var tem := {}
		for d: Node in Jogo.drops.get_children():
			if d is Drop:
				tem[(d as Drop).id] = tem.get((d as Drop).id, 0) + (d as Drop).n
		certo.append(tem == {&"pedra": 4, &"coracao_golem": 1, StringName(Golem.MINERIOS[bloco]): Golem.QUANTO_SOLTA})
		_limpar()
	return _certo(certo)
