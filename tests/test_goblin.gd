extends RefCounted
# O goblin e o jeito dele (tarefa L44). Sala fechada, com teto e um corredor; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0

var fauna: Fauna
var j: Jogador

# Sala de 15 x 15 com 4 de altura, embaixo de 8 de rocha. Um corredor em L sai do lado +X.
func _montar(sala := true) -> void:
	var m := Mundo.new()
	for x in range(30, 110):
		for z in range(30, 110):
			for y in range(31, 46 if sala else 34):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
	if sala:
		for y in range(34, 38):
			for x in range(57, 72):
				for z in range(57, 72):
					m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
			for x in range(72, 90):
				for z in range(63, 66):
					m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
			for z in range(63, 90):
				for x in range(87, 90):
					m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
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
	j.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)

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

func _bando(quantos: int, longe := 6.0, bravos := true) -> Array[Goblin]:
	var lista: Array[Goblin] = []
	for i in quantos:
		var g: Goblin = fauna.criar("goblin", MEIO + Vector3(longe, 0, (i - (quantos - 1) / 2.0) * 1.6))
		g.bando = 5
		g.lider = i == 0
		g.casa = MEIO + Vector3(longe, 0, 0)
		g._modelo.rotation.y = -PI / 2.0  # virado pra pessoa
		lista.append(g)
	if bravos:
		lista[0].atencao.ultimo = j.corpo.position
		lista[0].atencao.enfurecer()
	return lista

func _passo() -> void:
	for a: Animal in fauna.bichos.duplicate():
		a._physics_process(DT)
	Jogo.tempo += DT

func _ate(condicao: Callable, limite := 15.0) -> bool:
	for i in int(limite / DT):
		if condicao.call():
			return true
		_passo()
	return false

func _longe(g: Goblin) -> float:
	return Fauna._distancia(g.corpo.position, j.corpo.position)

func test_em_bando_bate_um_por_vez_e_quem_bateu_sai_de_perto() -> bool:
	_montar()
	var bando := _bando(4)
	var juntos := 0
	var quem := {}
	var recuou := {}
	var acabou := {}  # quem bateu -> quando
	for i in int(30.0 / DT):
		_passo()
		j.status.vida = 100.0
		var batendo := bando.filter(func(g: Goblin) -> bool: return g.ataque.armado())
		juntos = maxi(juntos, batendo.size())
		if not batendo.is_empty():
			quem[batendo[0]] = true
			acabou[batendo[0]] = Jogo.tempo
		for g: Goblin in acabou:
			if not g.ataque.ativo() and Jogo.tempo - acabou[g] < 2.5 and _longe(g) > 3.6:
				recuou[g] = true
	var certo := juntos == 1 and quem.size() >= 3 and recuou.size() >= 3
	if not certo:
		print("juntos ", juntos, ", bateram ", quem.size(), " diferentes, recuaram ", recuou.size())
	_limpar()
	return certo

# Avisa o tempo inteiro, tira o que está na tabela, e nenhuma pancada é das grandes.
func test_cada_arma_avisa_e_machuca_pouco() -> bool:
	var certo := true
	var golpes: Dictionary = Animal.ESPECIES["goblin"]["golpes"]
	for arma: String in golpes:
		_montar()
		var g := _bando(2)[0]
		g.armar(arma)
		var avisou := 0.0
		var levou := 0.0
		for i in int(12.0 / DT):
			g._physics_process(DT)
			avisou += DT if g.ataque.fase == Ataque.Fase.AVISA else 0.0
			if j.status.vida < 100.0:
				levou = 100.0 - j.status.vida
				break
		if avisou < golpes[arma]["avisa"] - 0.05 or golpes[arma]["avisa"] < 0.5 or not is_equal_approx(levou, golpes[arma]["dano"]) or levou > 12.0:
			print(arma, ": avisou ", avisou, " s e tirou ", levou)
			certo = false
		_limpar()
	return certo and golpes.size() == 2 and golpes["porrete"]["dano"] > golpes["faca"]["dano"] and golpes["porrete"]["avisa"] > golpes["faca"]["avisa"]

