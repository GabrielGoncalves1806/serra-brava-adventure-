extends RefCounted
# O morcego (tarefa L122): dorme no teto, vem pela luz, avisa, mergulha e fica na altura da espada; voa em caverna sem atravessar nem travar. Os passos da física são contados na mão.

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

func _luz(sim := true) -> void:
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"tocha", "n": 1} if sim else null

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

func _criar(longe := 5.0, giro := 0.0) -> Morcego:
	return fauna.criar("morcego", MEIO + Vector3(longe, 0, 0).rotated(Vector3.UP, giro))

func _avisando(b: Morcego) -> bool:
	return _ate(func() -> bool: return b.ataque.fase == Ataque.Fase.AVISA, 12.0)

func test_dorme_no_teto_e_so_a_luz_chama() -> bool:
	_montar()
	var b := _criar()
	_passo()
	var certo := [b.pendurado, absf(b.corpo.position.y + b.corpo.altura - (Y + 5)) < 0.05]
	_passar(12.0)
	certo.append(b.pendurado and b.atencao.fase < Atencao.Fase.BRAVO)  # no escuro ele nem sai do lugar
	_luz()
	var t := Jogo.tempo
	certo.append(_ate(func() -> bool: return b.atencao.fase == Atencao.Fase.ENCARA, 6.0) and b.pendurado)  # avisa ainda lá em cima
	certo.append(_ate(func() -> bool: return b.ataque.fase == Ataque.Fase.AVISA, 12.0))
	certo.append(Jogo.tempo - t > 1.5 and j.status.vida == 100.0)
	_luz(false)  # apagou: larga a briga e volta pro teto dele
	certo.append(_ate(func() -> bool: return b.atencao.fase == Atencao.Fase.CALMO, 6.0))
	certo.append(_ate(func() -> bool: return b.pendurado, 12.0) and b.corpo.position.distance_to(b.poleiro) < 0.1)
	_limpar()
	return _certo(certo)

func test_avisa_e_acerta_quem_fica_parado() -> bool:
	var certo := []
	for k in 6:
		_montar()
		_luz()
		var b := _criar(5.0, k * TAU / 6.0)
		certo.append(_avisando(b))
		var t := 0.0
		while b.ataque.fase == Ataque.Fase.AVISA:
			certo.append(j.status.vida == 100.0)
			_passo()
			t += DT
		_ate(func() -> bool: return not b.ataque.armado(), 1.0)
		certo.append(t >= 0.8 and j.status.vida == 100.0 - Animal.ESPECIES["morcego"]["golpe"]["dano"])
		if certo.has(false):
			print("   direção ", k, ": avisou ", t, " s, vida ", j.status.vida)
			_limpar()
			return false
		_limpar()
	return true

func test_quem_reage_como_gente_escapa_pro_lado() -> bool:
	var certo := []
	for k in 6:
		_montar()
		_luz()
		var b := _criar(5.0, k * TAU / 6.0)
		_avisando(b)
		var t := 0.0
		var lado := 1.0 if k % 2 == 0 else -1.0
		while b.ataque.armado() and t < 3.0:
			var pra := (b.corpo.position - j.corpo.position).rotated(Vector3.UP, lado * PI / 2.0)
			_passo(Vector3(pra.x, 0, pra.z).normalized() * j.velocidade_andar if t > REAGE else Vector3.ZERO)
			t += DT
		certo.append(j.status.vida == 100.0)
		_limpar()
	return _certo(certo)

# Depois do mergulho ele fica zonzo perto, baixo o bastante pra espada de quem está no chão.
func test_depois_do_mergulho_da_pra_bater_nele() -> bool:
	_montar()
	_luz()
	var b := _criar()
	var ao_alcance := 0
	var vezes := 0
	for vez in 5:
		_avisando(b)
		_ate(func() -> bool: return b.ataque.fase == Ataque.Fase.DESCANSA, 3.0)
		var t := 0.0
		while b.ataque.fase == Ataque.Fase.DESCANSA:
			_passo()
			t += DT
			vezes += 1
			var longe := Fauna._distancia(b.corpo.position, j.corpo.position) - b.corpo.largura / 2.0
			ao_alcance += int(longe < Acoes.alcance_em_bicho(&"espada_cobre") and absf(b.corpo.position.y - j.corpo.position.y) < Golpe.ALTURA)
	_limpar()
	return _certo([ao_alcance > vezes * 0.9, vezes > 200], [ao_alcance, vezes])

