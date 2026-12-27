extends RefCounted
# Caça sem bagunça (tarefas L7 e J2). Mundo plano, de noite, como em test_lobos.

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

# De dia, na mata, e de noite: o coelho e o cervo passam do lado, e lobo nenhum vai atrás (tarefa J2).
func test_lobo_nao_caca_outro_bicho() -> bool:
	_montar()
	Jogo.jogador.corpo.position = MEIO + Vector3(-34, 0, 0)  # longe: a briga com gente não entra na conta
	var mortos := [0]
	var presas: Array[Animal] = []
	for i in 3:
		var a := fauna.criar(["coelho", "cervo", "coelho"][i], MEIO + Vector3(2.0 + i, 0, 3.0 * i - 3.0))
		a.morreu.connect(func(_a: Animal) -> void: mortos[0] += 1)
		presas.append(a)
	var lobos: Array[Animal] = []
	for i in 3:
		var l := fauna.criar("lobo", MEIO + Vector3(-1.0 - i, 0, 0))
		l.casa = MEIO
		l.quintal = 10.0
		lobos.append(l)
	var atacou := [false]
	_passar(60.0, func() -> void:
		for l in lobos:
			atacou[0] = atacou[0] or l.ataque.ativo())
	var feridas := presas.any(func(a: Variant) -> bool: return is_instance_valid(a) and a.vida < a.vida_cheia())
	var certo := [mortos[0] == 0, not feridas, not atacou[0], Jogo.drops.lista().is_empty()]
	_limpar()
	if certo != [true, true, true, true]:
		print(certo)
		return false
	return true

# E com gente ele é o de sempre: quem chega perto apanha.
func test_com_gente_o_lobo_e_o_de_sempre() -> bool:
	_montar()
	fauna.criar("coelho", MEIO + Vector3(6, 0, 2))
	fauna.criar("lobo", MEIO + Vector3(5, 0, 0))
	var pior := [100.0]
	_passar(10.0, func() -> void: pior[0] = minf(pior[0], Jogo.jogador.status.vida))
	_limpar()
	return pior[0] < 100.0

# Morto por outro bicho não solta nada; morto pela pessoa, solta.
func test_so_solta_o_que_a_pessoa_derrubou() -> bool:
	_montar()
	fauna.criar("cervo", MEIO + Vector3(9, 0, 0)).apanhar(100.0, MEIO, 1.0, false)
	var no_chao := Jogo.drops.lista().size()
	fauna.criar("cervo", MEIO + Vector3(5, 0, 0)).apanhar(100.0, MEIO)
	var minha := {}
	for d in Jogo.drops.lista():
		minha[d.id] = minha.get(d.id, 0) + d.n
	_limpar()
	if not (no_chao == 0 and minha == {&"carne": 2, &"pele": 2}):
		print([no_chao, minha])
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
