extends RefCounted
# O fogo que fica no chão (tarefa L148).

const DT := 1.0 / 60.0
const MEIO := Vector3(64.5, 34, 64.5)

var j: Jogador
var pai: Node3D

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
	Jogo.mundo = m
	Jogo.pessoas.clear()
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.pessoas.append(j)
	_por(MEIO)
	pai = Node3D.new()

func _por(onde: Vector3) -> void:
	j._pular_pra(onde)
	j.corpo.mover(Vector3.ZERO, DT)

func _limpar() -> void:
	Jogo.pessoas.clear()
	pai.free()
	j.free()
	Jogo.jogador = null
	Jogo.mundo.free()

func _passar(f: ChaoEmChamas, s: float) -> void:
	for k in roundi(s / DT):
		if is_instance_valid(f) and not f.is_queued_for_deletion():
			f.passar(DT)

func _parede(c: Vector3i) -> void:
	for y in 3:
		Jogo.mundo.definir_bloco(c + Vector3i(0, y, 0), Mundo.Bloco.RUINA)

func test_mostra_a_borda_antes_e_so_queima_quem_esta_dentro() -> bool:
	_montar()
	var f := ChaoEmChamas.acender(pai, Jogo.mundo, MEIO, 1.2)
	var certo := [f != null and f.visible]
	_passar(f, ChaoEmChamas.ACENDE_S - 0.05)
	certo.append(not j.status.males.tem(&"fogo"))
	_passar(f, 0.1)
	certo.append(j.status.males.tem(&"fogo"))
	j.status.males.limpar()
	for giro in 8:  # encostado na borda, do lado de fora
		_por(MEIO + Vector3(1.25, 0, 0).rotated(Vector3.UP, giro * TAU / 8.0))
		_passar(f, 0.05)
		certo.append(not j.status.males.tem(&"fogo"))
	_por(MEIO + Vector3(0, 2, 0))  # por cima dele, no ar
	j.corpo.position.y = MEIO.y + 2.0
	_passar(f, 0.05)
	certo.append(not j.status.males.tem(&"fogo"))
	_passar(f, 5.0)
	certo.append(not is_instance_valid(f) or f.is_queued_for_deletion())
	_limpar()
	return _deu(certo)

func test_passar_rolando_nao_queima() -> bool:
	_montar()
	var f := ChaoEmChamas.acender(pai, Jogo.mundo, MEIO, 1.2)
	_passar(f, 1.0 - DT)
	j.status.males.limpar()
	j.rolamento._comecar(Vector3.LEFT)
	_passar(f, 0.1)
	var certo := [not j.status.males.tem(&"fogo")]
	j.rolamento.parar()
	_passar(f, 0.05)
	certo.append(j.status.males.tem(&"fogo"))
	_limpar()
	return _deu(certo)

func test_no_maximo_tres_e_so_no_chao_livre() -> bool:
	_montar()
	_por(MEIO + Vector3(0, 0, 20))
	var todos := []
	for k in 5:
		todos.append(ChaoEmChamas.acender(pai, Jogo.mundo, MEIO + Vector3(k * 4.0, 0, 0), 1.2))
	var certo := [ChaoEmChamas.acesos(Jogo.mundo).size() == 3, ChaoEmChamas.acesos(Jogo.mundo).has(todos[4]), not ChaoEmChamas.acesos(Jogo.mundo).has(todos[0])]
	_parede(Vector3i(40, 34, 40))
	certo.append(ChaoEmChamas.acender(pai, Jogo.mundo, Vector3(40.5, 34, 40.5), 1.2) == null)  # dentro da parede
	certo.append(ChaoEmChamas.acender(pai, Jogo.mundo, Vector3(50.5, 37, 50.5), 1.2) == null)  # no ar
	_limpar()
	return _deu(certo)

# Num beco, no canto e no aberto, com fogo caindo sempre em cima ou na frente: de onde a pessoa está sobra sempre um corredor.
func test_nunca_fecha_a_saida() -> bool:
	var certo := []
	for lugar in 3:
		_montar()
		if lugar == 0:    # beco de três de largura, aberto só pra um lado
			for z in range(60, 72):
				_parede(Vector3i(62, 34, z))
				_parede(Vector3i(66, 34, z))
			for x in range(62, 67):
				_parede(Vector3i(x, 34, 60))
		elif lugar == 1:  # canto
			for k in range(56, 76):
				_parede(Vector3i(k, 34, 62))
				_parede(Vector3i(62, 34, k))
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 9 + lugar
		var acendeu := 0
		for k in 60:
			var f := ChaoEmChamas.acender(pai, Jogo.mundo, MEIO + Vector3(sorte.randf_range(-2.5, 2.5), 0, sorte.randf_range(-2.0, 4.0)), 1.2)
			acendeu += 1 if f != null else 0
			certo.append(ChaoEmChamas.tem_saida(Jogo.mundo, j.corpo.position, ChaoEmChamas.acesos(Jogo.mundo)))
			if not certo[-1]:
				print("sem saída no lugar ", lugar, " com ", ChaoEmChamas.acesos(Jogo.mundo).size())
			for aceso in ChaoEmChamas.acesos(Jogo.mundo):
				aceso.passar(0.4)
		certo.append(acendeu > (0 if lugar == 0 else 20))
		_limpar()
	return _deu([not certo.has(false)], "falhou %d de %d" % [certo.count(false), certo.size()])

func test_quem_acende() -> bool:
	var certo := []
	for par: Array in [["rei_da_mina", "dinamite"], ["dragao", "sopro"], ["dragao", "cospe"]]:
		certo.append(float(Animal.ESPECIES[par[0]]["golpes"][par[1]].get("chamas", 0.0)) > 0.9)
	for bicho: String in Animal.ESPECIES:
		for nome: String in Animal.ESPECIES[bicho].get("golpes", {}):
			certo.append(not Animal.ESPECIES[bicho]["golpes"][nome].has("chamas") or bicho in ["rei_da_mina", "dragao"])
	_montar()
	_por(MEIO + Vector3(0, 0, 5))
	var d := Dinamite.jogar(pai, Jogo.mundo, MEIO + Vector3(0, 2, -6), MEIO, Animal.ESPECIES["rei_da_mina"]["golpes"]["dinamite"])
	for k in 110:
		if not d.is_queued_for_deletion():
			d.passar(DT)
	certo.append(ChaoEmChamas.acesos(Jogo.mundo).size() == 1)
	_limpar()
	return _deu(certo)

func test_nao_pesa() -> bool:
	_montar()
	var f := ChaoEmChamas.acender(pai, Jogo.mundo, MEIO + Vector3(3, 0, 0), 1.2)
	var desenhos := f.find_children("*", "GeometryInstance3D", true, false)
	var certo := [desenhos.size() <= 2, f.find_children("*", "Light3D", true, false).is_empty()]
	certo.append(desenhos.all(func(g: GeometryInstance3D) -> bool: return g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	Aquecimento.colher()
	certo.append(Aquecimento._em_monte.has(Fogo.tinta_da_chama()))
	_limpar()
	return _deu(certo)
