extends RefCounted
# A luta do ogro (tarefa L40). Mundo plano, de dia; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0
const NA_FRENTE := Vector3(-2.4, 0, 0)

var fauna: Fauna
var j: Jogador
var o: Ogro

func _montar(longe := NA_FRENTE) -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 5.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + longe
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)
	o = fauna.criar("ogro", MEIO)
	o.casa = MEIO
	o.atencao.ultimo = j.corpo.position
	o.atencao.enfurecer()
	o._brabo = 9999.0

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

func _tabela() -> Dictionary:
	return Animal.ESPECIES["ogro"]

func _ate(condicao: Callable, limite := 15.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		o._physics_process(DT)
	return false

# Espera ele avisar este golpe.
func _avisando(qual: String) -> bool:
	return _ate(func() -> bool: return o.ataque.fase == Ataque.Fase.AVISA and o.golpe_atual == qual, 40.0)

func _corre_o_golpe() -> void:
	_ate(func() -> bool: return not o.ataque.armado(), 5.0)

func test_e_grande_e_nao_entra_em_buraco_de_gente() -> bool:
	_montar(Vector3(20, 0, 0))
	var certo := o.corpo.altura >= 2.7 and o.corpo.largura >= 1.1 and o.caixa().size.y >= 2.8
	for z in range(56, 74):  # muro com uma porta de 2 de altura e 3 de largura
		for y in 4:
			if not (y < 2 and absi(z - 64) <= 1):
				Jogo.mundo.definir_bloco(Vector3i(68, 34 + y, z), Mundo.Bloco.PEDRA)
	for i in 240:
		o.corpo.mover(Vector3(3, 0, 0), DT)
	certo = certo and o.corpo.position.x < 68.0
	for y in 4:
		for z in range(56, 74):
			Jogo.mundo.definir_bloco(Vector3i(68, 34 + y, z), Mundo.Bloco.PEDRA if y == 0 else Mundo.Bloco.AR)
	for i in 120:
		o.corpo.mover(Vector3(3, 0, 0), DT)
	certo = certo and o.corpo.position.x > 69.0  # um degrau ele sobe
	if not certo:
		print("corpo ", o.corpo.largura, " x ", o.corpo.altura, " em ", o.corpo.position)
	_limpar()
	return certo

func test_os_golpes_vem_sorteados_nas_mesmas_porcoes() -> bool:
	_montar()
	var ordem: Array[String] = []
	for i in 12:
		if not _ate(func() -> bool: return o.ataque.fase == Ataque.Fase.AVISA):
			break
		ordem.append(o.golpe_atual)
		_ate(func() -> bool: return not o.ataque.ativo())
		j.status.vida = 100.0
	var certo := ordem.count("porretada") == 8 and ordem.count("varrida") == 4 and not ordem == (["porretada", "porretada", "varrida", "porretada", "porretada", "varrida", "porretada", "porretada", "varrida", "porretada", "porretada", "varrida"] as Array[String])
	for i in range(2, ordem.size()):
		certo = certo and not (ordem[i] == ordem[i - 1] and ordem[i] == ordem[i - 2])
	if not certo:
		print("ordem: ", ordem)
	_limpar()
	return certo

func test_avisa_o_tempo_inteiro_e_nenhum_mata_quem_esta_inteiro() -> bool:
	var certo := true
	for qual: String in _tabela()["golpes"]:
		for furia: bool in [false, true]:
			_montar(Vector3(-7, 0, 0) if qual == "investida" else NA_FRENTE)
			if furia:
				o.vida = o.vida_cheia() * 0.4
			certo = certo and _avisando(qual)
			j.status.vida = 100.0
			var avisou := 0.0
			while o.ataque.fase == Ataque.Fase.AVISA:
				o._physics_process(DT)
				avisou += DT
				certo = certo and j.status.vida == 100.0
			_corre_o_golpe()
			var levou := 100.0 - j.status.vida
			var minimo := 0.6 if furia else 0.85
			if avisou < minimo or not is_equal_approx(levou, _tabela()["golpes"][qual]["dano"]) or levou > 50.0:
				print(qual, " fúria ", furia, ": avisou ", avisou, " e tirou ", levou)
				certo = false
			_limpar()
	return certo

# Aperta em vários pontos do aviso, pros lados e pra trás: nenhum pega.
func test_rolar_escapa_de_cada_golpe() -> bool:
	var certo := true
	for qual: String in _tabela()["golpes"]:
		for furia: bool in [false, true]:
			for pra: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]:
				if qual == "investida" and pra == Vector3.LEFT:  # essa vem mais longe do que se rola: é de lado
					continue
				for parte: float in [0.6, 0.82, 0.9, 0.99]:
					if parte < 0.8 and (qual == "investida" or qual == "varrida" and pra != Vector3.LEFT):  # cedo demais ele ainda mira
						continue
					_montar(Vector3(-7, 0, 0) if qual == "investida" else NA_FRENTE)
					if furia:
						o.vida = o.vida_cheia() * 0.4
					certo = certo and _avisando(qual)
					while o.ataque.fase == Ataque.Fase.AVISA and o.ataque.p < parte:
						o._physics_process(DT)
					j.status.vida = 100.0
					_rola(pra)
					if j.status.vida < 100.0:
						print(qual, " fúria ", furia, ": rolou pra ", pra, " em ", parte, " do aviso e levou")
						certo = false
					_limpar()
	return certo

