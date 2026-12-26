extends RefCounted
# Caça sem bagunça (tarefa L7). Mundo plano, de noite, como em test_lobos.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 0.05
var fauna: Fauna

func _montar() -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 160.0
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.jogador = Jogador.new()
	Jogo.jogador.montar(m)
	Jogo.jogador.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0

func _limpar() -> void:
	fauna.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _passar(segundos: float, a_cada := Callable()) -> void:
	for i in int(round(segundos / DT)):
		Jogo.jogador.status.vida = 100.0
		fauna._physics_process(DT)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(DT)
		if a_cada.is_valid():
			a_cada.call()

func _arisco() -> int:
	return fauna.bichos.filter(func(a: Animal) -> bool: return not a is Lobo).size()

func test_presa_do_lobo_nao_solta_nada_e_a_da_pessoa_solta() -> bool:
	_montar()
	fauna.criar("coelho", MEIO + Vector3(26, 0, 0))
	fauna.criar("lobo", MEIO + Vector3(21, 0, 0))
	_passar(30.0)
	var cacou := _arisco() == 0
	var no_chao := Jogo.drops.lista().size()
	fauna.criar("cervo", MEIO + Vector3(5, 0, 0)).apanhar(100.0, MEIO)
	var minha := {}
	for d in Jogo.drops.lista():
		minha[d.id] = minha.get(d.id, 0) + d.n
	_limpar()
	if not (cacou and no_chao == 0 and minha == {&"carne": 2, &"pele": 2}):
		print([cacou, no_chao, minha])
		return false
	return true

func test_depois_de_comer_descansa_da_caca() -> bool:
	_montar()
	var restam := [3]  # só conta o que ele matou: coelho que corre pra longe some sozinho
	for i in 3:
		fauna.criar("coelho", MEIO + Vector3(26 + i * 2.0, 0, 6)).morreu.connect(func(_a: Animal) -> void: restam[0] -= 1)
	var lobo := fauna.criar("lobo", MEIO + Vector3(26, 0, 0))
	var viu := [3]
	var comeu_em := [-1.0]
	var t := [0.0]
	var segunda := [-1.0]
	_passar(100.0, func() -> void:
		t[0] += DT
		if restam[0] < viu[0]:
			viu[0] = restam[0]
			if comeu_em[0] < 0:
				comeu_em[0] = t[0]
			elif segunda[0] < 0:
				segunda[0] = t[0])
	var longe := Fauna._distancia(lobo.corpo.position, Jogo.jogador.corpo.position)
	# chegou perto e ficou: ataca, mesmo de bucho cheio
	Jogo.jogador.corpo.position = lobo.corpo.position + Vector3(5, 0, 0)
	for i in 160:
		lobo._physics_process(DT)
	var vida := Jogo.jogador.status.vida
	_limpar()
	if not (comeu_em[0] > 0 and segunda[0] < 0 and longe > 9.0 and vida < 100.0):
		print("comeu em ", comeu_em[0], ", de novo em ", segunda[0], ", ficou a ", longe, " m, vida ", vida)
		return false
	return true

func test_lobos_nao_ficam_um_dentro_do_outro() -> bool:
	_montar()
	for i in 4:
		fauna.criar("lobo", MEIO + Vector3(10, 0, 0)).atencao.enfurecer()  # nascem no mesmo ponto
	var pior := [INF]
	var mordeu := [0]
	var t := [0.0]
	_passar(14.0, func() -> void:
		t[0] += DT
		if Jogo.jogador.status.vida < 100.0:
			mordeu[0] += 1
		if t[0] < 2.0:
			return
		for a: Animal in fauna.bichos:
			for b: Animal in fauna.bichos:
				if a != b:
					pior[0] = minf(pior[0], Fauna._distancia(a.corpo.position, b.corpo.position)))
	_limpar()
	if pior[0] < 0.7 or mordeu[0] < 6:
		print("o mais perto: ", pior[0], " m; mordidas ", mordeu[0])
		return false
	return true

func test_carne_no_chao_some_e_o_resto_fica() -> bool:
	_montar()
	Jogo.drops.carregar({"itens": [["carne", 3, 80.5, 34.0, 80.5], ["pele", 2, 82.5, 34.0, 80.5], ["assada", 1, 84.5, 34.0, 80.5]]})
	var conta := func() -> Array:
		return Jogo.drops.lista().map(func(d: Drop) -> StringName: return d.id)
	var passa := func(segundos: float) -> void:
		for i in int(segundos * 5):
			for d in Jogo.drops.lista():
				d._physics_process(0.2)
	passa.call(270.0)
	var antes: Array = conta.call()
	passa.call(60.0)
	var depois: Array = conta.call()
	_limpar()
	if antes.size() != 3 or depois != [&"pele", &"assada"]:
		print(antes, " ", depois)
		return false
	return true