func test_em_trio_mergulha_um_por_vez() -> bool:
	_montar()
	_luz()
	for k in 3:
		var b := _criar(4.0 + k, k * 0.4)
		b.bando = 1
		b.lider = k == 0
	var juntos := 0
	var golpes := 0
	var antes := {}
	for i in int(25.0 / DT):
		_passo()
		var agora := fauna.bichos.filter(func(a: Animal) -> bool: return a.ataque.armado()).size()
		juntos = maxi(juntos, agora)
		for a in fauna.bichos:
			golpes += int(a.ataque.fase == Ataque.Fase.AVISA and antes.get(a, Ataque.Fase.NADA) == Ataque.Fase.NADA)
			antes[a] = a.ataque.fase
	_limpar()
	return _certo([juntos == 1, golpes >= 6, golpes <= 20], [juntos, golpes])

# O aviso é na frente de quem joga, pra onde a câmera olha, mesmo com o corpo virado pra outro lado.
func test_avisa_onde_a_pessoa_ve() -> bool:
	var na_frente := 0
	var avisos := 0
	for k in 8:
		_montar()
		_luz()
		j.camera_rig._yaw = k * TAU / 8.0
		j.boneco.rotation.y = 0.0
		var b := _criar(5.0, 2.0)
		_avisando(b)
		var olha := j.camera_rig.direcao(Vector2(0, -1))
		var falta := b.corpo.position - j.corpo.position
		avisos += int(b.ataque.fase == Ataque.Fase.AVISA)
		na_frente += int(Vector2(olha.x, olha.z).angle_to(Vector2(falta.x, falta.z)) < 1.25 and Vector2(olha.x, olha.z).angle_to(Vector2(falta.x, falta.z)) > -1.25)
		_limpar()
	return _certo([avisos == 8, na_frente >= 7], [avisos, na_frente])

# Túnel de 3 de largo com curva, e a pessoa indo embora: nunca dentro da pedra, nunca parado de vez, e chega.
func test_segue_por_tunel_com_curva_sem_atravessar() -> bool:
	var certo := []
	for semente in 6:
		_montar(3, 3, 4)
		var sorte := RandomNumberGenerator.new()
		sorte.seed = semente
		var p := Vector3i(67, Y, 64)
		var rumo := Vector3i.RIGHT
		var fim := p
		for trecho in 4:
			for passo in sorte.randi_range(4, 7):
				for x in range(-1, 2):
					for z in range(-1, 2):
						for h in 3:
							m.blocos[Mundo.indice(p + Vector3i(x, h, z))] = Mundo.Bloco.AR
				fim = p
				p += rumo
			rumo = Vector3i(rumo.z, 0, rumo.x) * (1 if sorte.randf() < 0.5 else -1) if trecho % 2 == 0 else Vector3i.RIGHT
		_luz()
		var b := _criar(0.0)
		b.corpo.position = MEIO
		j.corpo.position = MEIO + Vector3(2.0, 0, 0)
		_ate(func() -> bool: return b.atencao.fase == Atencao.Fase.BRAVO, 8.0)
		j._pular_pra(Trilha.meio(fim))
		var dentro := false
		var chegou := false
		for i in int(12.0 / DT):
			b.atencao.ultimo = j.corpo.position
			b._brabo = 5.0
			_passo()
			dentro = dentro or b.corpo._colide_em(b.corpo.position)
			chegou = chegou or b.ataque.fase == Ataque.Fase.BATE
		certo.append(not dentro and chegou)
		if certo.has(false):
			print("   túnel ", semente, ": dentro da pedra ", dentro, ", chegou ", chegou, ", em ", b.corpo.position, " e a pessoa em ", j.corpo.position)
			_limpar()
			return false
		_limpar()
	return true

# Ninguém escapa dele subindo num pilar.
func test_alcanca_quem_subiu() -> bool:
	_montar(8, 8, 9)
	_luz()
	for h in 4:
		m.blocos[Mundo.indice(Vector3i(64, Y + h, 64))] = Mundo.Bloco.PEDRA
	j.corpo.position = MEIO + Vector3.UP * 4
	var b := _criar()
	b.atencao.ultimo = j.corpo.position
	b.atencao.enfurecer()
	var certo := [_ate(func() -> bool: return j.status.vida < 100.0, 15.0)]
	_limpar()
	return _certo(certo)