func test_rolar_escapa_das_duas_armas() -> bool:
	var certo := true
	for arma: String in Animal.ESPECIES["goblin"]["golpes"]:
		for pra: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]:
			for parte: float in [0.35, 0.6, 0.9]:
				_montar()
				var bando := _bando(2)
				bando[0].armar(arma)
				bando[1]._corre = 99.0
				certo = certo and _ate(func() -> bool: return bando[0].ataque.fase == Ataque.Fase.AVISA)
				while bando[0].ataque.fase == Ataque.Fase.AVISA and bando[0].ataque.p < parte:
					_passo()
				j.status.vida = 100.0
				j.rolamento._comecar(pra)
				for i in 60:
					if j.rolamento.ativo():
						j.corpo.mover(j.rolamento.passo(DT), DT)
					bando[0]._physics_process(DT)
					if bando[0].ataque.fase == Ataque.Fase.DESCANSA:
						break
				if j.status.vida < 100.0:
					print(arma, ": rolou pra ", pra, " em ", parte, " do aviso e levou")
					certo = false
				_limpar()
	return certo

# Quem espera a vez não encara quem vai pra cima dele.
func test_quem_espera_recua_de_quem_avanca() -> bool:
	_montar()
	var bando := _bando(3)
	bando[1]._corre = 0.0
	_ate(func() -> bool: return bando[0].ataque.ativo())
	var g := bando[2]
	g.corpo.position = j.corpo.position + Vector3(0, 0, 2.0)
	for i in int(0.8 / DT):
		_passo()
	var certo := _longe(g) > 3.0
	if not certo:
		print("ficou a ", _longe(g), " m")
	_limpar()
	return certo

func test_caiu_um_os_outros_levam_susto() -> bool:
	_montar()
	var bando := _bando(3)
	_ate(func() -> bool: return bando.any(func(g: Goblin) -> bool: return g.ataque.fase == Ataque.Fase.AVISA))
	var batia: Goblin = bando.filter(func(g: Goblin) -> bool: return g.ataque.ativo())[0]
	var outro: Goblin = bando.filter(func(g: Goblin) -> bool: return g != batia)[0]
	var antes := _longe(batia)
	outro.apanhar(99.0, MEIO)
	var parou := batia.ataque.fase != Ataque.Fase.AVISA
	for i in int(0.7 / DT):
		_passo()
	var certo := parou and _longe(batia) > antes + 0.5 and not batia.apavorado()
	if not certo:
		print("parou ", parou, ", de ", antes, " foi pra ", _longe(batia), " m, com medo ", batia.apavorado())
	_limpar()
	return certo

# O último nunca mais bate: foge, some da vista, se esconde e depois volta pra espiar de longe.
func test_sobrou_um_foge_se_esconde_e_volta_pra_espiar() -> bool:
	_montar()
	var bando := _bando(3)
	for i in 30:
		_passo()
	bando[1].apanhar(99.0, MEIO)
	bando[2].apanhar(99.0, MEIO)
	var g := bando[0]
	j.status.vida = 100.0
	_passo()
	var medo := g.apavorado()
	var sumiu := _ate(func() -> bool:
		return not Atencao.ve_daqui(Jogo.mundo, j.corpo.position + Vector3.UP * 1.6, g.corpo.position + Vector3.UP * 0.9), 10.0)
	var escondeu := _ate(func() -> bool: return g.medo == Goblin.Medo.ESCONDE, 10.0)
	var espiou := _ate(func() -> bool: return g.medo == Goblin.Medo.ESPIA and _longe(g) < 14.0 and Atencao.ve_daqui(Jogo.mundo, g.corpo.position + Vector3.UP * 0.9, j.corpo.position + Vector3.UP * 1.4), 40.0)
	var perto := INF
	for i in int(25.0 / DT):
		_passo()
		perto = minf(perto, _longe(g))
	var certo := medo and sumiu and escondeu and espiou and perto > 4.0 and j.status.vida == 100.0 and fauna.bichos.has(g)
	if not certo:
		print("medo ", medo, ", sumiu ", sumiu, ", escondeu ", escondeu, ", espiou ", espiou, ", chegou a ", perto, " m, vida ", j.status.vida, ", medo ", g.medo, " em ", g.corpo.position)
	_limpar()
	return certo

