extends RefCounted
# O sapo gigante (tarefa L118): a língua que puxa, o escudo contra ela, a barrigada e a água. Mundo plano com um lago; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const LAGO := Vector3(94.5, 33, 64.5)
const DT := 1.0 / 60.0
const REAGE := 0.4  # s de gente: vê o aviso e só então faz alguma coisa

var fauna: Fauna
var j: Jogador

func _montar(longe := 6.0, giro := 0.0) -> Sapo:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			var lago := Vector2(x - 94, z - 64).length() < 12
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR if lago and y == 33 else Mundo.Bloco.AGUA if lago and y == 32 else Mundo.Bloco.TERRA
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
	j.corpo.position = MEIO + Vector3(longe, 0, 0).rotated(Vector3.UP, giro)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)
	return fauna.criar("sapo", MEIO)

func _bravo(longe := 6.0, giro := 0.0) -> Sapo:
	var s := _montar(longe, giro)
	s.atencao.ultimo = j.corpo.position
	s.atencao.enfurecer()
	return s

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

func _longe(s: Sapo) -> float:
	return Fauna._distancia(s.corpo.position, j.corpo.position)

func _avisa(s: Sapo, jeito: String) -> bool:
	return _ate(func() -> bool: return s.ataque.fase == Ataque.Fase.AVISA and s.ataque.golpe["jeito"] == jeito)

func _segura(id: StringName) -> void:
	j.inventario.slots[Inventario.SEGUNDA] = {"id": id, "n": 1}
	j.escudo.erguido = true

func test_a_lingua_avisa_acerta_e_puxa() -> bool:
	var certo := true
	for k in 8:
		var s := _bravo(6.0, k * TAU / 8.0)
		certo = _avisa(s, "lingua") and certo
		var t := 0.0
		while s.ataque.fase == Ataque.Fase.AVISA:
			certo = certo and j.status.vida == 100.0
			_passo()
			t += DT
		var antes := _longe(s)
		_ate(func() -> bool: return not s.ataque.armado(), 1.0)
		_ate(func() -> bool: return not s.puxando(), 1.5)
		if t < 0.9 or j.status.vida != 100.0 - Animal.ESPECIES["sapo"]["golpes"]["lingua"]["dano"] or _longe(s) > 2.2 or antes < 4.0:
			print("direção ", k, ": avisou ", t, " s, vida ", j.status.vida, ", veio de ", antes, " pra ", _longe(s))
			certo = false
		_limpar()
	return certo

# Puxado, ele ainda tem o aviso inteiro da barrigada pra sair.
func test_depois_do_puxao_da_tempo_de_sair() -> bool:
	var s := _bravo(6.0)
	_avisa(s, "lingua")
	_ate(func() -> bool: return s.puxando())
	_ate(func() -> bool: return not s.puxando())
	var vida := j.status.vida
	var t := 0.0
	while t < 1.4:
		_passo((j.corpo.position - s.corpo.position).normalized() * j.velocidade_andar if t > REAGE else Vector3.ZERO)
		t += DT
	var certo := j.status.vida == vida
	_limpar()
	return certo

func test_quem_reage_como_gente_escapa_pro_lado() -> bool:
	var certo := true
	for longe: float in [3.0, 5.0, 7.0]:
		for lado: float in [-1.0, 1.0]:
			var s := _bravo(longe)
			_avisa(s, "lingua")
			var t := 0.0
			while s.ataque.armado() and t < 3.0:
				var pra := s.corpo.position.direction_to(j.corpo.position).rotated(Vector3.UP, lado * PI / 2.0)
				_passo(Vector3(pra.x, 0, pra.z).normalized() * j.velocidade_andar if t > REAGE else Vector3.ZERO)
				t += DT
			if j.status.vida < 100.0:
				print("a ", longe, " m, andando pro lado ", lado, ", a língua pegou")
				certo = false
			_limpar()
	return certo