func test_mora_numa_sala_de_dungeon_e_nao_sai_dela() -> bool:
	_montar(10, 10, 5)
	var sala := AABB(MEIO - Vector3(5.5, 0, 5.5), Vector3(11, 5, 11))
	var b := _criar(3.0)
	b.cerca = sala
	var fora := false
	for i in int(20.0 / DT):  # sem tocha na mão: a luz é da sala
		_passo(Vector3(2.0, 0, 0) if i > 600 else Vector3.ZERO)
		fora = fora or not sala.grow(0.01).has_point(b.corpo.position)
	var brigou := j.status.vida < 100.0
	_limpar()
	return _certo([not fora, brigou])

func test_escudo_aparado_derruba_ele_zonzo() -> bool:
	_montar()
	_luz()
	var b := _criar()
	_avisando(b)
	b.ataque._entrar(Ataque.Fase.BATE)
	b.ataque.desequilibrar()
	_ate(func() -> bool: return b.corpo.position.y < Y + 0.4, 1.5)
	var certo := [b.ataque.tonto > 0, b.corpo.position.y < Y + 0.4]
	_limpar()
	return _certo(certo)

# Fraco, em trio: cai em 3, 2 e 1 golpes de espada, e solta adubo.
func test_cai_depressa_e_solta_adubo() -> bool:
	_montar()
	var b := _criar()
	_passo()
	b.apanhar(4.0, MEIO)
	var certo := [not b.pendurado, b.vida == 5.0]
	b.apanhar(5.0, MEIO)
	certo.append(Jogo.drops.get_children().any(func(d: Node) -> bool: return d is Drop and (d as Drop).id == &"adubo"))
	_limpar()
	return _certo(certo)

# Sala trancada só abre quando todos caem: quem luta só de espada, andando, tem que conseguir acabar com o trio, e nenhum pode ficar no teto fora do alcance.
func test_numa_sala_trancada_da_pra_acabar_com_o_trio() -> bool:
	var certo := []
	for caso: Array in [[5, 5, 1], [7, 7, 2], [7, 8, 3]]:  # meia largura, altura do teto, sorte
		_montar(caso[0], caso[0], caso[1])
		fauna.sorte.seed = caso[2]
		var sala := AABB(MEIO - Vector3(caso[0] + 0.5, 0, caso[0] + 0.5), Vector3(caso[0] * 2 + 1, caso[1], caso[0] * 2 + 1))
		for k in 3:
			var b := _criar(3.0, k * 2.0)
			b.cerca = sala
			b.bando = 1
			b.lider = k == 0
		var espera := 0.0
		var sem_alcance := 0.0
		var pior := 0.0
		var t := 0.0
		while not fauna.bichos.is_empty() and t < 90.0:
			var perto: Animal = fauna.bichos[0]
			for a in fauna.bichos:
				if Fauna._distancia(a.corpo.position, j.corpo.position) < Fauna._distancia(perto.corpo.position, j.corpo.position):
					perto = a
			var falta := perto.corpo.position - j.corpo.position
			var alcanca := Vector2(falta.x, falta.z).length() - perto.corpo.largura / 2.0 < Acoes.alcance_em_bicho(&"espada_cobre") and absf(falta.y) < Golpe.ALTURA
			falta.y = 0.0
			if falta.length() > 0.1:
				j.boneco.rotation.y = atan2(falta.x, falta.z)
			_passo(falta.normalized() * j.velocidade_andar if falta.length() > 1.6 and t > 4.0 else Vector3.ZERO)
			j.status.vida = 100.0
			t += DT
			espera -= DT
			for a in fauna.bichos if caso[2] == 1 else []:  # quem desvia de tudo: sem acertar ninguém, em outro lugar qualquer eles já teriam cansado
				a.atencao._sem_acertar = 99.0
			sem_alcance = 0.0 if alcanca else sem_alcance + DT
			pior = maxf(pior, sem_alcance if t > 8.0 else 0.0)
			if alcanca and espera <= 0.0 and t > 45.0 * float(caso[2] == 1):  # e demora a começar a bater
				espera = 0.9
				perto.apanhar(4.0, j.corpo.position)
		certo.append(fauna.bichos.is_empty() and pior < 8.0)
		if certo.has(false):
			print("   sala ", caso, ": sobraram ", fauna.bichos.size(), " aos ", t, " s, maior tempo sem alcançar ninguém ", pior)
		_limpar()
	return _certo(certo)