func test_encurralado_se_encolhe_e_nao_bate() -> bool:
	_montar()
	var g: Goblin = fauna.criar("goblin", Vector3(58.5, 34, 58.5))
	for x in range(57, 62):  # um canto sem saída
		for y in range(34, 38):
			Jogo.mundo.definir_bloco(Vector3i(x, y, 62), Mundo.Bloco.PEDRA)
			Jogo.mundo.definir_bloco(Vector3i(62, y, x), Mundo.Bloco.PEDRA)
	j.corpo.position = Vector3(60.8, 34, 60.8)
	var encolheu := _ate(func() -> bool: return g._jeito_de_agora() == "encolhe", 6.0)
	for i in int(8.0 / DT):
		_passo()
	var certo := encolheu and j.status.vida == 100.0
	if not certo:
		print("encolheu ", encolheu, ", vida ", j.status.vida)
	_limpar()
	return certo

# Preso na sala com a pessoa (a grade da dungeon desceu), ele corre um pouco e depois se vira: senão a sala não acabava pra quem só anda.
func test_trancado_com_a_pessoa_foge_um_pouco_e_depois_briga() -> bool:
	_montar()
	for y in range(34, 38):  # sem saída: a boca do corredor fechada
		for z in range(63, 66):
			Jogo.mundo.definir_bloco(Vector3i(72, y, z), Mundo.Bloco.PEDRA)
	var bando := _bando(2)
	for i in 30:
		_passo()
	bando[1].apanhar(99.0, MEIO)
	var g := bando[0]
	g.trancado = true
	j.status.vida = 100.0
	var fugiu := _ate(func() -> bool: return g.medo == Goblin.Medo.FOGE, 2.0)
	var cedo := false
	for i in int((Goblin.ACUADO_S - 1.0) / DT):
		_passo()
		cedo = cedo or g.ataque.ativo()
	var veio := _ate(func() -> bool: return g.ataque.ativo(), 10.0)
	var certo := fugiu and not cedo and veio and not g.apavorado()
	# a grade subiu: volta a ser o medroso de sempre
	g.trancado = false
	g.ataque.largar()
	var voltou := _ate(func() -> bool: return g.apavorado(), 4.0)
	certo = certo and voltou
	if not certo:
		print("fugiu ", fugiu, ", bateu cedo ", cedo, ", se virou ", veio, ", voltou a ter medo ", voltou, ", medo ", g.medo)
	_limpar()
	return certo

func test_sozinho_foge_mesmo_antes_de_brigar_e_o_bando_encara() -> bool:
	_montar()
	var um: Goblin = _bando(1, 6.0, false)[0]
	var fugiu := _ate(func() -> bool: return um.apavorado(), 5.0)
	_limpar()
	_montar()
	var tres := _bando(3, 6.0, false)
	var encarou := _ate(func() -> bool: return tres.all(func(g: Goblin) -> bool: return g.atencao.fase >= Atencao.Fase.ENCARA), 5.0)
	var certo := fugiu and encarou and not tres.any(func(g: Goblin) -> bool: return g.apavorado())
	if not certo:
		print("sozinho fugiu ", fugiu, ", bando encarou ", encarou)
	_limpar()
	return certo

func test_solta_uma_coisa_so_que_ja_serve_pra_algo() -> bool:
	var certo := true
	var vistos := {}
	for vez in 24:
		_montar()
		fauna.sorte.seed = vez
		var g := _bando(1)[0]
		g.apanhar(99.0, MEIO)
		var lista := Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.raridade == "")  # o raro é à parte: test_raros
		var n := 0
		for d: Drop in lista:
			n += d.n
			vistos[d.id] = true
			certo = certo and Dados.itens.has(String(d.id))
		if n != 1:
			print("soltou ", n)
			certo = false
		_limpar()
	for id: StringName in vistos:
		certo = certo and id in [&"carvao_pedra", &"cobre", &"tocha", &"cipo"]
	return certo and vistos.size() >= 3

func test_fraco() -> bool:
	var vida: float = Dados.const_("animais_vida")["goblin"]
	return vida > 3.0 and vida <= Dados.const_("animais_vida")["lobo"]  # nunca mais que o lobo