func test_barrigada_tambem_da_pra_escapar() -> bool:
	var certo := true
	for foge in [true, false]:
		var s := _bravo(1.8)
		certo = _avisa(s, "barrigada") and certo
		var t := 0.0
		while s.ataque.armado() and t < 3.0:
			_passo(Vector3.RIGHT * j.velocidade_andar if foge and t > REAGE else Vector3.ZERO)
			t += DT
		if (j.status.vida == 100.0) != foge:
			print("fugindo: ", foge, ", vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

# Escudo erguido: a língua bate nele, e ninguém é puxado. Levantado na hora certa, quem vem é o sapo, tonto.
func test_o_escudo_segura_a_lingua_e_aparada_traz_o_sapo() -> bool:
	var certo := true
	for apara in [false, true]:
		var s := _bravo(6.0)
		_segura(&"escudo_madeira")
		_avisa(s, "lingua")
		j.camera_rig._yaw = atan2(j.corpo.position.x - s.corpo.position.x, j.corpo.position.z - s.corpo.position.z)
		j.escudo._ha = 0.0 if apara else 9.0
		j.escudo._fora = 9.0
		j.escudo._aperto = j.escudo._ha
		var pessoa := j.corpo.position
		var sapo := s.corpo.position
		_ate(func() -> bool: return s.ataque.fase == Ataque.Fase.DESCANSA)
		_ate(func() -> bool: return not s.puxando(), 1.5)
		var andou := Fauna._distancia(j.corpo.position, pessoa)
		var veio := Fauna._distancia(s.corpo.position, sapo)
		if andou > 0.3 or (veio > 1.5) != apara or apara and _longe(s) > 2.4 or (s.ataque.tonto > 0) != apara or j.status.vida < 94.0:
			print("aparando: ", apara, ", a pessoa andou ", andou, ", o sapo ", veio, ", tonto ", s.ataque.tonto, ", vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

func test_rolando_a_lingua_nao_pega_e_batendo_nele_ela_solta() -> bool:
	var s := _bravo(6.0)
	_avisa(s, "lingua")
	_ate(func() -> bool: return s.puxando())
	for i in 4:
		_passo()
	s.apanhar(3.0, j.corpo.position)
	var onde := j.corpo.position
	for i in 20:
		_passo()
	var certo := not s.puxando() and Fauna._distancia(onde, j.corpo.position) < 0.2
	_limpar()
	return certo

# Quem sobe num pilar de 3 é puxado de lá; parede no meio, não.
func test_alcanca_quem_subiu_e_nao_atravessa_parede() -> bool:
	var s := _montar(6.0)
	var c := Vector3i(j.corpo.position.floor())
	for y in 3:
		Jogo.mundo.definir_bloco(c + Vector3i(0, y, 0), Mundo.Bloco.TIJOLO)
	j.corpo.position.y += 3.0
	s.atencao.ultimo = j.corpo.position
	s.atencao.enfurecer()
	var certo := _avisa(s, "lingua") and _ate(func() -> bool: return j.corpo.position.y < MEIO.y + 0.5, 4.0)
	_limpar()
	s = _montar(6.0)
	for z in range(-12, 13):
		for y in 4:
			Jogo.mundo.definir_bloco(Vector3i(67, 34 + y, 64 + z), Mundo.Bloco.TIJOLO)
	s.atencao.ultimo = j.corpo.position
	s._brabo = 3.0
	for i in 240:
		_passo()
	certo = certo and j.status.vida == 100.0
	_limpar()
	return certo

func test_na_agua_ele_e_mais_rapido_e_calmo_fica_boiando() -> bool:
	var s := _montar(40.0)
	var tempo := {}
	for caso: Array in [["terra", MEIO + Vector3(-20, 0, 0)], ["agua", LAGO + Vector3(-8, 0, 0)]]:
		s.corpo.position = caso[1]
		s._salto = 0.0
		var t := 0.0
		while s.corpo.position.x < caso[1].x + 7.0 and t < 10.0:
			s.corpo.mover(s._aos_pulos(Vector3.RIGHT * s.dados()["corrida"], DT), DT)
			t += DT
		tempo[caso[0]] = t
	s.corpo.position = LAGO
	s.casa = LAGO
	var boiou := false
	for i in 1200:
		_passo()
		boiou = boiou or s.jeito == "boia" and s.na_agua()
	var certo: bool = tempo["agua"] < tempo["terra"] * 0.75 and boiou and Fauna._distancia(s.corpo.position, LAGO) < s.quintal + 1.0
	if not certo:
		print(tempo, ", boiou ", boiou, ", a ", Fauna._distancia(s.corpo.position, LAGO), " m de casa")
	_limpar()
	return certo

# Ficar parado olhando não é seguro: ele é de tocaia. De longe, sim.
func test_insiste_em_quem_fica_parado_perto() -> bool:
	var s := _montar(6.0)
	s._modelo.rotation.y = PI / 2.0
	var certo := _avisa(s, "lingua")
	_limpar()
	s = _montar(20.0)
	s._modelo.rotation.y = PI / 2.0
	for i in 600:
		_passo()
	certo = certo and s.atencao.fase == Atencao.Fase.CALMO
	_limpar()
	return certo

func test_solta_gosma_e_ela_serve() -> bool:
	var s := _montar(6.0)
	s.apanhar(99.0, MEIO + Vector3.LEFT)
	var caiu := {}
	for d in Jogo.drops.lista():
		caiu[d.id] = caiu.get(d.id, 0) + d.n
	var usos := Dados.receitas().filter(func(r: Dictionary) -> bool: return r["custo"].has("gosma")).map(func(r: Dictionary) -> String: return r["saida"])
	var certo: bool = caiu.get(&"gosma", 0) == 1 and caiu.get(&"carne", 0) == 1 and usos.has("remedio") and usos.has("tocha")
	if not certo:
		print(caiu, " ", usos)
	_limpar()
	return certo

# Puxou, cai em cima: quem não sai leva a barrigada, e não outra língua (tarefa L119).
func test_depois_do_puxao_vem_a_barrigada() -> bool:
	var s := _bravo(6.0)
	_avisa(s, "lingua")
	_ate(func() -> bool: return s.puxando())
	_ate(func() -> bool: return not s.ataque.ativo())
	var certo: bool = _ate(func() -> bool: return s.ataque.ativo(), 1.2) and s.ataque.golpe["jeito"] == "barrigada"
	var vida := j.status.vida
	var t := 0.0
	while s.ataque.fase == Ataque.Fase.AVISA:
		certo = certo and j.status.vida == vida
		_passo()
		t += DT
	certo = certo and t > 0.9 and _ate(func() -> bool: return j.status.vida < vida, 1.0)
	_limpar()
	return certo