func _rola(pra: Vector3) -> void:
	j.rolamento._comecar(pra)
	for i in 120:
		if j.rolamento.ativo():
			j.corpo.mover(j.rolamento.passo(DT), DT)
		o._physics_process(DT)
		if o.ataque.fase == Ataque.Fase.DESCANSA:
			return

# A varrida passa por cima de quem está colado; a porretada não perdoa ninguém parado.
func test_colado_nele_a_varrida_passa_por_cima() -> bool:
	var certo := true
	for caso: Array in [["varrida", true], ["porretada", false]]:
		_montar()
		certo = certo and _avisando(caso[0])
		j.corpo.position = o.corpo.position + Vector3(-1.2, 0, 0)
		j.status.vida = 100.0
		_corre_o_golpe()
		if (j.status.vida == 100.0) != caso[1]:
			print("colado na ", caso[0], ": vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

func test_atras_dele_nenhum_pega() -> bool:
	var certo := true
	for qual: String in ["porretada", "varrida"]:
		_montar()
		certo = certo and _avisando(qual)
		_ate(func() -> bool: return o.ataque.preso())
		j.corpo.position = o.corpo.position - o.ataque.rumo * 2.5
		j.status.vida = 100.0
		_corre_o_golpe()
		certo = certo and j.status.vida == 100.0
		_limpar()
	return certo

# O porrete preso é a janela: dá tempo de voltar e bater umas vezes.
func test_a_porretada_deixa_a_guarda_aberta() -> bool:
	var g: Dictionary = _tabela()["golpes"]
	return g["porretada"]["descansa"] >= 1.6 and g["varrida"]["descansa"] < g["porretada"]["descansa"]

func test_investida_so_em_quem_esta_longe() -> bool:
	var certo := true
	for caso: Array in [[Vector3(-7, 0, 0), true], [NA_FRENTE, false]]:
		_montar(caso[0])
		_ate(func() -> bool: return o.ataque.fase == Ataque.Fase.AVISA)
		if (o.golpe_atual == "investida") != caso[1]:
			print("a ", caso[0].length(), " m veio ", o.golpe_atual)
			certo = false
		_limpar()
	return certo

func test_na_metade_da_vida_urra_e_fica_mais_rapido() -> bool:
	_montar()
	_avisando("porretada")
	var antes: float = o.ataque.golpe["avisa"] + o.ataque.golpe["descansa"]
	var calmo := not o.furia
	_ate(func() -> bool: return not o.ataque.ativo())
	o.apanhar(o.vida - o.vida_cheia() * 0.49, j.corpo.position)
	var urrou := _ate(func() -> bool: return o.urrando(), 3.0)
	_avisando("porretada")
	var depois: float = o.ataque.golpe["avisa"] + o.ataque.golpe["descansa"]
	var certo: bool = calmo and o.furia and urrou and depois < antes * 0.9 and _tabela()["golpes"].size() == 3
	if not certo:
		print("fúria ", o.furia, ", urrou ", urrou, ", ", antes, " s viraram ", depois)
	_limpar()
	return certo

func test_golpe_forte_nao_interrompe_nem_empurra() -> bool:
	_montar()
	_avisando("porretada")
	var onde := o.corpo.position
	o.apanhar(1.0, j.corpo.position, Golpe.FORTE)
	for i in 20:
		o._physics_process(DT)
	var certo := o.ataque.fase == Ataque.Fase.AVISA and o.corpo.position.distance_to(onde) < 0.1
	_limpar()
	return certo

# Foge pra longe de casa: ele larga, volta e sara.
func test_nao_sai_de_perto_de_casa_e_sara_quando_volta() -> bool:
	_montar(Vector3(-5, 0, 0))
	o.casa = MEIO + Vector3(20, 0, 0)
	o.corpo.position = o.casa
	o.vida = o.vida_cheia() * 0.6
	j.corpo.position = o.casa + Vector3(-6, 0, 0)
	var longe := 0.0
	for i in int(25.0 / DT):
		j.corpo.position = o.corpo.position + Vector3(-6, 0, 0) if j.corpo.position.x > 6.0 else j.corpo.position
		o._physics_process(DT)
		longe = maxf(longe, Fauna._distancia(o.corpo.position, o.casa))
		j.status.vida = 100.0
		if longe > 10.0 and o.atencao.fase == Atencao.Fase.CALMO:
			break
	var largou := o.atencao.fase == Atencao.Fase.CALMO
	j.corpo.position = Vector3(5, 34, 5)
	for i in int(40.0 / DT):
		o._physics_process(DT)
	var certo: bool = largou and longe < _tabela()["coleira"] + 9.0 and Fauna._distancia(o.corpo.position, o.casa) < 9.0 and o.vida == o.vida_cheia()
	if not certo:
		print("largou ", largou, ", foi até ", longe, " m, acabou a ", Fauna._distancia(o.corpo.position, o.casa), " m com ", o.vida)
	_limpar()
	return certo

func test_solta_o_que_so_ele_tem() -> bool:
	_montar()
	o.apanhar(o.vida, j.corpo.position)
	var couro := 0
	for d in Jogo.drops.lista():
		couro += d.n if d.id == &"couro_ogro" else 0
	var certo := couro >= 3 and not fauna.bichos.has(o) and Dados.itens.has("couro_ogro")
	for especie: String in Animal.ESPECIES:
		certo = certo and (especie == "ogro" or not Animal.ESPECIES[especie].get("solta", {}).has("couro_ogro"))
	_limpar()
	return certo