# Um andar em cima do outro: ninguém repara em quem está do outro lado da rocha, nem correndo.
func test_nao_ouve_quem_esta_noutro_andar() -> bool:
	_montar()
	var bando := _bando(3, 1.0, false)
	j.corpo.position = MEIO + Vector3(0, 12, 0)  # em cima da rocha
	for i in int(6.0 / DT):
		j.corpo.mover(Vector3(7.0 if (i / 40) % 2 == 0 else -7.0, 0, 0), DT)
		_passo()
	var certo := bando.all(func(g: Goblin) -> bool: return g.atencao.fase == Atencao.Fase.CALMO)
	if not certo:
		print("fases: ", bando.map(func(g: Goblin) -> int: return g.atencao.fase))
	_limpar()
	return certo

# O rio passa por cima da caverna: lá embaixo não é água.
func test_anda_embaixo_do_rio() -> bool:
	_montar()
	var pe := Vector3(64.5, 20, 64.5)
	for x in range(50, 80):
		for z in range(60, 70):
			for y in range(20, 23):
				Jogo.mundo.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
			Jogo.mundo.blocos[Mundo.indice(Vector3i(x, 19, z))] = Mundo.Bloco.PEDRA
			for y in range(23, 32):
				Jogo.mundo.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
			Jogo.mundo.blocos[Mundo.indice(Vector3i(x, Mundo.NIVEL_AGUA, z))] = Mundo.Bloco.AGUA
	var g: Goblin = fauna.criar("goblin", pe)
	var certo := not g._molha(pe) and not g._molha(pe + Vector3(2, 0, 0))
	_limpar()
	return certo

# Trilha: dá a volta na parede, sobe degrau de um, não sobe de dois.
func test_a_trilha_acha_o_caminho() -> bool:
	_montar()
	var chao := Trilha.chao(Jogo.mundo, Vector3i(71, 34, 64), 50)
	var fundo := Vector3i(88, 34, 88)
	var caminho := Trilha.ate(chao, fundo)
	var certo := chao.has(fundo) and caminho.size() >= 30 and not chao.has(Vector3i(100, 34, 100))
	for i in range(1, caminho.size()):
		certo = certo and caminho[i].distance_to(caminho[i - 1]) < 1.5
	for z in range(63, 66):
		Jogo.mundo.definir_bloco(Vector3i(80, 34, z), Mundo.Bloco.PEDRA)
	certo = certo and Trilha.chao(Jogo.mundo, Vector3i(71, 34, 64), 50).has(fundo)
	for z in range(63, 66):
		Jogo.mundo.definir_bloco(Vector3i(80, 35, z), Mundo.Bloco.PEDRA)
	certo = certo and not Trilha.chao(Jogo.mundo, Vector3i(71, 34, 64), 50).has(fundo)
	_limpar()
	return certo

# Com a parede nas costas ele corre de lado, em vez de ficar ali apanhando.
func test_recua_escorregando_pela_parede() -> bool:
	_montar()
	var bando := _bando(3)
	for i in 5:
		_passo()
	for g in bando:
		g.ataque.largar()
		g._corre = 0.0
	bando[0]._avanca = true
	var g := bando[2]
	g.corpo.position = Vector3(71.5, 34, 64.5 + 3.0)
	j.corpo.position = Vector3(68.7, 34, 64.5 + 3.0)
	bando[1].corpo.position = MEIO + Vector3(-6, 0, 0)
	bando[0].corpo.position = MEIO + Vector3(-6, 0, 3)
	var antes := g.corpo.position
	for i in int(0.7 / DT):
		_passo()
	var certo := g.corpo.position.distance_to(antes) > 1.6
	if not certo:
		print("de ", antes, " foi pra ", g.corpo.position)
	_limpar()
	return certo

func test_quem_vai_e_quem_esta_pelas_costas() -> bool:
	var certo := true
	for costas in 2:
		_montar()
		var bando := _bando(2)
		bando[0].corpo.position = MEIO + Vector3(5, 0, 0)
		bando[1].corpo.position = MEIO + Vector3(-5, 0, 0)
		j.boneco.rotation.y = -PI / 2.0 if costas == 0 else PI / 2.0  # olha pro outro
		_ate(func() -> bool: return bando.any(func(g: Goblin) -> bool: return g.ataque.ativo()))
		if not bando[costas].ataque.ativo():
			print("de costas pro ", costas, ", foi o outro")
			certo = false
		_limpar()
	return certo
